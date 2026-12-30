//  TwoPieceCaptureViewModel.swift
//  ViewModel

import SwiftUI

@MainActor
@Observable
final class TwoPieceCaptureViewModel {
    var currentStep: CaptureStep = .first
    var firstPiece: ClothingPiece?
    var secondPiece: ClothingPiece?

    /// لما تصير true ننتقل لشاشة نتيجة التناسق
    var goToResult = false
    /// عشان ما ينضغط الزر مرتين ورا بعض
    var isCapturing = false

    /// رسالة تطلع للمستخدم لو ما قدرنا نتعرف على القطعة (nil = ما فيه مشكلة)
    var retryMessage: String?

    let camera = CameraService()
    /// التوجيه الصوتي لضبط الجوال قبل التصوير (ما يمنع التصوير أبدًا)
    let guidance = FramingGuidanceViewModel()
    private let classifier = ClothingClassifierService()
    /// نفس مصنف النقشات اللي تستخدمه شاشة القطعة الوحدة
    private let patternClassifier = PatternClassifier()
    let totalSteps = 2

    private static let retryText = String(localized: "Couldn’t recognize the piece. Take the photo again.", comment: "Shown and announced when the clothing type could not be recognized.")

    /// زر التصوير يتعطل لو المستخدم رفض إذن الكاميرا
    var canCapture: Bool { !isCapturing && !camera.permissionDenied }

    /// أزرار الصوت تصوّر بس والكاميرا شغالة وما فيه نتيجة معروضة،
    /// وإلا ترجع لوظيفتها العادية (رفع وخفض الصوت)
    var isHardwareCaptureEnabled: Bool { camera.isRunning && !goToResult }

    // MARK: - الفلاش
    /// وضع الفلاش. ما ينمسح بين القطعة الأولى والثانية
    var flashMode: CameraFlashMode = .auto

    /// زر الفلاش يختفي لو الجهاز ما فيه فلاش
    var isFlashAvailable: Bool { camera.hasFlash }

    /// أيقونة SF Symbol لكل وضع
    var flashSymbolName: String {
        switch flashMode {
        case .auto: "bolt.badge.automatic.fill"
        case .on:   "bolt.fill"
        case .off:  "bolt.slash.fill"
        }
    }

    /// القيمة اللي يقرأها VoiceOver للزر
    var flashModeText: String {
        switch flashMode {
        case .auto: String(localized: "Auto", comment: "VoiceOver value of the flash button when the flash mode is automatic.")
        case .on:   String(localized: "On", comment: "VoiceOver value of the flash button when the flash is always on.")
        case .off:  String(localized: "Off", comment: "VoiceOver value of the flash button when the flash is off.")
        }
    }

