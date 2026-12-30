//  FramingGuidanceComponents.swift
//  Views/Components – عناصر التوجيه الصوتي المشتركة بين شاشة مطابقة قطعتين وشاشة مسح قطعة

import SwiftUI

// MARK: - زر السماعة (تشغيل وإيقاف التوجيه الصوتي)
struct FramingGuidanceToggle: View {
    @Bindable var guidance: FramingGuidanceViewModel

    var body: some View {
        Toggle(isOn: $guidance.isEnabled) {
            Image(systemName: guidance.isEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppColors.primary)
                .frame(width: 44, height: 44)
                .glassBackground(in: Circle())
                .contentShape(Circle())
        }
        .toggleStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Voice Guidance", comment: "VoiceOver label for the button that turns spoken camera framing guidance on or off."))
        .accessibilityHint(Text("Speaks tips to help you frame the piece before taking the photo", comment: "VoiceOver hint for the voice guidance toggle on the camera screen."))
    }
}

// MARK: - النص الكبير فوق الكاميرا + الاهتزاز
extension View {
    /// يعرض التوجيه بخط كبير أعلى إطار الكاميرا، ويهتز اهتزاز خفيف لما يصير الوضع مناسب.
    /// النص مخفي عن VoiceOver لأنه ينعلن بالصوت
    func framingGuidanceOverlay(_ guidance: FramingGuidanceViewModel) -> some View {
        self
            .overlay(alignment: .top) {
                if let message = guidance.currentMessage {
                    Text(message)
                        .font(AppFonts.title2)
                        .foregroundStyle(AppColors.onPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(AppColors.primary.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
                        .padding(16)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: guidance.currentMessage)
            .sensoryFeedback(.impact(weight: .light), trigger: guidance.readyFeedbackTrigger)
    }
}
