import SwiftUI
import CoreImage

enum PhotoFilter: String, CaseIterable, Equatable, Codable {
    case color, none, yellow, orange, red, green

    /// RGB-to-gray weights, matching BW's camera app so results are visually identical.
    /// `.color` is never fed through the matrix (see `apply(to:)`).
    var weights: (r: Double, g: Double, b: Double) {
        switch self {
        case .color:  return (0.299, 0.587, 0.114)
        case .none:   return (0.299, 0.587, 0.114)
        case .yellow: return (0.40,  0.58,  0.02)
        case .orange: return (0.55,  0.40,  0.05)
        case .red:    return (0.72,  0.22,  0.06)
        case .green:  return (0.10,  0.85,  0.05)
        }
    }

    /// Contrast/brightness applied after the color-to-gray weighting, independent of the
    /// source pixel's hue. `weights` alone is a no-op on already-grayscale source images
    /// (every weight set sums to 1.0, so R=G=B in -> the same value out); this tone shaping
    /// gives each filter a distinct look even then, echoing how red/orange/yellow/green
    /// filters darken skies and boost contrast in real B&W film photography.
    var toneShaping: (contrast: Double, brightness: Double) {
        switch self {
        case .color:  return (1.00, 0.00)
        case .none:   return (1.00, 0.00)
        case .yellow: return (1.05, 0.00)
        case .orange: return (1.12, -0.02)
        case .red:    return (1.22, -0.05)
        case .green:  return (1.08, 0.02)
        }
    }

    var uiColor: Color {
        switch self {
        case .color:  return .clear
        case .none:   return .white
        case .yellow: return .yellow
        case .orange: return .orange
        case .red:    return .red
        case .green:  return .green
        }
    }

    var label: String {
        switch self {
        case .color:  return "Color"
        case .none:   return "B&W"
        case .yellow: return "Yellow"
        case .orange: return "Orange"
        case .red:    return "Red"
        case .green:  return "Green"
        }
    }
}

enum PhotoFilterRenderer {
    /// Applies the filter to `image`, or returns it unchanged for `.color`.
    static func apply(_ filter: PhotoFilter, to image: CIImage) -> CIImage {
        guard filter != .color else { return image }

        let w = filter.weights
        guard let matrix = CIFilter(name: "CIColorMatrix") else { return image }
        let wv = CIVector(x: w.r, y: w.g, z: w.b, w: 0)
        matrix.setValue(image, forKey: kCIInputImageKey)
        matrix.setValue(wv, forKey: "inputRVector")
        matrix.setValue(wv, forKey: "inputGVector")
        matrix.setValue(wv, forKey: "inputBVector")
        matrix.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
        matrix.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputBiasVector")
        let grayscaled = matrix.outputImage ?? image

        let shaping = filter.toneShaping
        guard shaping.contrast != 1.00 || shaping.brightness != 0.00,
              let controls = CIFilter(name: "CIColorControls") else { return grayscaled }
        controls.setValue(grayscaled, forKey: kCIInputImageKey)
        controls.setValue(shaping.contrast, forKey: kCIInputContrastKey)
        controls.setValue(shaping.brightness, forKey: kCIInputBrightnessKey)
        return controls.outputImage ?? grayscaled
    }
}
