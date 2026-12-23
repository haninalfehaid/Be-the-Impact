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
}
