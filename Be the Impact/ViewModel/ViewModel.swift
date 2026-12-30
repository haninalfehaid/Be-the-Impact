import SwiftUI

struct ResultViewModel {
    private let result: ScanResult

    init(result: ScanResult) {
        self.result = result
    }

    // للعرض بس – القيم الثابتة في result
    var type: String { ClothingClassification.localizedName(for: result.typeLabel) }
    var colorName: String { result.colorName?.displayName(isSure: result.isColorSure) ?? GarmentColorName.unclearName }
    /// نصيحة تطلع تحت اللون لو مو أكيد. nil = اللون أكيد
    var colorTip: String? { result.isColorSure ? nil : GarmentColorName.betterLightTip }
    var pattern: String { result.pattern.localizedName }
    /// للعرض بس – المنطق يعتمد على result.match == nil مو على النص
    var match: String {
        result.match ?? String(localized: "Not available yet", comment: "Shown as the matching color while that feature is not ready.")
    }

    var color: Color {
        let hex = result.colorHex
        return Color(.sRGB,
                     red: Double((hex >> 16) & 0xFF) / 255,
                     green: Double((hex >> 8) & 0xFF) / 255,
                     blue: Double(hex & 0xFF) / 255)
    }

    /// اللي ينطقه VoiceOver لما تنفتح الصفحة. ما نذكر اللون المناسب دامه غير متوفر
    /// جملة كاملة لكل حالة، مو كلمات مركبة على بعض
    /// لو اللون مو أكيد نضيف بعدها نصيحة الإضاءة
    var announcement: String {
        guard let colorTip else { return resultSentence }
        return "\(resultSentence). \(colorTip)"
    }

    private var resultSentence: String {
        if let match = result.match {
            return String(localized: "Scan result: piece type \(type), color \(colorName), pattern \(pattern), matching color \(match)",
                          comment: "VoiceOver announcement on the scan result screen. Variables in order: clothing type, color name, pattern, matching color.")
        }
        return String(localized: "Scan result: piece type \(type), color \(colorName), pattern \(pattern)",
                      comment: "VoiceOver announcement on the scan result screen. Variables in order: clothing type, color name, pattern.")
    }

    /// ينتظر شوي لين يخلص VoiceOver من إعلان الصفحة الجديدة، ثم ينطق النتيجة
    func announceResult() async {
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled else { return }
        UIAccessibility.post(notification: .announcement, argument: announcement)
    }
}
