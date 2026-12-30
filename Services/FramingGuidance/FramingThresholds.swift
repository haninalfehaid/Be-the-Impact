//  FramingThresholds.swift
//  Services/FramingGuidance – كل أرقام التوجيه الصوتي في مكان واحد عشان يسهل تعديلها

import Foundation

nonisolated enum FramingThresholds {

    // MARK: - التحليل
    /// كم ثانية بين كل إطار نحلله (0.5 = إطاران في الثانية تقريبًا)
    static let analysisInterval: TimeInterval = 0.5

    // MARK: - الإضاءة
    /// قيمة السطوع من بيانات الكاميرا (EXIF BrightnessValue). أقل منها = الإضاءة ضعيفة
    /// الغرفة العادية تقريبًا بين 0 و 4، والغرفة المظلمة أقل من -1
    static let minimumExifBrightness: Double = -1.0
    /// متوسط سطوع الصورة من 0 إلى 1. أقل منه = الإضاءة ضعيفة (احتياط لو ما وصلت بيانات EXIF)
    static let minimumMeanLuma: Double = 0.12

    // MARK: - وجود القطعة والمسافة
    /// لو القطعة أصغر من هذي النسبة من الإطار نعتبر ما فيه قطعة
    static let minimumPieceArea: Double = 0.03
    /// أصغر من هذي النسبة = الجوال بعيد، نقول "قرّب"
    static let tooFarArea: Double = 0.25
    /// أكبر من هذي النسبة = الجوال قريب، نقول "أبعد"
    static let tooCloseArea: Double = 0.85

    // MARK: - المكان
    /// كم يبعد مركز القطعة عن مركز الإطار قبل ما نطلب تحريك الجوال (من 0 إلى 0.5)
    static let centerTolerance: Double = 0.15

    // MARK: - الميلان (بالدرجات)
    /// أكثر ميلان مقبول عن الوضع العمودي أو الأفقي
    static let maximumTiltDegrees: Double = 15
    /// نعتبر الجوال انتقل لوضع ثاني لما يقرب منه بهذي الدرجة أو أقل.
    /// بين الوضعين نثبّت آخر وضع عشان ما تتبدل الكلمات بسرعة
    static let modeSwitchDegrees: Double = 35

    // MARK: - النطق
    /// لازم الحالة تثبت هذي المدة قبل ما ننطقها
    static let stableDuration: TimeInterval = 1.0
    /// ما نكرر نفس التوجيه قبل هذي المدة
    static let repeatInterval: TimeInterval = 3.0
    /// بعد التصوير نسكت هذي المدة عشان يُسمع إعلان نتيجة التصوير كامل
    static let resumeQuietPeriod: TimeInterval = 3.0
}
