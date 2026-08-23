import SwiftUI
import CoreImage

/// Emulates saved Lightroom/ACR "Look" presets (.xmp files) via a `CIColorCube`
/// built from a `LightroomGrade` -- see LightroomGrade.swift for the per-pixel
/// math and LightroomLUT.swift for the cube builder/cache. Adding a preset here
/// is a matter of transcribing its `crs:` attribute values from the .xmp file.
enum PSPreset: String, CaseIterable, Equatable, Codable {
    case none, oneMonthTwoCameras
    case nerdsBluerHues, nerdsClassy, nerdsFaded, nerdsGreens, nerdsSummerVibes
    case everything
    case emilyLiverbuilding, emilyWedding, emilyWeddingBoost, emilyLandscapes

    /// `nil` for `.none`, which passes the image through unchanged.
    var lightroomGrade: LightroomGrade? {
        switch self {
        case .none:
            return nil
        case .oneMonthTwoCameras:
            // Transcribed directly from "One Month Two Cameras.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.85
            grade.highlights = -51
            grade.shadows = 5
            grade.whites = -60
            grade.blacks = -56
            grade.vibrance = 9
            grade.saturation = -6
            grade.parametricShadows = -13
            grade.hueAdjust = [.orange: 4, .yellow: -12, .green: 9, .aqua: -29, .blue: -16, .purple: -1]
            grade.satAdjust = [.red: -12, .orange: -18, .yellow: -15, .green: -14, .blue: 11]
            grade.lumAdjust = [.orange: 43, .yellow: 22, .green: -28, .aqua: -8, .blue: 10]
            grade.splitToningShadowHue = 164
            grade.splitToningShadowSaturation = 2
            grade.splitToningHighlightHue = 53
            grade.splitToningHighlightSaturation = 9
            grade.splitToningBalance = 0
            grade.colorGradeMidtoneHue = 60
            grade.colorGradeMidtoneSat = 6
            grade.colorGradeShadowLum = 0
            grade.colorGradeMidtoneLum = 18
            grade.colorGradeHighlightLum = 22
            grade.colorGradeGlobalHue = 31
            grade.colorGradeGlobalSat = 6
            grade.colorGradeGlobalLum = -2
            grade.colorGradeBlending = 50
            return grade

        case .nerdsBluerHues:
            // Transcribed from "Nerds Bluer Hues.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.90
            grade.contrast = 31
            grade.highlights = -90
            grade.shadows = 100
            grade.whites = -15
            grade.blacks = -34
            grade.saturation = -5
            grade.vibrance = 32
            grade.parametricShadowSplit = 14
            grade.parametricMidtoneSplit = 60
            grade.parametricHighlightSplit = 75
            grade.toneCurveComposite = [(0, 38), (25, 48), (111, 114), (255, 249)]
            grade.toneCurveRed = [(0, 0), (41, 23), (119, 123), (183, 197), (255, 255)]
            grade.toneCurveGreen = [(0, 0), (40, 22), (120, 123), (184, 195), (255, 255)]
            grade.toneCurveBlue = [(0, 0), (37, 23), (120, 123), (183, 193), (255, 255)]
            grade.hueAdjust = [.red: 20, .orange: 3, .yellow: 8, .green: 5, .blue: -10, .purple: -5, .magenta: 30]
            grade.satAdjust = [.red: -25, .orange: -14, .yellow: -30, .green: -50, .aqua: -45, .blue: -20, .purple: -45, .magenta: -35]
            grade.lumAdjust = [.red: -20, .orange: 11, .yellow: -34, .aqua: 5, .blue: -5, .purple: 10, .magenta: 5]
            grade.splitToningShadowHue = 224
            grade.splitToningShadowSaturation = 13
            grade.splitToningHighlightHue = 201
            grade.splitToningHighlightSaturation = 10
            return grade

        case .nerdsClassy:
            // Transcribed from "Nerds Classy.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.25
            grade.contrast = -19
            grade.highlights = -30
            grade.shadows = 9
            grade.whites = -8
            grade.blacks = 23
            grade.saturation = -15
            grade.vibrance = 32
            grade.parametricShadowSplit = 20
            grade.parametricMidtoneSplit = 48
            grade.parametricHighlightSplit = 75
            grade.toneCurveComposite = [(0, 16), (59, 70), (121, 131), (196, 200), (255, 245)]
            grade.toneCurveRed = [(0, 0), (61, 30), (126, 121), (189, 209), (255, 255)]
            grade.toneCurveGreen = [(0, 0), (76, 46), (124, 122), (181, 201), (255, 255)]
            grade.toneCurveBlue = [(0, 0), (61, 38), (122, 125), (191, 224), (255, 255)]
            grade.hueAdjust = [.red: 2, .orange: -9, .yellow: -5, .green: 10, .aqua: 5, .blue: -5, .purple: 15, .magenta: 20]
            grade.satAdjust = [.red: -10, .orange: -15, .yellow: -15, .green: -35, .aqua: -35, .blue: -35, .purple: -40, .magenta: -40]
            grade.lumAdjust = [.red: 5, .orange: 10, .yellow: 10, .green: 5, .aqua: 5, .blue: -20, .purple: -10, .magenta: -5]
            grade.splitToningShadowHue = 185
            grade.splitToningShadowSaturation = 5
            grade.splitToningHighlightHue = 360
            grade.splitToningHighlightSaturation = 5
            grade.splitToningBalance = -35
            return grade

        case .nerdsFaded:
            // Transcribed from "Nerds Faded.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.15
            grade.contrast = 61
            grade.highlights = -47
            grade.shadows = 73
            grade.whites = -10
            grade.saturation = -13
            grade.vibrance = 24
            grade.toneCurveComposite = [(0, 45), (30, 55), (126, 141), (239, 255)]
            grade.toneCurveBlue = [(0, 3), (255, 251)]
            grade.hueAdjust = [.yellow: 10, .green: 30]
            grade.satAdjust = [.red: -5, .orange: -5, .yellow: -35, .green: -35, .blue: 6, .magenta: -3]
            grade.lumAdjust = [.red: 5, .orange: 5, .yellow: 5, .green: 35, .blue: -30]
            grade.splitToningShadowSaturation = 16
            grade.splitToningHighlightHue = 240
            grade.splitToningHighlightSaturation = 3
            grade.splitToningBalance = 80
            return grade

        case .nerdsGreens:
            // Transcribed from "Nerds Greens.xmp".
            var grade = LightroomGrade()
            grade.exposure = -0.15
            grade.contrast = -17
            grade.highlights = -8
            grade.shadows = 63
            grade.toneCurveComposite = [(1, 46), (43, 48), (91, 91), (195, 190), (225, 220), (255, 229)]
            grade.toneCurveRed = [(0, 0), (44, 11), (70, 38), (96, 88), (149, 179), (255, 255)]
            grade.toneCurveGreen = [(0, 0), (28, 7), (62, 35), (92, 82), (149, 181), (255, 255)]
            grade.toneCurveBlue = [(0, 0), (24, 10), (93, 82), (148, 177), (198, 226), (255, 255)]
            grade.hueAdjust = [.red: 21, .orange: -8, .yellow: -39, .green: -42, .aqua: -43, .blue: -77, .purple: 43, .magenta: 36]
            grade.satAdjust = [.red: 23, .orange: -19, .yellow: 25, .green: -69, .aqua: 40, .blue: -91, .purple: -77, .magenta: -62]
            grade.lumAdjust = [.red: 4, .orange: -2, .yellow: -33, .green: 80, .aqua: -44, .blue: -45, .purple: 35, .magenta: 28]
            grade.splitToningShadowHue = 199
            grade.splitToningShadowSaturation = 26
            grade.splitToningHighlightHue = 32
            grade.splitToningHighlightSaturation = 23
            return grade

        case .nerdsSummerVibes:
            // Transcribed from "Nerds Summer Vibes.xmp".
            var grade = LightroomGrade()
            grade.exposure = -0.25
            grade.contrast = -34
            grade.highlights = -48
            grade.shadows = 78
            grade.whites = -34
            grade.blacks = 10
            grade.saturation = -26
            grade.vibrance = 35
            grade.parametricHighlightSplit = 70
            grade.toneCurveComposite = [(0, 32), (36, 46), (75, 75), (127, 131), (188, 189), (228, 221), (255, 234)]
            grade.toneCurveRed = [(0, 0), (35, 11), (80, 62), (114, 121), (175, 196), (255, 255)]
            grade.toneCurveGreen = [(0, 0), (33, 12), (79, 58), (114, 120), (177, 202), (255, 255)]
            grade.toneCurveBlue = [(0, 14), (57, 54), (114, 120), (173, 188), (255, 255)]
            grade.hueAdjust = [.red: 2, .orange: -23, .yellow: 5, .green: -66, .aqua: -14, .blue: -10, .purple: 76, .magenta: 47]
            grade.satAdjust = [.red: 42, .orange: 32, .yellow: 3, .green: -71, .aqua: -20, .blue: -25, .purple: 29, .magenta: 35]
            grade.lumAdjust = [.red: 5, .yellow: 16, .green: 5, .blue: -10, .magenta: 17]
            grade.splitToningShadowHue = 62
            grade.splitToningShadowSaturation = 13
            grade.splitToningHighlightHue = 48
            grade.splitToningHighlightSaturation = 14
            return grade

        case .everything:
            // Transcribed from "EVERYTHING preset - Emily Lowrey.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.10
            grade.contrast = -52
            grade.highlights = -60
            grade.shadows = 34
            grade.whites = -40
            grade.blacks = 26
            grade.saturation = -17
            grade.vibrance = -3
            grade.redPrimaryHue = 30
            grade.redPrimarySaturation = 40
            grade.greenPrimaryHue = 40
            grade.greenPrimarySaturation = -5
            grade.bluePrimaryHue = -15
            grade.bluePrimarySaturation = -10
            grade.parametricShadowSplit = 14
            grade.parametricMidtoneSplit = 43
            grade.parametricHighlightSplit = 75
            grade.toneCurveComposite = [(0, 27), (29, 42), (57, 65), (113, 129), (194, 203), (255, 251)]
            grade.toneCurveRed = [(0, 0), (21, 4), (57, 19), (119, 122), (178, 205), (255, 255)]
            grade.toneCurveGreen = [(0, 0), (53, 21), (120, 125), (179, 205), (255, 255)]
            grade.toneCurveBlue = [(0, 0), (48, 20), (121, 122), (175, 200), (255, 255)]
            grade.hueAdjust = [.red: -1, .orange: -14, .yellow: -20, .green: 5, .aqua: 10, .blue: 18, .purple: -2, .magenta: 15]
            grade.satAdjust = [.red: -20, .orange: 11, .yellow: -32, .green: -59, .aqua: -45, .blue: -35, .purple: -35, .magenta: -30]
            grade.lumAdjust = [.red: 5, .orange: 5, .yellow: 11, .aqua: 15, .blue: -30, .purple: 19, .magenta: 10]
            return grade

        case .emilyLiverbuilding:
            // Transcribed from "Emily 1. Liverbuilding.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.15
            grade.contrast = -26
            grade.highlights = -67
            grade.shadows = 82
            grade.whites = 56
            grade.blacks = 10
            grade.saturation = -4
            grade.vibrance = 12
            grade.redPrimaryHue = 20
            grade.redPrimarySaturation = -6
            grade.greenPrimarySaturation = 70
            grade.bluePrimarySaturation = 100
            grade.toneCurveComposite = [(0, 20), (29, 40), (64, 66), (193, 190), (214, 209), (234, 220), (255, 229)]
            grade.hueAdjust = [.red: 5, .orange: -19, .yellow: -19, .green: -18, .aqua: -22, .blue: -33, .purple: -27, .magenta: 1]
            grade.satAdjust = [.red: -13, .orange: -25, .yellow: -64, .green: -100, .aqua: -92, .blue: -71, .purple: -57, .magenta: -60]
            grade.lumAdjust = [.orange: 17, .yellow: 27, .green: 40, .aqua: 25, .blue: 79, .purple: 22, .magenta: 22]
            grade.splitToningShadowHue = 238
            grade.splitToningShadowSaturation = 8
            grade.splitToningHighlightHue = 208
            grade.splitToningHighlightSaturation = 13
            return grade

        case .emilyWedding:
            // Transcribed from "Emily 2. Wedding.xmp".
            var grade = LightroomGrade()
            grade.contrast = -55
            grade.highlights = -69
            grade.shadows = 34
            grade.whites = 44
            grade.blacks = -60
            grade.saturation = -6
            grade.vibrance = 10
            grade.redPrimaryHue = 20
            grade.redPrimarySaturation = -5
            grade.greenPrimarySaturation = 70
            grade.bluePrimarySaturation = 100
            grade.toneCurveComposite = [(0, 22), (39, 41), (83, 81), (140, 142), (202, 205), (225, 222), (255, 236)]
            grade.toneCurveBlue = [(24, 23), (254, 255)]
            grade.hueAdjust = [.red: 4, .orange: -26, .yellow: -20, .green: -20, .aqua: -25, .blue: -4, .purple: 12]
            grade.satAdjust = [.red: -33, .orange: -41, .yellow: -67, .green: -73, .aqua: -94, .blue: -59, .purple: -39, .magenta: -60]
            grade.lumAdjust = [.red: 2, .orange: 17, .yellow: 25, .green: 35, .aqua: 40, .blue: 3, .purple: -23, .magenta: 5]
            grade.splitToningShadowHue = 230
            grade.splitToningShadowSaturation = 10
            grade.splitToningHighlightHue = 190
            grade.splitToningHighlightSaturation = 10
            return grade

        case .emilyWeddingBoost:
            // Transcribed from "Emily 3. Wedding Boost.xmp".
            var grade = LightroomGrade()
            grade.exposure = 0.65
            grade.contrast = -55
            grade.highlights = -100
            grade.shadows = 69
            grade.whites = 52
            grade.blacks = -60
            grade.saturation = 3
            grade.vibrance = 41
            grade.redPrimaryHue = 20
            grade.redPrimarySaturation = -5
            grade.greenPrimarySaturation = 70
            grade.bluePrimarySaturation = 100
            grade.toneCurveComposite = [(0, 22), (39, 41), (83, 81), (140, 142), (202, 205), (225, 222), (255, 236)]
            grade.toneCurveBlue = [(24, 23), (254, 255)]
            grade.hueAdjust = [.red: 4, .orange: -26, .yellow: -20, .green: -20, .aqua: -25, .blue: -30, .purple: -20]
            grade.satAdjust = [.red: -33, .orange: -41, .yellow: -67, .green: -73, .aqua: -94, .blue: -80, .purple: -65, .magenta: -60]
            grade.lumAdjust = [.red: 2, .orange: 17, .yellow: 25, .green: 35, .aqua: 40, .blue: 30, .purple: 10, .magenta: 5]
            grade.splitToningShadowHue = 230
            grade.splitToningShadowSaturation = 10
            grade.splitToningHighlightHue = 190
            grade.splitToningHighlightSaturation = 10
            return grade

        case .emilyLandscapes:
            // Transcribed from "Emily 4. Landscapes.xmp".
            var grade = LightroomGrade()
            grade.exposure = -0.05
            grade.contrast = -28
            grade.highlights = -69
            grade.shadows = 60
            grade.whites = 55
            grade.blacks = -60
            grade.vibrance = 10
            grade.redPrimaryHue = 20
            grade.redPrimarySaturation = -5
            grade.greenPrimarySaturation = 70
            grade.bluePrimarySaturation = 100
            grade.toneCurveComposite = [(0, 31), (39, 41), (83, 81), (140, 142), (202, 205), (225, 222), (255, 236)]
            grade.toneCurveBlue = [(24, 23), (254, 255)]
            grade.hueAdjust = [.red: 5, .orange: -10, .yellow: -20, .green: -20, .aqua: -25, .blue: -30, .purple: -20]
            grade.satAdjust = [.red: -33, .orange: -41, .yellow: -89, .green: -100, .aqua: -99, .blue: -81, .purple: -65, .magenta: -60]
            grade.lumAdjust = [.red: 2, .orange: 17, .yellow: 25, .green: 35, .aqua: 40, .blue: 30, .purple: 10, .magenta: 5]
            grade.splitToningShadowHue = 230
            grade.splitToningShadowSaturation = 10
            grade.splitToningHighlightHue = 190
            grade.splitToningHighlightSaturation = 10
            return grade
        }
    }

