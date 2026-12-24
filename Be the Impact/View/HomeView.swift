import SwiftUI

extension Color {
    static let surface = Color(red: 242/255, green: 242/255, blue: 247/255)
    static let mutedText = Color(red: 108/255, green: 108/255, blue: 112/255)
}

struct HomeView: View {
    /// لما تصير true تنفتح شاشة فحص قطعة
    @State private var showScan = false
    /// لما تصير true تنفتح شاشة تصوير القطعتين
    @State private var showTwoPieceCapture = false

    var body: some View {
        VStack(spacing: 16) {
            OptionCard(
                title: "فحص قطعة",
                subtitle: "اللون والنقشة وما يناسبها",
                icon: "camera",
                isSolid: true
            ) {
                showScan = true
            }
            .accessibilityLabel("فحص قطعة")
            .accessibilityHint("يفتح الكاميرا لتصوير القطعة")

            OptionCard(
                title: "تناسق قطعتين",
                subtitle: "نسبة التناسق واقتراح لكل قطعة",
                icon: "square.on.square",
                isSolid: false
            ) {
                showTwoPieceCapture = true
            }
            .accessibilityLabel("تناسق قطعتين")
            .accessibilityHint("يفتح الكاميرا لتصوير القطعتين")

            Text("التحليل تقديري ويتأثر بالإضاءة.")
                .font(.system(size: 13))
                .foregroundStyle(Color.mutedText)
                .padding(.top, 8)

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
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
    let title: String
    let subtitle: String
    let icon: String
    let isSolid: Bool
    let action: () -> Void

    var body: some View {
        let foreground = isSolid ? Color.white : Color.black

        Button(action: action) {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(foreground)
                }

                Spacer()

                HStack(alignment: .bottom) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(foreground)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 6) {
                        Text(title)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(foreground)

                        Text(subtitle)
                            .font(.system(size: 16))
                            .foregroundStyle(isSolid ? Color.white.opacity(0.7) : Color.mutedText)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 220)
            .background(isSolid ? Color.black : Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        HomeView()
    }
}
