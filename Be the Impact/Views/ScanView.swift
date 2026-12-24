import SwiftUI

struct ScanView: View {
    /// يرجع للرئيسية من صفحة النتيجة
    let onHome: () -> Void

    @State private var viewModel = ScanViewModel()

    var body: some View {
        VStack(spacing: 24) {
            cameraCard

            // حالة التحليل أو طلب إعادة التصوير بس، النتيجة تنعرض في ResultView
            if let statusText = viewModel.statusText {
                Text(statusText)
                    .font(.title3.bold())
                    .foregroundStyle(AppColors.primary)
                    .multilineTextAlignment(.center)
            }

            shutterButton
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .background(AppColors.background)
        .navigationTitle(Text("Scan a Piece", comment: "Home card title. Opens the camera to scan one clothing piece."))
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        .navigationDestination(isPresented: $viewModel.goToResult) {
            if let result = viewModel.result {
                ResultView(viewModel: ResultViewModel(result: result), onHome: onHome)
            }
        }
        // زر "قطعة أخرى" يرجع هنا، فنجهز الكاميرا لتصوير جديد
        .onChange(of: viewModel.goToResult) { _, isShowing in
            if !isShowing {
                Task { await viewModel.prepareForNewScan() }
            }
        }
    }

    // MARK: - إطار الكاميرا

    private var cameraCard: some View {
        ZStack {
            AppColors.gray1

            if viewModel.isCameraRunning {
                ScanCameraPreview(session: viewModel.camera.session)
                    .accessibilityHidden(true)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "camera")
                        .font(.largeTitle)
                        .accessibilityHidden(true)
                    Text(viewModel.isCameraDenied
                         ? LocalizedStringResource("Turn on camera access in Settings", comment: "Shown in the camera frame when camera permission is denied.")
                         : LocalizedStringResource("Place the piece alone inside the frame", comment: "Shown in the camera frame before the camera starts."))
                        .font(.callout)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(AppColors.primary.opacity(0.7))
            }

            // فوق الصورة الحية: أبيض مع ظل غامق يبان مهما كانت الصورة أو الوضع
            ScanCornerBrackets()
                .stroke(viewModel.isCameraRunning ? AppColors.cameraOverlay : AppColors.primary, lineWidth: 4)
                .shadow(color: viewModel.isCameraRunning ? AppColors.cameraOverlayShadow : .clear, radius: 2)
                .padding(24)
                .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28))
    }

    // MARK: - زر التصوير

    private var shutterButton: some View {
        Button {
            Task { await viewModel.capture() }
        } label: {
            ZStack {
                Circle().strokeBorder(AppColors.primary, lineWidth: 4)
                Circle().fill(AppColors.primary).padding(8)
            }
            .frame(width: 80, height: 80)
        }
        .buttonStyle(.plain)
        // يتعطل وقت التحليل عشان ما يصور مرتين
        .disabled(!viewModel.canCapture)
        .opacity(viewModel.canCapture ? 1 : 0.4)
        .accessibilityLabel(Text("Photograph the Piece", comment: "VoiceOver label for the shutter button on the single-piece scan screen."))
    }
}

// يرسم زوايا الإطار الأربع
struct ScanCornerBrackets: Shape {
    func path(in rect: CGRect) -> Path {
        let l: CGFloat = 36
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + l))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + l, y: rect.minY))
        p.move(to: CGPoint(x: rect.maxX - l, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + l))
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - l))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - l, y: rect.maxY))
        p.move(to: CGPoint(x: rect.minX + l, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - l))
        return p
    }
}

#Preview("Light") {
    NavigationStack { ScanView(onHome: {}) }
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationStack { ScanView(onHome: {}) }
        .preferredColorScheme(.dark)
}

#Preview("Arabic") {
    NavigationStack { ScanView(onHome: {}) }
        .previewLanguage("ar")
}

#Preview("English") {
    NavigationStack { ScanView(onHome: {}) }
        .previewLanguage("en")
}
