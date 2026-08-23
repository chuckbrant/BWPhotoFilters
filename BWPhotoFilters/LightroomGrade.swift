import CoreGraphics

/// Adobe's 8 HSL panel hue bands, at their approximate default hue centers (degrees).
enum HSLBand: CaseIterable {
    case red, orange, yellow, green, aqua, blue, purple, magenta

    var hueDegrees: Double {
        switch self {
        case .red:     return 0
        case .orange:  return 30
        case .yellow:  return 60
        case .green:   return 120
        case .aqua:    return 180
        case .blue:    return 240
        case .purple:  return 275
        case .magenta: return 313
        }
    }
}

/// Raw Lightroom/ACR "Basic" + Tone Curve + HSL + Split Toning + Color Grading
/// slider values, meant to be transcribed directly from a preset's .xmp file
/// (the `crs:` attributes) so adding a new preset is just pasting numbers, not
/// hand-tuning an approximation. Sliders use Adobe's own -100...+100 scale
/// (Exposure is in EV stops); anything left at its default (0, or 25/50/75/50
/// for the split points) has no effect.
struct LightroomGrade {
    var exposure: Double = 0
    var contrast: Double = 0
    var highlights: Double = 0
    var shadows: Double = 0
    var whites: Double = 0
    var blacks: Double = 0
    var vibrance: Double = 0
    var saturation: Double = 0

    var parametricShadows: Double = 0
    var parametricDarks: Double = 0
    var parametricLights: Double = 0
    var parametricHighlights: Double = 0
    var parametricShadowSplit: Double = 25
    var parametricMidtoneSplit: Double = 50
    var parametricHighlightSplit: Double = 75

    /// Explicit Tone Curve panel points, in Lightroom's native 0...255 scale,
    /// applied after the Basic-panel curve above. `composite` hits all three
    /// channels identically; `red`/`green`/`blue` are the per-channel curves
    /// applied on top of that (this is what gives film-emulation presets their
    /// shadow/highlight color crossover). Leave `nil` to skip.
    var toneCurveComposite: [(Double, Double)]?
    var toneCurveRed: [(Double, Double)]?
    var toneCurveGreen: [(Double, Double)]?
    var toneCurveBlue: [(Double, Double)]?

    /// Camera Calibration panel: rotates/desaturates each primary color's
    /// underlying hue response. Degrees and -100...+100 respectively.
    var redPrimaryHue: Double = 0
    var redPrimarySaturation: Double = 0
    var greenPrimaryHue: Double = 0
    var greenPrimarySaturation: Double = 0
    var bluePrimaryHue: Double = 0
    var bluePrimarySaturation: Double = 0

    var hueAdjust: [HSLBand: Double] = [:]
    var satAdjust: [HSLBand: Double] = [:]
    var lumAdjust: [HSLBand: Double] = [:]

    var splitToningShadowHue: Double = 0
    var splitToningShadowSaturation: Double = 0
    var splitToningHighlightHue: Double = 0
    var splitToningHighlightSaturation: Double = 0
    var splitToningBalance: Double = 0

    var colorGradeShadowHue: Double = 0
    var colorGradeShadowSat: Double = 0
    var colorGradeShadowLum: Double = 0
    var colorGradeMidtoneHue: Double = 0
    var colorGradeMidtoneSat: Double = 0
    var colorGradeMidtoneLum: Double = 0
    var colorGradeHighlightHue: Double = 0
    var colorGradeHighlightSat: Double = 0
    var colorGradeHighlightLum: Double = 0
    var colorGradeGlobalHue: Double = 0
    var colorGradeGlobalSat: Double = 0
    var colorGradeGlobalLum: Double = 0
    var colorGradeBlending: Double = 50

    // MARK: - Per-pixel transform

