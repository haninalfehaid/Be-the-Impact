import SwiftUI

struct ResultViewModel {
    private let result: ScanResult

    init(result: ScanResult) {
        self.result = result
    }

    var type: String { result.type }
    var colorName: String { result.colorName }
    var pattern: String { result.pattern }
    var match: String { result.match }

    var color: Color {
        let hex = result.colorHex
        return Color(.sRGB,
                     red: Double((hex >> 16) & 0xFF) / 255,
                     green: Double((hex >> 8) & 0xFF) / 255,
                     blue: Double(hex & 0xFF) / 255)
    }

    /// اللي ينطقه VoiceOver لما تنفتح الصفحة. ما نذكر اللون المناسب دامه غير متوفر
    var announcement: String {
        var text = "نتيجة الفحص: نوع القطعة \(type)، اللون \(colorName)، النقشة \(pattern)"
        if match != ScanResult.matchUnavailable {
            text += "، اللون المناسب \(match)"
        }
        return text
    }

    /// ينتظر شوي لين يخلص VoiceOver من إعلان الصفحة الجديدة، ثم ينطق النتيجة
    func announceResult() async {
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled else { return }
        UIAccessibility.post(notification: .announcement, argument: announcement)
    }
}
