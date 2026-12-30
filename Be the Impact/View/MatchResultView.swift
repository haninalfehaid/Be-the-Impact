import SwiftUI

// MARK: - Models

struct MatchResult: Hashable {
    let first: MatchPiece
    let second: MatchPiece

    /// How well the colors match (Harmony.swift). nil when a color could not be identified.
    let match: Match?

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
    /// Goes back to the camera to photograph two new pieces.
    var onNewPieces: () -> Void = {}

    var body: some View {
        if result.match == .great || result.match == .good {
            HighMatchView(result: result, onNewPieces: onNewPieces)
        } else {
            LowMatchView(result: result, onNewPieces: onNewPieces)
        }
    }
}

// MARK: - High Match Page

struct HighMatchView: View {
    let result: MatchResult
    var onNewPieces: () -> Void = {}

    var body: some View {
        List {
            PiecesSection(result: result)
            Section {
                RatingCard(result: result)
            } footer: {
                Text("The two pieces go well together.", comment: "Footer under the match rating when the two pieces match well.")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
            }
            .listRowBackground(AppColors.groupedCard)
        }
        .matchPageStyle(onNewPieces: onNewPieces)
    }
}

// MARK: - Low Match Page

struct LowMatchView: View {
    let result: MatchResult
    var onNewPieces: () -> Void = {}

    var body: some View {
        List {
            PiecesSection(result: result)
            Section {
                RatingCard(result: result)
            }
            .listRowBackground(AppColors.groupedCard)
            if !result.suggestions.isEmpty {
                Section {
                    ForEach(result.suggestions, id: \.self) { suggestion in
                        SuggestionRow(suggestion: suggestion)
                    }
                }
                .listRowBackground(AppColors.groupedCard)
            }
        }
        .matchPageStyle(onNewPieces: onNewPieces)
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
        .listRowBackground(AppColors.groupedCard)
    }
}

private struct PieceRow: View {
    let piece: MatchPiece

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(piece.color)
                .stroke(AppColors.swatchBorder)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.title)
                    .font(.headline)
                Text(piece.details)
                    .font(.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(piece.title), \(piece.details)", comment: "VoiceOver label for a row. The first variable is the row title; the second is its description."))
    }
}

private struct RatingCard: View {
    let result: MatchResult

    private var rating: String {
        result.match?.title ?? String(localized: "Couldn’t identify the colors. Take the photos again.", comment: "Shown instead of the match rating when the color of a piece could not be identified.")
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("Match Rating", comment: "Label above the match rating, such as 'Excellent match'.")
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
            Text(rating)
                .font(result.match == nil ? .headline : .largeTitle.bold())
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Match Rating", comment: "Label above the match rating, such as 'Excellent match'."))
        .accessibilityValue(Text(rating))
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
                .foregroundStyle(AppColors.secondaryText)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(suggestion.title), \(suggestion.text)", comment: "VoiceOver label for a row. The first variable is the row title; the second is its description."))
    }
}

private struct NewPiecesButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Two New Pieces", comment: "Button at the bottom of the match result screen to start over with two new pieces.")
                .font(.headline)
                .foregroundStyle(AppColors.onPrimary)
                .frame(maxWidth: .infinity)
        }
        .glassButton()
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(AppColors.primary)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - Page Style

