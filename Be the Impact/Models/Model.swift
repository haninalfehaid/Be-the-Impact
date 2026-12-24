
struct ScanResult {
    let type :String
    let colorName: String
    let colorHex: UInt
    let pattern: String
    let match: String

    /// مؤقت لين يجهز منطق اللون المناسب
    static let matchUnavailable = "غير متوفر حاليًا"
}
