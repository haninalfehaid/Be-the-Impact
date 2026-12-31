import CoreML

/// Names the garment color with a model trained on clothing photos. It knows 16 colors, without shades.
nonisolated enum ClothingColorModel {

    struct Answer: Sendable {
        let name: GarmentColorName
        /// False when the best color scored low. It is still the closest one.
        let isSure: Bool
    }

    /// Same order as the model's output.
    private static let colors: [GarmentColorName] = [
        .white, .black, .gray, .beige, .brown, .red, .burgundy, .pink,
        .fuchsia, .orange, .yellow, .green, .olive, .blue, .navy, .purple
    ]
    private static let minSureScore: Float = 0.55

    /// Loaded once and reused for every photo.
    private static let model: MLModel? = {
        guard let url = Bundle.main.url(forResource: "ClothingColor16", withExtension: "mlmodelc") else { return nil }
        let config = MLModelConfiguration()
        #if targetEnvironment(simulator)
        config.computeUnits = .cpuOnly
        #endif
        return try? MLModel(contentsOf: url, configuration: config)
    }()

    /// The model's color that a detailed color name belongs to.
    static func baseColor(of name: GarmentColorName) -> GarmentColorName {
        switch name {
        case .offWhite: .white
        case .lightGray, .darkGray, .charcoal: .gray
        case .cream: .beige
        case .camel, .lightBrown, .darkBrown: .brown
        case .lightRed, .darkRed: .red
        case .lightPink, .coral: .pink
        case .lightOrange, .peach: .orange
        case .lightYellow, .mustard: .yellow
        case .lightGreen, .mint, .darkGreen, .turquoise: .green
        case .skyBlue, .lightBlue, .denimBlue, .mediumBlue, .royalBlue, .darkBlue: .blue
        case .lilac, .mauve: .purple
        case .white, .black, .gray, .beige, .brown, .red, .burgundy, .pink, .fuchsia,
             .orange, .yellow, .green, .olive, .blue, .navy, .purple: name
        }
    }

    static func standardColor(_ name: GarmentColorName) -> (Double, Double, Double)? {
        // The palette has shades of blue but no plain blue.
        let paletteName = name == .blue ? .royalBlue : name
        guard let entry = GarmentColorNamer.palette.first(where: { $0.name == paletteName }) else { return nil }
        let rgb = GarmentColorScience.srgb(entry.lab)
        return (rgb.r, rgb.g, rgb.b)
    }

    /// Returns nil if the model cannot run.
    static func analyze(image: GarmentImage, mask: GarmentMask) -> Answer? {
        guard let model, let patch = ClothingPatch.make(image: image, mask: mask) else { return nil }
        let shape = [1, ClothingPatch.channels, ClothingPatch.side, ClothingPatch.side]
        let input = MLMultiArray(MLShapedArray<Float>(scalars: patch, shape: shape))
        guard let features = try? MLDictionaryFeatureProvider(dictionary: ["patch": input]),
              let output = try? model.prediction(from: features),
              let scores = output.featureValue(for: "probabilities")?.shapedArrayValue(of: Float.self)?.scalars,
              scores.count == colors.count,
              let best = scores.indices.max(by: { scores[$0] < scores[$1] }) else { return nil }
        return Answer(name: colors[best], isSure: scores[best] >= minSureScore)
    }
}

extension GarmentColorResult {
    /// Takes the model's color. The measured color stays when it is a shade of the same color,
    /// because it knows light from dark. Otherwise it was measured wrong, so the color's standard value replaces it.
    nonisolated mutating func follow(_ answer: ClothingColorModel.Answer) {
        if ClothingColorModel.baseColor(of: name) != answer.name,
           let standard = ClothingColorModel.standardColor(answer.name) {
            (red, green, blue) = standard
        }
        name = answer.name
        isNameSure = answer.isSure
    }
}
