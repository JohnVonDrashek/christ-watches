// Makes the app icon and menu bar picture from mosaic.jpg. Run from this folder: swift make-icon.swift
import AppKit
import SwiftUI

let mosaic = NSImage(contentsOfFile: "mosaic.jpg")!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
// All positions are fractions of the mosaic's width, measured from its top left.
let side = CGFloat(mosaic.width)
let medallion = CGPoint(x: 0.497, y: 0.497), medallionRadius = 0.472
let head = CGPoint(x: 0.505, y: 0.352), headRadius = 0.172
let chainHole = CGPoint(x: 0.5194, y: 0.8895)

func picture(_ size: Int, _ draw: (CGContext) -> Void) -> CGImage {
    let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high
    draw(c)
    return c.makeImage()!
}

/// The part of the mosaic within `radius` of `center`, filling `rect`.
func drawMosaic(_ c: CGContext, _ image: CGImage, center: CGPoint, radius: CGFloat, in rect: CGRect) {
    let scale = rect.width / (2 * radius)
    let height = scale * CGFloat(image.height) / CGFloat(image.width)
    c.draw(image, in: CGRect(x: rect.midX - center.x * scale,
                             y: rect.midY + center.y * scale - height, width: scale, height: height))
}

// Cover the hole for the lamp chain with a nearby stretch of the border.
let clean: CGImage = {
    let c = CGContext(data: nil, width: mosaic.width, height: mosaic.height, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let full = CGRect(x: 0, y: 0, width: mosaic.width, height: mosaic.height)
    func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * side, y: CGFloat(mosaic.height) - p.y * side) }
    c.interpolationQuality = .high
    c.draw(mosaic, in: full)
    let hole = point(chainHole), middle = point(medallion), r = 0.026 * side
    c.addEllipse(in: CGRect(x: hole.x - r, y: hole.y - r, width: 2 * r, height: 2 * r))
    c.clip()
    c.translateBy(x: middle.x, y: middle.y)
    c.rotate(by: -10 * .pi / 180)
    c.translateBy(x: -middle.x, y: -middle.y)
    c.draw(mosaic, in: full)
    return c.makeImage()!
}()

func save(_ image: CGImage, _ path: String) {
    try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: path))
}

let iconset = NSTemporaryDirectory() + "AppIcon.iconset"
try? FileManager.default.removeItem(atPath: iconset)
try! FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
for points in [16, 32, 128, 256] {
    // The 512-pixel copy would double the app's size.
    for scale in points == 256 ? [1] : [1, 2] {
        let pixels = points * scale, unit = CGFloat(pixels) / 1024
        let image = picture(pixels) { c in
            // Apple's icon shape: an 824-wide rounded square on a 1024 canvas.
            let tile = CGRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit)
            c.addPath(RoundedRectangle(cornerRadius: 185.4 * unit, style: .continuous).path(in: tile).cgPath)
            c.clip()
            drawMosaic(c, clean, center: medallion, radius: medallionRadius, in: tile)
        }
        save(image, iconset + "/icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png")
    }
}
let iconutil = try! Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"),
                                arguments: ["-c", "icns", iconset, "-o", "Resources/AppIcon.icns"])
iconutil.waitUntilExit()

save(picture(72) { c in
    let rect = CGRect(x: 0, y: 0, width: 72, height: 72)
    c.addEllipse(in: rect)
    c.clip()
    drawMosaic(c, clean, center: head, radius: headRadius, in: rect)
}, "Resources/menu-bar.png")
