import SwiftUI

// MARK: - Models

struct MatchResult: Hashable {
    let first: MatchPiece
    let second: MatchPiece

    // TODO: Matching Percentage Integration - pass the calculated score (0...100).
    let percent: Int

    // TODO: Matching Rating Integration - pass the text that describes the score.
    let rating: String

    // TODO: Suggestion Integration - pass one suggestion per piece for low matches.
    let suggestions: [Suggestion]
}

struct MatchPiece: Hashable {
    let title: String

    // TODO: Color Integration - pass the detected color.
    let color: Color

    // TODO: Color Name and Pattern Integration - pass the text VoiceOver reads.
    let details: String
}

struct Suggestion: Hashable {
    let title: String
    let text: String
}

// MARK: - Matching Logic

// TODO: Page Connection - after the score is calculated, the scanning screen opens
// MatchResultPage(result:), not HighMatchView or LowMatchView directly.

/// Entry point for the feature. Requires an enclosing NavigationStack.
struct MatchResultPage: View {
    let result: MatchResult

    // TODO: Matching Logic - confirm the threshold with the team.
    private let matchLimit = 50

    var body: some View {
        if result.percent >= matchLimit {
            HighMatchView(result: result)
        } else {
            LowMatchView(result: result)
        }
    }
}

// MARK: - High Match Page

struct HighMatchView: View {
    let result: MatchResult

    var body: some View {
        List {
            PiecesSection(result: result)
            Section {
                ScoreCard(result: result)
            } footer: {
                Text(arabic: "القطعتان تناسبان بعضهما.")
                    .font(.subheadline)
                    .foregroundStyle(Color.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
            }
        }
        .matchPageStyle()
    }
}

// MARK: - Low Match Page

struct LowMatchView: View {
    let result: MatchResult

    var body: some View {
        List {
            PiecesSection(result: result)
            Section {
                ScoreCard(result: result)
            }
            Section {
                ForEach(result.suggestions, id: \.self) { suggestion in
                    SuggestionRow(suggestion: suggestion)
                }
            }
        }
        .matchPageStyle()
    }
}

// MARK: - Shared Components

private struct PiecesSection: View {
    let result: MatchResult

    var body: some View {
        Section {
            PieceRow(piece: result.first)
            PieceRow(piece: result.second)
        }
    }
}

private struct PieceRow: View {
    let piece: MatchPiece

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(piece.color)
                .stroke(Color.swatchBorder)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.title)
                    .font(.headline)
                Text(piece.details)
                    .font(.subheadline)
                    .foregroundStyle(Color.secondaryText)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(arabic: "\(piece.title)، \(piece.details)"))
    }
}

private struct ScoreCard: View {
    let result: MatchResult

    @ScaledMetric(relativeTo: .largeTitle) private var percentSize: CGFloat = 64

    var body: some View {
        VStack(spacing: 8) {
            Text("نسبة التناسق")
                .font(.subheadline)
                .foregroundStyle(Color.secondaryText)
            Text(verbatim: "\(result.percent)٪")
                .font(.system(size: percentSize, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(result.rating)
                .font(.headline)
            ProgressView(value: Double(result.percent), total: 100)
                .tint(.primary)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(arabic: "نسبة التناسق"))
        .accessibilityValue(Text(arabic: "\(result.percent.arabicWords) بالمئة، \(result.rating)"))
    }
}

private struct SuggestionRow: View {
    let suggestion: Suggestion

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(suggestion.title)
                .font(.headline)
            Text(suggestion.text)
                .font(.subheadline)
                .foregroundStyle(Color.secondaryText)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(arabic: "\(suggestion.title)، \(suggestion.text)"))
    }
}

private struct NewPiecesButton: View {
    var body: some View {
        Button {
            // TODO: New Scan Integration - start scanning two new pieces.
        } label: {
            Text("قطعتان جديدتان")
                .font(.headline)
                .foregroundStyle(Color.buttonText)
                .frame(maxWidth: .infinity)
        }
        .glassButton()
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(.primary)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - Page Style

/// Navigation bar, bottom button and Arabic layout shared by both pages.
private struct MatchPageStyle: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .iPhonePageStyle()
            .navigationTitle("نتيجة التناسق")
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigation) { backButton }
                ToolbarItem(placement: .principal) { pageTitle }
            }
            .safeAreaInset(edge: .bottom) { NewPiecesButton() }
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "ar"))
    }

    // Note: VoiceOver speaks trait names in the device language, so the button and
    // header traits are removed below to keep the speech Arabic on non-Arabic devices.

    private var backButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.backward")
        }
        .tint(.primary)
        .accessibilityLabel(Text(arabic: "الرجوع إلى الرئيسية"))
        .accessibilityRemoveTraits(.isButton)
    }

    private var pageTitle: some View {
        Text(arabic: "نتيجة التناسق")
            .font(.headline)
            .accessibilityRemoveTraits(.isHeader)
    }
}

