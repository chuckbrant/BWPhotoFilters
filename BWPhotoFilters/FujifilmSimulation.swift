import SwiftUI
import CoreImage

/// Color-grade recipes approximating Fujifilm's built-in digital film simulations
/// (the profiles baked into X-Trans/GFX cameras), built from the same Core Image
/// adjustment chain as `FilmSimulation`: CITemperatureAndTint for white-balance
/// cast, CIVibrance for a skin-tone-safe saturation lift, CIColorControls for
/// overall saturation/contrast/brightness, CIHighlightShadowAdjust for tonal
/// rolloff, and CIVignette for edge falloff.
enum FujifilmSimulation: String, CaseIterable, Equatable, Codable {
    case none, provia, velvia, astia, classicChrome, realaAce, proNegHi, proNegStd, classicNeg, nostalgicNeg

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
        case .provia:
            // Fuji's everyday default: natural, faithful, well-balanced. Minimal grade.
            return Grade(temperature: 0, tint: 0, vibrance: 0.15, saturation: 1.00,
                         contrast: 1.02, brightness: 0.00, shadowAmount: 0.00,
                         highlightAmount: 0.95, vignette: 0.00)
        case .velvia:
            // Vivid landscape stock: heavy saturation and contrast, crisp highlights.
            return Grade(temperature: -100, tint: 0, vibrance: 0.55, saturation: 1.35,
                         contrast: 1.20, brightness: 0.00, shadowAmount: -0.05,
                         highlightAmount: 1.00, vignette: 0.05)
        case .astia:
            // Soft portrait profile: gentle contrast, subdued tones.
            return Grade(temperature: 150, tint: 2, vibrance: 0.25, saturation: 0.95,
                         contrast: 0.90, brightness: 0.02, shadowAmount: 0.10,
                         highlightAmount: 0.85, vignette: 0.05)
        case .classicChrome:
            // Documentary aesthetic: muted color, deep/dramatic shadow contrast.
            return Grade(temperature: -50, tint: 0, vibrance: 0.05, saturation: 0.80,
                         contrast: 1.15, brightness: -0.02, shadowAmount: -0.15,
                         highlightAmount: 0.90, vignette: 0.12)
        case .realaAce:
            // Faithful color reproduction with a harder, more contrasty tonality.
            return Grade(temperature: 0, tint: 0, vibrance: 0.20, saturation: 1.02,
                         contrast: 1.12, brightness: 0.00, shadowAmount: -0.08,
                         highlightAmount: 0.95, vignette: 0.03)
        case .proNegHi:
            // Studio portraits: enhanced contrast, punchier color.
            return Grade(temperature: 100, tint: 2, vibrance: 0.30, saturation: 1.10,
                         contrast: 1.15, brightness: 0.00, shadowAmount: -0.05,
                         highlightAmount: 0.95, vignette: 0.05)
        case .proNegStd:
            // Softer transitional tones for smooth, professional skin tones.
            return Grade(temperature: 150, tint: 3, vibrance: 0.25, saturation: 1.00,
                         contrast: 0.95, brightness: 0.02, shadowAmount: 0.10,
                         highlightAmount: 0.90, vignette: 0.03)
        case .classicNeg:
            // Vintage color-negative emulation: deep color depth, sharp contrast,
            // a distinct green/brown skew.
            return Grade(temperature: 200, tint: -8, vibrance: 0.15, saturation: 1.05,
                         contrast: 1.18, brightness: -0.02, shadowAmount: -0.10,
                         highlightAmount: 0.90, vignette: 0.10)
        case .nostalgicNeg:
            // Amber-tinted highlights, rich shadows: 1970s American color print look.
            return Grade(temperature: 400, tint: 6, vibrance: 0.20, saturation: 1.05,
                         contrast: 1.05, brightness: 0.02, shadowAmount: 0.05,
                         highlightAmount: 0.80, vignette: 0.15)
        }
    }

    var label: String {
        switch self {
        case .none:           return "Original"
        case .provia:         return "Provia"
        case .velvia:         return "Velvia"
        case .astia:          return "Astia"
        case .classicChrome:  return "Classic Chrome"
        case .realaAce:       return "Reala Ace"
        case .proNegHi:       return "Pro Neg. Hi"
        case .proNegStd:      return "Pro Neg. Std"
        case .classicNeg:     return "Classic Neg"
        case .nostalgicNeg:   return "Nostalgic Neg"
        }
    }

    /// Two-stop gradient evoking each simulation's characteristic look, for the picker swatch.
    var swatchColors: [Color] {
        switch self {
        case .none:
            return [.white, .white.opacity(0.7)]
        case .provia:
            return [Color(red: 0.90, green: 0.90, blue: 0.90), Color(red: 0.75, green: 0.76, blue: 0.78)]
        case .velvia:
            return [Color(red: 0.85, green: 0.15, blue: 0.20), Color(red: 0.10, green: 0.45, blue: 0.20)]
        case .astia:
            return [Color(red: 0.98, green: 0.85, blue: 0.82), Color(red: 0.92, green: 0.78, blue: 0.80)]
        case .classicChrome:
            return [Color(red: 0.55, green: 0.53, blue: 0.42), Color(red: 0.30, green: 0.30, blue: 0.28)]
        case .realaAce:
            return [Color(red: 0.70, green: 0.75, blue: 0.80), Color(red: 0.45, green: 0.50, blue: 0.55)]
        case .proNegHi:
            return [Color(red: 0.92, green: 0.65, blue: 0.45), Color(red: 0.75, green: 0.42, blue: 0.30)]
        case .proNegStd:
            return [Color(red: 0.95, green: 0.80, blue: 0.70), Color(red: 0.88, green: 0.70, blue: 0.62)]
        case .classicNeg:
            return [Color(red: 0.55, green: 0.48, blue: 0.30), Color(red: 0.30, green: 0.40, blue: 0.25)]
        case .nostalgicNeg:
            return [Color(red: 0.85, green: 0.60, blue: 0.30), Color(red: 0.45, green: 0.28, blue: 0.15)]
        }
    }
}

enum FujifilmSimulationRenderer {
    /// Applies the simulation's color grade to `image`, or returns it unchanged for `.none`.
    static func apply(_ simulation: FujifilmSimulation, to image: CIImage) -> CIImage {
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
