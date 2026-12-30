//
//  ColorMatcher.swift
//  Be the Impact
//
//  منطق الألوان المناسبة لقطعة وحدة، وتناسق قطعتين.
//  الشاشتين تستخدم نفس الحساب، عشان ما نقترح لون ونقيمه بعدها "ضعيف".

import Foundation

enum ColorMatcher {

    /// لون القطعة: اسمه الثابت وقيمه sRGB من 0 إلى 1
    struct Piece {
        let name: GarmentColorName
        let red: Double
        let green: Double
        let blue: Double

        init(name: GarmentColorName, red: Double, green: Double, blue: Double) {
            self.name = name
            self.red = red
            self.green = green
            self.blue = blue
        }

        /// لون من لوحة GarmentColorNamer (نستخدمه للاقتراحات)
        init?(paletteColor name: GarmentColorName) {
            guard let entry = GarmentColorNamer.palette.first(where: { $0.name == name }) else { return nil }
            let rgb = GarmentColorScience.srgb(entry.lab)
            self.init(name: name, red: rgb.r, green: rgb.g, blue: rgb.b)
        }

        var lab: GarmentLab { GarmentColorScience.lab(r: red, g: green, b: blue) }

        /// مكان اللون على عجلة الألوان: من 0 إلى 360
        var wheelAngle: Double {
            let highest = max(red, green, blue)
            let range = highest - min(red, green, blue)
            guard range > 0 else { return 0 }
            let sector: Double
            if highest == red {
                sector = (green - blue) / range
            } else if highest == green {
                sector = (blue - red) / range + 2
            } else {
                sector = (red - green) / range + 4
            }
            let angle = sector * 60
            return angle < 0 ? angle + 360 : angle
        }
    }

    // MARK: - أرقام وقوائم تقدرون تعدلونها

    /// ألوان محايدة تمشي مع أغلب الألوان
    private static let neutrals: Set<GarmentColorName> = [
        .white, .offWhite, .lightGray, .gray, .darkGray, .charcoal, .black,
        .cream, .beige, .camel, .lightBrown, .brown, .darkBrown, .navy, .denimBlue,
    ]

    /// الألوان اللي نقترح منها (أسماء واضحة ومتوفرة في الملابس)
    private static let neutralChoices: [GarmentColorName] = [.white, .beige, .black, .gray, .navy, .brown]
    private static let colorChoices: [GarmentColorName] = [
        .skyBlue, .royalBlue, .green, .olive, .yellow, .mustard,
        .orange, .red, .burgundy, .pink, .purple, .turquoise,
    ]

    /// أقل نقاط نقبلها للون نقترحه
    private static let minimumSuggestionScore = 65.0

    /// النقاط حسب المسافة بين اللونين على العجلة
    private static let wheelCurve: [(angle: Double, score: Double)] = [
        (20, 78), (40, 78), (60, 68), (90, 58), (120, 64), (150, 84), (180, 92),
    ]

    private static let reds: Set<GarmentColorName> = [.red, .lightRed, .darkRed]
    private static let greens: Set<GarmentColorName> = [.green, .lightGreen, .darkGreen]

    // MARK: - تناسق قطعتين

    /// نقاط تناسق لونين من 0 إلى 100
    static func colorScore(_ first: Piece, _ second: Piece) -> Double {
        let firstLab = first.lab
        let secondLab = second.lab
        let lightnessGap = abs(firstLab.l - secondLab.l)
        let isSameColor = first.name == second.name
        var score: Double

        if neutrals.contains(first.name) || neutrals.contains(second.name) {
            score = isSameColor ? 80 : 86 + min(lightnessGap, 50) / 50 * 8
        } else if isSameColor {
            score = 70
        } else {
            let difference = abs(first.wheelAngle - second.wheelAngle)
            let angle = min(difference, 360 - difference)
            if angle <= 20 {
                // نفس اللون تقريباً: لازم فرق واضح بين الفاتح والغامق
                score = lightnessGap >= 25 ? 82 : 62
            } else {
                score = curveScore(angle)
            }
            // لونين قويين مع بعض
            let sharedStrength = min(firstLab.chroma, secondLab.chroma)
            score -= min(max(sharedStrength - 50, 0) * 0.4, 15)
        }

        // لونين مختلفين بس درجتهم متقاربة، مثل الفحمي والكحلي
        if !isSameColor && lightnessGap < 20 {
            score -= (20 - lightnessGap) / 20 * 15
        }

        let isRedWithGreen = (reds.contains(first.name) && greens.contains(second.name))
            || (greens.contains(first.name) && reds.contains(second.name))
        if isRedWithGreen { score -= 25 }

        return min(max(score, 0), 100)
    }

    /// التقييم النهائي: اللون والنقشة مع بعض
    static func match(_ first: Piece, _ firstPattern: ClothingPattern,
                      _ second: Piece, _ secondPattern: ClothingPattern) -> Match {
        var score = colorScore(first, second)
        if areBothPatterned(firstPattern, secondPattern) {
            score -= firstPattern == secondPattern ? 20 : 28
        }
        return Match(points: score)
    }

    /// السادة والجينز وغير الواضحة ما نحسبها نقشة
    static func areBothPatterned(_ first: ClothingPattern, _ second: ClothingPattern) -> Bool {
        let plain: Set<ClothingPattern> = [.solid, .denim, .unclear]
        return !plain.contains(first) && !plain.contains(second)
    }

    // MARK: - الألوان المناسبة

    /// أفضل لونين محايدين + أفضل لون ثالث
    /// excluding: لون القطعة اللي بنبدلها، عشان ما نقترحه من جديد
    static func suggestions(for piece: Piece, excluding excluded: GarmentColorName? = nil) -> [GarmentColorName] {
        func best(_ names: [GarmentColorName], count: Int) -> [GarmentColorName] {
            var scored: [(name: GarmentColorName, score: Double)] = []
            for name in names where name != piece.name && name != excluded {
                guard let candidate = Piece(paletteColor: name) else { continue }
                let score = colorScore(piece, candidate)
                if score >= minimumSuggestionScore { scored.append((name, score)) }
            }
            return scored.sorted { $0.score > $1.score }.prefix(count).map { $0.name }
        }
        return best(neutralChoices, count: 2) + best(colorChoices, count: 1)
    }

    /// للعرض والـ VoiceOver بلغة التطبيق، مثال: "أبيض أو بيج أو أصفر"
    static func suggestionText(for piece: Piece, excluding excluded: GarmentColorName? = nil) -> String? {
        let names = suggestions(for: piece, excluding: excluded).map { $0.localizedName }
        return names.isEmpty ? nil : names.formatted(.list(type: .or))
    }

    private static func curveScore(_ angle: Double) -> Double {
        for (start, end) in zip(wheelCurve, wheelCurve.dropFirst()) where angle <= end.angle {
            let progress = (angle - start.angle) / (end.angle - start.angle)
            return start.score + progress * (end.score - start.score)
        }
        return wheelCurve[wheelCurve.count - 1].score
    }
}
