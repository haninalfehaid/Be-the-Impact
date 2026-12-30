import Combine
@preconcurrency import AVFoundation  // مكتبة الكاميرا

@MainActor
final class CameraManager: NSObject, ObservableObject {
    @Published var isRunning = false                       // هل البث شغال؟
    @Published var isDenied = false                        // هل رفض المستخدم الإذن؟
    let session = AVCaptureSession()                       // توصل العدسة بالتطبيق
    private let output = AVCapturePhotoOutput()            // يلتقط الصورة
    private let queue = DispatchQueue(label: "camera.queue") // مسار خلفي
    private var waiting: CheckedContinuation<Data?, Never>? // اللي ينتظر الصورة
    private(set) var hasFlash = false                      // هل العدسة الخلفية فيها فلاش؟
    let frameFeed = VideoFrameFeed()                       // إطارات التوجيه الصوتي (ما تأثر على التصوير)

    func start() async {
        // يطلب الإذن
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            isDenied = true
            return
        }

        // يوصل العدسة ومخرج الصور، أول مرة فقط
        if session.inputs.isEmpty {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input),
                  session.canAddOutput(output) else { return }
            session.beginConfiguration()
            session.sessionPreset = .photo
            session.addInput(input)
            session.addOutput(output)
            // الصورة طولية
            if let connection = output.connection(with: .video),
               connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            // إطارات التوجيه الصوتي. لو فشلت، التصوير يكمل طبيعي بدون توجيه
            frameFeed.attach(to: session)
            session.commitConfiguration()
            hasFlash = device.hasFlash
        }

        // يشغل الكاميرا في الخلفية
        let session = self.session
        await withCheckedContinuation { done in
            queue.async {
                session.startRunning()
                done.resume()
            }
        }
        isRunning = session.isRunning
    }

    func stop() {
        isRunning = false
        finish(nil)
        let session = self.session
        queue.async { session.stopRunning() }
    }

    // يلتقط صورة وينتظرها
    func capture(flashMode: CameraFlashMode = .auto) async -> Data? {
        guard isRunning, waiting == nil,
              output.connection(with: .video)?.isActive == true else { return nil }
        let settings = AVCapturePhotoSettings()
        // نستخدم الوضع بس لو الجهاز يدعمه، عشان ما يطيح التطبيق
        if output.supportedFlashModes.contains(flashMode.avFlashMode) {
            settings.flashMode = flashMode.avFlashMode
        }
        return await withCheckedContinuation { continuation in
            waiting = continuation
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    // يسلم الصورة للي ينتظرها
    private func finish(_ data: Data?) {
        waiting?.resume(returning: data)
        waiting = nil
    }
}

extension CameraManager: AVCapturePhotoCaptureDelegate {
    // Apple تنادي هذي لما تجهز الصورة
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        Task { @MainActor in self.finish(data) }
    }
}
