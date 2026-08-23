import UIKit
import SwiftUI
import CoreImage
import Photos
import os.log

private let logger = Logger(subsystem: "Chuck-Brant.iPadPhotoFilters", category: "save")

/// Matches BW's camera pipeline (BWMetalView.swift): disabling the working color space
/// makes CIColorMatrix/CIColorControls operate directly on device RGB instead of Core
/// Image's default linear-light working space, so results match the camera app exactly.
private func makeMatchingContext() -> CIContext {
    CIContext(options: [.workingColorSpace: NSNull()])
}

enum EditMode: String, CaseIterable {
    case filters = "B&W Filters"
    case filmSim = "Film Sims"
    case fujiSim = "Fujifilm Sims"
    case psPreset = "PS Presets"
    case jpPreset = "JP Presets"
    case crop = "Crop"
}

enum SaveError: LocalizedError {
    case noImage
    case encodingFailed
    case libraryError(Error)

    var errorDescription: String? {
        switch self {
        case .noImage:           return "No photo to save."
        case .encodingFailed:    return "Couldn't encode the edited photo."
        case .libraryError(let error): return error.localizedDescription
        }
    }
}

final class EditModel: ObservableObject {
    /// Caps the interactive preview regardless of source resolution, for responsiveness.
    private static let maxPreviewDimension: CGFloat = 2048
    private static let minCropFraction: CGFloat = 0.06

    @Published var mode: EditMode = .filters {
        didSet {
            // The crop itself is never lost when you switch tabs -- cropRect is
            // untouched here -- but the preview only visualizes it outside Crop
            // mode (where the overlay needs the full, uncropped frame to drag
            // handles across), so the framing has to be re-rendered on every
            // mode change or switching tabs looks like the crop reverted.
            guard oldValue != mode, oldValue == .crop || mode == .crop else { return }
            renderPreview()
        }
    }
    @Published var selectedFilter: PhotoFilter = .color {
        didSet {
            // A B&W filter and a color simulation can't both show visually (B&W
            // grayscales away any color grade), so picking one clears the others
            // rather than leaving a stale, invisible selection behind.
            if selectedFilter != .color {
                selectedFilmSim = .none
                selectedFujiSim = .none
                selectedPSPreset = .none
                selectedJPPreset = .none
            }
            renderPreview()
        }
    }
    @Published var selectedFilmSim: FilmSimulation = .none {
        didSet {
            if selectedFilmSim != .none {
                selectedFilter = .color
                selectedFujiSim = .none
                selectedPSPreset = .none
                selectedJPPreset = .none
            }
            renderPreview()
        }
    }
    @Published var selectedFujiSim: FujifilmSimulation = .none {
        didSet {
            if selectedFujiSim != .none {
                selectedFilter = .color
                selectedFilmSim = .none
                selectedPSPreset = .none
                selectedJPPreset = .none
            }
            renderPreview()
        }
    }
    @Published var selectedPSPreset: PSPreset = .none {
        didSet {
            if selectedPSPreset != .none {
                selectedFilter = .color
                selectedFilmSim = .none
                selectedFujiSim = .none
                selectedJPPreset = .none
                // Matches Lightroom's own behavior: applying a preset resets its
                // Amount slider back to 100%.
                psPresetAmount = 1.0
            }
            renderPreview()
        }
    }
    /// Lightroom-style "Amount" slider for the PS preset: 0 is untouched, 1 is the full grade.
    @Published var psPresetAmount: Double = 1.0 {
        didSet { renderPreview() }
    }
    @Published var selectedJPPreset: JPPreset = .none {
        didSet {
            if selectedJPPreset != .none {
                selectedFilter = .color
                selectedFilmSim = .none
                selectedFujiSim = .none
                selectedPSPreset = .none
                jpPresetAmount = 1.0
            }
            renderPreview()
        }
    }
    /// Lightroom-style "Amount" slider for the JP preset: 0 is untouched, 1 is the full grade.
    @Published var jpPresetAmount: Double = 1.0 {
        didSet { renderPreview() }
    }
    @Published var selectedRatio: CropRatio = .custom {
        didSet {
            isRatioFlipped = false
            resetCropRect(for: selectedRatio)
        }
    }
    /// Swaps a fixed ratio between landscape and portrait (e.g. 5:7 <-> 7:5).
    @Published private(set) var isRatioFlipped = false
    /// Normalized crop rect in 0...1 image space, origin top-left (SwiftUI convention).
    @Published var cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
    @Published private(set) var previewImage: UIImage?

