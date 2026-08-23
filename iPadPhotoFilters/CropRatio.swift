import CoreGraphics

enum CropRatio: String, CaseIterable, Identifiable, Codable {
    case custom, r3x2, r4x3, r1x1, r4x5, r5x7, r16x9, r65x24

    var id: String { rawValue }

    /// Desired width:height. `nil` for `.custom`, which starts as the full image;
    /// dragging a corner handle then locks to whatever shape you drag.
    var ratio: CGFloat? {
        switch self {
        case .custom:  return nil
        case .r3x2:    return 3.0 / 2.0
        case .r4x3:    return 4.0 / 3.0
        case .r1x1:    return 1.0
        case .r4x5:    return 4.0 / 5.0
        case .r5x7:    return 5.0 / 7.0
        case .r16x9:   return 16.0 / 9.0
        case .r65x24:  return 65.0 / 24.0
        }
    }

    var label: String {
        switch self {
        case .custom:  return "Custom"
        case .r3x2:    return "3:2"
        case .r4x3:    return "4:3"
        case .r1x1:    return "1:1"
        case .r4x5:    return "4:5"
        case .r5x7:    return "5:7"
        case .r16x9:   return "16:9"
        case .r65x24:  return "65:24"
        }
    }

    /// "5:7" -> "7:5". Used when the ratio is flipped between portrait/landscape.
    var flippedLabel: String {
        let parts = label.split(separator: ":")
        guard parts.count == 2 else { return label }
        return "\(parts[1]):\(parts[0])"
    }
}
