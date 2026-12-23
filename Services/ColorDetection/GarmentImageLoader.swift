import CoreImage
import UIKit

/// Applies the photo orientation, scales it down and converts it to sRGB.
nonisolated enum GarmentImageLoader {

    struct Loaded {
        let cgImage: CGImage
        let image: GarmentImage
    }

    private static let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

    static func load(_ photo: UIImage, maxDimension: CGFloat) -> Loaded? {
        guard let source = photo.cgImage else { return nil }
        let input = CIImage(cgImage: source).oriented(orientation(of: photo))
        let extent = input.extent
        guard extent.width > 0, extent.height > 0, !extent.isInfinite else { return nil }

        let scale = min(1, maxDimension / max(extent.width, extent.height))
        let w = Int(floor(extent.width * scale)), h = Int(floor(extent.height * scale))
        guard w > 0, h > 0 else { return nil }
        let rect = CGRect(x: 0, y: 0, width: w, height: h)

        var scaled = input.transformed(by: CGAffineTransform(translationX: -extent.minX, y: -extent.minY))
        if scale < 1 {
            scaled = scaled.clampedToExtent()
                .applyingFilter("CILanczosScaleTransform", parameters: [
                    kCIInputScaleKey: scale, kCIInputAspectRatioKey: 1.0,
                ])
                .cropped(to: rect)
        }

        let context = CIContext(options: [
            .workingColorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
            .cacheIntermediates: false,
        ])
        guard let cgImage = context.createCGImage(scaled, from: rect, format: .RGBA8, colorSpace: sRGB),
              let bytes = rgbaBytes(cgImage, width: w, height: h) else { return nil }

        var pixels = [Float](repeating: 0, count: w * h * 3)
        for i in 0..<(w * h) {
            pixels[i * 3] = Float(bytes[i * 4]) / 255
            pixels[i * 3 + 1] = Float(bytes[i * 4 + 1]) / 255
            pixels[i * 3 + 2] = Float(bytes[i * 4 + 2]) / 255
        }
        return Loaded(cgImage: cgImage, image: GarmentImage(width: w, height: h, data: pixels))
    }

    private static func orientation(of photo: UIImage) -> CGImagePropertyOrientation {
        switch photo.imageOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }

    private static func rgbaBytes(_ cgImage: CGImage, width: Int, height: Int) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4, space: sRGB,
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.interpolationQuality = .none
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? bytes : nil
    }
}
