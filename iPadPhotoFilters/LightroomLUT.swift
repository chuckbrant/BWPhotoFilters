import CoreImage

/// Builds a `CIColorCube` filter from a `LightroomGrade` by evaluating its
/// per-pixel transform across a regular grid. One filter (and its underlying
/// cube data) is built once per preset and cached for the process's lifetime --
/// building it is a one-time cost of walking `dimension`^3 grid points, not
/// something to redo on every render.
enum LightroomLUT {
    private static let dimension = 32
    private static let lock = NSLock()
    private static var cache: [AnyHashable: Data] = [:]

    /// Returns a configured `CIColorCube` filter for `grade`, keyed by `cacheKey`
    /// (typically the preset enum case) so repeated calls reuse the built cube.
    static func colorCubeFilter(for grade: LightroomGrade, cacheKey: AnyHashable) -> CIFilter? {
        guard let filter = CIFilter(name: "CIColorCube") else { return nil }
        filter.setValue(dimension, forKey: "inputCubeDimension")
        filter.setValue(cubeData(for: grade, cacheKey: cacheKey), forKey: "inputCubeData")
        return filter
    }

    /// Applies `grade`'s LUT to `image` at `amount` (0...1, Lightroom's "Amount"
    /// slider: 0 is untouched, 1 is the full grade), or returns `image` unchanged
    /// if `grade` is `nil`. Shared by every preset-style tab (PS Presets, JP
    /// Presets, ...) so each only needs to supply its own `LightroomGrade` data.
    static func apply(grade: LightroomGrade?, cacheKey: AnyHashable, to image: CIImage, amount: Double) -> CIImage {
        guard let grade, amount > 0 else { return image }
        guard let cube = colorCubeFilter(for: grade, cacheKey: cacheKey) else { return image }
        cube.setValue(image, forKey: kCIInputImageKey)
        guard let graded = cube.outputImage else { return image }
        guard amount < 1 else { return graded }

        guard let dissolve = CIFilter(name: "CIDissolveTransition") else { return graded }
        dissolve.setValue(image, forKey: kCIInputImageKey)
        dissolve.setValue(graded, forKey: kCIInputTargetImageKey)
        dissolve.setValue(amount, forKey: kCIInputTimeKey)
        return dissolve.outputImage ?? graded
    }

    private static func cubeData(for grade: LightroomGrade, cacheKey: AnyHashable) -> Data {
        lock.lock()
        defer { lock.unlock() }

        if let cached = cache[cacheKey] {
            return cached
        }

        var floats = [Float](repeating: 0, count: dimension * dimension * dimension * 4)
        let denom = Double(dimension - 1)
        var index = 0
        for bIndex in 0..<dimension {
            let b = Double(bIndex) / denom
            for gIndex in 0..<dimension {
                let g = Double(gIndex) / denom
                for rIndex in 0..<dimension {
                    let r = Double(rIndex) / denom
                    let mapped = grade.transform(r: r, g: g, b: b)
                    floats[index] = Float(mapped.r)
                    floats[index + 1] = Float(mapped.g)
                    floats[index + 2] = Float(mapped.b)
                    floats[index + 3] = 1
                    index += 4
                }
            }
        }

        let data = floats.withUnsafeBufferPointer { Data(buffer: $0) }
        cache[cacheKey] = data
        return data
    }
}
