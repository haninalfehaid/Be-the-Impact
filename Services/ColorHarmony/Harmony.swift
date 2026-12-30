//
//  Harmony.swift
//  Be the Impact
//
//  Created by Raghad Alqahtani on 15/07/1448 AH.
//

import Foundation

/// اللون بصيغة CIELAB LCh (اللي تحتاجه المعادلة)
struct LabColor {
    let l: Double  // الإضاءة 0...100
    let c: Double  // التشبع
    let h: Double  // درجة اللون 0..<360

    /// من كود HEX مثل "#3A5BC7"
    init?(hex: String) {
        let s = hex.replacingOccurrences(of: "#", with: "")
        guard s.count == 6, let v = Int(s, radix: 16) else { return nil }
        func lin(_ x: Int) -> Double {
            let u = Double(x) / 255
            return u <= 0.04045 ? u / 12.92 : pow((u + 0.055) / 1.055, 2.4)
        }
        func f(_ t: Double) -> Double { t > 0.008856 ? cbrt(t) : 7.787 * t + 16.0 / 116.0 }
        let r = lin((v >> 16) & 255), g = lin((v >> 8) & 255), b = lin(v & 255)
        let x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047)
        let y = f(0.2126 * r + 0.7152 * g + 0.0722 * b)
        let z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
        let a = 500 * (x - y), bb = 200 * (y - z)
        l = 116 * y - 16
        c = hypot(a, bb)
        let deg = atan2(bb, a) * 180 / .pi
        h = deg < 0 ? deg + 360 : deg
    }
}

/// معادلة Ou & Luo (2006). الأعلى = أكثر تناسقا، وليست نسبة مئوية
func harmonyScore(_ a: LabColor, _ b: LabColor) -> Double {
    func rad(_ d: Double) -> Double { d * .pi / 180 }
    let dH = 2 * sqrt(a.c * b.c) * sin(rad(a.h - b.h) / 2)
    let dC = sqrt(dH * dH + pow((a.c - b.c) / 1.46, 2))
    let hc = 0.04 + 0.53 * tanh(0.8 - 0.045 * dC)
    let lSum: Double = a.l + b.l
    let lDiff: Double = abs(a.l - b.l)
    let hlSum: Double = 0.28 + 0.54 * tanh(-3.88 + 0.029 * lSum)
    let hlDiff: Double = 0.14 + 0.15 * tanh(-2 + 0.2 * lDiff)
    let hl: Double = hlSum + hlDiff
    func hsy(_ x: LabColor) -> Double {
        let ec = 0.5 + 0.5 * tanh(-2 + 0.5 * x.c)
        let hs = -0.08 - 0.14 * sin(rad(x.h + 50)) - 0.07 * sin(rad(2 * x.h + 90))
        let t = (90 - x.h) / 10
        let ey: Double = (0.22 * x.l - 12.8) / 10 * exp(t - exp(t))
        return ec * (hs + ey)
    }
    return hc + hl + hsy(a) + hsy(b)
}

/// تحويل الرقم لوصف. الحدود 0.8 و 0.2 بداية وتحتاج تعديل بعد التجربة
enum Match {
    case great, good, ok, weak

    /// من نقاط ColorMatcher (0...100)، وهذا المستخدم في التطبيق
    init(points: Double) {
        if points >= 80 { self = .great }
        else if points >= 65 { self = .good }
        else if points >= 50 { self = .ok }
        else { self = .weak }
    }

    init(score: Double) {
        if score >= 0.8 { self = .great }
        else if score >= 0.2 { self = .ok }
        else { self = .weak }
    }

    var title: String {
        switch self {
        case .great: return String(localized: "Excellent match", comment: "Match rating for two pieces: best level.")
        case .good:  return String(localized: "Good match", comment: "Match rating for two pieces: second-best level.")
        case .ok:    return String(localized: "Acceptable match", comment: "Match rating for two pieces: middle level.")
        case .weak:  return String(localized: "Poor match", comment: "Match rating for two pieces: lowest level.")
        }
    }
}
