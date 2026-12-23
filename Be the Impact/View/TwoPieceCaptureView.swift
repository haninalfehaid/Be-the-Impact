//  TwoPieceCaptureView.swift
//  View

import SwiftUI

struct TwoPieceCaptureView: View {
    @State private var viewModel = TwoPieceCaptureViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            // MARK: الشريط العلوي (زر الرجوع + العنوان)
            ZStack {
                Text("تناسق قطعتين")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.primary)
                    .accessibilityAddTraits(.isHeader)

                HStack {
                    GlassBackButton(title: "الرئيسية") {
                        dismiss()
                    }
                    Spacer()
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
                CapturedPieceRow(title: "القطعة الأولى", piece: first)
                    .transition(.opacity)
            }

            CameraFrameView(
                placeholder: viewModel.currentStep.placeholder,
                session: viewModel.camera.isRunning ? viewModel.camera.session : nil,
                permissionDenied: viewModel.camera.permissionDenied
            )
            .frame(maxHeight: .infinity)

            CaptureButton(label: viewModel.currentStep.title) {
                Task { await viewModel.capturePhoto() }
            }
            .disabled(!viewModel.canCapture)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(AppColors.background)
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.easeInOut, value: viewModel.currentStep)

        // نخفي شريط النظام لأن عندنا شريطنا الخاص فوق
        .toolbar(.hidden, for: .navigationBar)

        // MARK: الكاميرا والتنقل
        .task { await viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        .navigationDestination(isPresented: $viewModel.goToResult) {
            if let result = viewModel.matchResult {
                MatchResultPage(result: result)
            }
        }
    }
}

#Preview {
    NavigationStack {
        TwoPieceCaptureView()
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.light)
}
