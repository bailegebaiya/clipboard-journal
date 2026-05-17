import AppKit
import Foundation

let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
let iconsetURL = root.appendingPathComponent("Resources/AppIcon.iconset", isDirectory: true)
let outputURL = root.appendingPathComponent("Resources/AppIcon.icns")
let fileManager = FileManager.default

try? fileManager.removeItem(at: iconsetURL)
try fileManager.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: red / 255, green: green / 255, blue: blue / 255, alpha: alpha)
}

func roundedRect(_ rect: NSRect, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func line(from start: CGPoint, to end: CGPoint, width: CGFloat, color: NSColor, cap: CGLineCap = .round) {
    guard let context = NSGraphicsContext.current?.cgContext else {
        return
    }

    context.saveGState()
    context.setStrokeColor(color.cgColor)
    context.setLineWidth(width)
    context.setLineCap(cap)
    context.move(to: start)
    context.addLine(to: end)
    context.strokePath()
    context.restoreGState()
}

func drawMountain(in rect: NSRect) {
    let sky = roundedRect(rect, radius: 28)
    color(221, 246, 244).setFill()
    sky.fill()

    let sun = NSBezierPath(ovalIn: NSRect(x: rect.minX + 102, y: rect.minY + 102, width: 42, height: 42))
    color(255, 196, 87).setFill()
    sun.fill()

    let back = NSBezierPath()
    back.move(to: CGPoint(x: rect.minX + 18, y: rect.minY + 28))
    back.line(to: CGPoint(x: rect.minX + 92, y: rect.minY + 108))
    back.line(to: CGPoint(x: rect.minX + 150, y: rect.minY + 28))
    back.close()
    color(77, 176, 154).setFill()
    back.fill()

    let front = NSBezierPath()
    front.move(to: CGPoint(x: rect.minX + 78, y: rect.minY + 28))
    front.line(to: CGPoint(x: rect.minX + 168, y: rect.minY + 132))
    front.line(to: CGPoint(x: rect.minX + 236, y: rect.minY + 28))
    front.close()
    color(36, 132, 121).setFill()
    front.fill()
}

func drawIcon(size: CGFloat, url: URL) throws {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    guard let context = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        throw CocoaError(.featureUnsupported)
    }

    context.saveGState()
    context.scaleBy(x: size / 1024, y: size / 1024)
    context.setAllowsAntialiasing(true)
    context.setShouldAntialias(true)

    let background = roundedRect(NSRect(x: 42, y: 42, width: 940, height: 940), radius: 218)
    NSGradient(colors: [
        color(34, 123, 216),
        color(33, 180, 169),
        color(124, 205, 121)
    ])!.draw(in: background, angle: -38)

    color(0, 0, 0, 0.13).setFill()
    roundedRect(NSRect(x: 245, y: 151, width: 554, height: 666), radius: 88).fill()

    color(250, 252, 255).setFill()
    roundedRect(NSRect(x: 226, y: 174, width: 572, height: 676), radius: 88).fill()

    color(228, 235, 239).setFill()
    roundedRect(NSRect(x: 279, y: 674, width: 466, height: 104), radius: 48).fill()

    color(38, 48, 67).setFill()
    roundedRect(NSRect(x: 381, y: 737, width: 262, height: 90), radius: 45).fill()
    color(253, 255, 255).setFill()
    NSBezierPath(ovalIn: NSRect(x: 480, y: 765, width: 64, height: 64)).fill()

    drawMountain(in: NSRect(x: 307, y: 457, width: 254, height: 188))

    line(from: CGPoint(x: 603, y: 612), to: CGPoint(x: 698, y: 612), width: 34, color: color(36, 48, 67))
    line(from: CGPoint(x: 603, y: 544), to: CGPoint(x: 716, y: 544), width: 28, color: color(118, 132, 146))
    line(from: CGPoint(x: 307, y: 373), to: CGPoint(x: 714, y: 373), width: 30, color: color(55, 68, 83))
    line(from: CGPoint(x: 307, y: 306), to: CGPoint(x: 654, y: 306), width: 30, color: color(118, 132, 146))

    color(255, 122, 101).setFill()
    NSBezierPath(ovalIn: NSRect(x: 677, y: 226, width: 148, height: 148)).fill()
    line(from: CGPoint(x: 722, y: 300), to: CGPoint(x: 780, y: 300), width: 28, color: .white)
    line(from: CGPoint(x: 751, y: 271), to: CGPoint(x: 751, y: 329), width: 28, color: .white)

    context.restoreGState()
    image.unlockFocus()

    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }

    try pngData.write(to: url, options: .atomic)
}

let variants: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for variant in variants {
    try drawIcon(size: variant.1, url: iconsetURL.appendingPathComponent(variant.0))
}

extension Data {
    mutating func appendFourCC(_ string: String) {
        append(string.data(using: .macOSRoman)!)
    }

    mutating func appendBigEndianUInt32(_ value: Int) {
        var bigEndian = UInt32(value).bigEndian
        Swift.withUnsafeBytes(of: &bigEndian) { bytes in
            append(contentsOf: bytes)
        }
    }
}

let icnsEntries = [
    ("icp4", "icon_16x16.png"),
    ("icp5", "icon_32x32.png"),
    ("icp6", "icon_32x32@2x.png"),
    ("ic07", "icon_128x128.png"),
    ("ic08", "icon_256x256.png"),
    ("ic09", "icon_512x512.png"),
    ("ic10", "icon_512x512@2x.png"),
    ("ic11", "icon_16x16@2x.png"),
    ("ic12", "icon_32x32@2x.png"),
    ("ic13", "icon_128x128@2x.png"),
    ("ic14", "icon_256x256@2x.png")
]

var body = Data()
for entry in icnsEntries {
    let pngData = try Data(contentsOf: iconsetURL.appendingPathComponent(entry.1))
    body.appendFourCC(entry.0)
    body.appendBigEndianUInt32(pngData.count + 8)
    body.append(pngData)
}

var icns = Data()
icns.appendFourCC("icns")
icns.appendBigEndianUInt32(body.count + 8)
icns.append(body)
try icns.write(to: outputURL, options: .atomic)
