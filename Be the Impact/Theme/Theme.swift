//  Theme.swift
//  الألوان والخطوط من الستايل قايد – استخدميها بدل ما تكتبين الألوان يدوياً

import SwiftUI

// MARK: - الألوان
enum AppColors {
    /// أسود #000000 – النصوص، الأيقونات، الزر الأساسي
    static let primary = Color(hex: 0x000000)
    /// أبيض #FFFFFF – خلفية الشاشات وقوائم النتائج
    static let background = Color(hex: 0xFFFFFF)
    /// رمادي ١ (فاتح) #F2F2F7 – بطاقة التناسق، إطار التصوير
    static let gray1 = Color(hex: 0xF2F2F7)
    /// رمادي ٢ (أغمق شوي) #E5E5EA – الجزء الفاضي من شريط التقدم
    static let gray2 = Color(hex: 0xE5E5EA)
    /// نص ثانوي #6C6C70 – الأسطر الصغيرة تحت العناوين
    static let secondaryText = Color(hex: 0x6C6C70)
    /// فاصل #3C3C43 بشفافية 29% – الخطوط الرفيعة بين الصفوف
    static let separator = Color(hex: 0x3C3C43, opacity: 0.29)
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
}

extension Int {
    /// يحول الرقم لأرقام عربية: 1 ← ١
    var arabicDigits: String {
        formatted(.number.locale(Locale(identifier: "ar@numbers=arab")))
    }
}
