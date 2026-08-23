import SwiftUI
import CoreImage

/// Emulates the "JP Presets" Daily Collection (10 Lightroom/ACR presets) via
/// `LightroomGrade` + `LightroomLUT` -- see PSPreset.swift for the same pattern
/// applied to a different pack. All 10 presets in this collection share one
/// underlying look (identical per-channel RGB tone curves, camera-calibration
/// primaries, and split-toning); only the Basic panel and a few HSL bands vary
/// between them, so `baseGrade()` holds the shared part and each case starts
/// from it.
enum JPPreset: String, CaseIterable, Equatable, Codable {
    case none
    case washedGreen, punch, lightAndDreamy, muted, brightWhites
    case washedOrange, darkAndMoody, highKey, neutral, heavyContrast

    /// `nil` for `.none`, which passes the image through unchanged.
    var lightroomGrade: LightroomGrade? {
        switch self {
        case .none:
            return nil
        case .washedGreen:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -70; grade.shadows = 53; grade.whites = -28; grade.blacks = -33
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = [.red: -7, .orange: -22, .yellow: 29, .green: 0, .aqua: -1, .blue: -8]
            grade.satAdjust = [.red: 4, .orange: 39, .yellow: 19, .green: -38, .aqua: -5, .blue: 80, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: -33, .green: -49, .aqua: 0, .blue: 68, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(0, 29), (66, 63), (164, 179), (255, 255)]
            return grade
        case .punch:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -100; grade.shadows = 100; grade.whites = -28; grade.blacks = -71
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 4, .orange: 39, .yellow: 59, .green: -22, .aqua: -5, .blue: -1, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: 1, .green: -49, .aqua: 0, .blue: 6, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .lightAndDreamy:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = 4; grade.shadows = 46; grade.whites = 63; grade.blacks = 0
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 4, .orange: 39, .yellow: 59, .green: -22, .aqua: -5, .blue: -1, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: 1, .green: -49, .aqua: 0, .blue: 6, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .muted:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = 38; grade.shadows = 73; grade.whites = 70; grade.blacks = -39
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 45, .orange: 65, .yellow: 35, .green: -89, .aqua: -5, .blue: 67, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: 33, .orange: 4, .yellow: 15, .green: -95, .aqua: 0, .blue: 24, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .brightWhites:
            var grade = Self.baseGrade()
            grade.contrast = 3; grade.highlights = -45; grade.shadows = 100; grade.whites = 47; grade.blacks = -70
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 4, .orange: 39, .yellow: 59, .green: -59, .aqua: -5, .blue: -1, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: -59, .green: -49, .aqua: 0, .blue: 6, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .washedOrange:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -73; grade.shadows = 90; grade.whites = -4; grade.blacks = -34
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = [.red: -38, .orange: -22, .yellow: -30, .green: 17, .aqua: -1, .blue: -8]
            grade.satAdjust = [.red: 93, .orange: 39, .yellow: 59, .green: -22, .aqua: -5, .blue: -1, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: 48, .green: -49, .aqua: 0, .blue: 48, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .darkAndMoody:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -52; grade.shadows = 53; grade.whites = -28; grade.blacks = -74
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = [.red: -7, .orange: -22, .yellow: 29, .green: 0, .aqua: -1, .blue: -8]
            grade.satAdjust = [.red: 4, .orange: 80, .yellow: -41, .green: 0, .aqua: -5, .blue: 3, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: 2, .yellow: 1, .green: 0, .aqua: 0, .blue: 0, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(0, 29), (66, 63), (164, 179), (255, 255)]
            return grade
        case .highKey:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -70; grade.shadows = 86; grade.whites = -28; grade.blacks = -3
            grade.vibrance = 49; grade.saturation = -27
            grade.hueAdjust = [.red: -7, .orange: -22, .yellow: 29, .green: 0, .aqua: -1, .blue: -8]
            grade.satAdjust = [.red: -2, .orange: 39, .yellow: 19, .green: -73, .aqua: -5, .blue: -6, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: 14, .green: -100, .aqua: 0, .blue: 85, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(0, 29), (66, 63), (164, 179), (255, 255)]
            return grade
        case .neutral:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -100; grade.shadows = 72; grade.whites = 11; grade.blacks = 0
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 4, .orange: 39, .yellow: 59, .green: -22, .aqua: -5, .blue: -1, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -36, .yellow: 1, .green: -85, .aqua: 0, .blue: 6, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        case .heavyContrast:
            var grade = Self.baseGrade()
            grade.contrast = 1; grade.highlights = -22; grade.shadows = 62; grade.whites = 38; grade.blacks = -67
            grade.vibrance = 5; grade.saturation = -27
            grade.hueAdjust = Self.commonHue
            grade.satAdjust = [.red: 4, .orange: 72, .yellow: 76, .green: -50, .aqua: -5, .blue: -59, .purple: 13, .magenta: -3]
            grade.lumAdjust = [.red: -2, .orange: -55, .yellow: -34, .green: -49, .aqua: 0, .blue: 6, .purple: -10, .magenta: -44]
            grade.toneCurveComposite = [(2, 44), (66, 63), (164, 179), (255, 255)]
            return grade
        }
    }

    /// The HSL hue-adjustment values shared by most (not all) of the 10 presets.
    private static let commonHue: [HSLBand: Double] = [
        .red: -7, .orange: -22, .yellow: -30, .green: 17, .aqua: -1, .blue: -8,
    ]

    /// Fields identical across the entire Daily Collection: camera calibration
    /// primaries, per-channel RGB tone curves, and split-toning.
    private static func baseGrade() -> LightroomGrade {
        var grade = LightroomGrade()
        grade.parametricShadows = -20
        grade.parametricDarks = 30
        grade.parametricLights = -50
        grade.redPrimaryHue = 46
        grade.redPrimarySaturation = 5
        grade.greenPrimaryHue = 50
        grade.greenPrimarySaturation = -25
        grade.bluePrimaryHue = -10
        grade.bluePrimarySaturation = -10
        grade.toneCurveRed = [(0, 0), (43, 14), (84, 58), (123, 125), (184, 198), (255, 255)]
        grade.toneCurveGreen = [(0, 0), (40, 14), (83, 59), (123, 126), (172, 185), (255, 255)]
        grade.toneCurveBlue = [(0, 0), (39, 13), (87, 65), (123, 124), (183, 199), (255, 255)]
        grade.splitToningShadowHue = 52
        grade.splitToningShadowSaturation = 20
        grade.splitToningHighlightHue = 34
        grade.splitToningHighlightSaturation = 0
        grade.splitToningBalance = 40
        grade.colorGradeBlending = 100
        return grade
    }

    var label: String {
        switch self {
        case .none:           return "Original"
        case .washedGreen:    return "Washed Green"
        case .punch:          return "Punch"
        case .lightAndDreamy: return "Light & Dreamy"
        case .muted:          return "Muted"
        case .brightWhites:   return "Bright Whites"
        case .washedOrange:   return "Washed Orange"
        case .darkAndMoody:   return "Dark & Moody"
        case .highKey:        return "High Key"
        case .neutral:        return "Neutral"
        case .heavyContrast:  return "Heavy Contrast"
        }
    }

    /// Two-stop gradient evoking each preset's characteristic look, for the picker swatch.
    var swatchColors: [Color] {
        switch self {
        case .none:           return [.white, .white.opacity(0.7)]
        case .washedGreen:    return [Color(red: 0.55, green: 0.62, blue: 0.42), Color(red: 0.35, green: 0.45, blue: 0.30)]
        case .punch:          return [Color(red: 0.90, green: 0.45, blue: 0.30), Color(red: 0.20, green: 0.35, blue: 0.45)]
        case .lightAndDreamy: return [Color(red: 0.95, green: 0.90, blue: 0.85), Color(red: 0.85, green: 0.82, blue: 0.90)]
        case .muted:          return [Color(red: 0.65, green: 0.60, blue: 0.55), Color(red: 0.45, green: 0.48, blue: 0.50)]
        case .brightWhites:   return [Color(red: 0.97, green: 0.96, blue: 0.94), Color(red: 0.80, green: 0.82, blue: 0.85)]
        case .washedOrange:   return [Color(red: 0.92, green: 0.55, blue: 0.30), Color(red: 0.85, green: 0.68, blue: 0.45)]
        case .darkAndMoody:   return [Color(red: 0.30, green: 0.25, blue: 0.28), Color(red: 0.10, green: 0.10, blue: 0.15)]
        case .highKey:        return [Color(red: 0.96, green: 0.93, blue: 0.85), Color(red: 0.70, green: 0.75, blue: 0.60)]
        case .neutral:        return [Color(red: 0.75, green: 0.73, blue: 0.70), Color(red: 0.55, green: 0.55, blue: 0.55)]
        case .heavyContrast:  return [Color(red: 0.90, green: 0.60, blue: 0.35), Color(red: 0.15, green: 0.18, blue: 0.20)]
        }
    }
}

enum JPPresetRenderer {
    /// Applies the preset's LUT to `image` at `amount` (0...1, Lightroom's
    /// Amount slider: 0 is the untouched original, 1 is the full grade), or
    /// returns `image` unchanged for `.none`.
    static func apply(_ preset: JPPreset, to image: CIImage, amount: Double = 1.0) -> CIImage {
        LightroomLUT.apply(grade: preset.lightroomGrade, cacheKey: preset, to: image, amount: amount)
    }
}
