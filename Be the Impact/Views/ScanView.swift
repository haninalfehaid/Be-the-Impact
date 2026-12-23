import SwiftUI
@preconcurrency import AVFoundation

struct ScanView: View {
    @StateObject private var camera = CameraManager()
    @State private var isBusy = false                   // هل فيه تحليل شغال؟
    @State private var resultText = ""                  // النتيجة
    @State private var speaker = AVSpeechSynthesizer()  // الناطق

    var body: some View {
        VStack(spacing: 24) {
            cameraCard

            if !resultText.isEmpty {
                Text(resultText)
                    .font(.title2.bold())
                    .foregroundStyle(Color("AppBlack"))
                    .multilineTextAlignment(.center)
            }

            shutterButton
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .background(Color("AppWhite"))
        .navigationTitle("فحص قطعة")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            #if !targetEnvironment(simulator)
            await camera.start()
            #endif
        }
        .onDisappear { camera.stop() }
    }

    // MARK: - الخطوات

    // يجيب الصورة، ثم يحللها، ثم ينطق النتيجة
    private func analyze(_ getImage: () async -> Data?) async {
        guard !isBusy else { return }
        isBusy = true
        resultText = "جاري التحليل…"
        if let data = await getImage() {
            resultText = await PatternClassifier.classify(data)
        } else {
            resultText = "ما قدرت آخذ الصورة، حاول مرة ثانية"
        }
        isBusy = false
        say(resultText)
    }

    private func say(_ text: String) {
        if UIAccessibility.isVoiceOverRunning {
            // VoiceOver هو اللي ينطق
            UIAccessibility.post(notification: .announcement, argument: text)
        } else {
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
            speaker.speak(utterance)
        }
    }

    // MARK: - إطار الكاميرا

    private var cameraCard: some View {
        ZStack {
            Color("AppGray")

            if camera.isRunning {
                ScanCameraPreview(session: camera.session)
                    .accessibilityHidden(true)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "camera")
                        .font(.largeTitle)
                        .accessibilityHidden(true)
                    Text(camera.isDenied ? "فعّل إذن الكاميرا من الإعدادات" : "ضع القطعة وحدها داخل الإطار")
                        .font(.callout)
                }
                .foregroundStyle(Color("AppBlack").opacity(0.7))
            }

            ScanCornerBrackets()
                .stroke(Color(camera.isRunning ? "AppWhite" : "AppBlack"), lineWidth: 4)
                .padding(24)
                .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28))
    }

    // MARK: - زر التصوير

    private var shutterButton: some View {
        Button {
            Task { await analyze { await camera.capture() } }
        } label: {
            ZStack {
                Circle().strokeBorder(Color("AppBlack"), lineWidth: 4)
                Circle().fill(Color("AppBlack")).padding(8)
            }
            .frame(width: 80, height: 80)
        }
        .buttonStyle(.plain)
        .disabled(!camera.isRunning || isBusy)
        .opacity(camera.isRunning && !isBusy ? 1 : 0.4)
        .accessibilityLabel("تصوير القطعة")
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

#Preview {
    NavigationStack { ScanView() }
        .environment(\.layoutDirection, .rightToLeft)
}