/// Navigation bar and bottom button shared by both pages.
/// Language and layout direction follow the device language.
private struct MatchPageStyle: ViewModifier {
    let onNewPieces: () -> Void
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .iPhonePageStyle()
            // Cards stay lighter than the page background in dark mode.
            .scrollContentBackground(.hidden)
            .background(AppColors.groupedBackground)
            .navigationTitle(Text("Match Result", comment: "Title of the two-piece match result screen."))
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigation) { backButton }
                ToolbarItem(placement: .principal) { pageTitle }
            }
            .safeAreaInset(edge: .bottom) { NewPiecesButton(action: onNewPieces) }
    }

    // VoiceOver now speaks in the app language, so the button and header traits stay.

    private var backButton: some View {
        Button {
            dismiss()
        } label: {
            // backward flips automatically: right in Arabic, left in English.
            Image(systemName: "chevron.backward")
        }
        .tint(AppColors.primary)
        .accessibilityLabel(Text("Return to Home", comment: "VoiceOver label for the back button on the match result screen."))
    }

    private var pageTitle: some View {
        Text("Match Result", comment: "Title of the two-piece match result screen.")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Styling

// Colors come from AppColors (Theme.swift) and follow the device appearance.

private extension View {
    func matchPageStyle(onNewPieces: @escaping () -> Void) -> some View {
        modifier(MatchPageStyle(onNewPieces: onNewPieces))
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
            title: CaptureStep.first.placeholder,
            color: Color(red: 0.23, green: 0.36, blue: 0.79),
            details: String(localized: "Blue, vertical stripes", comment: "Sample data for previews: description of a clothing piece.")
        ),
        second: MatchPiece(
            title: CaptureStep.second.placeholder,
            color: Color(red: 0.07, green: 0.07, blue: 0.07),
            details: String(localized: "Black, solid with no pattern", comment: "Sample data for previews: description of a clothing piece.")
        ),
        match: .great,
        suggestions: []
    )

    static let lowSample = MatchResult(
        first: MatchPiece(
            title: CaptureStep.first.placeholder,
            color: Color(red: 0.85, green: 0.49, blue: 0.25),
            details: String(localized: "Orange, patterned", comment: "Sample data for previews: description of a clothing piece.")
        ),
        second: MatchPiece(
            title: CaptureStep.second.placeholder,
            color: Color(red: 0.29, green: 0.54, blue: 0.29),
            details: String(localized: "Green, patterned", comment: "Sample data for previews: description of a clothing piece.")
        ),
        match: .weak,
        suggestions: [
            Suggestion(
                title: String(localized: "First Piece (Orange)", comment: "Sample data for previews: suggestion title for the first piece."),
                text: String(localized: "Swap it for beige, white, or purple to go with the second piece.", comment: "Sample data for previews: suggestion for the first piece.")
            ),
            Suggestion(
                title: String(localized: "Second Piece (Green)", comment: "Sample data for previews: suggestion title for the second piece."),
                text: String(localized: "Swap it for beige, white, or blue, or choose a solid piece because both pieces are patterned.", comment: "Sample data for previews: suggestion for the second piece.")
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
                NavigationLink(value: MatchResult.highSample) {
                    Text("High Match", comment: "Test screen: opens the high match sample.")
                }
                NavigationLink(value: MatchResult.lowSample) {
                    Text("Low Match", comment: "Test screen: opens the low match sample.")
                }
            }
            .navigationTitle(Text("Home", comment: "Test screen title."))
            .navigationDestination(for: MatchResult.self) { result in
                MatchResultPage(result: result)
            }
        }
    }
}

#Preview("Test Home") {
    MatchResultDemo()
}

#Preview("High Match – Arabic") {
    MatchResultDemo(result: .highSample)
        .previewLanguage("ar")
}

#Preview("High Match – English") {
    MatchResultDemo(result: .highSample)
        .previewLanguage("en")
}

#Preview("Low Match – Arabic") {
    MatchResultDemo(result: .lowSample)
        .previewLanguage("ar")
}

#Preview("Low Match – English") {
    MatchResultDemo(result: .lowSample)
        .previewLanguage("en")
}

#Preview("High Match – Light") {
    MatchResultDemo(result: .highSample)
        .preferredColorScheme(.light)
}

#Preview("High Match – Dark") {
    MatchResultDemo(result: .highSample)
        .preferredColorScheme(.dark)
}

#Preview("Low Match – Light") {
    MatchResultDemo(result: .lowSample)
        .preferredColorScheme(.light)
}

#Preview("Low Match – Dark") {
    MatchResultDemo(result: .lowSample)
        .preferredColorScheme(.dark)
}

