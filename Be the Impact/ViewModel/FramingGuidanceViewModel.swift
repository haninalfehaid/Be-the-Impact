//  FramingGuidanceViewModel.swift
//  ViewModel – التوجيه الصوتي المباشر: يجمع تحليل الإطار والميلان ويقرر وش ينقال ومتى.
//  التوجيه مساعدة بس: ما يمنع التصوير أبدًا

import SwiftUI

@MainActor
@Observable
final class FramingGuidanceViewModel {
    /// زر تشغيل وإيقاف التوجيه. ينحفظ بين المرات
    var isEnabled: Bool = UserDefaults.standard.object(forKey: FramingGuidanceViewModel.enabledKey) as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            updateRunning()
        }
    }

    /// التوجيه المكتوب على الشاشة (nil = ما نعرض شي)
    private(set) var currentMessage: String?

    /// يزيد كل مرة يصير الوضع مناسب، والشاشة تهتز اهتزاز خفيف
    private(set) var readyFeedbackTrigger = 0

    /// هل التوجيه متاح على هذا الجهاز (المحاكي ما فيه كاميرا)
    private(set) var isAvailable = false

    @ObservationIgnored private static let enabledKey = "framingGuidanceEnabled"
    @ObservationIgnored private let tilt = TiltMonitor()
    @ObservationIgnored private let speaker = GuidanceSpeaker()
    /// إطارات الكاميرا (من CameraService أو CameraManager)
    @ObservationIgnored private weak var frames: VideoFrameFeed?

    // حالة التشغيل
    @ObservationIgnored private var isStarted = false
    @ObservationIgnored private var isPaused = false
    @ObservationIgnored private var isRunning = false
    /// يزيد مع كل تشغيل/إيقاف عشان نتجاهل نتائج وصلت متأخرة من تشغيل قديم
    @ObservationIgnored private var generation = 0
    /// بعد التصوير نسكت شوي عشان ما نقاطع إعلان نتيجة التصوير
    @ObservationIgnored private var quietUntil: ContinuousClock.Instant?

    // حالة النطق
    @ObservationIgnored private var candidate: FramingGuidance?
    @ObservationIgnored private var candidateSince: ContinuousClock.Instant?
    @ObservationIgnored private var lastSpoken: FramingGuidance?
    @ObservationIgnored private var lastSpokenAt: ContinuousClock.Instant?

    // MARK: - التحكم

    /// يبدأ لما تفتح الشاشة (بعد تشغيل الكاميرا)
    func start(frames: VideoFrameFeed) {
        self.frames = frames
        isAvailable = frames.isAvailable
        isStarted = true
        isPaused = false
        updateRunning()
    }

    /// يوقف كل شي لما نطلع من الشاشة
    func stop() {
        isStarted = false
        updateRunning()
    }

    /// يوقف مؤقتًا وقت التصوير والتحليل
    func pause() {
        isPaused = true
        updateRunning()
    }

    /// يرجع بعد التصوير، مع سكوت قصير عشان يُسمع إعلان النتيجة
    func resume() {
        isPaused = false
        quietUntil = .now + .seconds(FramingThresholds.resumeQuietPeriod)
        updateRunning()
    }

    // MARK: - التشغيل الداخلي

    private func updateRunning() {
        let shouldRun = isStarted && !isPaused && isEnabled && isAvailable
        guard shouldRun != isRunning else { return }
        isRunning = shouldRun
        generation += 1
        resetSpeechState()

        if shouldRun {
            tilt.start()
            frames?.setFrameHandler(Self.makeFrameHandler(for: self, generation: generation))
        } else {
            frames?.setFrameHandler(nil)
            tilt.stop()
            speaker.stop()
            quietUntil = nil
        }
    }

    /// التحليل يصير على queue الفيديو، وبس النتيجة الصغيرة ترجع للـ main thread
    private nonisolated static func makeFrameHandler(for viewModel: FramingGuidanceViewModel,
                                                     generation: Int) -> CameraFrameHandler {
        { [weak viewModel] sampleBuffer, orientation in
            guard let frame = FrameAnalyzer.analyze(sampleBuffer, orientation: orientation) else { return }
            Task { @MainActor [weak viewModel] in
                viewModel?.handle(frame, generation: generation)
            }
        }
    }

    private func handle(_ frame: FrameObservation, generation: Int) {
        guard isRunning, generation == self.generation else { return }
        let now = ContinuousClock.now
        if let quietUntil, now < quietUntil { return }

        let guidance = FramingGuidance.decide(frame: frame, tilt: tilt.currentReading())

        // لازم نفس التوجيه يثبت ثانية تقريبًا قبل ما نعرضه وننطقه
        guard guidance == candidate, let since = candidateSince else {
            candidate = guidance
            candidateSince = now
            return
        }
        guard now - since >= .seconds(FramingThresholds.stableDuration) else { return }

        currentMessage = guidance.message

        if guidance == .ready {
            // "صوّر الآن" مرة وحدة لين يتغير الوضع
            guard lastSpoken != .ready else { return }
            readyFeedbackTrigger += 1
        } else if guidance == lastSpoken, let lastSpokenAt,
                  now - lastSpokenAt < .seconds(FramingThresholds.repeatInterval) {
            return  // ما نكرر نفس الجملة قبل 3 ثواني
        }

        speaker.speak(guidance.message)
        lastSpoken = guidance
        lastSpokenAt = now
    }

    private func resetSpeechState() {
        currentMessage = nil
        candidate = nil
        candidateSince = nil
        lastSpoken = nil
        lastSpokenAt = nil
    }
}
