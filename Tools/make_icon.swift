// Vẽ icon GMKeyboard bằng code.
//   swift Tools/make_icon.swift <thư-mục-ra> <nib|pencil|quill>   -> AppIcon.iconset + preview.png
//   swift Tools/make_icon.swift <thư-mục-ra> compare           -> compare.png (3 phương án)
import AppKit

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func withShadow(_ c: NSColor, dy: CGFloat, blur: CGFloat, _ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow()
    sh.shadowColor = c
    sh.shadowOffset = NSSize(width: 0, height: -dy)
    sh.shadowBlurRadius = blur
    sh.set()
    body()
    NSGraphicsContext.restoreGraphicsState()
}

/// Nền hình vuông bo góc theo lưới 1024 của macOS. Trả về path để clip.
func background(_ u: CGFloat, top: UInt32, bottom: UInt32) -> NSBezierPath {
    let path = NSBezierPath(roundedRect: NSRect(x: 100 * u, y: 100 * u, width: 824 * u, height: 824 * u),
                            xRadius: 185 * u, yRadius: 185 * u)
    withShadow(color(0x000000, 0.28), dy: 10 * u, blur: 24 * u) {
        color(bottom).setFill(); path.fill()
    }
    NSGradient(starting: color(top), ending: color(bottom))!.draw(in: path, angle: -90)
    NSGradient(starting: color(0xFFFFFF, 0.16), ending: color(0xFFFFFF, 0))!
        .draw(in: path, relativeCenterPosition: NSPoint(x: 0, y: 0.75))
    return path
}

// MARK: - Phương án 1: Ngòi bút máy

func paintNib(_ u: CGFloat) {
    let bg = background(u, top: 0x1E6B4C, bottom: 0x0A2E21)
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()
    let zoom = NSAffineTransform()
    zoom.translateX(by: 512 * u, yBy: 500 * u)
    zoom.scale(by: 0.86)
    zoom.translateX(by: -512 * u, yBy: -512 * u)
    zoom.concat()

    let nib = NSBezierPath()
    nib.move(to: NSPoint(x: 512 * u, y: 200 * u))                       // mũi ngòi
    nib.curve(to: NSPoint(x: 312 * u, y: 640 * u),
              controlPoint1: NSPoint(x: 420 * u, y: 330 * u), controlPoint2: NSPoint(x: 300 * u, y: 500 * u))
    nib.curve(to: NSPoint(x: 382 * u, y: 830 * u),
              controlPoint1: NSPoint(x: 318 * u, y: 730 * u), controlPoint2: NSPoint(x: 360 * u, y: 790 * u))
    nib.line(to: NSPoint(x: 642 * u, y: 830 * u))
    nib.curve(to: NSPoint(x: 712 * u, y: 640 * u),
              controlPoint1: NSPoint(x: 664 * u, y: 790 * u), controlPoint2: NSPoint(x: 706 * u, y: 730 * u))
    nib.curve(to: NSPoint(x: 512 * u, y: 200 * u),
              controlPoint1: NSPoint(x: 724 * u, y: 500 * u), controlPoint2: NSPoint(x: 604 * u, y: 330 * u))
    nib.close()

    withShadow(color(0x000000, 0.45), dy: 18 * u, blur: 34 * u) {
        color(0xD9A93F).setFill(); nib.fill()
    }
    NSGradient(starting: color(0xF8DC8C), ending: color(0xC48F2C))!.draw(in: nib, angle: -90)

    // Nửa phải tối hơn -> khối
    NSGraphicsContext.saveGraphicsState()
    nib.addClip()
    color(0x7A4E0E, 0.18).setFill()
    NSRect(x: 512 * u, y: 0, width: 512 * u, height: 1024 * u).fill()
    // Đường viền vai ngòi
    let band = NSBezierPath()
    band.move(to: NSPoint(x: 330 * u, y: 735 * u))
    band.curve(to: NSPoint(x: 694 * u, y: 735 * u),
               controlPoint1: NSPoint(x: 440 * u, y: 700 * u), controlPoint2: NSPoint(x: 584 * u, y: 700 * u))
    band.lineWidth = 10 * u
    color(0x8A5A12, 0.55).setStroke()
    band.stroke()
    NSGraphicsContext.restoreGraphicsState()

    // Khe ngòi + lỗ thở
    let slit = NSBezierPath()
    slit.move(to: NSPoint(x: 512 * u, y: 196 * u))
    slit.line(to: NSPoint(x: 512 * u, y: 520 * u))
    slit.lineWidth = 12 * u
    color(0x0F3A2A).setStroke()
    slit.stroke()
    color(0x0F3A2A).setFill()
    NSBezierPath(ovalIn: NSRect(x: 476 * u, y: 506 * u, width: 72 * u, height: 72 * u)).fill()

    NSGraphicsContext.restoreGraphicsState()
}

