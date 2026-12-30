//  ScanViewModel.swift
//  ViewModel – منطق شاشة فحص القطعة الوحدة: التصوير، التحليل، والانتقال للنتيجة

import SwiftUI

@MainActor
@Observable
final class ScanViewModel {
    /// حالة الشاشة تحت الكاميرا
    enum Status: Equatable {
        case idle
        case analyzing
        case retry(String)
    }

    var status: Status = .idle
    /// النتيجة الحقيقية اللي تنعرض في ResultView
    private(set) var result: ScanResult?
    /// لما تصير true ننتقل لصفحة النتيجة
    var goToResult = false

    /// نسخة من حالة الكاميرا، لأن CameraManager مو @Observable
    private(set) var isCameraRunning = false
    private(set) var isCameraDenied = false
    /// زر الفلاش يختفي لو الجهاز ما فيه فلاش
    private(set) var isFlashAvailable = false

    let camera = CameraManager()
    /// التوجيه الصوتي لضبط الجوال قبل التصوير (ما يمنع التصوير أبدًا)
    let guidance = FramingGuidanceViewModel()
    private let typeClassifier = ClothingClassifierService()
    private let patternClassifier = PatternClassifier()

    /// عشان ما نشغل الكاميرا مرتين ورا بعض
    private var isStarting = false
    /// false لما يطلع المستخدم من الشاشة، عشان ما ننتقل للنتيجة بعدها
    private var isActive = false

    /// يطلع تحت الكاميرا وقت التحليل
    private static let analyzingStatus = String(localized: "Analyzing…", comment: "Status under the camera while the photo is being analyzed.")
    /// اللي ينطقه VoiceOver لما يبدأ التحليل
    private static let analyzingAnnouncement = String(localized: "Analyzing", comment: "VoiceOver announcement when photo analysis starts.")
    private static let retryTypeText = String(localized: "Couldn’t recognize the piece. Take the photo again.", comment: "Shown and announced when the clothing type could not be recognized.")
    private static let retryPhotoText = String(localized: "Couldn’t take the photo. Take it again.", comment: "Shown and announced when the camera failed to take a photo.")
    /// لون محايد للدائرة لما ما ينعرف اللون
    private static let unclearColorHex: UInt = 0xC7C7CC

    var isAnalyzing: Bool { status == .analyzing }

    /// الزر يتعطل وقت التحليل أو إذا الكاميرا مو شغالة
    var canCapture: Bool { isCameraRunning && !isAnalyzing }

    /// أزرار الصوت تصوّر بس والكاميرا شغالة وما فيه نتيجة معروضة،
    /// وإلا ترجع لوظيفتها العادية (رفع وخفض الصوت)
    var isHardwareCaptureEnabled: Bool { isCameraRunning && !goToResult }

    var statusText: String? {
        switch status {
        case .idle: nil
        case .analyzing: Self.analyzingStatus
        case .retry(let message): message
        }
    }

    // MARK: - الفلاش
    /// وضع الفلاش، الافتراضي تلقائي
    var flashMode: CameraFlashMode = .auto

    /// أيقونة SF Symbol لكل وضع
    var flashSymbolName: String {
        switch flashMode {
        case .auto: "bolt.badge.automatic.fill"
        case .on:   "bolt.fill"
        case .off:  "bolt.slash.fill"
        }
    }

    /// القيمة اللي يقرأها VoiceOver للزر (نفس مفاتيح الترجمة في شاشة القطعتين)
    var flashModeText: String {
        switch flashMode {
        case .auto: String(localized: "Auto", comment: "VoiceOver value of the flash button when the flash mode is automatic.")
        case .on:   String(localized: "On", comment: "VoiceOver value of the flash button when the flash is always on.")
        case .off:  String(localized: "Off", comment: "VoiceOver value of the flash button when the flash is off.")
        }
    }

