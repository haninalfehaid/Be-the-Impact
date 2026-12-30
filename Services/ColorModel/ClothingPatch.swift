import Foundation

/// The model's input: the garment's bounding box shrunk to 48x48, background left empty.
/// The training tool compiles this same file, so training and the app see identical input.
nonisolated enum ClothingPatch {
    static let side = 48
    /// red, green, blue, garment coverage
    static let channels = 4

    /// Channel-first values (0...1), or nil when the mask is empty.
    static func make(image: GarmentImage, mask: GarmentMask) -> [Float]? {
        let w = image.width, h = image.height
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            for x in 0..<w where mask.isGarment(y * w + x) {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }

        let boxW = maxX - minX + 1, boxH = maxY - minY + 1
        var out = [Float](repeating: 0, count: channels * side * side)
        for row in 0..<side {
            let y0 = minY + row * boxH / side
            let y1 = max(y0 + 1, minY + (row + 1) * boxH / side)
            for column in 0..<side {
                let x0 = minX + column * boxW / side
                let x1 = max(x0 + 1, minX + (column + 1) * boxW / side)
                var r: Float = 0, g: Float = 0, b: Float = 0, garment: Float = 0
                for y in y0..<y1 {
                    for x in x0..<x1 where mask.isGarment(y * w + x) {
                        let i = (y * w + x) * 3
                        r += image.data[i]; g += image.data[i + 1]; b += image.data[i + 2]
                        garment += 1
                    }
                }
                guard garment > 0 else { continue }
                let cell = row * side + column, plane = side * side
                out[cell] = r / garment
                out[plane + cell] = g / garment
                out[2 * plane + cell] = b / garment
                out[3 * plane + cell] = garment / Float((y1 - y0) * (x1 - x0))
            }
        }
        return out
    }
}
