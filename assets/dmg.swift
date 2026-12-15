// DMG window background, 660 × 400, in the icon's colors. Usage: swift dmg.swift <folder>; writes dmg.png and
// dmg@2x.png. Icon positions in the window (set in build.sh): the app at (170, 200), Applications at (490, 200),
// from the top-left corner; the origin here is at the bottom, so y = 400 − y.
// Finder draws the icon labels itself, black in light mode and white in dark mode; mid-tone plates under them keep
// the labels readable in both.
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
func grad(_ c: [UInt32], _ a: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: nil, colors: zip(c, a).map { rgb($0.0, $0.1) } as CFArray, locations: nil)!
}
var seed: UInt64 = 5
func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 100000) / 100000 }

for scale: CGFloat in [1, 2] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 660 * Int(scale), pixelsHigh: 400 * Int(scale), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: scale, y: scale)
    let all = CGRect(x: 0, y: 0, width: 660, height: 400)
    func radial(_ c: [UInt32], _ a: [CGFloat], _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        ctx.drawRadialGradient(grad(c, a), startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
    }
    // Black background, blood-red glow and smoke, darkening towards the edges.
    ctx.setFillColor(rgb(0x060303)); ctx.fill(all)
    radial([0x8E1612, 0x4A0909, 0x060303], [0.9, 0.55, 0], 330, 215, 380)
    seed = 5
    for _ in 0..<40 {
        let x = rnd() * 660, y = 120 + rnd() * 220, r = 40 + rnd() * 90
        radial([[0xB3201A, 0x7A0E0E, 0x3A0505][Int(rnd() * 3) % 3], 0], [0.08 + rnd() * 0.14, 0], x, y, r)
    }
    radial([0xE0261C, 0xE0261C], [0.35, 0], 170, 200, 95)  // behind the app icon
    ctx.drawRadialGradient(grad([0, 0], [0, 0.75]), startCenter: CGPoint(x: 330, y: 200), startRadius: 260,
                           endCenter: CGPoint(x: 330, y: 200), endRadius: 470, options: [.drawsAfterEndLocation])
    // Plates under the labels: mid-tone metal in a dark iron frame, with rivets along the edges.
    for x: CGFloat in [170, 490] {
        let r = CGRect(x: x - 72, y: 400 - 293, width: 144, height: 26)
        let p = CGPath(roundedRect: r, cornerWidth: 5, cornerHeight: 5, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: rgb(0, 0.8))
        ctx.addPath(p); ctx.setFillColor(rgb(0x1E1A1B)); ctx.setStrokeColor(rgb(0x1E1A1B)); ctx.setLineWidth(5); ctx.drawPath(using: .fillStroke)
        ctx.restoreGState()
        ctx.saveGState(); ctx.addPath(p); ctx.clip()
        ctx.drawLinearGradient(grad([0x8E867E, 0x6F6862, 0x5A544F], [1, 1, 1]), start: CGPoint(x: 0, y: r.maxY), end: CGPoint(x: 0, y: r.minY), options: [])
        ctx.setFillColor(rgb(0xE8E0D2, 0.45)); ctx.fill(CGRect(x: r.minX, y: r.maxY - 1, width: r.width, height: 1))
        ctx.restoreGState()
        for rx in [r.minX + 7, r.maxX - 7] {
            ctx.setFillColor(rgb(0x2A2526)); ctx.fillEllipse(in: CGRect(x: rx - 2.5, y: r.midY - 2.5, width: 5, height: 5))
            ctx.setFillColor(rgb(0xD8CFC0, 0.8)); ctx.fillEllipse(in: CGRect(x: rx - 1.5, y: r.midY - 0.5, width: 2, height: 2))
        }
    }
    func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color: UInt32, top: CGFloat) {
        let a = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight),
                                                           .foregroundColor: NSColor(cgColor: rgb(color))!])
        a.draw(at: NSPoint(x: 330 - a.size().width / 2, y: 400 - top - a.size().height / 2))
    }
    text("Перетащите PoE2Pad в папку «Программы»", size: 17, weight: .semibold, color: 0xEDE6DA, top: 47)
    text("Drag PoE2Pad to the Applications folder", size: 12, weight: .regular, color: 0xA89F92, top: 72)
    // Silver arrow; the head is two 14 pt strokes at ±30° to the tangent at the end of the curve.
    let a = CGPoint(x: 255, y: 400 - 205), e = CGPoint(x: 402, y: 400 - 196), c = CGPoint(x: 330, y: 400 - 160)
    ctx.setShadow(offset: .zero, blur: 6, color: rgb(0xE0261C, 0.6))
    ctx.setStrokeColor(rgb(0xD8CFC0)); ctx.setLineWidth(3.5); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.move(to: a); ctx.addQuadCurve(to: e, control: c)
    let back = atan2(c.y - e.y, c.x - e.x)
    func barb(_ d: CGFloat) -> CGPoint { CGPoint(x: e.x + 14 * cos(back + d), y: e.y + 14 * sin(back + d)) }
    ctx.move(to: barb(.pi / 6)); ctx.addLine(to: e); ctx.addLine(to: barb(-.pi / 6)); ctx.strokePath()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(scale == 1 ? "dmg.png" : "dmg@2x.png"))
}
