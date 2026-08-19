import UIKit
import SwiftUI
import CoreImage
import PhotosUI

private let formatIdentifier = "Chuck-Brant.BWPhotoFilters"
private let formatVersion = "2.0"

/// `PHContentEditingInput.fullSizeImageOrientation` is documented to be a
/// `CGImagePropertyOrientation` raw value (1...8) but can be 0 or negative in
/// some library states; a direct `UInt32(Int32)` conversion traps on negative input.
private func safeOrientation(from raw: Int32) -> CGImagePropertyOrientation {
    guard raw > 0, raw <= 8, let orientation = CGImagePropertyOrientation(rawValue: UInt32(raw)) else {
        return .up
    }
    return orientation
}

/// Matches BW's camera pipeline (BWMetalView.swift): disabling the working color space
/// makes CIColorMatrix/CIColorControls operate directly on device RGB instead of Core
/// Image's default linear-light working space, so results match the camera app exactly.
private func makeMatchingContext() -> CIContext {
    CIContext(options: [.workingColorSpace: NSNull()])
}

enum EditMode: String, CaseIterable {
    case filters = "Filters"
    case crop = "Crop"
}

final class EditModel: ObservableObject {
    /// Photo Editing Extensions run under a tight memory ceiling; cap the interactive
    /// preview regardless of source resolution.
    private static let maxPreviewDimension: CGFloat = 2048
    private static let minCropFraction: CGFloat = 0.06

    @Published var mode: EditMode = .filters
    @Published var selectedFilter: PhotoFilter = .none {
        didSet { renderPreview() }
    }
    @Published var selectedRatio: CropRatio = .custom {
        didSet { resetCropRect(for: selectedRatio) }
    }
    /// Normalized crop rect in 0...1 image space, origin top-left (SwiftUI convention).
    @Published var cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
    @Published private(set) var previewImage: UIImage?

    private var baseImage: CIImage?
    private let context = makeMatchingContext()

    func showPlaceholder(_ image: UIImage) {
        if previewImage == nil {
            previewImage = image
        }
    }

    func setBaseImage(_ image: CIImage) {
        baseImage = Self.downsampledForPreview(image)
        renderPreview()
        resetCropRect(for: selectedRatio)
    }

    /// Restores a previously-saved edit when re-editing an existing edit.
    func restore(filter: PhotoFilter, ratio: CropRatio, rect: CGRect) {
        selectedFilter = filter
        selectedRatio = ratio
        cropRect = rect
    }

    func setCropRect(center: CGPoint, size: CGSize) {
        let w = min(max(size.width, Self.minCropFraction), 1.0)
        let h = min(max(size.height, Self.minCropFraction), 1.0)
        let cx = min(max(center.x, w / 2), 1 - w / 2)
        let cy = min(max(center.y, h / 2), 1 - h / 2)
        cropRect = CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h)
    }

    private func resetCropRect(for ratio: CropRatio) {
        guard let baseImage, baseImage.extent.height > 0 else {
            cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
            return
        }
        guard let targetRatio = ratio.ratio else {
            cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
            return
        }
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
        let filtered = PhotoFilterRenderer.apply(selectedFilter, to: baseImage)
        guard let cgImage = context.createCGImage(filtered, from: baseImage.extent) else { return }
        previewImage = UIImage(cgImage: cgImage)
    }

    private static func downsampledForPreview(_ image: CIImage) -> CIImage {
        let extent = image.extent
        let maxSide = max(extent.width, extent.height)
        guard maxSide > maxPreviewDimension, maxSide > 0 else { return image }
        let scale = maxPreviewDimension / maxSide
        return image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    }
}

final class PhotoEditingViewController: UIViewController, PHContentEditingController {

    private let model = EditModel()
    private var input: PHContentEditingInput?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let editView = EditView(model: model)
        let hosting = UIHostingController(rootView: editView)
        addChild(hosting)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        hosting.didMove(toParent: self)
    }

    // MARK: - PHContentEditingController

    func canHandle(_ adjustmentData: PHAdjustmentData) -> Bool {
        true
    }

    func startContentEditing(with contentEditingInput: PHContentEditingInput, placeholderImage: UIImage) {
        input = contentEditingInput
        model.showPlaceholder(placeholderImage)

        if let data = contentEditingInput.adjustmentData,
           data.formatIdentifier == formatIdentifier,
           data.formatVersion == formatVersion,
           let saved = try? JSONDecoder().decode(SavedEdit.self, from: data.data) {
            model.restore(filter: saved.filter, ratio: saved.ratio, rect: saved.rect)
        }

        if let displayImage = contentEditingInput.displaySizeImage,
           let cgImage = displayImage.cgImage {
            model.setBaseImage(CIImage(cgImage: cgImage))
        } else if let url = contentEditingInput.fullSizeImageURL {
            DispatchQueue.global(qos: .userInitiated).async { [model] in
                guard let ciImage = CIImage(contentsOf: url) else { return }
                let orientation = safeOrientation(from: contentEditingInput.fullSizeImageOrientation)
                DispatchQueue.main.async {
                    model.setBaseImage(ciImage.oriented(orientation))
                }
            }
        }
    }

    func finishContentEditing(completionHandler: @escaping (PHContentEditingOutput?) -> Void) {
        guard let input else {
            completionHandler(nil)
            return
        }
        let filter = model.selectedFilter
        let ratio = model.selectedRatio
        let rect = model.cropRect

        DispatchQueue.global(qos: .userInitiated).async {
            guard let url = input.fullSizeImageURL,
                  var image = CIImage(contentsOf: url) else {
                DispatchQueue.main.async { completionHandler(nil) }
                return
            }

            let orientation = safeOrientation(from: input.fullSizeImageOrientation)
            image = image.oriented(orientation)

            // Crop first (defines final framing), then apply the color filter to
            // the cropped result so filter math operates on the final pixels.
            let extent = image.extent
            let cropInImage = CGRect(
                x: extent.minX + rect.minX * extent.width,
                y: extent.minY + (1 - rect.maxY) * extent.height,
                width: rect.width * extent.width,
                height: rect.height * extent.height
            )
            let cropped = image.cropped(to: cropInImage)
            let filtered = PhotoFilterRenderer.apply(filter, to: cropped)

            let context = makeMatchingContext()
            guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
                  let jpegData = context.jpegRepresentation(
                    of: filtered,
                    colorSpace: colorSpace,
                    options: [:]
                  ) else {
                DispatchQueue.main.async { completionHandler(nil) }
                return
            }

            let output = PHContentEditingOutput(contentEditingInput: input)
            do {
                try jpegData.write(to: output.renderedContentURL, options: .atomic)
            } catch {
                DispatchQueue.main.async { completionHandler(nil) }
                return
            }

            let saved = SavedEdit(filter: filter, ratio: ratio, rect: rect)
            if let encoded = try? JSONEncoder().encode(saved) {
                output.adjustmentData = PHAdjustmentData(
                    formatIdentifier: formatIdentifier,
                    formatVersion: formatVersion,
                    data: encoded
                )
            }

            DispatchQueue.main.async { completionHandler(output) }
        }
    }

    func cancelContentEditing() {}

    var shouldShowCancelConfirmation: Bool {
        model.selectedFilter != .none
            || model.selectedRatio != .custom
            || model.cropRect != CGRect(x: 0, y: 0, width: 1, height: 1)
    }
}

private struct SavedEdit: Codable {
    let filter: PhotoFilter
    let ratio: CropRatio
    let rect: CGRect
}
