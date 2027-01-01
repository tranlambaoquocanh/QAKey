// Makes QAKey.iconset in the current folder from icon.png (drawn by ChatGPT). Then: iconutil -c icns QAKey.iconset
import SwiftUI
// macOS icon grid: 1024 canvas, 824 rounded square, soft shadow; the artwork is cropped a little so the key is larger
let src = NSImage(contentsOfFile: CommandLine.arguments[1])!
struct Icon: View {
    var body: some View {
        Image(nsImage: src).resizable().interpolation(.high)
            .frame(width: 824 * 1.1, height: 824 * 1.1)
            .frame(width: 824, height: 824)
            .clipShape(RoundedRectangle(cornerRadius: 185, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 185, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.12), .white.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 5))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 10)
            .frame(width: 1024, height: 1024)
    }
}
MainActor.assumeIsolated {
    let r = ImageRenderer(content: Icon()); r.scale = 1
    let big = r.cgImage!
    func save(_ px: Int, _ path: String) {
        let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high
        c.draw(big, in: CGRect(x: 0, y: 0, width: px, height: px))
        try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
    try? FileManager.default.createDirectory(atPath: "QAKey.iconset", withIntermediateDirectories: true)
    for s in [16, 32, 128, 256, 512] { save(s, "QAKey.iconset/icon_\(s)x\(s).png"); save(s * 2, "QAKey.iconset/icon_\(s)x\(s)@2x.png") }
}
