//  PreviewLanguage.swift
//  Views/Components – للـ Preview بس: يعرض الشاشة بلغة معينة واتجاهها

import SwiftUI

extension View {
    /// يعرض الـ Preview بلغة معينة (مثل "ar" أو "en") مع اتجاهها الصحيح.
    /// في التطبيق نفسه اللغة والاتجاه يجون من لغة الجوال تلقائياً.
    func previewLanguage(_ identifier: String) -> some View {
        let language = Locale.Language(identifier: identifier)
        return self
            .environment(\.locale, Locale(identifier: identifier))
            .environment(\.layoutDirection,
                         language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
    }
}
