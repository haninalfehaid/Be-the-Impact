//  TiltMonitor.swift
//  Services/FramingGuidance – يعرف كيف المستخدم ماسك الجوال باستخدام Core Motion

import CoreMotion
import Foundation

/// طريقتين مقبولة لمسك الجوال
nonisolated enum PhoneHoldMode: Sendable {
    /// الجوال واقف (قطعة معلّقة قدامه)
    case upright
    /// الجوال نايم والشاشة لفوق (فوق قطعة على السرير)
    case flat
}

/// قراءة الميلان الحالية
nonisolated struct TiltReading: Sendable {
    let mode: PhoneHoldMode
    /// كم درجة بعيد الجوال عن الوضع المثالي للوضع الحالي
    let deviationDegrees: Double

    var isTilted: Bool { deviationDegrees > FramingThresholds.maximumTiltDegrees }
}

@MainActor
final class TiltMonitor {
    private let motion = CMMotionManager()
    /// آخر وضع ثبتنا عليه. ما يتغير إلا لما يقرب الجوال بوضوح من الوضع الثاني
    private var mode: PhoneHoldMode?

    /// قراءة الجاذبية ما تحتاج إذن من المستخدم
    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 0.1
        // بدون handler: نقرأ آخر قيمة لما نحتاجها (مع كل إطار)
        motion.startDeviceMotionUpdates()
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        mode = nil
    }

    /// آخر قراءة، أو nil لو الجهاز ما يدعم الحساسات (مثل المحاكي)
    func currentReading() -> TiltReading? {
        guard let gravity = motion.deviceMotion?.gravity else { return nil }

        // اتجاهات الجوال: x لليمين، y لأعلى الجوال، z طالع من الشاشة.
        // واقف: الجاذبية تقريبًا (0, -1, 0). نايم والشاشة لفوق: تقريبًا (0, 0, -1)
        let uprightDeviation = Self.degrees(acos(Self.clamp(-gravity.y)))
        let flatDeviation = Self.degrees(acos(Self.clamp(-gravity.z)))

        let switchLimit = FramingThresholds.modeSwitchDegrees
        switch mode {
        case nil:
            mode = uprightDeviation <= flatDeviation ? .upright : .flat
        case .upright where flatDeviation < switchLimit:
            mode = .flat
        case .flat where uprightDeviation < switchLimit:
            mode = .upright
        default:
            break  // بين الوضعين: نبقى على آخر وضع
        }

        let current = mode ?? .upright
        return TiltReading(mode: current,
                           deviationDegrees: current == .upright ? uprightDeviation : flatDeviation)
    }

    private static func clamp(_ value: Double) -> Double { min(max(value, -1), 1) }
    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}
