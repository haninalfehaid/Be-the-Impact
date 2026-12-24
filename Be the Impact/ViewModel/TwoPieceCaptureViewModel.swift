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
    private let classifier = ClothingClassifierService()
    /// نفس مصنف النقشات اللي تستخدمه شاشة القطعة الوحدة
    private let patternClassifier = PatternClassifier()
    let totalSteps = 2

    private static let retryText = String(localized: "Couldn’t recognize the piece. Take the photo again.", comment: "Shown and announced when the clothing type could not be recognized.")

    /// زر التصوير يتعطل لو المستخدم رفض إذن الكاميرا
    var canCapture: Bool { !isCapturing && !camera.permissionDenied }

    /// بيانات شاشة نتيجة التناسق، من القطعتين اللي تصوروا
    var matchResult: MatchResult? {
        guard let firstPiece, let secondPiece else { return nil }
        return MatchResult(
            first: MatchPiece(title: CaptureStep.first.placeholder, color: firstPiece.color, details: firstPiece.summary),
            second: MatchPiece(title: CaptureStep.second.placeholder, color: secondPiece.color, details: secondPiece.summary),
            // TODO: النسبة والاقتراحات مؤقتة لين يجهز حساب التناسق
            percent: 0,
            rating: String(localized: "Score not calculated yet", comment: "Temporary rating on the match result screen until scoring is implemented."),
            suggestions: []
        )
    }

    // MARK: - دورة حياة الشاشة
    func onAppear() async {
        await camera.start()
    }

    func onDisappear() {
        camera.stop()
    }

    // MARK: - التصوير
    /// يتنادى لما المستخدم يضغط زر التصوير
    func capturePhoto() async {
        guard canCapture else { return }
        // الزر يتعطل طول التحليل، ويرجع يشتغل بعده حتى لو فشل
        isCapturing = true
        defer { isCapturing = false }

        // إعادة التصوير: نمسح القطعة الحالية بس (نوعها ونقشتها)، والثانية ما تمس الأولى
        clearCurrentPiece()

        // المحاكي ما فيه كاميرا، فنستخدم البيانات التجريبية عشان نقدر نجرب التنقل
        guard camera.isAvailable else {
            store(currentStep == .first ? .sampleFirst : .sampleSecond)
            return
        }

        // على الجوال: لو فشلت الصورة نطلب إعادة التصوير، بدون أي بيانات تجريبية
        guard let image = await camera.capturePhoto() else {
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

    /// نبدأ من جديد
    func reset() {
        currentStep = .first
        firstPiece = nil
        secondPiece = nil
        retryMessage = nil
        goToResult = false
    }

    /// يقرأ رسالة بصوت VoiceOver عشان المستخدم الكفيف يعرف وش صار
    private func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
