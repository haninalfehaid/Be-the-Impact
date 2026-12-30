//  CameraService.swift
//  Services – كل شي يخص الكاميرا: الإذن، التشغيل، والتصوير

// AVCaptureSession مو Sendable رسميًا، لكن أبل توصي بتشغيله على queue خلفي، فنكتم التحذير
@preconcurrency import AVFoundation
import UIKit

/// أوضاع الفلاش اللي يقدر المستخدم يختارها
enum CameraFlashMode {
    case auto, on, off

    /// الوضع المقابل في AVFoundation
    var avFlashMode: AVCaptureDevice.FlashMode {
        switch self {
        case .auto: .auto
        case .on:   .on
        case .off:  .off
        }
    }
}

@MainActor
@Observable
final class CameraService: NSObject {
    /// الجلسة اللي تربط الكاميرا بالمعاينة والتصوير
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")

    /// إطارات الفيديو للتوجيه الصوتي (ما تأثر على التصوير)
    @ObservationIgnored let frameFeed = VideoFrameFeed()

    @ObservationIgnored private var isConfigured = false
    @ObservationIgnored private var photoContinuation: CheckedContinuation<UIImage?, Never>?

    /// هل الكاميرا شغالة الحين
    var isRunning = false
    /// هل المستخدم رفض إذن الكاميرا
    var permissionDenied = false
    /// هل الكاميرا الخلفية فيها فلاش (false في المحاكي أو الأجهزة اللي ما فيها فلاش)
    var hasFlash = false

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
    func capturePhoto(flashMode: CameraFlashMode = .auto) async -> UIImage? {
        guard isRunning, photoContinuation == nil else { return nil }
        // لازم إعدادات جديدة لكل صورة، أبل ما تسمح نعيد استخدامها
        let settings = AVCapturePhotoSettings()
        // نستخدم الوضع بس لو الجهاز يدعمه، وإلا يبقى الافتراضي (بدون فلاش) عشان ما يطيح التطبيق
        if photoOutput.supportedFlashModes.contains(flashMode.avFlashMode) {
            settings.flashMode = flashMode.avFlashMode
        }
        return await withCheckedContinuation { continuation in
            photoContinuation = continuation
            photoOutput.capturePhoto(with: settings, delegate: self)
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
        // إطارات التوجيه الصوتي. لو فشلت، التصوير يكمل طبيعي بدون توجيه
        frameFeed.attach(to: session)
        session.commitConfiguration()
        hasFlash = device.hasFlash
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