    /// Maps a display-referred sRGB color (0...1) through this grade's approximation
    /// of Lightroom's Basic > Tone Curve > HSL > Split Toning/Color Grading panels.
    /// Order matches Lightroom's own processing order. This is not bit-exact --
    /// Adobe's actual tone-curve and hue-band math is proprietary -- but it uses
    /// the preset's real slider values rather than a hand-tuned guess.
    func transform(r: Double, g: Double, b: Double) -> (r: Double, g: Double, b: Double) {
        var r = r, g = g, b = b

        // Camera Calibration: nudges each primary's underlying hue/saturation
        // response. Runs first, since it conceptually redefines the color
        // primaries the rest of the pipeline works from.
        if redPrimaryHue != 0 || redPrimarySaturation != 0
            || greenPrimaryHue != 0 || greenPrimarySaturation != 0
            || bluePrimaryHue != 0 || bluePrimarySaturation != 0 {
            var (calHue, calSat, calLight) = LightroomGrade.rgbToHSL(r, g, b)
            let redWeight = LightroomGrade.bandWeight(hue: calHue, center: 0, halfWidth: 60)
            let greenWeight = LightroomGrade.bandWeight(hue: calHue, center: 120, halfWidth: 60)
            let blueWeight = LightroomGrade.bandWeight(hue: calHue, center: 240, halfWidth: 60)
            calHue += redWeight * redPrimaryHue * 0.4 + greenWeight * greenPrimaryHue * 0.4 + blueWeight * bluePrimaryHue * 0.4
            calHue = calHue.truncatingRemainder(dividingBy: 360)
            if calHue < 0 { calHue += 360 }
            calSat *= 1 + redWeight * redPrimarySaturation / 100 + greenWeight * greenPrimarySaturation / 100 + blueWeight * bluePrimarySaturation / 100
            calSat = min(max(calSat, 0), 1)
            (r, g, b) = LightroomGrade.hslToRGB(calHue, calSat, calLight)
        }

        // Exposure.
        let exposureScale = pow(2.0, exposure)
        r *= exposureScale; g *= exposureScale; b *= exposureScale

        // Basic-panel tone curve: 5 control points at the parametric split
        // fractions, each shifted by the corresponding Basic/Parametric slider
        // (plus a contrast-driven S-curve widening), interpolated piecewise-
        // linearly in between and applied per channel.
        let curve = toneCurvePoints()
        r = LightroomGrade.evaluateCurve(curve, at: r)
        g = LightroomGrade.evaluateCurve(curve, at: g)
        b = LightroomGrade.evaluateCurve(curve, at: b)

        // Explicit Tone Curve panel points, if the preset supplies them:
        // composite hits all channels, then each per-channel curve on top.
        if let composite = toneCurveComposite {
            let normalized = LightroomGrade.normalizeCurve(composite)
            r = LightroomGrade.evaluateCurve(normalized, at: r)
            g = LightroomGrade.evaluateCurve(normalized, at: g)
            b = LightroomGrade.evaluateCurve(normalized, at: b)
        }
        if let redCurve = toneCurveRed {
            r = LightroomGrade.evaluateCurve(LightroomGrade.normalizeCurve(redCurve), at: r)
        }
        if let greenCurve = toneCurveGreen {
            g = LightroomGrade.evaluateCurve(LightroomGrade.normalizeCurve(greenCurve), at: g)
        }
        if let blueCurve = toneCurveBlue {
            b = LightroomGrade.evaluateCurve(LightroomGrade.normalizeCurve(blueCurve), at: b)
        }

        r = min(max(r, 0), 1); g = min(max(g, 0), 1); b = min(max(b, 0), 1)

        var (hue, sat, light) = LightroomGrade.rgbToHSL(r, g, b)

        // Global saturation, then vibrance (protects already-saturated pixels
        // and skin-tone hues, matching Lightroom's real Vibrance behavior).
        sat = min(max(sat * (1 + saturation / 100), 0), 1)
        let isSkinHue = hue > 10 && hue < 50
        let vibranceWeight = (1 - sat) * (isSkinHue ? 0.5 : 1.0)
        sat = min(max(sat + (vibrance / 100) * vibranceWeight, 0), 1)

        // HSL panel: each pixel is nudged by every band, weighted by how close
        // the pixel's own hue is to that band's center.
        let weights = HSLBand.allCases.map { band -> (HSLBand, Double) in
            (band, LightroomGrade.bandWeight(hue: hue, center: band.hueDegrees))
        }
        let weightSum = max(weights.reduce(0) { $0 + $1.1 }, 0.0001)

        var hueShift = 0.0, satMultiplier = 1.0, lumOffset = 0.0
        for (band, rawWeight) in weights {
            let weight = rawWeight / weightSum
            hueShift += weight * (hueAdjust[band] ?? 0) / 100 * 40
            satMultiplier += weight * (satAdjust[band] ?? 0) / 100
            lumOffset += weight * (lumAdjust[band] ?? 0) / 100 * 0.5
        }
        hue = (hue + hueShift).truncatingRemainder(dividingBy: 360)
        if hue < 0 { hue += 360 }
        sat = min(max(sat * satMultiplier, 0), 1)
        light = min(max(light + lumOffset, 0), 1)

        // Split Toning + Color Grading: luminance-zone-weighted tints.
        let crossover = 0.5 - (splitToningBalance / 100) * 0.25
        let highlightWeight = LightroomGrade.smoothstep(light, low: crossover - 0.25, high: crossover + 0.25)
        let shadowWeight = 1 - highlightWeight
        let midtoneWeight = max(0, 1 - abs(light - 0.5) * 2)

        if splitToningShadowSaturation > 0 {
            hue = LightroomGrade.mixHue(hue, toward: splitToningShadowHue,
                                        amount: shadowWeight * (splitToningShadowSaturation / 100))
            sat = min(max(sat + shadowWeight * (splitToningShadowSaturation / 100) * 0.3, 0), 1)
        }
        if splitToningHighlightSaturation > 0 {
            hue = LightroomGrade.mixHue(hue, toward: splitToningHighlightHue,
                                        amount: highlightWeight * (splitToningHighlightSaturation / 100))
            sat = min(max(sat + highlightWeight * (splitToningHighlightSaturation / 100) * 0.3, 0), 1)
        }

        let blend = colorGradeBlending / 100
        if colorGradeShadowSat > 0 {
            hue = LightroomGrade.mixHue(hue, toward: colorGradeShadowHue,
                                        amount: shadowWeight * blend * (colorGradeShadowSat / 100))
        }
        light = min(max(light + shadowWeight * blend * (colorGradeShadowLum / 100) * 0.3, 0), 1)
        if colorGradeMidtoneSat > 0 {
            hue = LightroomGrade.mixHue(hue, toward: colorGradeMidtoneHue,
                                        amount: midtoneWeight * blend * (colorGradeMidtoneSat / 100))
        }
        light = min(max(light + midtoneWeight * blend * (colorGradeMidtoneLum / 100) * 0.3, 0), 1)
        if colorGradeHighlightSat > 0 {
            hue = LightroomGrade.mixHue(hue, toward: colorGradeHighlightHue,
                                        amount: highlightWeight * blend * (colorGradeHighlightSat / 100))
        }
        light = min(max(light + highlightWeight * blend * (colorGradeHighlightLum / 100) * 0.3, 0), 1)

        if colorGradeGlobalSat > 0 {
            hue = LightroomGrade.mixHue(hue, toward: colorGradeGlobalHue,
                                        amount: blend * (colorGradeGlobalSat / 100) * 0.5)
        }
        light = min(max(light + blend * (colorGradeGlobalLum / 100) * 0.1, 0), 1)
        sat = min(max(sat + blend * (colorGradeGlobalSat / 100) * 0.1, 0), 1)

        return LightroomGrade.hslToRGB(hue, sat, light)
    }