    /// Downsampled copy used for the interactive preview.
    private var baseImage: CIImage?
    /// The untouched, full-resolution source, kept separately so the final
    /// save renders at full quality rather than from the downsampled preview.
    private var fullResolutionImage: CIImage?
    private let context = makeMatchingContext()

    /// `image` should already be orientation-corrected (see `ContentView`'s use of
    /// `CIImage(data:options: [.applyOrientationProperty: true])`).
    func setBaseImage(_ image: CIImage) {
        fullResolutionImage = image
        baseImage = Self.downsampledForPreview(image)
        renderPreview()
        resetCropRect(for: selectedRatio)
    }

    func setCropRect(center: CGPoint, size: CGSize) {
        let w = min(max(size.width, Self.minCropFraction), 1.0)
        let h = min(max(size.height, Self.minCropFraction), 1.0)
        let cx = min(max(center.x, w / 2), 1 - w / 2)
        let cy = min(max(center.y, h / 2), 1 - h / 2)
        cropRect = CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h)
    }

    /// Resizes the crop rect by fixing one corner (`anchor`) and moving the opposite
    /// corner to `drag`, both in normalized 0...1 image space. Used for corner-handle
    /// dragging so the untouched corner stays put instead of the rect scaling from center.
    func setCropRect(anchor: CGPoint, drag: CGPoint) {
        var target = drag
        if abs(target.x - anchor.x) < Self.minCropFraction {
            target.x = anchor.x + (target.x >= anchor.x ? Self.minCropFraction : -Self.minCropFraction)
        }
        if abs(target.y - anchor.y) < Self.minCropFraction {
            target.y = anchor.y + (target.y >= anchor.y ? Self.minCropFraction : -Self.minCropFraction)
        }
        target.x = min(max(target.x, 0), 1)
        target.y = min(max(target.y, 0), 1)
        let x0 = min(anchor.x, target.x)
        let x1 = max(anchor.x, target.x)
        let y0 = min(anchor.y, target.y)
        let y1 = max(anchor.y, target.y)
        cropRect = CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// Flips the current fixed ratio between landscape and portrait (e.g. 5:7 <-> 7:5).
    /// No-op for `.custom`, where there's no fixed ratio to flip.
    func toggleRatioOrientation() {
        guard selectedRatio.ratio != nil else { return }
        isRatioFlipped.toggle()
        resetCropRect(for: selectedRatio)
    }

    private func resetCropRect(for ratio: CropRatio) {
        guard let baseImage, baseImage.extent.height > 0 else {
            cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
            return
        }
        guard let baseRatio = ratio.ratio else {
            cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
            return
        }
        let targetRatio = isRatioFlipped ? 1 / baseRatio : baseRatio
        // Normalized-space units aren't square (they span imageWidth/imageHeight
        // pixels respectively), so the desired pixel aspect maps to a different
        // normalized w:h ratio: k = targetRatio / imageAspect.
        let imageAspect = baseImage.extent.width / baseImage.extent.height
        let k = targetRatio / imageAspect
        let w: CGFloat
        let h: CGFloat
        if k <= 1 {
            h = 1
            w = k
        } else {
            w = 1
            h = 1 / k
        }
        cropRect = CGRect(x: (1 - w) / 2, y: (1 - h) / 2, width: w, height: h)
    }

    private func renderPreview() {
        guard let baseImage else { return }
        // Crop mode needs the full, uncropped frame so the overlay's handles can
        // be dragged across the whole photo; every other tab shows the actual
        // cropped framing, so the look you're picking a filter/preset against
        // matches what gets saved (and so switching tabs doesn't look like the
        // crop you set got discarded).
        let source = mode == .crop ? baseImage : Self.cropped(baseImage, to: cropRect)
        let filtered = Self.compose(
            source, filmSim: selectedFilmSim, fujiSim: selectedFujiSim,
            psPreset: selectedPSPreset, psPresetAmount: psPresetAmount,
            jpPreset: selectedJPPreset, jpPresetAmount: jpPresetAmount, filter: selectedFilter
        )
        guard let cgImage = context.createCGImage(filtered, from: source.extent) else { return }
        previewImage = UIImage(cgImage: cgImage)
    }

    /// Applies `rect` (normalized 0...1, origin top-left) to `image` as a pixel crop.
    /// Falls back to the untouched image if the crop would be degenerate.
    private static func cropped(_ image: CIImage, to rect: CGRect) -> CIImage {
        let extent = image.extent
        let cropInImage = CGRect(
            x: extent.minX + rect.minX * extent.width,
            y: extent.minY + (1 - rect.maxY) * extent.height,
            width: rect.width * extent.width,
            height: rect.height * extent.height
        )
        guard cropInImage.width > 0, cropInImage.height > 0, !cropInImage.isInfinite, !cropInImage.isNull else {
            return image
        }
        return image.cropped(to: cropInImage)
    }

    private static func downsampledForPreview(_ image: CIImage) -> CIImage {
        let extent = image.extent
        let maxSide = max(extent.width, extent.height)
        guard maxSide > maxPreviewDimension, maxSide > 0 else { return image }
        let scale = maxPreviewDimension / maxSide
        return image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    }

    private static func compose(
        _ image: CIImage, filmSim: FilmSimulation, fujiSim: FujifilmSimulation,
        psPreset: PSPreset, psPresetAmount: Double, jpPreset: JPPreset, jpPresetAmount: Double,
        filter: PhotoFilter
    ) -> CIImage {
        let filmed = FilmSimulationRenderer.apply(filmSim, to: image)
        let fujied = FujifilmSimulationRenderer.apply(fujiSim, to: filmed)
        let psGraded = PSPresetRenderer.apply(psPreset, to: fujied, amount: psPresetAmount)
        let jpGraded = JPPresetRenderer.apply(jpPreset, to: psGraded, amount: jpPresetAmount)
        return PhotoFilterRenderer.apply(filter, to: jpGraded)
    }

    /// Crops and grades the full-resolution source (not the downsampled preview),
    /// producing the image that gets saved to the photo library.
    private func renderFinalImage() -> CIImage? {
        guard let fullResolutionImage else { return nil }
        let cropped = Self.cropped(fullResolutionImage, to: cropRect)
        return Self.compose(
            cropped, filmSim: selectedFilmSim, fujiSim: selectedFujiSim,
            psPreset: selectedPSPreset, psPresetAmount: psPresetAmount,
            jpPreset: selectedJPPreset, jpPresetAmount: jpPresetAmount, filter: selectedFilter
        )
    }

    /// Renders the final full-resolution image and saves it into the photo library
    /// as a new asset. Requires `.addOnly` (or `.readWrite`) Photos authorization.
    func save(completion: @escaping (Result<Void, SaveError>) -> Void) {
        guard let final = renderFinalImage() else {
            completion(.failure(.noImage))
            return
        }
        DispatchQueue.global(qos: .userInitiated).async { [context] in
            guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
                  let jpegData = context.jpegRepresentation(of: final, colorSpace: colorSpace, options: [:]) else {
                logger.error("save: jpegRepresentation failed")
                DispatchQueue.main.async { completion(.failure(.encodingFailed)) }
                return
            }
            logger.notice("save: encoded JPEG, \(jpegData.count, privacy: .public) bytes")

            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: jpegData, options: nil)
            }, completionHandler: { success, error in
                DispatchQueue.main.async {
                    if success {
                        logger.notice("save: success")
                        completion(.success(()))
                    } else {
                        logger.error("save: performChanges failed: \(error?.localizedDescription ?? "unknown", privacy: .public)")
                        completion(.failure(.libraryError(error ?? SaveError.encodingFailed)))
                    }
                }
            })
        }
    }
}
