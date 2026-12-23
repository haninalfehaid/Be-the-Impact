import Foundation

nonisolated struct GarmentPaletteColor: Sendable {
    let name: String
    let lab: GarmentLab

    init(_ name: String, _ hex: UInt32) {
        self.name = name
        lab = GarmentColorScience.lab(r: Double((hex >> 16) & 0xFF) / 255,
                                      g: Double((hex >> 8) & 0xFF) / 255,
                                      b: Double(hex & 0xFF) / 255)
    }
}

/// Turns a measured color into an Arabic name: the closest palette color, after the neutral rules.
nonisolated enum GarmentColorNamer {

    struct Match: Sendable {
        let name: String
        let distance: Double
    }

    /// Add or adjust colors here.
    static let palette: [GarmentPaletteColor] = [
        // Neutrals
        .init("أبيض", 0xFFFFFF),
        .init("أوف وايت", 0xF3EFE4),
        .init("رمادي فاتح", 0xC8C8C8),
        .init("رمادي", 0x8C8C8C),
        .init("رمادي غامق", 0x555555),
        .init("فحمي", 0x2F2F2F),
        .init("أسود", 0x121212),
        // Reds and pinks
        .init("أحمر", 0xC62828),
        .init("أحمر فاتح", 0xE57373),
        .init("أحمر غامق", 0x8B1A1A),
        .init("عنابي", 0x6D1A2C),
        .init("وردي فاتح", 0xF8BBD0),
        .init("وردي", 0xEC6A9A),
        .init("فوشي", 0xC2185B),
        // Oranges and yellows
        .init("مرجاني", 0xF07F6B),
        .init("خوخي", 0xF6C1A0),
        .init("برتقالي", 0xF57C00),
        .init("برتقالي فاتح", 0xFFB74D),
        .init("أصفر", 0xF9D423),
        .init("أصفر فاتح", 0xFFF59D),
        .init("خردلي", 0xC9A227),
        // Beiges and browns
        .init("كريمي", 0xEFE3C8),
        .init("بيج", 0xD8C3A5),
        .init("جملي", 0xB5895A),
        .init("بني فاتح", 0xA47551),
        .init("بني", 0x6F4A2F),
        .init("بني غامق", 0x3E2A1E),
        // Greens
        .init("أخضر فاتح", 0x9CCC65),
        .init("نعناعي", 0xA8DDC5),
        .init("أخضر", 0x2E8B57),
        .init("أخضر غامق", 0x1B5E20),
        .init("زيتي", 0x6B6B2A),
        .init("تركوازي", 0x30B5B0),
        // Blues
        .init("أزرق سماوي", 0x87CEEB),
        .init("أزرق فاتح", 0x6FA8DC),
        .init("أزرق جينز", 0x4F6D8F),
        .init("أزرق متوسط", 0x315C91),
        .init("أزرق ملكي", 0x2A52BE),
        .init("أزرق غامق", 0x22407A),
        .init("كحلي", 0x1B2A4A),
        // Purples
        .init("ليلكي", 0xB39DDB),
        .init("موف", 0xA0789C),
        .init("بنفسجي", 0x6A3D9A),
    ]

    private static let grays: Set<String> = ["رمادي فاتح", "رمادي", "رمادي غامق", "فحمي"]

    static func name(_ lab: GarmentLab) -> (first: Match, second: Match) {
        let isColored = lab.chroma >= GarmentColorSettings.grayMaxChroma
        let all = palette.map { Match(name: $0.name, distance: GarmentColorScience.deltaE2000(lab, $0.lab)) }
        let ranked = all
            .filter { !isColored || !grays.contains($0.name) }
            .sorted { $0.distance < $1.distance }

        if let forced = neutralName(lab), let first = all.first(where: { $0.name == forced }),
           let second = ranked.first(where: { $0.name != forced }) {
            return (first, second)
        }
        return (ranked[0], ranked[1])
    }

    /// Black, white and beige are decided by lightness, chroma and hue, not by distance.
    private static func neutralName(_ lab: GarmentLab) -> String? {
        let limits = GarmentColorSettings.self
        if lab.l < limits.blackMaxL && lab.chroma < limits.blackMaxChroma { return "أسود" }
        if lab.l > limits.whiteMinL && lab.chroma < limits.whiteMaxChroma { return "أبيض" }
        if lab.l > limits.beigeMinL && limits.beigeChroma.contains(lab.chroma)
            && limits.beigeHue.contains(lab.hue) { return "بيج" }
        return nil
    }
}
