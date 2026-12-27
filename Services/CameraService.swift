//  CameraService.swift
//  Services – كل شي يخص الكاميرا: الإذن، التشغيل، والتصوير

// AVCaptureSession مو Sendable رسميًا، لكن أبل توصي بتشغيله على queue خلفي، فنكتم التحذير
@preconcurrency import AVFoundation
import UIKit

@MainActor
@Observable
final class CameraService: NSObject {
    /// الجلسة اللي تربط الكاميرا بالمعاينة والتصوير
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")

    @ObservationIgnored private var isConfigured = false
    @ObservationIgnored private var photoContinuation: CheckedContinuation<UIImage?, Never>?

    /// هل الكاميرا شغالة الحين
    var isRunning = false
    /// هل المستخدم رفض إذن الكاميرا
    var permissionDenied = false

    /// المحاكي ما فيه كاميرا، فترجع false
    var isAvailable: Bool { AVCaptureDevice.default(for: .video) != nil }

    /// يطلب الإذن (أول مرة يطلع تنبيه أبل) وبعدها يشغل الكاميرا
    func start() async {
        guard isAvailable else { return }

        // أول مرة: يطلع تنبيه أبل يطلب الإذن
        // المرات الجاية: يرجع الجواب المحفوظ بدون ما يسأل
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        guard granted else {
            permissionDenied = true
            return
        }
        permissionDenied = false

        configureIfNeeded()
        guard !isRunning else { return }

        // تشغيل الكاميرا ياخذ وقت، فنشغلها بعيد عن الواجهة عشان ما تعلق
        sessionQueue.async { [session] in
            session.startRunning()
        }
        isRunning = true
    }

    /// يطفي الكاميرا (لما نطلع من الشاشة)
    func stop() {
        guard isRunning else { return }
        sessionQueue.async { [session] in
            session.stopRunning()
        }
        isRunning = false
    }

    /// يلتقط صورة ويرجعها. لو الكاميرا مو شغالة يرجع nil
    func capturePhoto() async -> UIImage? {
        guard isRunning, photoContinuation == nil else { return nil }
        return await withCheckedContinuation { continuation in
            photoContinuation = continuation
            photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }

    /// يجهز الكاميرا الخلفية مرة وحدة بس
    private func configureIfNeeded() {
        guard !isConfigured,
              let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device)
        else { return }

        session.beginConfiguration()
        session.sessionPreset = .photo
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        session.commitConfiguration()
        isConfigured = true
    }
}

// MARK: - استلام الصورة بعد التصوير
extension CameraService: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let data = photo.fileDataRepresentation()
        Task { @MainActor in
            let image = data.flatMap { UIImage(data: $0) }
            self.photoContinuation?.resume(returning: image)
            self.photoContinuation = nil
        }
    }
}
