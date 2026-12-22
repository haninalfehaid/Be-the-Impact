import Combine                       // عشان الصفحة تتحدث لحالها
@preconcurrency import AVFoundation  // مكتبة الكاميرا

@MainActor
final class CameraManager: ObservableObject {
    // هل الكاميرا شغالة؟ الصفحة تراقبه
    @Published var isRunning = false
    // الجلسة: توصل العدسة بالتطبيق
    let session = AVCaptureSession()
    // مسار خلفي عشان الشاشة ما تعلّق
    private let queue = DispatchQueue(label: "camera.queue")

    func start() async {
        // يطلب الإذن، وإذا رفض نوقف
        guard await AVCaptureDevice.requestAccess(for: .video) else { return }

        // نوصل العدسة أول مرة فقط
        if session.inputs.isEmpty {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else { return }
            session.addInput(input)
        }

        // نشغلها في الخلفية وننتظرها
        let session = self.session
        await withCheckedContinuation { done in
            queue.async {
                session.startRunning()
                done.resume()
            }
        }
        isRunning = session.isRunning
    }

    // نوقفها لما نطلع من الصفحة
    func stop() {
        isRunning = false
        let session = self.session
        queue.async { session.stopRunning() }
    }
}
