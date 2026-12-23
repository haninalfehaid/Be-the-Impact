import CoreVideo
import Foundation
import Vision

/// Separates the garment from the background with Apple Vision (iOS 17+).
/// Vision needs a real iPhone: in the simulator this returns nil.
nonisolated enum GarmentIsolation {

    /// Mask of the largest object in the photo, or nil if nothing was found.
    static func mask(for cgImage: CGImage, width: Int, height: Int) -> GarmentMask? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        guard (try? handler.perform([request])) != nil, let observation = request.results?.first else { return nil }

        var best: GarmentMask?
        var bestArea = 0
        for instance in observation.allInstances {
            guard let buffer = try? observation.generateScaledMaskForImage(
                    forInstances: IndexSet(integer: instance), from: handler),
                  let mask = read(buffer, width: width, height: height) else { continue }
            let area = mask.garmentPixelCount
            if area > bestArea {
                bestArea = area
                best = mask
            }
        }
        return best
    }

    private static func read(_ buffer: CVPixelBuffer, width: Int, height: Int) -> GarmentMask? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer),
              CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent32Float else { return nil }

        let bufferWidth = CVPixelBufferGetWidth(buffer), bufferHeight = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        var values = [Float](repeating: 0, count: width * height)
        for y in 0..<height {
            let sourceY = min(bufferHeight - 1, y * bufferHeight / height)
            let row = base.advanced(by: sourceY * rowBytes).assumingMemoryBound(to: Float.self)
            for x in 0..<width {
                values[y * width + x] = row[min(bufferWidth - 1, x * bufferWidth / width)]
            }
        }
        return GarmentMask(width: width, height: height, values: values)
    }
}