    /// يبدّل الوضع: تلقائي ← مفعّل ← مغلق ← تلقائي، ويقرأ الوضع الجديد
    func cycleFlashMode() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on:   flashMode = .off
        case .off:  flashMode = .auto
        }
        announce(flashModeText)
    }

    /// بيانات شاشة نتيجة التناسق، من القطعتين اللي تصوروا
    var matchResult: MatchResult? {
        guard let firstPiece, let secondPiece else { return nil }
        return MatchResult(
            first: MatchPiece(title: CaptureStep.first.placeholder, color: firstPiece.color, details: firstPiece.summary),
            second: MatchPiece(title: CaptureStep.second.placeholder, color: secondPiece.color, details: secondPiece.summary),
            match: Self.match(firstPiece, secondPiece),
            suggestions: Self.suggestions(firstPiece, secondPiece)
        )
    }

    /// تناسق القطعتين (اللون والنقشة) من ColorMatcher. ترجع nil لو لون وحدة منهم غير واضح
    private static func match(_ first: ClothingPiece, _ second: ClothingPiece) -> Match? {
        guard let a = matcherPiece(first), let b = matcherPiece(second) else { return nil }
        return ColorMatcher.match(a, first.pattern, b, second.pattern)
    }

    /// اقتراح لكل قطعة، بس لو التناسق مقبول أو ضعيف
    private static func suggestions(_ first: ClothingPiece, _ second: ClothingPiece) -> [Suggestion] {
        guard let a = matcherPiece(first), let b = matcherPiece(second) else { return [] }
        let match = ColorMatcher.match(a, first.pattern, b, second.pattern)
        guard match == .ok || match == .weak else { return [] }

        let bothPatterned = ColorMatcher.areBothPatterned(first.pattern, second.pattern)
        // بديل القطعة الأولى لازم يناسب الثانية، والعكس
        let pairs = [
            (step: CaptureStep.first, piece: a, other: b),
            (step: CaptureStep.second, piece: b, other: a),
        ]
        return pairs.compactMap { pair in
            guard let colors = ColorMatcher.suggestionText(for: pair.other, excluding: pair.piece.name) else { return nil }
            return Suggestion(
                title: suggestionTitle(pair.step, color: pair.piece.name.localizedName),
                text: suggestionText(pair.step, colors: colors, bothPatterned: bothPatterned)
            )
        }
    }

    private static func suggestionTitle(_ step: CaptureStep, color: String) -> String {
        switch step {
        case .first:  return String(localized: "First Piece (\(color))", comment: "Suggestion title for the first piece. The variable is its color name.")
        case .second: return String(localized: "Second Piece (\(color))", comment: "Suggestion title for the second piece. The variable is its color name.")
        }
    }

    /// جملة كاملة لكل حالة، مو كلمات مركبة على بعض
    private static func suggestionText(_ step: CaptureStep, colors: String, bothPatterned: Bool) -> String {
        if bothPatterned {
            return String(localized: "Swap it for a solid piece in \(colors), because both pieces are patterned.",
                          comment: "Suggestion when both pieces are patterned. The variable is a list of colors, such as 'White, Beige, or Yellow'.")
        }
        switch step {
        case .first:
            return String(localized: "Swap it for \(colors) to go with the second piece.",
                          comment: "Suggestion for the first piece. The variable is a list of colors, such as 'White, Beige, or Yellow'.")
        case .second:
            return String(localized: "Swap it for \(colors) to go with the first piece.",
                          comment: "Suggestion for the second piece. The variable is a list of colors, such as 'White, Beige, or Yellow'.")
        }
    }

    private static func matcherPiece(_ piece: ClothingPiece) -> ColorMatcher.Piece? {
        guard let name = piece.colorName else { return nil }
        let color = piece.color.resolve(in: EnvironmentValues())
        // new add haneen
        // الجينز الأزرق يمشي مع أغلب الألوان، فنرسله للتنسيق باسم "أزرق جينز"
        let matchName = name == .blue && piece.pattern == .denim ? .denimBlue : name
        return ColorMatcher.Piece(name: matchName, red: Double(color.red), green: Double(color.green), blue: Double(color.blue))
    }

    // MARK: - دورة حياة الشاشة
    func onAppear() async {
        await camera.start()
        guidance.start(frames: camera.frameFeed)
    }

    func onDisappear() {
        guidance.stop()
        camera.stop()
    }

    // MARK: - التصوير
    /// يتنادى لما المستخدم يضغط زر التصوير
    func capturePhoto() async {
        guard canCapture else { return }
        // الزر يتعطل طول التحليل، ويرجع يشتغل بعده حتى لو فشل
        isCapturing = true
        // التوجيه يسكت طول التصوير والتحليل، ويرجع بعده (إلا لو انتقلنا لشاشة النتيجة)
        guidance.pause()
        defer {
            isCapturing = false
            if !goToResult { guidance.resume() }
        }

        // إعادة التصوير: نمسح القطعة الحالية بس (نوعها ونقشتها)، والثانية ما تمس الأولى
        clearCurrentPiece()

        // المحاكي ما فيه كاميرا، فنستخدم البيانات التجريبية عشان نقدر نجرب التنقل
        guard camera.isAvailable else {
            store(currentStep == .first ? .sampleFirst : .sampleSecond)
            return
        }

        // على الجوال: لو فشلت الصورة نطلب إعادة التصوير، بدون أي بيانات تجريبية
        guard let image = await camera.capturePhoto(flashMode: flashMode) else {
            showRetry()
            return
        }

        // النوع والنقشة واللون يشتغلون مع بعض على نفس الصورة
        async let typeTask = classifier.classify(image)
        async let patternTask = patternClassifier.classify(image)
        async let colorTask = GarmentColorAnalyzer.analyze(image)
        let (classification, pattern, garmentColor) = await (typeTask, patternTask, colorTask)

        // إعادة التصوير بس لو ما انعرف النوع (Other أو ثقة أقل من 0.6 أو فشل المودل)
        // النقشة لو ما انعرفت تطلع "غير واضحة" ونكمل
        guard let classification, classification.isReliable else {
            showRetry()
            return
        }
        retryMessage = nil

        store(ClothingPiece(
            image: image,
            // قيمة ثابتة، nil = غير واضح
            colorName: garmentColor?.name,
            isColorSure: garmentColor?.isNameSure ?? true,
            color: garmentColor.map { Color(.sRGB, red: $0.red, green: $0.green, blue: $0.blue) } ?? AppColors.gray2,
            pattern: pattern,
            classification: classification
        ))
    }

    /// يحفظ القطعة في خانتها وينتقل للخطوة الجاية
    private func store(_ piece: ClothingPiece) {
        switch currentStep {
        case .first:
            firstPiece = piece
            currentStep = .second
            announce(String(localized: "First piece captured: \(piece.summary). Photograph the second piece.", comment: "VoiceOver announcement after the first piece is photographed. The variable is the piece summary (type, color, pattern)."))

        case .second:
            secondPiece = piece
            announce(String(localized: "Second piece captured: \(piece.summary)", comment: "VoiceOver announcement after the second piece is photographed. The variable is the piece summary (type, color, pattern)."))
            goToResult = true
        }
    }

    /// يمسح القطعة اللي بنصورها الحين بس
    private func clearCurrentPiece() {
        switch currentStep {
        case .first:  firstPiece = nil
        case .second: secondPiece = nil
        }
    }

    private func showRetry() {
        retryMessage = Self.retryText
        announce(Self.retryText)
    }

    /// نرجع لكاميرا القطعة الأولى ونبدأ من جديد
    /// القطع القديمة تنمسح مع كل تصوير، عشان صفحة النتيجة ما تفضى وهي تتسكر
    func reset() {
        currentStep = .first
        retryMessage = nil
        goToResult = false
    }

    /// يقرأ رسالة بصوت VoiceOver عشان المستخدم الكفيف يعرف وش صار
    private func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
