
/// نتيجة فحص قطعة وحدة – كل القيم ثابتة (ما تعتمد على اللغة)، والترجمة في ResultViewModel للعرض بس
struct ScanResult {
    /// اسم الفئة الأصلي من مودل ClothesClassifier، مثال: "Shirt"
    let typeLabel: String
    /// اللون كقيمة ثابتة. nil = غير واضح
    let colorName: GarmentColorName?
    let colorHex: UInt
    let pattern: ClothingPattern
    /// اللون المناسب. nil = ما قدرنا نحدد لون القطعة
    let match: String?
}
