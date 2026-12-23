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
    let totalSteps = 2

    private static let retryText = "ما قدرت أتعرف على القطعة، صورها مرة ثانية"

    /// زر التصوير يتعطل لو المستخدم رفض إذن الكاميرا
    var canCapture: Bool { !isCapturing && !camera.permissionDenied }

    /// بيانات شاشة نتيجة التناسق، من القطعتين اللي تصوروا
    var matchResult: MatchResult? {
        guard let firstPiece, let secondPiece else { return nil }
        return MatchResult(
            first: MatchPiece(title: "القطعة الأولى", color: firstPiece.color, details: firstPiece.summary),
            second: MatchPiece(title: "القطعة الثانية", color: secondPiece.color, details: secondPiece.summary),
            // TODO: النسبة والاقتراحات مؤقتة لين يجهز حساب التناسق
            percent: 0,
            rating: "النسبة لم تُحسب بعد",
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
        isCapturing = true
        defer { isCapturing = false }

        // على الجوال: صورة حقيقية. على المحاكي: nil لأنه ما فيه كاميرا
        let image = await camera.capturePhoto()

        // المودل يعرف نوع القطعة من نفس الصورة
        var classification: ClothingClassification?
        if let image {
            classification = await classifier.classify(image)
        }

        // على الجوال: لو النتيجة Other أو الثقة أقل من 0.6 (أو فشل التصوير) نطلب إعادة التصوير
        // على المحاكي ما فيه كاميرا، فنكمل بدون نوع عشان نقدر نجرب التنقل
        if camera.isAvailable, classification?.isReliable != true {
            retryMessage = Self.retryText
            announce(Self.retryText)
            return
        }
        retryMessage = nil

        // لون القطعة من نفس الصورة
        var garmentColor: GarmentColorResult?
        if let image {
            garmentColor = await GarmentColorAnalyzer.analyze(image)
        }

        switch currentStep {
        case .first:
            // TODO: لاحقاً الـ AI يطلع النقشة من الصورة بدل البيانات التجريبية
            var piece = ClothingPiece.sampleFirst
            piece.image = image
            piece.classification = classification
            applyColor(garmentColor, to: &piece)
            firstPiece = piece
            currentStep = .second
            announce("تم تصوير القطعة الأولى: \(piece.summary). صوّر القطعة الثانية")

        case .second:
            var piece = ClothingPiece.sampleSecond
            piece.image = image
            piece.classification = classification
            applyColor(garmentColor, to: &piece)
            secondPiece = piece
            announce("تم تصوير القطعة الثانية: \(piece.summary)")
            goToResult = true
        }
    }

    /// يحط اللون الحقيقي بدل التجريبي. بدون صورة (المحاكي) نخلي البيانات التجريبية
    private func applyColor(_ result: GarmentColorResult?, to piece: inout ClothingPiece) {
        guard piece.image != nil else { return }
        if let result {
            piece.colorName = result.name
            piece.color = Color(.sRGB, red: result.red, green: result.green, blue: result.blue)
        } else {
            piece.colorName = "لون غير معروف"
            piece.color = AppColors.gray2
        }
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