    private func toneCurvePoints() -> [(x: Double, y: Double)] {
        var y0 = 0.0 + (blacks / 100) * 0.15
        var y1 = (parametricShadowSplit / 100) + (shadows / 100) * 0.15 + (parametricShadows / 100) * 0.08
        var y2 = (parametricMidtoneSplit / 100) + ((parametricDarks + parametricLights) / 2 / 100) * 0.05
        var y3 = (parametricHighlightSplit / 100) + (highlights / 100) * 0.15 + (parametricHighlights / 100) * 0.08
        var y4 = 1.0 + (whites / 100) * 0.15

        // Contrast: widen (or narrow) the S-curve around the midpoint.
        let contrastFactor = 1 + (contrast / 100) * 0.5
        y1 = 0.5 + (y1 - 0.5) * contrastFactor
        y2 = 0.5 + (y2 - 0.5) * contrastFactor
        y3 = 0.5 + (y3 - 0.5) * contrastFactor

        // Keep the curve monotonic non-decreasing so it doesn't invert.
        y0 = min(max(y0, -0.3), 0.3)
        y1 = max(y1, y0 + 0.02)
        y2 = max(y2, y1 + 0.02)
        y3 = max(y3, y2 + 0.02)
        y4 = max(y4, y3 + 0.02)

        return [(0, y0), (parametricShadowSplit / 100, y1), (parametricMidtoneSplit / 100, y2),
                (parametricHighlightSplit / 100, y3), (1, y4)]
    }