// MARK: - Phương án 2: Bút chì

func paintPencil(_ u: CGFloat) {
    let bg = background(u, top: 0xFFFDF7, bottom: 0xEDE4D0)
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()

    let t = NSAffineTransform()
    t.translateX(by: 512 * u, yBy: 512 * u)
    t.rotate(byDegrees: 45)
    t.concat()

    let w: CGFloat = 150 * u, h = w / 2
    func rect(_ x0: CGFloat, _ x1: CGFloat, _ y0: CGFloat, _ y1: CGFloat) -> NSRect {
        NSRect(x: x0 * u, y: y0, width: (x1 - x0) * u, height: y1 - y0)
    }

    // Bóng
    withShadow(color(0x6B5530, 0.35), dy: 18 * u, blur: 30 * u) {
        color(0xF2B830).setFill()
        NSBezierPath(rect: rect(-160, 320, -h, h)).fill()
    }
    // Gỗ vót
    let wood = NSBezierPath()
    wood.move(to: NSPoint(x: -160 * u, y: h))
    wood.line(to: NSPoint(x: -360 * u, y: 0))
    wood.line(to: NSPoint(x: -160 * u, y: -h))
    wood.close()
    color(0xF3D6A4).setFill(); wood.fill()
    // Ruột chì
    let lead = NSBezierPath()
    lead.move(to: NSPoint(x: -295 * u, y: h * 0.33))
    lead.line(to: NSPoint(x: -360 * u, y: 0))
    lead.line(to: NSPoint(x: -295 * u, y: -h * 0.33))
    lead.close()
    color(0x2D2A32).setFill(); lead.fill()
    // Thân vàng: 3 mặt
    color(0xFFD45C).setFill(); NSBezierPath(rect: rect(-160, 200, h / 3, h)).fill()
    color(0xF5BE33).setFill(); NSBezierPath(rect: rect(-160, 200, -h / 3, h / 3)).fill()
    color(0xDDA21E).setFill(); NSBezierPath(rect: rect(-160, 200, -h, -h / 3)).fill()
    // Đai kim loại
    NSGradient(colors: [color(0xE9ECEF), color(0xB7BDC4), color(0x8E959D)])!
        .draw(in: rect(200, 262, -h, h), angle: -90)
    color(0x7C838B).setFill()
    for x in [218, 240] as [CGFloat] { NSBezierPath(rect: rect(x, x + 6, -h, h)).fill() }
    // Tẩy
    let eraser = NSBezierPath(roundedRect: rect(262, 340, -h, h), xRadius: 26 * u, yRadius: 26 * u)
    eraser.append(NSBezierPath(rect: rect(262, 300, -h, h)))
    color(0xF08AA0).setFill(); eraser.fill()

    NSGraphicsContext.restoreGraphicsState()
}

// MARK: - Phương án 3: Bút lông vũ

