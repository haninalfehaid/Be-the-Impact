import CoreGraphics

/// Every adjustable number in the color feature.
nonisolated enum GarmentColorSettings {

    // MARK: - Image and isolation

    static let maxImageDimension: CGFloat = 2048
    /// A smaller mask than this fraction of the photo counts as failed isolation.
    static let minMaskCoverage = 0.05
    static let fallbackCenterFraction = 0.4

    // MARK: - Measuring

    /// The color is measured on the garment pixels closest to its center.
    static let centerRegionFraction = 0.40
    static let maxSamples = 150_000

    // MARK: - Brightness

    static let brightnessTarget = 240.0
    static let brightnessMaxGain = 2.5
    static let brightnessPercentile = 0.98

    // MARK: - Neutral rules

    static let grayMaxChroma = 7.0
    static let blackMaxL = 20.0
    static let blackMaxChroma = 10.0
    static let whiteMinL = 85.0
    static let whiteMaxChroma = 10.0
    static let beigeMinL = 70.0
    static let beigeChroma = 8.0...25.0
    static let beigeHue = 60.0...100.0

    // MARK: - Confidence

    static let reliableMaxDistance = 6.0
    static let reliableMinGap = 3.0
}
