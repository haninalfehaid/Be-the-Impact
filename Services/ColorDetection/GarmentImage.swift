import Foundation

/// sRGB pixels (0...1), stored as r,g,b, r,g,b, ...
nonisolated struct GarmentImage: Sendable {
    let width: Int
    let height: Int
    let data: [Float]
}

/// Same size as the image: 1 = garment, 0 = background.
nonisolated struct GarmentMask: Sendable {
    let width: Int
    let height: Int
    let values: [Float]

    func isGarment(_ index: Int) -> Bool { values[index] >= 0.5 }

    var garmentPixelCount: Int { values.reduce(0) { $0 + ($1 >= 0.5 ? 1 : 0) } }

    /// Garment area as a fraction of the image (0...1).
    var coverage: Double { Double(garmentPixelCount) / Double(max(values.count, 1)) }

    /// Used when isolation fails.
    static func centerRect(width: Int, height: Int, fraction: Double) -> GarmentMask {
        var values = [Float](repeating: 0, count: width * height)
        let w = Int(Double(width) * fraction), h = Int(Double(height) * fraction)
        let x0 = (width - w) / 2, y0 = (height - h) / 2
        for y in y0..<(y0 + h) {
            for x in x0..<(x0 + w) { values[y * width + x] = 1 }
        }
        return GarmentMask(width: width, height: height, values: values)
    }
}