// MARK: - Helpers

private extension Text {
    /// Skips localization lookup; the string is already Arabic.
    init(arabic string: String) {
        self.init(verbatim: string)
    }
}

private extension Int {
    /// The number spelled out in Arabic, for VoiceOver.
    var arabicWords: String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.numberStyle = .spellOut
        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}

// MARK: - Styling

// The non-iOS branches only keep the file compiling for a Mac destination.

private extension Color {
    #if os(iOS)
    static let buttonText = Color(uiColor: .systemBackground)
    static let swatchBorder = Color(uiColor: .separator)
    /// #6C6C70 in light mode, the system secondary label in dark mode.
    static let secondaryText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .secondaryLabel
            : UIColor(red: 108 / 255, green: 108 / 255, blue: 112 / 255, alpha: 1)
    })
    #else
    static let buttonText = Color(nsColor: .windowBackgroundColor)
    static let swatchBorder = Color(nsColor: .separatorColor)
    static let secondaryText = Color.secondary
    #endif
}

private extension View {
    func matchPageStyle() -> some View {
        modifier(MatchPageStyle())
    }

    func iPhonePageStyle() -> some View {
        #if os(iOS)
        listStyle(.insetGrouped)
            .navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// Liquid Glass on iOS 26 and later, bordered prominent on earlier versions.
    @ViewBuilder
    func glassButton() -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - Temporary Test Code

// TODO: Remove everything below this line after integration.
// The app's @main file must then open MatchResultPage instead of MatchResultDemo.

extension MatchResult {
    static let highSample = MatchResult(
        first: MatchPiece(
            title: "القطعة الأولى",
            color: Color(red: 0.23, green: 0.36, blue: 0.79),
            details: "أزرق، مخططة بخطوط عمودية"
        ),
        second: MatchPiece(
            title: "القطعة الثانية",
            color: Color(red: 0.07, green: 0.07, blue: 0.07),
            details: "أسود، سادة بدون نقشة"
        ),
        percent: 82,
        rating: "تناسق ممتاز",
        suggestions: []
    )

    static let lowSample = MatchResult(
        first: MatchPiece(
            title: "القطعة الأولى",
            color: Color(red: 0.85, green: 0.49, blue: 0.25),
            details: "برتقالي، منقّشة"
        ),
        second: MatchPiece(
            title: "القطعة الثانية",
            color: Color(red: 0.29, green: 0.54, blue: 0.29),
            details: "أخضر، منقّشة"
        ),
        percent: 10,
        rating: "تناسق ضعيف",
        suggestions: [
            Suggestion(
                title: "القطعة الأولى (برتقالي)",
                text: "بدّلها بلون بيج أو أبيض أو بنفسجي ليناسب القطعة الثانية."
            ),
            Suggestion(
                title: "القطعة الثانية (أخضر)",
                text: "بدّلها بلون بيج أو أبيض أو أزرق، أو اختر قطعة سادة لأن القطعتين منقّشتان."
            ),
        ]
    )
}

/// Test home screen with one button per page.
struct MatchResultDemo: View {
    @State private var path: [MatchResult]

    init(result: MatchResult? = nil) {
        _path = State(initialValue: result.map { [$0] } ?? [])
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                NavigationLink("تناسق عالي", value: MatchResult.highSample)
                NavigationLink("تناسق منخفض", value: MatchResult.lowSample)
            }
            .navigationTitle("الرئيسية")
            .navigationDestination(for: MatchResult.self) { result in
                MatchResultPage(result: result)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar"))
    }
}

#Preview("Test Home") {
    MatchResultDemo()
}

#Preview("High Match") {
    MatchResultDemo(result: .highSample)
}

#Preview("Low Match") {
    MatchResultDemo(result: .lowSample)
}

