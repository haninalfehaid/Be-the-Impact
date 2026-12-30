//  TwoPieceCaptureView.swift
//  View

import SwiftUI
import AVKit  // لأزرار التصوير الجانبية (onCameraCaptureEvent)

struct TwoPieceCaptureView: View {
    @State private var viewModel = TwoPieceCaptureViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            // MARK: الشريط العلوي (زر الرجوع + العنوان)
            ZStack {
                Text("Match Two Pieces", comment: "Home card title. Opens the camera to check how well two clothing pieces match.")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.primary)
                    .accessibilityAddTraits(.isHeader)

                HStack {
                    GlassBackButton(accessibilityText: LocalizedStringResource("Back to Home", comment: "VoiceOver label for the back button that returns to the home screen.")) {
                        dismiss()
                    }
                    Spacer()

                    // زر تشغيل وإيقاف التوجيه الصوتي، يطلع بس لو التوجيه متاح على الجهاز
                    if viewModel.guidance.isAvailable {
                        FramingGuidanceToggle(guidance: viewModel.guidance)
                    }

                    // زر الفلاش يطلع بس لو الجهاز فيه فلاش
                    if viewModel.isFlashAvailable {
                        Button {
                            viewModel.cycleFlashMode()
                        } label: {
                            Image(systemName: viewModel.flashSymbolName)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 44, height: 44)
                                .glassBackground(in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Flash", comment: "VoiceOver label for the flash mode button on the camera screen."))
                        .accessibilityValue(viewModel.flashModeText)
                        .accessibilityHint(Text("Changes the flash mode", comment: "VoiceOver hint for the flash button. Tapping it cycles between auto, on, and off."))
                    }
                }
            }

            StepProgressView(
                currentStep: viewModel.currentStep.rawValue,
                totalSteps: viewModel.totalSteps
            )

            Text(viewModel.currentStep.title)
                .font(AppFonts.title2)
                .foregroundStyle(AppColors.primary)
                .accessibilityAddTraits(.isHeader)

            // تطلع بس لو المودل ما قدر يتعرف على القطعة (VoiceOver يعلنها من الـ ViewModel)
            if let message = viewModel.retryMessage {
                Text(message)
                    .font(AppFonts.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
                    .transition(.opacity)
            }

            // بطاقة القطعة الأولى تطلع بس في الخطوة الثانية
            if viewModel.currentStep == .second, let first = viewModel.firstPiece {
                CapturedPieceRow(step: .first, piece: first)
                    .transition(.opacity)
            }

            CameraFrameView(
                placeholder: viewModel.currentStep.placeholder,
                hint: viewModel.currentStep.frameHint,
                session: viewModel.camera.isRunning ? viewModel.camera.session : nil,
                permissionDenied: viewModel.camera.permissionDenied
            )
            .frame(maxHeight: .infinity)
            // التوجيه مكتوب بخط كبير فوق الكاميرا، مع اهتزاز خفيف لما يصير الوضع مناسب
            .framingGuidanceOverlay(viewModel.guidance)

            CaptureButton(label: viewModel.currentStep.title) {
                Task { await viewModel.capturePhoto() }
            }
            .disabled(!viewModel.canCapture)
            .accessibilityHint(Text("You can also take the photo with a volume button", comment: "VoiceOver hint for the shutter button. Pressing the side volume up or down button also takes the photo."))
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(AppColors.background)
        .animation(.easeInOut, value: viewModel.currentStep)

        // نخفي شريط النظام لأن عندنا شريطنا الخاص فوق
        .toolbar(.hidden, for: .navigationBar)

        // MARK: الكاميرا والتنقل
        .task { await viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        // أزرار الصوت (رفع أو خفض) تصوّر مثل زر الشاشة، صورة وحدة لما يرفع المستخدم إصبعه
        .onCameraCaptureEvent(isEnabled: viewModel.isHardwareCaptureEnabled) { event in
            guard event.phase == .ended, viewModel.canCapture else { return }
            Task { await viewModel.capturePhoto() }
        }
        .navigationDestination(isPresented: $viewModel.goToResult) {
            if let result = viewModel.matchResult {
                MatchResultPage(result: result, onNewPieces: viewModel.reset)
            }
        }
    }
}

#Preview("Light") {
    NavigationStack {
        TwoPieceCaptureView()
    }
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationStack {
        TwoPieceCaptureView()
    }
    .preferredColorScheme(.dark)
}

#Preview("Arabic") {
    NavigationStack {
        TwoPieceCaptureView()
    }
    .previewLanguage("ar")
}

#Preview("English") {
    NavigationStack {
        TwoPieceCaptureView()
    }
    .previewLanguage("en")
}