    /// يبدّل الوضع: تلقائي ← مفعّل ← مغلق ← تلقائي، ويقرأ الوضع الجديد
    func cycleFlashMode() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on:   flashMode = .off
        case .off:  flashMode = .auto
        }
        announce(flashModeText)
    }

    // MARK: - الكاميرا

    func onAppear() async {
        isActive = true
        await startCamera()
    }

    func onDisappear() {
        isActive = false
        stopCamera()
    }

    private func startCamera() async {
        #if !targetEnvironment(simulator)
        guard !isStarting, !isCameraRunning, !goToResult else { return }
        isStarting = true
        await camera.start()
        isStarting = false
        isCameraRunning = camera.isRunning
        isCameraDenied = camera.isDenied
        isFlashAvailable = camera.hasFlash
        // التوجيه يبدأ بس لو الكاميرا اشتغلت، ولو ما اشتغل الشاشة تكمل عادي
        if isCameraRunning, isActive, !goToResult {
            guidance.start(frames: camera.frameFeed)
        }
        #endif
    }

    private func stopCamera() {
        guidance.stop()
        camera.stop()
        isCameraRunning = false
    }

    // MARK: - التصوير والتحليل

    /// يتنادى لما المستخدم يضغط زر التصوير
    func capture() async {
        guard canCapture else { return }
        // التوجيه يسكت طول التصوير والتحليل. لو نجح التصوير يتوقف مع الكاميرا قبل النتيجة،
        // ولو فشل يرجع في showRetry بعد ما تنقال رسالة إعادة التصوير
        guidance.pause()
        status = .analyzing
        announce(Self.analyzingAnnouncement)

        // لو فشلت الصورة نطلب إعادة التصوير
        guard let data = await camera.capture(flashMode: flashMode), let image = UIImage(data: data) else {
            showRetry(Self.retryPhotoText)
            return
        }

        // الثلاث تشتغل مع بعض على نفس الصورة
        async let typeTask = typeClassifier.classify(image)
        async let colorTask = GarmentColorAnalyzer.analyze(image)
        async let patternTask = patternClassifier.classify(data)
        let (type, color, pattern) = await (typeTask, colorTask, patternTask)

        // لو فشل مودل النوع أو ما عرف القطعة، نبقى في الكاميرا
        guard let type, type.isReliable else {
            showRetry(Self.retryTypeText)
            return
        }

        // لو طلع المستخدم من الشاشة وقت التحليل ما ننتقل
        guard isActive else {
            status = .idle
            return
        }

        result = ScanResult(
            // نخزن القيم الثابتة، والترجمة في ResultViewModel للعرض بس
            typeLabel: type.label,
            colorName: color?.name,
            isColorSure: color?.isNameSure ?? true,
            colorHex: color.map(Self.hex) ?? Self.unclearColorHex,
            pattern: pattern,
            // nil = ما قدرنا نحدد لون القطعة
            match: color.flatMap {
                // new add haneen
                // الجينز الأزرق يمشي مع أغلب الألوان، فنرسله للاقتراحات باسم "أزرق جينز"
                let matchName = $0.name == .blue && pattern == .denim ? .denimBlue : $0.name
                return ColorMatcher.suggestionText(for: ColorMatcher.Piece(name: matchName, red: $0.red, green: $0.green, blue: $0.blue))
            }
        )
        // الكاميرا توقف في صفحة النتيجة
        stopCamera()
        goToResult = true
    }

    /// يتنادى لما يرجع المستخدم من صفحة النتيجة بزر "قطعة أخرى"
    func prepareForNewScan() async {
        result = nil
        status = .idle
        guard isActive else { return }
        await startCamera()
    }

    private func showRetry(_ message: String) {
        status = .retry(message)
        announce(message)
        // يرجع التوجيه مع سكوت قصير عشان ما يقاطع الرسالة
        guidance.resume()
    }

    /// VoiceOver بس هو اللي ينطق، عشان ما يتكرر الصوت
    private func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }

    /// يحول اللون من 0...1 إلى رقم hex مثل اللي يستخدمه ScanResult
    private static func hex(_ color: GarmentColorResult) -> UInt {
        func channel(_ value: Double) -> UInt { UInt((min(max(value, 0), 1) * 255).rounded()) }
        return channel(color.red) << 16 | channel(color.green) << 8 | channel(color.blue)
    }
}
