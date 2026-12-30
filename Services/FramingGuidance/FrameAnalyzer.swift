//  FrameAnalyzer.swift
//  Services/FramingGuidance – يحلل إطار الكاميرا (الإضاءة ومكان القطعة) ويختار التوجيه المناسب.
//  كل شي هنا يشتغل على queue خلفي، بعيد عن الـ main thread

import CoreMedia
import CoreVideo
import Foundation
import ImageIO
@preconcurrency import Vision

/// نتيجة تحليل إطار واحد
nonisolated struct FrameObservation: Sendable {
    /// هل الإضاءة ضعيفة
    let isTooDark: Bool
    /// مكان القطعة بنسب من 0 إلى 1، والأصل (0, 0) أعلى يسار الصورة كما يشوفها المستخدم.
    /// nil = ما لقينا قطعة
    let pieceBox: CGRect?
}

nonisolated enum FrameAnalyzer {

    /// يحلل إطار الفيديو. orientation = اتجاه الإطار لو ما قدرنا نلفه قبل (عادة .up)
    static func analyze(_ sampleBuffer: CMSampleBuffer,
                        orientation: CGImagePropertyOrientation) -> FrameObservation? {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let isTooDark = isTooDark(pixelBuffer, exifBrightness: exifBrightness(of: sampleBuffer))
        // لو الإضاءة ضعيفة ما يحتاج نشغل Vision، لأن الإضاءة أول أولوية
        let box = isTooDark ? nil : pieceBox(in: pixelBuffer, orientation: orientation)
        return FrameObservation(isTooDark: isTooDark, pieceBox: box)
    }

    // MARK: - الإضاءة

    /// قيمة السطوع اللي تحسبها الكاميرا نفسها (أدق من سطوع الصورة لأن الكاميرا تعوّض الظلام)
    private static func exifBrightness(of sampleBuffer: CMSampleBuffer) -> Double? {
        guard let metadata = CMCopyDictionaryOfAttachments(allocator: nil, target: sampleBuffer,
                                                           attachmentMode: kCMAttachmentMode_ShouldPropagate) as? [String: Any],
              let exif = metadata[kCGImagePropertyExifDictionary as String] as? [String: Any]
        else { return nil }
        return (exif[kCGImagePropertyExifBrightnessValue as String] as? NSNumber)?.doubleValue
    }

    private static func isTooDark(_ pixelBuffer: CVPixelBuffer, exifBrightness: Double?) -> Bool {
        if let exifBrightness, exifBrightness < FramingThresholds.minimumExifBrightness { return true }
        if let luma = meanLuma(pixelBuffer), luma < FramingThresholds.minimumMeanLuma { return true }
        return false
    }

    /// متوسط السطوع من أول طبقة (Y) في صيغة 420، نقرأ بكسل من كل 16 عشان يكون سريع
    private static func meanLuma(_ pixelBuffer: CVPixelBuffer) -> Double? {
        guard CVPixelBufferGetPlaneCount(pixelBuffer) >= 1 else { return nil }
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return nil }

        let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        let step = 16
        var total = 0, count = 0
        for y in stride(from: 0, to: height, by: step) {
            let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
            for x in stride(from: 0, to: width, by: step) {
                total += Int(row[x])
                count += 1
            }
        }
        return count > 0 ? Double(total) / Double(count) / 255 : nil
    }

    // MARK: - مكان القطعة (Vision)

    /// أكبر شي بارز في الصورة (نفس طريقة GarmentIsolation)، ويرجع المستطيل اللي يحيط فيه
    private static func pieceBox(in pixelBuffer: CVPixelBuffer,
                                 orientation: CGImagePropertyOrientation) -> CGRect? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])
        guard (try? handler.perform([request])) != nil,
              let observation = request.results?.first else { return nil }
        return largestInstanceBox(in: observation.instanceMask)
    }

    /// القناع فيه رقم لكل بكسل: 0 خلفية، وباقي الأرقام = رقم الشي. نختار الأكبر مساحة
    private static func largestInstanceBox(in mask: CVPixelBuffer) -> CGRect? {
        CVPixelBufferLockBaseAddress(mask, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(mask),
              CVPixelBufferGetPixelFormatType(mask) == kCVPixelFormatType_OneComponent8 else { return nil }

        let width = CVPixelBufferGetWidth(mask), height = CVPixelBufferGetHeight(mask)
        let rowBytes = CVPixelBufferGetBytesPerRow(mask)
        guard width > 0, height > 0 else { return nil }

        // لكل شي: عدد البكسلات وحدود المستطيل
        var counts = [Int](repeating: 0, count: 256)
        var minX = [Int](repeating: .max, count: 256), maxX = [Int](repeating: -1, count: 256)
        var minY = [Int](repeating: .max, count: 256), maxY = [Int](repeating: -1, count: 256)
        for y in 0..<height {
            let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
            for x in 0..<width {
                let label = Int(row[x])
                guard label != 0 else { continue }
                counts[label] += 1
                minX[label] = min(minX[label], x); maxX[label] = max(maxX[label], x)
                minY[label] = min(minY[label], y); maxY[label] = max(maxY[label], y)
            }
        }

        guard let best = counts.indices.dropFirst().max(by: { counts[$0] < counts[$1] }),
              Double(counts[best]) / Double(width * height) >= FramingThresholds.minimumPieceArea
        else { return nil }

        return CGRect(x: Double(minX[best]) / Double(width),
                      y: Double(minY[best]) / Double(height),
                      width: Double(maxX[best] - minX[best] + 1) / Double(width),
                      height: Double(maxY[best] - minY[best] + 1) / Double(height))
    }
}

