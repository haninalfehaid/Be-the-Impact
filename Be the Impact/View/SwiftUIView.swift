import SwiftUI

struct ResultView: View {
    let viewModel: ResultViewModel
    let onHome: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                LabeledContent {
                    value(viewModel.type)
                } label: {
                    Text("Piece Type", comment: "Scan result row label for the clothing type.")
                }
                LabeledContent {
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 10) {
                            value(viewModel.colorName)
                            // لون القطعة الحقيقي – لا يتغير. الحد الخفيف يخليه يبان لو قريب من لون البطاقة
                            Circle()
                                .fill(viewModel.color)
                                .stroke(AppColors.swatchBorder, lineWidth: 1)
                                .frame(width: 22, height: 22)
                        }
                        // اللون مو أكيد
                        if let tip = viewModel.colorTip {
                            Text(tip)
                                .font(.footnote)
                                .foregroundStyle(AppColors.secondaryText)
                        }
                    }
                } label: {
                    Text("Color", comment: "Scan result row label for the detected color.")
                }
                LabeledContent {
                    value(viewModel.pattern)
                } label: {
                    Text("Pattern", comment: "Scan result row label for the detected pattern.")
                }
                LabeledContent {
                    value(viewModel.match)
                } label: {
                    Text("Matching Color", comment: "Scan result row label for the color that goes well with the piece.")
                }
            } footer: {
                Text("The result is an estimate and is affected by lighting.", comment: "Disclaimer under the scan result.")
                    .foregroundStyle(AppColors.secondaryText)
            }
            // البطاقة أفتح من خلفية الصفحة في الداكن
            .listRowBackground(AppColors.groupedCard)
        }
        .scrollContentBackground(.hidden)
        .background(AppColors.groupedBackground)
        .navigationTitle(Text("Scan Result", comment: "Title of the single-piece scan result screen."))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onHome) {
                    HStack {
                        // backward ينقلب تلقائياً: يمين بالعربي ويسار بالإنجليزي
                        Image(systemName: "chevron.backward")
                        
                    }
                }
                .tint(AppColors.primary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                dismiss()
            } label: {
                Text("Another Piece", comment: "Button on the scan result screen to scan another piece.")
                    .font(.headline)
                    .foregroundStyle(AppColors.onPrimary)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(AppColors.primary, in: Capsule())
            }
            .padding()
        }
        // VoiceOver ينطق النتيجة لما تنفتح الصفحة
        .task { await viewModel.announceResult() }
    }

    private func value(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(AppColors.primary)
    }
}

private func resultPreview() -> some View {
    NavigationStack {
        ResultView(
            viewModel: ResultViewModel(result: ScanResult(
                typeLabel: "Shirt",
                colorName: .royalBlue,
                colorHex: 0x3A5AC9,
                pattern: .striped,
                match: String(localized: "Beige, white, or orange", comment: "Sample data for previews: matching colors."))),
            onHome: {})
    }
}

#Preview("Light") { resultPreview().preferredColorScheme(.light) }

#Preview("Dark") { resultPreview().preferredColorScheme(.dark) }

#Preview("Arabic") { resultPreview().previewLanguage("ar") }

#Preview("English") { resultPreview().previewLanguage("en") }
