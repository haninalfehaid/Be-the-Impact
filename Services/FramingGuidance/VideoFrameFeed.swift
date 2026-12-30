//  VideoFrameFeed.swift
//  Services/FramingGuidance – يضيف إطارات فيديو للجلسة عشان التوجيه الصوتي، بدون ما يأثر على التصوير.
//  تستخدمه CameraService (مطابقة قطعتين) و CameraManager (مسح قطعة)

@preconcurrency import AVFoundation
import ImageIO
import os

/// يستقبل إطارات الفيديو للتوجيه الصوتي. يتنادى على queue خلفي، مو على الـ main thread
typealias CameraFrameHandler = @Sendable (CMSampleBuffer, CGImagePropertyOrientation) -> Void

@MainActor
final class VideoFrameFeed: NSObject {
    private let videoOutput = AVCaptureVideoDataOutput()
    private let videoQueue = DispatchQueue(label: "camera.video.queue")
    /// حالة الإطارات: يُقرأ من queue الفيديو ويُكتب من الواجهة، فنحميه بقفل
    nonisolated private let frameState = OSAllocatedUnfairLock(initialState: FrameState())

    nonisolated private struct FrameState {
        var handler: CameraFrameHandler?
        var lastFrameTime: CMTime?
        /// اتجاه الإطار اللي نعطيه Vision. .up لو قدرنا نلف الإطار عمودي
        var orientation: CGImagePropertyOrientation = .right
    }

    /// هل قدرنا نضيف إطارات الفيديو. لو false التصوير يشتغل عادي بدون توجيه
    private(set) var isAvailable = false

    /// يضيف إطارات الفيديو للجلسة. ينادى بين beginConfiguration و commitConfiguration.
    /// لو فشل، التصوير يكمل طبيعي بدون توجيه
    func attach(to session: AVCaptureSession) {
        guard !isAvailable, session.canAddOutput(videoOutput) else { return }
        // لو التحليل تأخر نرمي الإطارات القديمة بدل ما تتكدس
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        session.addOutput(videoOutput)
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)

        // نلف إطارات الفيديو بس (مو الصورة ولا المعاينة) عشان تكون عمودية مثل ما يشوفها المستخدم.
        // لو الجهاز ما يدعم اللف، نخبر Vision باتجاه الإطار بدلًا من ذلك
        var orientation = CGImagePropertyOrientation.right
        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
                orientation = .up
            }
            // ما نشغل الإطارات إلا لما يطلبها التوجيه
            connection.isEnabled = false
        }
        let frameOrientation = orientation
        frameState.withLock { $0.orientation = frameOrientation }
        isAvailable = true
    }

    /// يبدأ أو يوقف إرسال الإطارات (nil = يوقف). الإطارات توصل تقريبًا إطارين في الثانية
    func setFrameHandler(_ handler: CameraFrameHandler?) {
        frameState.withLock {
            $0.handler = handler
            $0.lastFrameTime = nil
        }
        guard isAvailable else { return }
        let isEnabled = handler != nil
        videoQueue.async { [videoOutput] in
            videoOutput.connection(with: .video)?.isEnabled = isEnabled
        }
    }
}

// MARK: - استلام إطارات الفيديو (على queue الفيديو)
extension VideoFrameFeed: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        // نختار إطار كل نص ثانية تقريبًا ونتجاهل الباقي
        let delivery: (CameraFrameHandler, CGImagePropertyOrientation)? = frameState.withLock { state in
            guard let handler = state.handler else { return nil }
            if let last = state.lastFrameTime,
               CMTimeGetSeconds(CMTimeSubtract(time, last)) < FramingThresholds.analysisInterval {
                return nil
            }
            state.lastFrameTime = time
            return (handler, state.orientation)
        }
        guard let (handler, orientation) = delivery else { return }
        handler(sampleBuffer, orientation)
    }
}
