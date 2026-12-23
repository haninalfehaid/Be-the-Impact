//  ClothingPiece.swift
//  Model

import SwiftUI

/// قطعة ملابس تم تصويرها
struct ClothingPiece: Identifiable {
    let id = UUID()
    var image: UIImage?     // الصورة اللي التقطتها الكاميرا
    var colorName: String   // مثال: "أزرق"
    var color: Color        // اللون اللي يطلع في المربع الصغير
    var pattern: String     // مثال: "مخططة بخطوط عمودية"
    /// نوع القطعة اللي طلّعه مودل ClothesClassifier (nil لو ما انحلّلت، مثل المحاكي)
    var classification: ClothingClassification?

    /// نوع القطعة بالعربي، مثال: "تيشيرت"
    var typeName: String? { classification?.arabicName }

    /// النص المختصر اللي يطلع تحت اسم القطعة (ويقرأه VoiceOver)
    var summary: String {
        [typeName, colorName, pattern].compactMap { $0 }.joined(separator: "، ")
    }
}

/// خطوات التصوير
enum CaptureStep: Int {
    case first = 1
    case second = 2

    var title: String {
        switch self {
        case .first:  return "صوّر القطعة الأولى"
        case .second: return "صوّر القطعة الثانية"
        }
    }

    /// النص اللي داخل إطار الكاميرا
    var placeholder: String {
        switch self {
        case .first:  return "القطعة الأولى"
        case .second: return "القطعة الثانية"
        }
    }
}

// MARK: - بيانات مؤقتة للتجربة (نحذفها لما نربط الـ AI)
extension ClothingPiece {
    static let sampleFirst = ClothingPiece(
        colorName: "أزرق", color: Color(hex: 0x3A5BD0), pattern: "مخططة بخطوط عمودية"
    )
    static let sampleSecond = ClothingPiece(
        colorName: "أسود", color: .black, pattern: "سادة بدون نقشة"
    )
}
