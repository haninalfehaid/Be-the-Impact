import SwiftUI

struct ResultView: View {
    let viewModel: ResultViewModel
    let onHome: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                LabeledContent("نوع القطعة") {
                    value(viewModel.type)
                }
                LabeledContent("اللون") {
                    HStack(spacing: 10) {
                        value(viewModel.colorName)
                        Circle()
                            .fill(viewModel.color)
                            .frame(width: 22, height: 22)
                    }
                }
                LabeledContent("النقشة") {
                    value(viewModel.pattern)
                }
                LabeledContent("اللون المناسب") {
                    value(viewModel.match)
                }
            } footer: {
                Text("النتيجة تقديرية وتتأثر بالإضاءة.")
            }
        }
        .navigationTitle("نتيجة الفحص")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onHome) {
                    HStack {
                        Image(systemName: "chevron.backward")
                        
                    }
                }
                .tint(Color.appBlack)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                dismiss()
            } label: {
                Text("قطعة أخرى")
                    .font(.headline)
                    .foregroundStyle(Color.appWhite)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.appBlack, in: Capsule())
            }
            .padding()
        }
        .preferredColorScheme(.light)
        // VoiceOver ينطق النتيجة لما تنفتح الصفحة
        .task { await viewModel.announceResult() }
    }

    private func value(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(Color.appBlack)
    }
}

#Preview {
    NavigationStack {
        ResultView(
            viewModel: ResultViewModel(result: ScanResult(
                type: "قميص",
                colorName: "أزرق",
                colorHex: 0x3A5AC9,
                pattern: "مخططة بخطوط عمودية",
                match: "بيج أو أبيض أو برتقالي")),
            onHome: {})
    }
    .environment(\.layoutDirection, .rightToLeft)
    .environment(\.locale, Locale(identifier: "ar"))
}
