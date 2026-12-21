import SwiftUI

extension Color {
    static let surface = Color(red: 242/255, green: 242/255, blue: 247/255)
    static let mutedText = Color(red: 108/255, green: 108/255, blue: 112/255)
}

struct HomeView: View {
    var body: some View {
        VStack(spacing: 16) {
            OptionCard(
                title: "فحص قطعة",
                subtitle: "اللون والنقشة وما يناسبها",
                icon: "camera",
                isSolid: true
            )

            OptionCard(
                title: "تناسق قطعتين",
                subtitle: "نسبة التناسق واقتراح لكل قطعة",
                icon: "square.on.square",
                isSolid: false
            )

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
    }
}

struct OptionCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let isSolid: Bool

    var body: some View {
        let foreground = isSolid ? Color.white : Color.black

        VStack(spacing: 0) {
            HStack {
                Spacer()
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .regular))
                    .foregroundStyle(foreground)
            }

            Spacer()

            HStack(alignment: .bottom) {
                VStack(alignment: .trailing, spacing: 6) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(foreground)

                    Text(subtitle)
                        .font(.system(size: 16))
                        .foregroundStyle(isSolid ? Color.white.opacity(0.7) : Color.mutedText)
                }

                Spacer()

                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(foreground)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 220)
        .background(isSolid ? Color.black : Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    HomeView()
}
