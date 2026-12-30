import UIKit

/// Entry point of the color feature: photo in, color name out.
///
///     let result = await GarmentColorAnalyzer.analyze(photo)
nonisolated enum GarmentColorAnalyzer {

    /// Runs in the background. Returns nil if the photo cannot be read.
    static func analyze(_ photo: UIImage) async -> GarmentColorResult? {
        await Task.detached(priority: .userInitiated) {
            guard let loaded = GarmentImageLoader.load(photo, maxDimension: GarmentColorSettings.maxImageDimension)
            else { return nil }
            let mask = GarmentIsolation.mask(for: loaded.cgImage,
                                             width: loaded.image.width, height: loaded.image.height)
            guard var result = GarmentColorMeasurement.result(image: loaded.image, detectedMask: mask)
            else { return nil }

            // The model decides the color. Name, swatch, match and suggestions all follow it.
            let garment = result.isIsolated ? mask : nil
            if let answer = ClothingColorModel.analyze(
                image: loaded.image,
                mask: garment ?? .centerRect(width: loaded.image.width, height: loaded.image.height,
                                             fraction: GarmentColorSettings.fallbackCenterFraction)) {
                result.follow(answer)
            }
            return result
        }.value
    }
}
