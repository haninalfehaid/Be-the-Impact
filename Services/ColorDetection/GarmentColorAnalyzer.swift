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
            return GarmentColorMeasurement.result(image: loaded.image, detectedMask: mask)
        }.value
    }
}
