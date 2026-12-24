//  CaptureComponents.swift
//  Views/Components – عناصر نقدر نعيد استخدامها في شاشات التصوير

import SwiftUI
import AVFoundation

// MARK: - زر الرجوع الزجاجي (سهم بس، مثل زر أبل الافتراضي)
struct GlassBackButton: View {
    /// اللي يقرأه VoiceOver – جملة كاملة مثل "رجوع إلى الرئيسية"، ما يطلع على الشاشة
    let accessibilityText: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // backward ينقلب تلقائياً: يمين بالعربي ويسار بالإنجليزي
            Image(systemName: "chevron.backward")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppColors.primary)
                .frame(width: 44, height: 44)
                .glassBackground(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityText))
    }
}

extension View {
    /// Liquid Glass في iOS 26، وخلفية شفافة في النسخ الأقدم
    @ViewBuilder
    func glassBackground<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }
}

// MARK: - مؤشر الخطوات (الخطوة ١ من ٢)
struct StepProgressView: View {
    let currentStep: Int
    let totalSteps: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // الأرقام تنكتب حسب إعدادات الجوال (١ أو 1)
            Text("Step \(currentStep) of \(totalSteps)", comment: "Two-piece capture progress. The first variable is the current step; the second is the total number of steps.")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.secondaryText)

            // الخطوة الأولى في بداية السطر: يمين بالعربي ويسار بالإنجليزي
            HStack(spacing: 8) {
                ForEach(1...totalSteps, id: \.self) { step in
                    Capsule()
                        .fill(step <= currentStep ? AppColors.primary : AppColors.gray2)
                        .frame(height: 4)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Step \(currentStep) of \(totalSteps)", comment: "Two-piece capture progress. The first variable is the current step; the second is the total number of steps."))
    }
}

// MARK: - إطار الكاميرا
struct CameraFrameView: View {
    let placeholder: String
    /// تلميح VoiceOver، جملة كاملة مثل "ضع القطعة الأولى داخل الإطار ثم اضغط زر التصوير"
    let hint: String
    /// لو فيه جلسة شغالة نعرض الكاميرا، لو nil نعرض الأيقونة والنص
    var session: AVCaptureSession?
    var permissionDenied = false

    private let shape = RoundedRectangle(cornerRadius: 24)

    var body: some View {
        ZStack {
            shape
                .fill(AppColors.gray1)
                .accessibilityHidden(true)

            if let session {
                CameraPreview(session: session)
                    .clipShape(shape)
                    .accessibilityElement()
                    .accessibilityLabel(Text("Camera", comment: "VoiceOver label for the live camera preview."))
                    .accessibilityHint(hint)
            } else if permissionDenied {
                CameraPermissionDeniedView()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "camera")
                        .font(.system(size: 34, weight: .light))
                    Text(placeholder)
                        .font(AppFonts.callout)
                }
                .foregroundStyle(AppColors.secondaryText)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Camera Frame", comment: "VoiceOver label for the camera frame before the camera starts."))
                .accessibilityHint(hint)
            }

            // فوق الصورة الحية: أبيض مع ظل غامق يبان مهما كانت الصورة أو الوضع
            CornerBrackets()
                .stroke(session != nil ? AppColors.cameraOverlay : AppColors.primary,
                        style: StrokeStyle(lineWidth: 4))
                .shadow(color: session != nil ? AppColors.cameraOverlayShadow : .clear, radius: 2)
                .padding(22)
                .accessibilityHidden(true)
        }
    }
}

/// يطلع داخل الإطار لو المستخدم رفض إذن الكاميرا
private struct CameraPermissionDeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(AppColors.secondaryText)
                .accessibilityHidden(true)

            Text("Camera Is Off", comment: "Title shown in the camera frame when camera permission is denied.")
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.primary)

            Text("Turn on the camera in Settings so you can photograph your pieces", comment: "Explanation shown in the camera frame when camera permission is denied.")
                .font(AppFonts.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Text("Open Settings", comment: "Button that opens the Settings app to allow camera access.")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.onPrimary)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.primary, in: Capsule())
            }
            .padding(.top, 4)
        }
        .padding(40)
    }
}

/// الزوايا الأربع حول الإطار
struct CornerBrackets: Shape {
    var length: CGFloat = 32

    func path(in rect: CGRect) -> Path {
        var p = Path()
        // أعلى يسار
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        // أعلى يمين
        p.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        // أسفل يمين
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        // أسفل يسار
        p.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        return p
    }
}

// MARK: - زر التصوير
struct CaptureButton: View {
    let label: String
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .stroke(AppColors.primary, lineWidth: 4)
                    .frame(width: 76, height: 76)
                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 62, height: 62)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.3)
        .accessibilityLabel(label)
    }
}

// MARK: - بطاقة القطعة اللي تم تصويرها
struct CapturedPieceRow: View {
    /// الخطوة اللي انصورت فيها القطعة – منها العنوان وجملة VoiceOver
    let step: CaptureStep
    let piece: ClothingPiece

    private var title: String { step.placeholder }

    /// جملة كاملة لكل خطوة، مو كلمات مركبة على بعض
    private var capturedLabel: String {
        switch step {
        case .first:
            String(localized: "First piece captured: \(piece.summary)", comment: "VoiceOver label for the captured first piece card. The variable is the piece summary (type, color, pattern).")
        case .second:
            String(localized: "Second piece captured: \(piece.summary)", comment: "VoiceOver announcement after the second piece is photographed. The variable is the piece summary (type, color, pattern).")
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(piece.color)
                // حد خفيف عشان لون القطعة يبان لو قريب من لون البطاقة
                .stroke(AppColors.swatchBorder, lineWidth: 1)
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.primary)
                Text(piece.summary)
                    .font(AppFonts.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(AppColors.primary)
        }
        .padding(14)
        .background(AppColors.gray1, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(capturedLabel)
    }
}
