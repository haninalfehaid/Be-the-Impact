import Foundation
import UIKit
import CoreML
@preconcurrency import Vision

/// يعرف نقشة القطعة من الصورة باستخدام مودل ClothingPatterns
final class PatternClassifier {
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

    /// يرجع النقشة كقيمة ثابتة، أو .unclear (للصورة اللي جاية Data من CameraManager)
    func classify(_ data: Data) async -> ClothingPattern {
        guard let model else { return .unclear }
        // Data تحتفظ باتجاه الصورة، فـ Vision يقرأه منها
        return await Self.runModel(model) { VNImageRequestHandler(data: data, options: [:]) }
    }

    /// نفس التحليل للصورة اللي جاية UIImage من CameraService
    func classify(_ image: UIImage) async -> ClothingPattern {
        guard let model, let cgImage = image.cgImage else { return .unclear }
        // صور الكاميرا تجي مقلوبة جانبياً، فنعطي Vision الاتجاه الصحيح
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await Self.runModel(model) { VNImageRequestHandler(cgImage: cgImage, orientation: orientation) }
    }

    /// التحليل ثقيل، فـ @concurrent يشغله بعيد عن الواجهة
    @concurrent
    nonisolated private static func runModel(
        _ model: VNCoreMLModel,
        makeHandler: @Sendable () -> VNImageRequestHandler
    ) async -> ClothingPattern {
        let request = VNCoreMLRequest(model: model)
        let handler = makeHandler()
        guard (try? handler.perform([request])) != nil,
              let best = (request.results as? [VNClassificationObservation])?.first,
              best.confidence >= minimumConfidence
        else { return .unclear }
        // other أو أي اسم مو معروف يصير .unclear (بدون ما يوقف التطبيق)
        return ClothingPattern(modelLabel: best.identifier)
    }
}
