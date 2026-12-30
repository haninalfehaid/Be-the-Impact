//  ClothingPattern.swift
//  Model – نقشة القطعة كقيمة ثابتة (ما تعتمد على اللغة)

import Foundation

/// نقشة القطعة. القيم نفس أسماء الفئات في مودل ClothingPatterns لكن بحروف صغيرة،
/// عشان المنطق (مثل حساب التناسق) يقارن بقيمة ثابتة مو بنص مترجم.
nonisolated enum ClothingPattern: String, Sendable, CaseIterable {
    case checked, denim, dotted, floral, graphic, solid, striped
    /// other من المودل، أو ثقة ضعيفة، أو فشل التحليل، أو اسم مو معروف
    case unclear

    /// من اسم الفئة اللي يطلعه المودل. نحوّله لحروف صغيرة لأن المودل يكتب Denim بحرف كبير.
    /// أي اسم مو معروف (مثل other) يصير unclear
    init(modelLabel: String) {
        self = ClothingPattern(rawValue: modelLabel.lowercased()) ?? .unclear
    }

    /// الاسم للعرض وللـ VoiceOver بس، بلغة التطبيق
    var localizedName: String {
        switch self {
        case .checked:  String(localized: "Checked", comment: "Clothing pattern name.")
        case .denim:    String(localized: "Denim", comment: "Clothing pattern name.")
        case .dotted:   String(localized: "Polka dot", comment: "Clothing pattern name.")
        case .floral:   String(localized: "Floral", comment: "Clothing pattern name.")
        case .graphic:  String(localized: "Graphic print", comment: "Clothing pattern name: the piece has a printed drawing or graphic.")
        case .solid:    String(localized: "Solid", comment: "Clothing pattern name: one color with no pattern.")
        case .striped:  String(localized: "Striped", comment: "Clothing pattern name.")
        // مفتاح منفصل عن "غير واضح" حق اللون، لأن العربي يفرق بينهم (مؤنث)
        case .unclear:  String(localized: "pattern.unclear", defaultValue: "Unclear",
                               comment: "Shown as the pattern when it could not be recognized. Feminine in Arabic (refers to the pattern).")
        }
    }
}
