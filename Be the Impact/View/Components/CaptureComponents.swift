//  CaptureComponents.swift
//  Views/Components – عناصر نقدر نعيد استخدامها في شاشات التصوير

import SwiftUI
import AVFoundation

// MARK: - زر الرجوع الزجاجي (سهم بس، مثل زر أبل الافتراضي)
struct GlassBackButton: View {
    /// اسم الشاشة اللي نرجع لها – ما يطلع على الشاشة، بس VoiceOver يقرأه
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.backward")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppColors.primary)
                .frame(width: 44, height: 44)
                .glassBackground(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("رجوع إلى \(title)")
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
            Text("الخطوة \(currentStep.arabicDigits) من \(totalSteps.arabicDigits)")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.secondaryText)

            HStack(spacing: 8) {
                ForEach(1...totalSteps, id: \.self) { step in
                    Capsule()
                        .fill(step <= currentStep ? AppColors.primary : AppColors.gray2)
                        .frame(height: 4)
                }
            }
            // الخطوة الأولى دايماً على اليمين
            .environment(\.layoutDirection, .rightToLeft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("الخطوة \(currentStep) من \(totalSteps)")
    }
}

// MARK: - إطار الكاميرا
struct CameraFrameView: View {
    let placeholder: String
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
                    .accessibilityLabel("الكاميرا")
                    .accessibilityHint("ضع \(placeholder) داخل الإطار ثم اضغط زر التصوير")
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
                .accessibilityLabel("إطار الكاميرا")
                .accessibilityHint("ضع \(placeholder) داخل الإطار ثم اضغط زر التصوير")
            }

            CornerBrackets()
                .stroke(AppColors.primary, style: StrokeStyle(lineWidth: 4))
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

            Text("الكاميرا غير مفعّلة")
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.primary)

            Text("فعّل الكاميرا من الإعدادات عشان تقدر تصوّر القطع")
                .font(AppFonts.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Text("فتح الإعدادات")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.background)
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
    let title: String
    let piece: ClothingPiece

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(piece.color)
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
        .accessibilityLabel("تم تصوير \(title): \(piece.summary)")
    }
}
