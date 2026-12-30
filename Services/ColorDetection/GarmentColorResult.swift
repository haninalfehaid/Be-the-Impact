import Foundation

nonisolated struct GarmentColorResult: Equatable, Sendable {
    /// Fixed color value. Use `name.localizedName` for display.
    var name: GarmentColorName
    /// False when `name` is only the color model's closest guess.
    var isNameSure = true
    let secondName: GarmentColorName
    /// CIEDE2000 distance to the first name. Lower is closer.
    let distance: Double
    let isReliable: Bool
    /// False when the garment was not found and the center of the photo was measured instead.
    let isIsolated: Bool
    /// Color for the swatch, the match and the suggestions, sRGB 0...1.
    var red: Double
    var green: Double
    var blue: Double
}

/// Measures and names the garment color from pixels and a mask.
nonisolated enum GarmentColorMeasurement {

    static func result(image: GarmentImage, detectedMask: GarmentMask?) -> GarmentColorResult? {
        let isIsolated = (detectedMask?.coverage ?? 0) >= GarmentColorSettings.minMaskCoverage
        let mask: GarmentMask
        if isIsolated, let detectedMask {
            mask = detectedMask
        } else {
            mask = .centerRect(width: image.width, height: image.height,
                               fraction: GarmentColorSettings.fallbackCenterFraction)
        }

        let gain = GarmentBrightness.gain(image: image, mask: mask)
        guard let lab = centerMedian(image: image, mask: mask, gain: gain) else { return nil }
        let names = GarmentColorNamer.name(lab)
        let rgb = GarmentColorScience.srgb(lab)
        let isReliable = names.first.distance < GarmentColorSettings.reliableMaxDistance
            && names.second.distance - names.first.distance >= GarmentColorSettings.reliableMinGap

        return GarmentColorResult(name: names.first.name, secondName: names.second.name,
                                  distance: names.first.distance, isReliable: isReliable, isIsolated: isIsolated,
                                  red: rgb.r, green: rgb.g, blue: rgb.b)
    }

    /// Median color of the garment pixels closest to the garment's center.
    private static func centerMedian(image: GarmentImage, mask: GarmentMask, gain: Double) -> GarmentLab? {
        let step = max(1, mask.garmentPixelCount / GarmentColorSettings.maxSamples)
        var samples: [Int] = []
        var sumX = 0.0, sumY = 0.0, seen = 0
        for i in 0..<mask.values.count where mask.isGarment(i) {
            seen += 1
            if seen % step != 0 { continue }
            samples.append(i)
            sumX += Double(i % mask.width)
            sumY += Double(i / mask.width)
        }
        guard !samples.isEmpty else { return nil }

        let centerX = sumX / Double(samples.count), centerY = sumY / Double(samples.count)
        let nearest = samples
            .map { i -> (index: Int, distance: Double) in
                let dx = Double(i % mask.width) - centerX, dy = Double(i / mask.width) - centerY
                return (i, dx * dx + dy * dy)
            }
            .sorted { $0.distance < $1.distance }
        let kept = max(1, Int((Double(nearest.count) * GarmentColorSettings.centerRegionFraction).rounded()))

        let labs = nearest.prefix(kept).map { sample -> GarmentLab in
            let i = sample.index * 3
            return GarmentColorScience.lab(r: GarmentBrightness.apply(gain, to: image.data[i]),
                                           g: GarmentBrightness.apply(gain, to: image.data[i + 1]),
                                           b: GarmentBrightness.apply(gain, to: image.data[i + 2]))
        }
        return GarmentLab(l: GarmentColorScience.median(labs.map(\.l)),
                          a: GarmentColorScience.median(labs.map(\.a)),
                          b: GarmentColorScience.median(labs.map(\.b)))
    }
}
