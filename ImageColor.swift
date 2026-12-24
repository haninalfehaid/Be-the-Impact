// ⚠️ نسخة احتياطية (Copy) – غير مستخدمة في التطبيق
// الألوان المعتمدة من GarmentColorAnalyzer في Services/ColorDetection

import UIKit

/// يطلع اللون الغالب من وسط الصورة ويرجعه بصيغة HEX مثل "#3A5BC7"
func dominantHex(of image: UIImage) -> String? {
    guard let cg = image.cgImage else { return nil }

    let w = cg.width, h = cg.height
    let crop = CGRect(x: w / 4, y: h / 4, width: w / 2, height: h / 2)
    guard let center = cg.cropping(to: crop) else { return nil }

    let side = 64
    var px = [UInt8](repeating: 0, count: side * side * 4)
    let drawn = px.withUnsafeMutableBytes { raw -> Bool in
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: raw.baseAddress, width: side, height: side,
                                  bitsPerComponent: 8, bytesPerRow: side * 4,
                                  space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        ctx.draw(center, in: CGRect(x: 0, y: 0, width: side, height: side))
        return true
    }
    guard drawn else { return nil }

    var buckets: [Int: (n: Int, r: Int, g: Int, b: Int)] = [:]
    for i in stride(from: 0, to: px.count, by: 4) {
        let r = Int(px[i]), g = Int(px[i + 1]), b = Int(px[i + 2])
        let key = (r / 32) * 100 + (g / 32) * 10 + (b / 32)
        let old = buckets[key] ?? (0, 0, 0, 0)
        buckets[key] = (old.n + 1, old.r + r, old.g + g, old.b + b)
    }
    guard let top = buckets.values.max(by: { $0.n < $1.n }), top.n > 0 else { return nil }

    return String(format: "#%02X%02X%02X", top.r / top.n, top.g / top.n, top.b / top.n)
}

/// تاخذ صورتي القطعتين وترجع الوصف الجاهز للعرض
func harmonyTitle(_ image1: UIImage, _ image2: UIImage) -> String {
    guard let hex1 = dominantHex(of: image1),
          let hex2 = dominantHex(of: image2),
          let a = LabColor(hex: hex1),
          let b = LabColor(hex: hex2)
    else {
        return "ما قدرنا نحدد الألوان، صوّر مرة ثانية"
    }
    return Match(score: harmonyScore(a, b)).title
}
