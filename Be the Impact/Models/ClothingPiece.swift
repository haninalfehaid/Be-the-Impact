//  ClothingPiece.swift
//  Model

import SwiftUI

/// قطعة ملابس تم تصويرها
struct ClothingPiece: Identifiable {
    let id = UUID()
    var image: UIImage?     // الصورة اللي التقطتها الكاميرا
    /// اللون كقيمة ثابتة، مثال: .navy (nil = غير واضح)
    var colorName: GarmentColorName?
    /// false = أقرب لون عند المودل، ونعرض قبله "غالباً"
    var isColorSure = true
    var color: Color        // اللون اللي يطلع في المربع الصغير
    /// النقشة كقيمة ثابتة من مودل ClothingPatterns، مثال: .striped أو .unclear
    var pattern: ClothingPattern
    /// نوع القطعة اللي طلّعه مودل ClothesClassifier (nil لو ما انحلّلت، مثل المحاكي)
    var classification: ClothingClassification?

    // MARK: للعرض والـ VoiceOver بس (المنطق يستخدم القيم الثابتة فوق)

    /// نوع القطعة بلغة التطبيق، مثال: "تيشيرت" / "T-shirt"
    var typeName: String? { classification?.localizedName }
    /// اسم اللون بلغة التطبيق، أو "غير واضح"
    var colorDisplayName: String { colorName?.displayName(isSure: isColorSure) ?? GarmentColorName.unclearName }
    /// اسم النقشة بلغة التطبيق، أو "غير واضحة"
    var patternDisplayName: String { pattern.localizedName }

    /// النص المختصر اللي يطلع تحت اسم القطعة (ويقرأه VoiceOver)
    /// مثال: "قميص، اللون: أزرق ملكي، النقشة: مخططة"
    /// ما فيه "القطعة الأولى" لأن عنوان البطاقة وصفحة التناسق فيه من قبل
    /// جملة كاملة لكل حالة، مو كلمات مركبة على بعض
    /// لو اللون مو أكيد نضيف بعدها نصيحة الإضاءة
    var summary: String {
        isColorSure ? details : "\(details). \(GarmentColorName.betterLightTip)"
    }

    private var details: String {
        if let typeName {
            return String(localized: "\(typeName), Color: \(colorDisplayName), Pattern: \(patternDisplayName)",
                          comment: "Summary of a captured clothing piece. Variables in order: clothing type, color name, pattern name.")
        }
        return String(localized: "Color: \(colorDisplayName), Pattern: \(patternDisplayName)",
                      comment: "Summary of a captured clothing piece when its type is unknown. Variables in order: color name, pattern name.")
    }
}

/// خطوات التصوير
enum CaptureStep: Int {
    case first = 1
    case second = 2

    var title: String {
        switch self {
        case .first:  return String(localized: "Photograph the First Piece", comment: "Two-piece capture step title and shutter button label, step 1.")
        case .second: return String(localized: "Photograph the Second Piece", comment: "Two-piece capture step title and shutter button label, step 2.")
        }
    }

    /// النص اللي داخل إطار الكاميرا، وعنوان القطعة في صفحة التناسق
    var placeholder: String {
        switch self {
        case .first:  return String(localized: "First Piece", comment: "Name of the first clothing piece in the two-piece match flow.")
        case .second: return String(localized: "Second Piece", comment: "Name of the second clothing piece in the two-piece match flow.")
        }
    }

    /// تلميح VoiceOver لإطار الكاميرا (جملة كاملة لكل خطوة)
    var frameHint: String {
        switch self {
        case .first:  return String(localized: "Place the first piece inside the frame, then tap the capture button", comment: "VoiceOver hint for the camera frame, step 1.")
        case .second: return String(localized: "Place the second piece inside the frame, then tap the capture button", comment: "VoiceOver hint for the camera frame, step 2.")
        }
    }
}

// MARK: - بيانات تجريبية للمحاكي والـ Preview بس (ما تطلع على الجوال)
extension ClothingPiece {
    static let sampleFirst = ClothingPiece(
        colorName: .royalBlue, color: Color(hex: 0x3A5BD0), pattern: .striped
    )
    static let sampleSecond = ClothingPiece(
        colorName: .black, color: .black, pattern: .solid
    )
}
