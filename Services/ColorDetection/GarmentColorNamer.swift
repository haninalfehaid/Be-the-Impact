import Foundation

nonisolated struct GarmentPaletteColor: Sendable {
    let name: GarmentColorName
    let lab: GarmentLab

    init(_ name: GarmentColorName, _ hex: UInt32) {
        self.name = name
        lab = GarmentColorScience.lab(r: Double((hex >> 16) & 0xFF) / 255,
                                      g: Double((hex >> 8) & 0xFF) / 255,
                                      b: Double(hex & 0xFF) / 255)
    }
}

/// Turns a measured color into a color name: the closest palette color, after the neutral rules.
/// Works with fixed `GarmentColorName` values; translation happens only for display.
nonisolated enum GarmentColorNamer {

    struct Match: Sendable {
        let name: GarmentColorName
        let distance: Double
    }

    /// Add or adjust colors here. Arabic names in the comments are the display names.
    static let palette: [GarmentPaletteColor] = [
        // Neutrals
        .init(.white, 0xFFFFFF),        // أبيض
        .init(.offWhite, 0xF3EFE4),     // أوف وايت
        .init(.lightGray, 0xC8C8C8),    // رمادي فاتح
        .init(.gray, 0x8C8C8C),         // رمادي
        .init(.darkGray, 0x555555),     // رمادي غامق
        .init(.charcoal, 0x2F2F2F),     // فحمي
        .init(.black, 0x121212),        // أسود
        // Reds and pinks
        .init(.red, 0xC62828),          // أحمر
        .init(.lightRed, 0xE57373),     // أحمر فاتح
        .init(.darkRed, 0x8B1A1A),      // أحمر غامق
        .init(.burgundy, 0x6D1A2C),     // عنابي
        .init(.lightPink, 0xF8BBD0),    // وردي فاتح
        .init(.pink, 0xEC6A9A),         // وردي
        .init(.fuchsia, 0xC2185B),      // فوشي
        // Oranges and yellows
        .init(.coral, 0xF07F6B),        // مرجاني
        .init(.peach, 0xF6C1A0),        // خوخي
        .init(.orange, 0xF57C00),       // برتقالي
        .init(.lightOrange, 0xFFB74D),  // برتقالي فاتح
        .init(.yellow, 0xF9D423),       // أصفر
        .init(.lightYellow, 0xFFF59D),  // أصفر فاتح
        .init(.mustard, 0xC9A227),      // خردلي
        // Beiges and browns
        .init(.cream, 0xEFE3C8),        // كريمي
        .init(.beige, 0xD8C3A5),        // بيج
        .init(.camel, 0xB5895A),        // جملي
        .init(.lightBrown, 0xA47551),   // بني فاتح
        .init(.brown, 0x6F4A2F),        // بني
        .init(.darkBrown, 0x3E2A1E),    // بني غامق
        // Greens
        .init(.lightGreen, 0x9CCC65),   // أخضر فاتح
        .init(.mint, 0xA8DDC5),         // نعناعي
        .init(.green, 0x2E8B57),        // أخضر
        .init(.darkGreen, 0x1B5E20),    // أخضر غامق
        .init(.olive, 0x6B6B2A),        // زيتي
        .init(.turquoise, 0x30B5B0),    // تركوازي
        // Blues
        .init(.skyBlue, 0x87CEEB),      // أزرق سماوي
        .init(.lightBlue, 0x6FA8DC),    // أزرق فاتح
        .init(.denimBlue, 0x4F6D8F),    // أزرق جينز
        .init(.mediumBlue, 0x315C91),   // أزرق متوسط
        .init(.royalBlue, 0x2A52BE),    // أزرق ملكي
        .init(.darkBlue, 0x22407A),     // أزرق غامق
        .init(.navy, 0x1B2A4A),         // كحلي
        // Purples
        .init(.lilac, 0xB39DDB),        // ليلكي
        .init(.mauve, 0xA0789C),        // موف
        .init(.purple, 0x6A3D9A),       // بنفسجي
    ]

    private static let grays: Set<GarmentColorName> = [.lightGray, .gray, .darkGray, .charcoal]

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
    private static func neutralName(_ lab: GarmentLab) -> GarmentColorName? {
        let limits = GarmentColorSettings.self
        if lab.l < limits.blackMaxL && lab.chroma < limits.blackMaxChroma { return .black }
        if lab.l > limits.whiteMinL && lab.chroma < limits.whiteMaxChroma { return .white }
        if lab.l > limits.beigeMinL && limits.beigeChroma.contains(lab.chroma)
            && limits.beigeHue.contains(lab.hue) { return .beige }
        return nil
    }
}
