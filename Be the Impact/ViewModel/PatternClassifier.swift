import Foundation
import CoreML
@preconcurrency import Vision

/// يعرف نقشة القطعة من الصورة باستخدام مودل ClothingPatterns
final class PatternClassifier {
    /// اسم التصنيف في المودل، ومعناه بالعربي
    nonisolated static let names = [
        "checked": "كاروهات", "denim": "جينز", "dotted": "منقطة",
        "floral": "مشجرة", "graphic": "فيها رسمة", "solid": "سادة",
        "striped": "مخططة"
    ]

    /// يطلع لو النقشة other أو الثقة ضعيفة أو فشل التحليل
    nonisolated static let unclear = "غير واضحة"

    /// أقل ثقة نقبلها للنقشة
    nonisolated static let minimumConfidence: Float = 0.6

    /// نحمّل المودل مرة وحدة بس ونعيد استخدامه لكل صورة
    private let model: VNCoreMLModel?

    init() {
        let config = MLModelConfiguration()
        #if targetEnvironment(simulator)
        config.computeUnits = .cpuOnly
        #endif
        model = try? VNCoreMLModel(for: ClothingPatterns(configuration: config).model)
    }

    /// يرجع اسم النقشة بالعربي، أو "غير واضحة"
    func classify(_ data: Data) async -> String {
        guard let model else { return Self.unclear }
        return await Self.runModel(model, on: data)
    }

    /// التحليل ثقيل، فـ @concurrent يشغله بعيد عن الواجهة
    @concurrent
    nonisolated private static func runModel(_ model: VNCoreMLModel, on data: Data) async -> String {
        let request = VNCoreMLRequest(model: model)
        // Data تحتفظ باتجاه الصورة، فـ Vision يقرأه منها
        let handler = VNImageRequestHandler(data: data, options: [:])
        guard (try? handler.perform([request])) != nil,
              let best = (request.results as? [VNClassificationObservation])?.first,
              best.confidence >= minimumConfidence,
              let name = names[best.identifier]   // other ما لها اسم، فتطلع غير واضحة
        else { return unclear }
        return name
    }
}
