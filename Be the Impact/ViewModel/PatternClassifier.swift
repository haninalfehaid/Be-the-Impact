import Foundation
import CoreML
import Vision

enum PatternClassifier {
    // اسم التصنيف في المودل، ومعناه بالعربي
    nonisolated static let names = [
        "striped": "مخطط", "checked": "كاروهات", "dotted": "منقط",
        "floral": "مورّد", "graphic": "عليه رسمة أو كتابة",
        "denim": "جينز", "solid": "سادة"
    ]

    nonisolated static func classify(_ data: Data) async -> String {
        await Task.detached {
            guard let url = Bundle.main.url(forResource: "ClothingPatterns", withExtension: "mlmodelc") else {
                return "ملف المودل غير موجود"
            }
            do {
                let config = MLModelConfiguration()
                #if targetEnvironment(simulator)
                config.computeUnits = .cpuOnly
                #endif

                // يحمل المودل ويحلل الصورة
                let model = try VNCoreMLModel(for: MLModel(contentsOf: url, configuration: config))
                let request = VNCoreMLRequest(model: model)
                try VNImageRequestHandler(data: data, options: [:]).perform([request])

                // أعلى نتيجة، ولازم ثقتها 60% أو أكثر
                guard let best = (request.results as? [VNClassificationObservation])?.first,
                      best.confidence >= 0.6,
                      let name = names[best.identifier] else {
                    return "ما قدرت أميز النقشة، حاول مرة ثانية"
                }
                return name
            } catch {
                return "صار خطأ: \(error.localizedDescription)"
            }
        }.value
    }
}
