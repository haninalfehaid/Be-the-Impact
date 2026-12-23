import Foundation

/// Brightens the garment so its brightest area reaches the target.
/// The gain is measured inside the garment only, and applied to linear values so the hue is kept.
nonisolated enum GarmentBrightness {

    static func gain(image: GarmentImage, mask: GarmentMask) -> Double {
        let count = mask.garmentPixelCount
        let step = max(1, count / 200_000)
        var values: [Double] = []
        values.reserveCapacity(count / step + 1)
        var seen = 0
        for i in 0..<mask.values.count where mask.isGarment(i) {
            seen += 1
            if seen % step != 0 { continue }
            values.append(Double(max(image.data[i * 3], image.data[i * 3 + 1], image.data[i * 3 + 2])))
        }
        guard !values.isEmpty else { return 1 }

        let brightest = GarmentColorScience.percentile(values, GarmentColorSettings.brightnessPercentile)
        let current = GarmentColorScience.srgbToLinear(brightest)
        let target = GarmentColorScience.srgbToLinear(GarmentColorSettings.brightnessTarget / 255)
        guard current > 0 else { return GarmentColorSettings.brightnessMaxGain }
        return min(target / current, GarmentColorSettings.brightnessMaxGain)
    }

    static func apply(_ gain: Double, to value: Float) -> Double {
        let brightened = GarmentColorScience.linearToSrgb(GarmentColorScience.srgbToLinear(Double(value)) * gain)
        return Double(Float(min(max(brightened, 0), 1)))
    }
}
