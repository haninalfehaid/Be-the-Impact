import SwiftUI

struct HomeView: View {
    /// لما تصير true تنفتح شاشة فحص قطعة
    @State private var showScan = false
    /// لما تصير true تنفتح شاشة تصوير القطعتين
    @State private var showTwoPieceCapture = false

    var body: some View {
        VStack(spacing: 16) {
            OptionCard(
                title: LocalizedStringResource("Scan a Piece", comment: "Home card title. Opens the camera to scan one clothing piece."),
                subtitle: LocalizedStringResource("Color, pattern, and what goes with it", comment: "Home card subtitle under 'Scan a Piece'."),
                icon: "camera",
                isSolid: true
            ) {
                showScan = true
            }
            .accessibilityLabel(Text("Scan a Piece", comment: "Home card title. Opens the camera to scan one clothing piece."))
            .accessibilityHint(Text("Opens the camera to photograph the piece", comment: "VoiceOver hint for the 'Scan a Piece' card."))

            OptionCard(
                title: LocalizedStringResource("Match Two Pieces", comment: "Home card title. Opens the camera to check how well two clothing pieces match."),
                subtitle: LocalizedStringResource("Match rating and a suggestion for each piece", comment: "Home card subtitle under 'Match Two Pieces'."),
                icon: "square.on.square",
                isSolid: false
            ) {
                showTwoPieceCapture = true
            }
            .accessibilityLabel(Text("Match Two Pieces", comment: "Home card title. Opens the camera to check how well two clothing pieces match."))
            .accessibilityHint(Text("Opens the camera to photograph both pieces", comment: "VoiceOver hint for the 'Match Two Pieces' card."))

            Text("The analysis is an estimate and is affected by lighting.", comment: "Disclaimer at the bottom of the home screen.")
                .font(.system(size: 13))
                .foregroundStyle(AppColors.secondaryText)
                .padding(.top, 8)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background.ignoresSafeArea())
        .navigationDestination(isPresented: $showScan) {
            ScanView(onHome: { showScan = false })
                // نظهر الشريط هنا عشان يطلع زر الرجوع
                .toolbar(.visible, for: .navigationBar)
        }
        .navigationDestination(isPresented: $showTwoPieceCapture) {
            TwoPieceCaptureView()
        }
    }
}

struct OptionCard: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let icon: String
    let isSolid: Bool
    let action: () -> Void

    var body: some View {
        // البطاقة الأساسية تنقلب في الداكن (بيضاء ونصها أسود) عشان ما تختفي في الخلفية
        let foreground = isSolid ? AppColors.onPrimary : AppColors.primary

        Button(action: action) {
            // leading/trailing: بالعربي الأيقونة والنص يمين والسهم يسار، وبالإنجليزي العكس
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(foreground)
                    Spacer()
                }

                Spacer()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(foreground)

                        Text(subtitle)
                            .font(.system(size: 16))
                            .foregroundStyle(isSolid ? AppColors.onPrimarySecondary : AppColors.secondaryText)
                    }
                    .multilineTextAlignment(.leading)

                    Spacer()

                    // forward ينقلب تلقائياً: يسار بالعربي ويمين بالإنجليزي
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(foreground)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 220)
            .background(isSolid ? AppColors.primary : AppColors.gray1)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

#Preview("Light") {
    NavigationStack {
        HomeView()
    }
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationStack {
        HomeView()
    }
    .preferredColorScheme(.dark)
}

#Preview("Arabic") {
    NavigationStack {
        HomeView()
    }
    .previewLanguage("ar")
}

#Preview("English") {
    NavigationStack {
        HomeView()
    }
    .previewLanguage("en")
}
