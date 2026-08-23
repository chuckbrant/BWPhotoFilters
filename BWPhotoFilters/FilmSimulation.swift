import SwiftUI
import CoreImage

/// Color-grade recipes approximating well-known film stocks, built from standard
/// Core Image adjustment filters (the same building blocks Photos' own color tools
/// use): CITemperatureAndTint for the stock's characteristic white-balance cast,
/// CIVibrance for a skin-tone-safe saturation lift, CIColorControls for overall
/// saturation/contrast/brightness, CIHighlightShadowAdjust for tonal rolloff, and
/// CIVignette for the falloff many of these stocks show toward the frame edges.
enum FilmSimulation: String, CaseIterable, Equatable, Codable {
    case none, portra400, ektar100, gold200, superia400, vision3_500T

    struct Grade {
        /// Kelvin shift from a 6500K neutral; positive warms, negative cools.
        var temperature: CGFloat
        /// Green(-)/magenta(+) shift alongside the temperature change.
        var tint: CGFloat
        var vibrance: Float
        var saturation: Double
        var contrast: Double
        var brightness: Double
        /// CIHighlightShadowAdjust: -1...1, positive lifts shadows.
        var shadowAmount: Float
        /// CIHighlightShadowAdjust: 0...1, lower softens/rolls off highlights.
        var highlightAmount: Float
        /// 0 disables the vignette pass entirely.
        var vignette: CGFloat
    }

    /// `nil` for `.none`, which passes the image through unchanged.
    var grade: Grade? {
        switch self {
        case .none:
            return nil
        case .portra400:
            // Portrait-oriented: warm, soft highlight rolloff, muted/protected
            // skin tones, low contrast, fine grain feel.
            return Grade(temperature: 300, tint: 4, vibrance: 0.30, saturation: 0.92,
                         contrast: 0.92, brightness: 0.02, shadowAmount: 0.15,
                         highlightAmount: 0.85, vignette: 0.10)
        case .ektar100:
            // Vivid landscape/travel stock: punchy saturation and contrast,
            // crisp highlights, deep blacks.
            return Grade(temperature: -150, tint: 0, vibrance: 0.50, saturation: 1.25,
                         contrast: 1.15, brightness: 0.00, shadowAmount: -0.05,
                         highlightAmount: 1.00, vignette: 0.05)
        case .gold200:
            // Nostalgic consumer warmth: golden cast, lifted shadows, gentle
            // vignette for that "old snapshot" feel.
            return Grade(temperature: 500, tint: 6, vibrance: 0.20, saturation: 1.05,
                         contrast: 1.05, brightness: 0.03, shadowAmount: 0.10,
                         highlightAmount: 0.90, vignette: 0.15)
        case .superia400:
            // Characteristic Fuji cool greens/teals, natural but punchy.
            return Grade(temperature: -150, tint: -4, vibrance: 0.35, saturation: 1.10,
                         contrast: 1.08, brightness: 0.00, shadowAmount: 0.00,
                         highlightAmount: 0.95, vignette: 0.08)
        case .vision3_500T:
            // Tungsten-balanced cinema stock: cool cast (as seen when shot under
            // daylight uncorrected), desaturated, flat/lifted blacks, rolled-off
            // highlights for a cinematic dynamic-range feel.
            return Grade(temperature: -600, tint: -2, vibrance: 0.15, saturation: 0.85,
                         contrast: 0.90, brightness: 0.00, shadowAmount: 0.25,
                         highlightAmount: 0.85, vignette: 0.05)
        }
    }

    var label: String {
        switch self {
        case .none:          return "Original"
        case .portra400:     return "Portra 400"
        case .ektar100:      return "Ektar 100"
        case .gold200:       return "Gold 200"
        case .superia400:    return "Superia 400"
        case .vision3_500T:  return "Vision3 500T"
        }
    }

    /// Two-stop gradient evoking each stock's characteristic cast, for the picker swatch.
    var swatchColors: [Color] {
        switch self {
        case .none:
            return [.white, .white.opacity(0.7)]
        case .portra400:
            return [Color(red: 0.96, green: 0.80, blue: 0.68), Color(red: 0.98, green: 0.90, blue: 0.82)]
        case .ektar100:
            return [Color(red: 0.95, green: 0.55, blue: 0.20), Color(red: 0.15, green: 0.55, blue: 0.65)]
        case .gold200:
            return [Color(red: 0.98, green: 0.78, blue: 0.30), Color(red: 0.85, green: 0.55, blue: 0.18)]
        case .superia400:
            return [Color(red: 0.55, green: 0.80, blue: 0.65), Color(red: 0.25, green: 0.55, blue: 0.55)]
        case .vision3_500T:
            return [Color(red: 0.35, green: 0.50, blue: 0.65), Color(red: 0.12, green: 0.20, blue: 0.35)]
        }
    }
}

enum FilmSimulationRenderer {
    /// Applies the film stock's color grade to `image`, or returns it unchanged for `.none`.
    static func apply(_ simulation: FilmSimulation, to image: CIImage) -> CIImage {
        guard let grade = simulation.grade else { return image }
        var output = image

        if let tempTint = CIFilter(name: "CITemperatureAndTint") {
            tempTint.setValue(output, forKey: kCIInputImageKey)
            tempTint.setValue(CIVector(x: 6500, y: 0), forKey: "inputNeutral")
            tempTint.setValue(CIVector(x: 6500 + grade.temperature, y: grade.tint), forKey: "inputTargetNeutral")
            output = tempTint.outputImage ?? output
        }

        if let vibrance = CIFilter(name: "CIVibrance") {
            vibrance.setValue(output, forKey: kCIInputImageKey)
            vibrance.setValue(grade.vibrance, forKey: "inputAmount")
            output = vibrance.outputImage ?? output
        }

        if let controls = CIFilter(name: "CIColorControls") {
            controls.setValue(output, forKey: kCIInputImageKey)
            controls.setValue(grade.saturation, forKey: kCIInputSaturationKey)
            controls.setValue(grade.contrast, forKey: kCIInputContrastKey)
            controls.setValue(grade.brightness, forKey: kCIInputBrightnessKey)
            output = controls.outputImage ?? output
        }

        if let highlightShadow = CIFilter(name: "CIHighlightShadowAdjust") {
            highlightShadow.setValue(output, forKey: kCIInputImageKey)
            highlightShadow.setValue(grade.highlightAmount, forKey: "inputHighlightAmount")
            highlightShadow.setValue(grade.shadowAmount, forKey: "inputShadowAmount")
            output = highlightShadow.outputImage ?? output
        }

        if grade.vignette > 0, let vignette = CIFilter(name: "CIVignette") {
            vignette.setValue(output, forKey: kCIInputImageKey)
            vignette.setValue(grade.vignette * 2.0, forKey: kCIInputIntensityKey)
            vignette.setValue(1.2, forKey: kCIInputRadiusKey)
            output = vignette.outputImage ?? output
        }

        return output
    }
}
