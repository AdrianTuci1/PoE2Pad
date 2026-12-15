// PoE2Pad icon: a forged spiked medallion, a silver gamepad, steel feathered wings and red "II" blades coming out of
// the medallion downwards, on black with blood-red smoke. The drawing is deterministic.
// Usage: swift icon.swift <folder>. Writes emblem.png and bg.png (the AppIcon.icon layers, 1024 × 1024) and flat.png
// (a flat icon on the macOS grid: an 824 of 1024 rounded square with a shadow) for systems before macOS 26.
import AppKit

let S = 1024
let out = URL(fileURLWithPath: CommandLine.arguments[1])
typealias F = CGFloat
var K: F = 1  // current scale: shadows are given in canvas pixels, not in glyph coordinates

func rgb(_ hex: UInt32, _ a: F = 1) -> CGColor {
    CGColor(srgbRed: F(hex >> 16 & 255) / 255, green: F(hex >> 8 & 255) / 255, blue: F(hex & 255) / 255, alpha: a)
}
func grad(_ c: [UInt32], _ a: [F]? = nil) -> CGGradient {
    CGGradient(colorsSpace: nil, colors: c.enumerated().map { rgb($0.element, a?[$0.offset] ?? 1) } as CFArray, locations: nil)!
}
let both: CGGradientDrawingOptions = [.drawsBeforeStartLocation, .drawsAfterEndLocation]
var seed: UInt64 = 7
func rnd() -> F { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return F((seed >> 33) % 100000) / 100000 }
func pt(_ x: F, _ y: F) -> CGPoint { CGPoint(x: x, y: y) }
func poly(_ p: [(F, F)]) -> CGPath {
    let r = CGMutablePath(); r.move(to: pt(p[0].0, p[0].1)); for q in p.dropFirst() { r.addLine(to: pt(q.0, q.1)) }; r.closeSubpath(); return r
}
func circle(_ x: F, _ y: F, _ r: F) -> CGPath { CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil) }
func stroke(_ p: CGPath, _ w: F, cap: CGLineCap = .butt, join: CGLineJoin = .miter) -> CGPath {
    p.copy(strokingWithWidth: w, lineCap: cap, lineJoin: join, miterLimit: 6)
}
func radial(_ c: CGContext, _ cols: [UInt32], _ a: [F], _ x: F, _ y: F, _ r: F) {
    c.drawRadialGradient(grad(cols, a), startCenter: pt(x, y), startRadius: 0, endCenter: pt(x, y), endRadius: r, options: [])
}

// Metal: dark outline with a shadow, top-to-bottom fill, a rim of width rimW with its own gradient.
struct Metal { var fill: [UInt32]; var rim: [UInt32]? = nil; var rimW: F = 6; var edge: UInt32 = 0x070505; var edgeW: F = 4 }
func metal(_ c: CGContext, _ p: CGPath, _ m: Metal, shadow: F = 0) {
    let b = p.boundingBoxOfPath
    c.saveGState()
    if shadow > 0 { c.setShadow(offset: CGSize(width: 0, height: -shadow * 0.4 * K), blur: shadow * K, color: rgb(0, 0.8)) }
    c.addPath(p); c.setFillColor(rgb(m.edge)); c.setStrokeColor(rgb(m.edge)); c.setLineWidth(m.edgeW * 2); c.setLineJoin(.round)
    c.drawPath(using: .fillStroke)
    c.restoreGState()
    c.saveGState(); c.addPath(p); c.clip()
    c.drawLinearGradient(grad(m.fill), start: pt(0, b.maxY), end: pt(0, b.minY), options: both)
    if let r = m.rim {
        c.addPath(stroke(p, m.rimW * 2)); c.clip()
        c.drawLinearGradient(grad(r), start: pt(0, b.maxY), end: pt(0, b.minY), options: both)
    }
    c.restoreGState()
}

