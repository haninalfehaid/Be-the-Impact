//  Theme.swift
//  الألوان والخطوط من الستايل قايد – استخدميها بدل ما تكتبين الألوان يدوياً

import SwiftUI
import UIKit

// MARK: - الألوان
// كل لون له نسخة للفاتح ونسخة للداكن، ويتبع وضع الجوال تلقائياً.
// قيم الوضع الفاتح هي نفس قيم التصميم بالضبط، والداكن من ألوان النظام.
// "HC" = لما يكون Increase Contrast شغال.
enum AppColors {
    /// النصوص والأيقونات والزر الأساسي – فاتح: أسود #000000 | داكن: label (أبيض)
    static let primary = Color.adaptive(light: UIColor(hex: 0x000000), dark: .label)
    /// خلفية الشاشات – فاتح: أبيض #FFFFFF | داكن: systemBackground
    static let background = Color.adaptive(light: UIColor(hex: 0xFFFFFF), dark: .systemBackground)
    /// بطاقة القطعة وإطار التصوير – فاتح: #F2F2F7 | داكن: secondarySystemBackground
    static let gray1 = Color.adaptive(light: UIColor(hex: 0xF2F2F7), dark: .secondarySystemBackground)
    /// الجزء الفاضي من شريط التقدم – فاتح: #E5E5EA | داكن: systemGray5
    /// ⚠️ لا تحط فوقه secondaryText (التباين ~4.2:1 في الفاتح) – استخدم primary.
    static let gray2 = Color.adaptive(light: UIColor(hex: 0xE5E5EA), dark: .systemGray5)
    /// الأسطر الصغيرة تحت العناوين – فاتح: #6C6C70 (HC: #3A3A3C) | داكن: secondaryLabel
    static let secondaryText = Color.adaptive(
        light: UIColor(hex: 0x6C6C70),
        lightHighContrast: UIColor(hex: 0x3A3A3C),
        dark: .secondaryLabel
    )
    /// الخطوط الرفيعة – فاتح: #3C3C43 بشفافية 29% | داكن: separator حق النظام
    static let separator = Color.adaptive(light: UIColor(hex: 0x3C3C43, alpha: 0.29), dark: .separator)

    // MARK: الأزرار والبطاقة الأساسية (خلفيتها primary)
    /// النص والأيقونات فوق primary – فاتح: أبيض | داكن: أسود
    static let onPrimary = Color.adaptive(light: UIColor(hex: 0xFFFFFF), dark: .systemBackground)
    /// النص الثانوي فوق primary – فاتح: أبيض 70% | داكن: أسود 70% (HC: 85%)
    static let onPrimarySecondary = Color.adaptive(
        light: UIColor(white: 1, alpha: 0.7),
        lightHighContrast: UIColor(white: 1, alpha: 0.85),
        dark: UIColor(white: 0, alpha: 0.7),
        darkHighContrast: UIColor(white: 0, alpha: 0.85)
    )

    // MARK: القوائم المجمّعة (List insetGrouped)
    /// خلفية الصفحة – فاتح: #F2F2F7 | داكن: أسود
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    /// البطاقات فوق خلفية الصفحة (أفتح منها في الداكن) – فاتح: أبيض | داكن: #1C1C1E
    static let groupedCard = Color(uiColor: .secondarySystemGroupedBackground)

    // MARK: عينات لون القطعة
    /// حد خفيف حول لون القطعة عشان يبان لو قريب من الخلفية (يقوى مع Increase Contrast)
    static let swatchBorder = Color(uiColor: .separator)

    // MARK: فوق صورة الكاميرا
    // الصورة الحية ممكن تكون فاتحة أو غامقة مهما كان وضع الجوال،
    // فهذي الألوان ثابتة عن قصد: أبيض مع ظل غامق يبان على أي صورة.
    static let cameraOverlay = Color.white
    static let cameraOverlayShadow = Color.black.opacity(0.6)
}

// MARK: - الخطوط (SF Arabic – خط النظام)
enum AppFonts {
    /// 64 عريض – رقم النسبة
    static let percentage = Font.system(size: 64, weight: .bold)
    /// 22 عريض – عناوين البطاقات
    static let title2 = Font.title2.bold()
    /// 17 شبه عريض – الشريط والأزرار ونتيجة الفحص
    static let headline = Font.headline
    /// 17 عادي – عناوين الصفوف والرجوع
    static let body = Font.body
    /// 16 عادي – نص إطار التصوير
    static let callout = Font.callout
    /// 15 عادي – الأسطر الفرعية
    static let subheadline = Font.subheadline
    /// 13 عادي – الملاحظات الصغيرة
    static let footnote = Font.footnote
}

// MARK: - مساعدات
extension Color {
    /// يسوي لون من كود hex مثل 0xF2F2F7
    init(hex: UInt, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    /// لون يتغير حسب وضع الجوال (فاتح/داكن) وحسب Increase Contrast
    static func adaptive(
        light: UIColor,
        lightHighContrast: UIColor? = nil,
        dark: UIColor,
        darkHighContrast: UIColor? = nil
    ) -> Color {
        Color(uiColor: UIColor { traits in
            let highContrast = traits.accessibilityContrast == .high
            let color: UIColor
            if traits.userInterfaceStyle == .dark {
                color = highContrast ? (darkHighContrast ?? dark) : dark
            } else {
                color = highContrast ? (lightHighContrast ?? light) : light
            }
            // ألوان النظام نفسها متغيرة، فنحسبها بنفس الوضع
            return color.resolvedColor(with: traits)
        })
    }
}

extension UIColor {
    /// يسوي UIColor من كود hex مثل 0xF2F2F7
    convenience init(hex: UInt, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}