func paintQuill(_ u: CGFloat) {
    let bg = background(u, top: 0x3B3F8F, bottom: 0x17183F)
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()

    let t = NSAffineTransform()
    t.translateX(by: 520 * u, yBy: 480 * u)
    t.rotate(byDegrees: -38)
    t.scale(by: 0.84)
    t.concat()

    // Phiến lông thon dài
    let vane = NSBezierPath()
    vane.move(to: NSPoint(x: 0, y: -230 * u))
    vane.curve(to: NSPoint(x: 0, y: 420 * u),
               controlPoint1: NSPoint(x: -150 * u, y: -60 * u), controlPoint2: NSPoint(x: -120 * u, y: 330 * u))
    vane.curve(to: NSPoint(x: 0, y: -230 * u),
               controlPoint1: NSPoint(x: 95 * u, y: 320 * u), controlPoint2: NSPoint(x: 115 * u, y: -60 * u))
    vane.close()
    withShadow(color(0x05061A, 0.45), dy: 16 * u, blur: 30 * u) {
        color(0xFFFFFF).setFill(); vane.fill()
    }
    NSGradient(starting: color(0xFFFFFF), ending: color(0xDADCF6))!.draw(in: vane, angle: 0)

    // Khía chữ V ở mép lông (tô màu nền)
    NSGraphicsContext.saveGraphicsState()
    vane.addClip()
    color(0x2A2C6A).setFill()
    for (y, dir) in [(60, -1), (230, -1), (150, 1)] as [(CGFloat, CGFloat)] {
        let cut = NSBezierPath()
        cut.move(to: NSPoint(x: dir * 160 * u, y: (y + 40) * u))
        cut.line(to: NSPoint(x: dir * 40 * u, y: y * u))
        cut.line(to: NSPoint(x: dir * 160 * u, y: (y + 8) * u))
        cut.close()
        cut.fill()
    }
    NSGraphicsContext.restoreGraphicsState()

    // Sống lông + ngòi
    let shaft = NSBezierPath()
    shaft.move(to: NSPoint(x: 0, y: 400 * u))
    shaft.line(to: NSPoint(x: 0, y: -330 * u))
    shaft.lineWidth = 10 * u
    shaft.lineCapStyle = .round
    color(0xB9BCE6).setStroke()
    shaft.stroke()
    let tip = NSBezierPath()
    tip.move(to: NSPoint(x: -9 * u, y: -260 * u))
    tip.line(to: NSPoint(x: 0, y: -380 * u))
    tip.line(to: NSPoint(x: 9 * u, y: -260 * u))
    tip.close()
    color(0xF3C75B).setFill(); tip.fill()

    NSGraphicsContext.restoreGraphicsState()
}

// MARK: - Xuất ảnh

let painters: [String: (CGFloat) -> Void] = ["nib": paintNib, "pencil": paintPencil, "quill": paintQuill]

func render(width: CGFloat, height: CGFloat, _ draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func save(_ rep: NSBitmapImageRep, _ path: String) {
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let args = CommandLine.arguments
let out = args.count > 1 ? args[1] : "."
let variant = args.count > 2 ? args[2] : "nib"

if variant == "compare" {
    let names = ["nib", "pencil", "quill"]
    let rep = render(width: 512 * 3, height: 512) {
        color(0xF2F2F2).setFill()
        NSRect(x: 0, y: 0, width: 1536, height: 512).fill()
        for (i, n) in names.enumerated() {
            NSGraphicsContext.saveGraphicsState()
            let t = NSAffineTransform()
            t.translateX(by: CGFloat(i) * 512, yBy: 0)
            t.concat()
            painters[n]!(0.5)
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    save(rep, out + "/compare.png")
    print("Đã vẽ \(out)/compare.png")
} else {
    guard let paint = painters[variant] else { fatalError("Không có phương án \(variant)") }
    let iconset = out + "/AppIcon.iconset"
    try? FileManager.default.removeItem(atPath: iconset)
    try! FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
    for pt in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let px = CGFloat(pt * scale)
            let name = scale == 1 ? "icon_\(pt)x\(pt).png" : "icon_\(pt)x\(pt)@2x.png"
            save(render(width: px, height: px) { paint(px / 1024) }, "\(iconset)/\(name)")
        }
    }
    save(render(width: 1024, height: 1024) { paint(1) }, out + "/preview.png")
    print("Đã vẽ icon '\(variant)' vào \(out)")
}
