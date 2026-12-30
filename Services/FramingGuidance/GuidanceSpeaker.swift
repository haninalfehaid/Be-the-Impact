//  GuidanceSpeaker.swift
//  Services/FramingGuidance – ينطق التوجيه: بـ VoiceOver لو شغّال، وإلا بصوت الجوال

import AVFoundation
import UIKit

@MainActor
final class GuidanceSpeaker {
    private let synthesizer: AVSpeechSynthesizer = {
        let synthesizer = AVSpeechSynthesizer()
        // النظام يدير الصوت بنفسه (يخفض الموسيقى وقت الكلام)،
        // وما نلمس إعدادات صوت التطبيق عشان ما تتأثر الكاميرا وأزرار الصوت
        synthesizer.usesApplicationAudioSession = false
        return synthesizer
    }()

    /// صوت بنفس لغة التطبيق (عربي أو إنجليزي)، لو ما لقينا نخليه الافتراضي
    private let voice = AVSpeechSynthesisVoice(language: Bundle.main.preferredLocalizations.first ?? "en")

    func speak(_ message: String) {
        if UIAccessibility.isVoiceOverRunning {
            UIAccessibility.post(notification: .announcement, argument: message)
        } else {
            // جملة جديدة تقطع القديمة، ما نبي طابور جمل قديمة
            synthesizer.stopSpeaking(at: .immediate)
            let utterance = AVSpeechUtterance(string: message)
            utterance.voice = voice
            synthesizer.speak(utterance)
        }
    }

    /// يوقف الكلام فورًا (وقت التصوير أو الخروج)
    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
