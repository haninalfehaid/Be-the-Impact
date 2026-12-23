import Foundation

/// CIELAB color. l = lightness, chroma = color strength, hue = angle in degrees (0...360).
nonisolated struct GarmentLab: Equatable, Sendable {
    let l: Double
    let a: Double
    let b: Double

    var chroma: Double { (a * a + b * b).squareRoot() }

    var hue: Double {
        let h = atan2(b, a) * 180 / .pi
        return h < 0 ? h + 360 : h
    }
}

/// Conversions: sRGB -> linear -> XYZ (D65) -> LAB, and the CIEDE2000 difference.
nonisolated enum GarmentColorScience {

    private static let white = (x: 0.95047, y: 1.0, z: 1.08883)

    static func srgbToLinear(_ c: Double) -> Double {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    static func linearToSrgb(_ v: Double) -> Double {
        v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055
    }

    static func lab(r: Double, g: Double, b: Double) -> GarmentLab {
        let r = srgbToLinear(r), g = srgbToLinear(g), b = srgbToLinear(b)
        let x = 0.4124564 * r + 0.3575761 * g + 0.1804375 * b
        let y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
        let z = 0.0193339 * r + 0.1191920 * g + 0.9503041 * b
        func f(_ t: Double) -> Double {
            let d = 6.0 / 29.0
            return t > d * d * d ? cbrt(t) : t / (3 * d * d) + 4.0 / 29.0
        }
        let fx = f(x / white.x), fy = f(y / white.y), fz = f(z / white.z)
        return GarmentLab(l: 116 * fy - 16, a: 500 * (fx - fy), b: 200 * (fy - fz))
    }

    /// sRGB components (0...1).
    static func srgb(_ lab: GarmentLab) -> (r: Double, g: Double, b: Double) {
        func inverse(_ t: Double) -> Double {
            let d = 6.0 / 29.0
            return t > d ? t * t * t : 3 * d * d * (t - 4.0 / 29.0)
        }
        let fy = (lab.l + 16) / 116
        let x = inverse(fy + lab.a / 500) * white.x
        let y = inverse(fy) * white.y
        let z = inverse(fy - lab.b / 200) * white.z
        func component(_ v: Double) -> Double { min(max(linearToSrgb(v), 0), 1) }
        return (component(3.2404542 * x - 1.5371385 * y - 0.4985314 * z),
                component(-0.9692660 * x + 1.8760108 * y + 0.0415560 * z),
                component(0.0556434 * x - 0.2040259 * y + 1.0572252 * z))
    }

    /// CIEDE2000 color difference.
    static func deltaE2000(_ c1: GarmentLab, _ c2: GarmentLab) -> Double {
        let rad = Double.pi / 180
        let C1 = (c1.a * c1.a + c1.b * c1.b).squareRoot()
        let C2 = (c2.a * c2.a + c2.b * c2.b).squareRoot()
        let Cbar = (C1 + C2) / 2
        let Cbar7 = pow(Cbar, 7)
        let G = 0.5 * (1 - (Cbar7 / (Cbar7 + pow(25, 7))).squareRoot())
        let a1p = (1 + G) * c1.a, a2p = (1 + G) * c2.a
        let C1p = (a1p * a1p + c1.b * c1.b).squareRoot()
        let C2p = (a2p * a2p + c2.b * c2.b).squareRoot()

        func hp(_ b: Double, _ ap: Double) -> Double {
            if b == 0 && ap == 0 { return 0 }
            let h = atan2(b, ap) / rad
            return h < 0 ? h + 360 : h
        }
        let h1p = hp(c1.b, a1p), h2p = hp(c2.b, a2p)

        let dLp = c2.l - c1.l
        let dCp = C2p - C1p
        var dhp = 0.0
        if C1p * C2p != 0 {
            let d = h2p - h1p
            if abs(d) <= 180 { dhp = d } else if d > 180 { dhp = d - 360 } else { dhp = d + 360 }
        }
        let dHp = 2 * (C1p * C2p).squareRoot() * sin(dhp / 2 * rad)

        let Lbarp = (c1.l + c2.l) / 2
        let Cbarp = (C1p + C2p) / 2
        var hbarp = h1p + h2p
        if C1p * C2p != 0 {
            if abs(h1p - h2p) <= 180 { hbarp = (h1p + h2p) / 2 }
            else if h1p + h2p < 360 { hbarp = (h1p + h2p + 360) / 2 }
            else { hbarp = (h1p + h2p - 360) / 2 }
        }
        let T = 1 - 0.17 * cos((hbarp - 30) * rad) + 0.24 * cos(2 * hbarp * rad)
            + 0.32 * cos((3 * hbarp + 6) * rad) - 0.20 * cos((4 * hbarp - 63) * rad)
        let dTheta = 30 * exp(-pow((hbarp - 275) / 25, 2))
        let Cbarp7 = pow(Cbarp, 7)
        let Rc = 2 * (Cbarp7 / (Cbarp7 + pow(25, 7))).squareRoot()
        let Lm = (Lbarp - 50) * (Lbarp - 50)
        let Sl = 1 + 0.015 * Lm / (20 + Lm).squareRoot()
        let Sc = 1 + 0.045 * Cbarp
        let Sh = 1 + 0.015 * Cbarp * T
        let Rt = -sin(2 * dTheta * rad) * Rc

        let tl = dLp / Sl, tc = dCp / Sc, th = dHp / Sh
        return (tl * tl + tc * tc + th * th + Rt * tc * th).squareRoot()
    }

    static func median(_ values: [Double]) -> Double { percentile(values, 0.5) }

    /// Linear interpolation between ranks. p is 0...1.
    static func percentile(_ values: [Double], _ p: Double) -> Double {
        guard !values.isEmpty else { return .nan }
        let sorted = values.sorted()
        let position = min(max(p, 0), 1) * Double(sorted.count - 1)
        let low = Int(position.rounded(.down)), high = Int(position.rounded(.up))
        return low == high ? sorted[low] : sorted[low] + (sorted[high] - sorted[low]) * (position - Double(low))
    }
}