    var label: String {
        switch self {
        case .none:               return "Original"
        case .oneMonthTwoCameras: return "1C2M"
        case .nerdsBluerHues:     return "Bluer Hues"
        case .nerdsClassy:        return "Classy"
        case .nerdsFaded:         return "Faded"
        case .nerdsGreens:        return "Greens"
        case .nerdsSummerVibes:   return "Summer Vibes"
        case .everything:         return "Everything"
        case .emilyLiverbuilding: return "Liverbuilding"
        case .emilyWedding:       return "Wedding"
        case .emilyWeddingBoost:  return "Wedding Boost"
        case .emilyLandscapes:    return "Landscapes"
        }
    }

    /// Two-stop gradient evoking each preset's characteristic look, for the picker swatch.
    var swatchColors: [Color] {
        switch self {
        case .none:
            return [.white, .white.opacity(0.7)]
        case .oneMonthTwoCameras:
            return [Color(red: 0.85, green: 0.62, blue: 0.35), Color(red: 0.25, green: 0.40, blue: 0.42)]
        case .nerdsBluerHues:
            return [Color(red: 0.30, green: 0.42, blue: 0.60), Color(red: 0.62, green: 0.70, blue: 0.78)]
        case .nerdsClassy:
            return [Color(red: 0.55, green: 0.50, blue: 0.45), Color(red: 0.25, green: 0.30, blue: 0.35)]
        case .nerdsFaded:
            return [Color(red: 0.78, green: 0.78, blue: 0.68), Color(red: 0.55, green: 0.60, blue: 0.62)]
        case .nerdsGreens:
            return [Color(red: 0.38, green: 0.55, blue: 0.40), Color(red: 0.55, green: 0.38, blue: 0.28)]
        case .nerdsSummerVibes:
            return [Color(red: 0.88, green: 0.68, blue: 0.38), Color(red: 0.55, green: 0.42, blue: 0.58)]
        case .everything:
            return [Color(red: 0.85, green: 0.55, blue: 0.35), Color(red: 0.25, green: 0.45, blue: 0.50)]
        case .emilyLiverbuilding:
            return [Color(red: 0.35, green: 0.45, blue: 0.62), Color(red: 0.15, green: 0.20, blue: 0.30)]
        case .emilyWedding:
            return [Color(red: 0.86, green: 0.80, blue: 0.70), Color(red: 0.35, green: 0.45, blue: 0.55)]
        case .emilyWeddingBoost:
            return [Color(red: 0.92, green: 0.76, blue: 0.50), Color(red: 0.30, green: 0.40, blue: 0.56)]
        case .emilyLandscapes:
            return [Color(red: 0.55, green: 0.60, blue: 0.50), Color(red: 0.25, green: 0.35, blue: 0.45)]
        }
    }
}

enum PSPresetRenderer {
    /// Applies the preset's LUT to `image` at `amount` (0...1, matching
    /// Lightroom's per-preset Amount slider: 0 is the untouched original, 1 is
    /// the full grade), or returns `image` unchanged for `.none`.
    static func apply(_ preset: PSPreset, to image: CIImage, amount: Double = 1.0) -> CIImage {
        LightroomLUT.apply(grade: preset.lightroomGrade, cacheKey: preset, to: image, amount: amount)
    }
}