// MARK: - التوجيه

/// توجيه واحد نعطيه للمستخدم
nonisolated enum FramingGuidance: Equatable, Sendable {
    case tooDark
    case noPiece
    case moveCloser, moveBack
    case moveUp, moveDown          // الجوال واقف
    case moveForward, moveBackward // الجوال نايم فوق القطعة
    case moveLeft, moveRight
    case straightenUpright, straightenFlat
    case ready

    /// يختار توجيه واحد بالأولوية: الإضاءة، وجود القطعة، المسافة، المكان، الميلان
    static func decide(frame: FrameObservation, tilt: TiltReading?) -> FramingGuidance {
        if frame.isTooDark { return .tooDark }
        guard let box = frame.pieceBox else { return .noPiece }

        let area = Double(box.width * box.height)
        if area < FramingThresholds.tooFarArea { return .moveCloser }
        if area > FramingThresholds.tooCloseArea { return .moveBack }

        // الصورة معدولة مثل ما يشوفها المستخدم، فاليمين يمين وفوق فوق
        let dx = Double(box.midX) - 0.5
        let dy = Double(box.midY) - 0.5
        let mode = tilt?.mode ?? .upright
        if max(abs(dx), abs(dy)) > FramingThresholds.centerTolerance {
            if abs(dx) >= abs(dy) {
                return dx < 0 ? .moveLeft : .moveRight
            }
            // القطعة في أعلى الصورة = نحرك الجوال لأعلاه
            switch mode {
            case .upright: return dy < 0 ? .moveUp : .moveDown
            case .flat:    return dy < 0 ? .moveForward : .moveBackward
            }
        }

        if let tilt, tilt.isTilted {
            return tilt.mode == .upright ? .straightenUpright : .straightenFlat
        }
        return .ready
    }

    /// الجملة اللي تنقال وتنكتب، بلغة التطبيق
    var message: String {
        switch self {
        case .tooDark:
            String(localized: "The light is too low. Turn on a light or move to a brighter place.", comment: "Spoken camera guidance when the scene is too dark.")
        case .noPiece:
            String(localized: "No piece in view. Point the camera at the piece.", comment: "Spoken camera guidance when no clothing piece is detected.")
        case .moveCloser:
            String(localized: "Move the phone closer to the piece", comment: "Spoken camera guidance when the clothing piece looks too small.")
        case .moveBack:
            String(localized: "Move the phone away from the piece", comment: "Spoken camera guidance when the clothing piece fills too much of the frame.")
        case .moveUp:
            String(localized: "Raise the phone", comment: "Spoken camera guidance while holding the phone upright: move the phone up.")
        case .moveDown:
            String(localized: "Lower the phone", comment: "Spoken camera guidance while holding the phone upright: move the phone down.")
        case .moveForward:
            String(localized: "Move the phone forward", comment: "Spoken camera guidance while holding the phone flat over the piece: move toward the top of the phone.")
        case .moveBackward:
            String(localized: "Move the phone backward", comment: "Spoken camera guidance while holding the phone flat over the piece: move toward the bottom of the phone.")
        case .moveLeft:
            String(localized: "Move the phone left", comment: "Spoken camera guidance: move the phone to the left.")
        case .moveRight:
            String(localized: "Move the phone right", comment: "Spoken camera guidance: move the phone to the right.")
        case .straightenUpright:
            String(localized: "Hold the phone straight up", comment: "Spoken camera guidance when the upright phone is tilted.")
        case .straightenFlat:
            String(localized: "Hold the phone level over the piece", comment: "Spoken camera guidance when the phone held flat over the piece is tilted.")
        case .ready:
            String(localized: "Great, take the photo now", comment: "Spoken camera guidance when the piece is well framed and the photo can be taken.")
        }
    }
}
