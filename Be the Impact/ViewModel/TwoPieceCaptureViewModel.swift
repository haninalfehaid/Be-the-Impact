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

    let camera = CameraService()
    let totalSteps = 2

    /// زر التصوير يتعطل لو المستخدم رفض إذن الكاميرا
    var canCapture: Bool { !isCapturing && !camera.permissionDenied }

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

        switch currentStep {
        case .first:
            // TODO: لاحقاً الـ AI يطلع اللون والنقشة من الصورة بدل البيانات التجريبية
            var piece = ClothingPiece.sampleFirst
            piece.image = image
            firstPiece = piece
            currentStep = .second
            announce("تم تصوير القطعة الأولى: \(piece.summary). صوّر القطعة الثانية")

        case .second:
            var piece = ClothingPiece.sampleSecond
            piece.image = image
            secondPiece = piece
            goToResult = true
        }
    }

    /// نبدأ من جديد
    func reset() {
        currentStep = .first
        firstPiece = nil
        secondPiece = nil
        goToResult = false
    }

    /// يقرأ رسالة بصوت VoiceOver عشان المستخدم الكفيف يعرف وش صار
    private func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
