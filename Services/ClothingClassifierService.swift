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

    /// اسم القطعة بلغة التطبيق، للعرض والـ VoiceOver بس (المنطق يستخدم label)
    var localizedName: String { Self.localizedName(for: label) }

    /// يترجم اسم الفئة من المودل. أي نوع جديد ما له ترجمة يطلع "قطعة ملابس"
    /// (ما نعرض اسم المودل الإنجليزي للمستخدم)
    static func localizedName(for label: String) -> String {
        switch label {
        case "TShirt":     String(localized: "T-shirt", comment: "Clothing type.")
        case "LongSleeve": String(localized: "Long-sleeve top", comment: "Clothing type.")
        case "Shirt":      String(localized: "Shirt", comment: "Clothing type.")
        case "Hoodie":     String(localized: "Hoodie", comment: "Clothing type.")
        case "Jacket":     String(localized: "Jacket", comment: "Clothing type.")
        case "Pants":      String(localized: "Pants", comment: "Clothing type.")
        case "Shorts":     String(localized: "Shorts", comment: "Clothing type.")
        case "Skirt":      String(localized: "Skirt", comment: "Clothing type.")
        case "Dress":      String(localized: "Dress", comment: "Clothing type.")
        case "Shoes":      String(localized: "Shoes", comment: "Clothing type.")
        case "Hat":        String(localized: "Hat", comment: "Clothing type.")
        default:           String(localized: "Clothing item", comment: "Clothing type shown when the model returns a type the app has no name for yet.")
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