    /// Converts a curve given in Lightroom's native 0...255 point scale to 0...1.
    private static func normalizeCurve(_ points: [(Double, Double)]) -> [(x: Double, y: Double)] {
        points.map { ($0.0 / 255, $0.1 / 255) }
    }

    private static func evaluateCurve(_ points: [(x: Double, y: Double)], at x: Double) -> Double {
        if x <= points.first!.x { return points.first!.y }
        if x >= points.last!.x { return points.last!.y }
        for i in 0..<(points.count - 1) {
            let a = points[i], b = points[i + 1]
            if x >= a.x && x <= b.x {
                let t = b.x > a.x ? (x - a.x) / (b.x - a.x) : 0
                return a.y + (b.y - a.y) * t
            }
        }
        return x
    }

    /// Raised-cosine falloff, wrapped for hue's circularity.
    private static func bandWeight(hue: Double, center: Double, halfWidth: Double = 90) -> Double {
        var diff = abs(hue - center).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff = 360 - diff }
        guard diff < halfWidth else { return 0 }
        return cos(diff / halfWidth * .pi / 2)
    }

    private static func smoothstep(_ x: Double, low: Double, high: Double) -> Double {
        guard high > low else { return x < low ? 0 : 1 }
        let t = min(max((x - low) / (high - low), 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// Rotates `hue` toward `target` by `amount` (0...1), the short way around the circle.
    private static func mixHue(_ hue: Double, toward target: Double, amount: Double) -> Double {
        let clamped = min(max(amount, 0), 1)
        var delta = (target - hue).truncatingRemainder(dividingBy: 360)
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        var result = hue + delta * clamped
        result = result.truncatingRemainder(dividingBy: 360)
        if result < 0 { result += 360 }
        return result
    }

    // MARK: - HSL <-> RGB

    static func rgbToHSL(_ r: Double, _ g: Double, _ b: Double) -> (h: Double, s: Double, l: Double) {
        let maxc = max(r, g, b), minc = min(r, g, b)
        let l = (maxc + minc) / 2
        let delta = maxc - minc
        guard delta > 0.0001 else { return (0, 0, l) }

        let s = delta / (1 - abs(2 * l - 1))
        var h: Double
        if maxc == r {
            h = 60 * (((g - b) / delta).truncatingRemainder(dividingBy: 6))
        } else if maxc == g {
            h = 60 * (((b - r) / delta) + 2)
        } else {
            h = 60 * (((r - g) / delta) + 4)
        }
        if h < 0 { h += 360 }
        return (h, s, l)
    }

    static func hslToRGB(_ h: Double, _ s: Double, _ l: Double) -> (r: Double, g: Double, b: Double) {
        let c = (1 - abs(2 * l - 1)) * s
        let hPrime = h / 60
        let x = c * (1 - abs(hPrime.truncatingRemainder(dividingBy: 2) - 1))
        let m = l - c / 2

        let (r1, g1, b1): (Double, Double, Double)
        switch hPrime {
        case 0..<1: (r1, g1, b1) = (c, x, 0)
        case 1..<2: (r1, g1, b1) = (x, c, 0)
        case 2..<3: (r1, g1, b1) = (0, c, x)
        case 3..<4: (r1, g1, b1) = (0, x, c)
        case 4..<5: (r1, g1, b1) = (x, 0, c)
        default:    (r1, g1, b1) = (c, 0, x)
        }
        return (min(max(r1 + m, 0), 1), min(max(g1 + m, 0), 1), min(max(b1 + m, 0), 1))
    }
}
