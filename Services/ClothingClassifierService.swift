//  ClothingClassifierService.swift
//  Services – يعرف نوع قطعة الملابس من الصورة باستخدام مودل ClothesClassifier

import CoreML
import UIKit
@preconcurrency import Vision

/// نتيجة التعرف على نوع القطعة
nonisolated struct ClothingClassification: Sendable {
    /// اسم الفئة من المودل بالإنجليزي، مثال: "TShirt"
    let label: String
    /// نسبة الثقة من 0 إلى 1
    let confidence: Float

    /// أقل ثقة نقبلها، أقل منها نطلب من المستخدم يعيد التصوير
    static let minimumConfidence: Float = 0.6

    /// نقبل النتيجة بس إذا مو "Other" والثقة كافية
    var isReliable: Bool {
        label != "Other" && confidence >= Self.minimumConfidence
    }

    /// اسم القطعة بالعربي عشان نعرضه ويقرأه VoiceOver
    var arabicName: String {
        switch label {
        case "TShirt":     return "تيشيرت"
        case "LongSleeve": return "بلوزة بكم طويل"
        case "Shirt":      return "قميص"
        case "Hoodie":     return "هودي"
        case "Jacket":     return "جاكيت"
        case "Pants":      return "بنطلون"
        case "Shorts":     return "شورت"
        case "Skirt":      return "تنورة"
        case "Dress":      return "فستان"
        case "Shoes":      return "حذاء"
        case "Hat":        return "قبعة"
        default:           return label
        }
    }
}

/// يشغّل المودل على الصورة
final class ClothingClassifierService {
    /// نحمّل المودل مرة وحدة بس ونعيد استخدامه لكل صورة
    private let model: VNCoreMLModel?

    init() {
        model = try? VNCoreMLModel(
            for: ClothesClassifier(configuration: MLModelConfiguration()).model
        )
    }

    /// يرجع أعلى نتيجة من المودل، أو nil لو ما قدر يحلل الصورة
    func classify(_ image: UIImage) async -> ClothingClassification? {
        guard let model, let cgImage = image.cgImage else { return nil }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await Self.runModel(model, on: cgImage, orientation: orientation)
    }

    /// التحليل ثقيل، فـ @concurrent يشغله بعيد عن الواجهة عشان ما تعلق
    @concurrent
    nonisolated private static func runModel(
        _ model: VNCoreMLModel,
        on cgImage: CGImage,
        orientation: CGImagePropertyOrientation
    ) async -> ClothingClassification? {
        let request = VNCoreMLRequest(model: model)
        // نقص وسط الصورة مثل إطار الكاميرا
        request.imageCropAndScaleOption = .centerCrop

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
        guard (try? handler.perform([request])) != nil,
              let top = (request.results as? [VNClassificationObservation])?.first
        else { return nil }

        return ClothingClassification(label: top.identifier, confidence: top.confidence)
    }
}

// MARK: - تحويل اتجاه الصورة من UIKit إلى Vision
// صور الكاميرا تجي غالباً مقلوبة جانبياً، فلازم نعطي Vision الاتجاه الصحيح
// مو private عشان PatternClassifier يستخدمه بعد
extension CGImagePropertyOrientation {
    nonisolated init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up:            self = .up
        case .down:          self = .down
        case .left:          self = .left
        case .right:         self = .right
        case .upMirrored:    self = .upMirrored
        case .downMirrored:  self = .downMirrored
        case .leftMirrored:  self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default:    self = .up
        }
    }
}