let iron = Metal(fill: [0x5A565C, 0x2E2B30, 0x121013], rim: [0x8C8890, 0x3A373C, 0x1A181B], rimW: 4)
let steel = Metal(fill: [0x8A868C, 0x4A474C, 0x1E1C20], rim: [0xF4EEE2, 0xBDB3A2, 0x6F665A], rimW: 5)
let ironSilver = Metal(fill: [0x56525A, 0x2A272C, 0x100E11], rim: [0xF4EEE2, 0xBDB3A2, 0x6F665A], rimW: 7)
let silver = Metal(fill: [0xF6F1E7, 0xCFC5B4, 0x857A6A], rim: [0xFFFFFF, 0xE4DBCB, 0x5E554A], rimW: 6)

func pad(_ s: F, _ oy: F) -> (CGPath, (F, F) -> CGPoint) {
    func p(_ x: F, _ y: F) -> CGPoint { pt((x - 9) * s, (y - 7.65) * s + oy) }
    let b = CGMutablePath()
    b.move(to: p(5.5, 12.5)); b.addLine(to: p(12.5, 12.5))
    b.addCurve(to: p(17, 4.5), control1: p(15.5, 12.5), control2: p(17.5, 7.5))
    b.addCurve(to: p(12.5, 6.5), control1: p(16.6, 2.8), control2: p(14, 4.5))
    b.addLine(to: p(5.5, 6.5))
    b.addCurve(to: p(1, 4.5), control1: p(4, 4.5), control2: p(1.4, 2.8))
    b.addCurve(to: p(5.5, 12.5), control1: p(0.5, 7.5), control2: p(2.5, 12.5))
    b.closeSubpath()
    return (b, p)
}
// D-pad on the left, four buttons on the right.
func padDetails(_ c: CGContext, _ p: (F, F) -> CGPoint, _ s: F, _ m: Metal) {
    let d = p(4.3, 9.3), a = 1.0 * s, w = 0.34 * s
    let cross = CGMutablePath()
    cross.addRect(CGRect(x: d.x - a, y: d.y - w, width: 2 * a, height: 2 * w)); cross.addRect(CGRect(x: d.x - w, y: d.y - a, width: 2 * w, height: 2 * a))
    metal(c, cross, m)
    let q = p(13.7, 9.3)
    for (dx, dy) in [(0.8, 0), (-0.8, 0), (0, 0.8), (0, -0.8)] as [(F, F)] { metal(c, circle(q.x + dx * s, q.y + dy * s, 0.36 * s), m) }
}

// Feather: the shaft leaves root at angle ang; the tip bends down by bend.
func feather(_ root: CGPoint, _ ang: F, _ len: F, _ w: F, _ bend: F) -> (CGPath, CGPath) {
    let a = ang * .pi / 180
    func m(_ u: F, _ v: F) -> CGPoint { let vv = v - bend * u * u / (len * len); return pt(root.x + u * cos(a) - vv * sin(a), root.y + u * sin(a) + vv * cos(a)) }
    let f = CGMutablePath()
    f.move(to: m(0, -w / 2))
    f.addCurve(to: m(len, 0), control1: m(len * 0.45, -w * 0.62), control2: m(len * 0.86, -w * 0.5))
    f.addCurve(to: m(0, w / 2), control1: m(len * 0.8, w * 0.42), control2: m(len * 0.4, w * 0.58))
    f.closeSubpath()
    let rib = CGMutablePath(); rib.move(to: m(len * 0.1, 0)); rib.addQuadCurve(to: m(len * 0.93, 0), control: m(len * 0.5, 0))
    return (f, rib)
}
func wing(_ c: CGContext, root: CGPoint, n: Int, a0: F, da: F, l0: F, dl: F, w: F, bend: F, m: Metal, rib: UInt32) {
    func one(_ f: (CGPath, CGPath)) {
        metal(c, f.0, m, shadow: 7)
        c.addPath(f.1); c.setStrokeColor(rgb(rib, 0.55)); c.setLineWidth(2.5); c.strokePath()
    }
    for i in (0..<n).reversed() { one(feather(root, a0 - F(i) * da, l0 - F(i) * dl, w, bend)) }
    for i in (0..<n - 1).reversed() { one(feather(pt(root.x, root.y + 8), a0 + 4 - F(i) * da * 1.05, (l0 - F(i) * dl) * 0.56, w * 0.9, bend * 0.4)) }
}
func spike(_ ang: F, _ r0: F, _ r1: F, _ w: F, cx: F = 0, cy: F = 0) -> CGPath {
    let a = ang * .pi / 180, h = r1 - r0
    func m(_ r: F, _ t: F) -> (F, F) { (cx + r * cos(a) - t * sin(a), cy + r * sin(a) + t * cos(a)) }
    return poly([m(r0, -w * 0.45), m(r0 + h * 0.22, -w), m(r1, 0), m(r0 + h * 0.22, w), m(r0, w * 0.45)])
}

// Red crystal blade: two facets, a light edge, a glow.
func blade(_ c: CGContext, cx: F, top: F, sh: F, tip: F, hw: F, pointed: Bool) {
    let t2 = pointed ? top - hw * 2.2 : top - 14
    let l: [(F, F)] = [(cx, top), (cx, tip), (cx - hw * 0.8, sh), (cx - hw, t2)]
    let r: [(F, F)] = [(cx, top), (cx + hw, pointed ? t2 : top + 6), (cx + hw * 0.8, sh), (cx, tip)]
    let whole = poly([l[3], l[0], r[1], r[2], r[3], l[2]])
    c.saveGState()
    c.setShadow(offset: .zero, blur: 20 * K, color: rgb(0xE01A12, 0.85))
    c.addPath(whole); c.setFillColor(rgb(0x2A0204)); c.setStrokeColor(rgb(0x2A0204)); c.setLineWidth(9); c.setLineJoin(.round); c.drawPath(using: .fillStroke)
    c.restoreGState()
    for (q, g) in [(l, [0xFF8466, 0xD8261F, 0x8C0A10] as [UInt32]), (r, [0xB51A1A, 0x7A0A0E, 0x3E0205])] {
        c.saveGState(); c.addPath(poly(q)); c.clip()
        c.drawLinearGradient(grad(g), start: pt(0, top), end: pt(0, tip), options: both)
        c.restoreGState()
    }
    c.setStrokeColor(rgb(0xFFD9C8, 0.7)); c.setLineWidth(2.5); c.move(to: pt(cx, top - 4)); c.addLine(to: pt(cx, tip + 30)); c.strokePath()
}
func blades(_ c: CGContext, cx: F, top: F, sh: F, tip: F, hw: F, pointed: Bool) {
    for sx in [1, -1] as [F] { c.saveGState(); c.scaleBy(x: sx, y: 1); blade(c, cx: -cx, top: top, sh: sh, tip: tip, hw: hw, pointed: pointed); c.restoreGState() }
}

// Scratches over the metal already drawn (only where there is metal).
func weather(_ c: CGContext, _ n: Int) {
    c.setBlendMode(.sourceAtop)
    for _ in 0..<n {
        let x = rnd() * 1000 - 500, y = rnd() * 1000 - 500, r = 1 + rnd() * 5
        c.setFillColor(rnd() < 0.6 ? rgb(0, 0.08 + rnd() * 0.12) : rgb(0xFFFFFF, 0.04 + rnd() * 0.08))
        c.fillEllipse(in: CGRect(x: x, y: y, width: r * (1 + rnd() * 2), height: r))
    }
    for _ in 0..<n / 10 {
        let x = rnd() * 1000 - 500, y = rnd() * 1000 - 500, a = rnd() * 6.28, l = 10 + rnd() * 40
        c.setStrokeColor(rgb(0, 0.14)); c.setLineWidth(1.4); c.move(to: pt(x, y)); c.addLine(to: pt(x + l * cos(a), y + l * sin(a))); c.strokePath()
    }
    c.setBlendMode(.normal)
}
func smoke(_ c: CGContext, n: Int, cy: F, spread: F, cols: [UInt32]) {
    for _ in 0..<n {
        let a = rnd() * 6.28, d = rnd() * spread, r = 90 + rnd() * 170
        radial(c, [cols[Int(rnd() * F(cols.count)) % cols.count], 0x000000], [0.10 + rnd() * 0.20, 0], d * cos(a), cy + d * sin(a) * 0.85, r)
    }
}

// ───── Glyph: round forged medallion, silver gamepad, "II" blades pointing down ─────
func g1(_ c: CGContext) {
    c.beginTransparencyLayer(auxiliaryInfo: nil)
    for sx in [1, -1] as [F] {
        c.saveGState(); c.scaleBy(x: sx, y: 1)
        wing(c, root: pt(150, 50), n: 7, a0: 26, da: 11.5, l0: 346, dl: 27, w: 84, bend: 52, m: steel, rib: 0xD8CFC0)
        c.restoreGState()
    }
    for (a, r1, w) in [(90, 456, 32), (64, 372, 22), (116, 372, 22), (42, 330, 17), (138, 330, 17),
                       (-56, 350, 20), (-124, 350, 20), (-36, 318, 15), (-144, 318, 15)] as [(F, F, F)] {
        metal(c, spike(a, 252, r1, w), ironSilver, shadow: 6)
    }
    // Medallion field: dark glass with rays.
    c.saveGState(); c.addPath(circle(0, 0, 220)); c.clip()
    c.setFillColor(rgb(0x0B0506)); c.fill(CGRect(x: -300, y: -300, width: 600, height: 600))
    radial(c, [0x7A1210, 0x2A0607, 0x0B0506], [1, 1, 1], 0, 20, 220)
    for i in 0..<24 {
        let a = F(i) * 15 * .pi / 180
        c.setStrokeColor(rgb(0x050303, 0.9)); c.setLineWidth(7); c.move(to: pt(60 * cos(a), 60 * sin(a))); c.addLine(to: pt(250 * cos(a), 250 * sin(a))); c.strokePath()
    }
    c.restoreGState()
    metal(c, stroke(circle(0, 0, 236), 58), iron, shadow: 10)
    metal(c, stroke(circle(0, 0, 264), 9), silver)
    metal(c, stroke(circle(0, 0, 208), 9), silver)
    for i in 0..<24 { let a = (F(i) * 15 + 7.5) * .pi / 180; metal(c, circle(236 * cos(a), 236 * sin(a), 7), silver, shadow: 0) }
    let (body, p) = pad(33.5, 4)
    metal(c, body, Metal(fill: silver.fill, rim: silver.rim, rimW: 9, edgeW: 7), shadow: 16)
    padDetails(c, p, 33.5, Metal(fill: [0x1A1617, 0x3A3436], edge: 0x8A8072, edgeW: 2))
    weather(c, 2600)
    c.endTransparencyLayer()
    blades(c, cx: 60, top: 236, sh: -250, tip: -412, hw: 38, pointed: true)
}
func g1bg(_ c: CGContext) {
    c.setFillColor(rgb(0x060303)); c.fill(CGRect(x: -512, y: -512, width: 1024, height: 1024))
    radial(c, [0xA41814, 0x5A0A0A, 0x060303], [1, 0.75, 0], 0, 10, 620)
    seed = 11; smoke(c, n: 46, cy: 0, spread: 420, cols: [0xB3201A, 0x7A0E0E, 0x3A0505, 0x000000])
    c.drawRadialGradient(grad([0, 0], [0, 0.7]), startCenter: .zero, startRadius: 420, endCenter: .zero, endRadius: 740, options: both)
}

func png(_ name: String, _ draw: (CGContext) -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: S, pixelsHigh: S, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(NSGraphicsContext.current!.cgContext)
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name))
}
func centred(_ c: CGContext, _ k: F, _ draw: (CGContext) -> Void) {
    c.saveGState(); c.translateBy(x: 512, y: 512); c.scaleBy(x: k, y: k); K = k; draw(c); c.restoreGState()
}
png("emblem.png") { centred($0, 1, g1) }
png("bg.png") { centred($0, 1, g1bg) }
png("flat.png") { c in
    let shape = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: CGColor(gray: 0, alpha: 0.35))
    c.addPath(shape); c.setFillColor(rgb(0)); c.fillPath()
    c.restoreGState()
    c.saveGState(); c.addPath(shape); c.clip(); centred(c, 824.0 / 1024, g1bg); centred(c, 824.0 / 1024, g1); c.restoreGState()
}
