import AppKit
import SwiftUI
// Renders everything that carries the mark: the app icon set, docs/icon.png and the GitHub social preview.
//   swiftc Sources/Logo.swift tools/main.swift -o /tmp/pomo-icons && /tmp/pomo-icons <out>
//   iconutil -c icns <out>/AppIcon.iconset -o AppIcon.icns
@MainActor func png(_ view: some View, _ w: Int, _ h: Int, _ path: String) {
    let r = ImageRenderer(content: view.frame(width: CGFloat(w), height: CGFloat(h)))
    r.scale = 1
    guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { fatalError("could not render \(path)") }
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
let cream = Color(red: 0.97, green: 0.94, blue: 0.88)
let dusk = LinearGradient(colors: [Color(red: 0.27, green: 0.15, blue: 0.14), Color(red: 0.13, green: 0.08, blue: 0.09)], startPoint: .top, endPoint: .bottom)

struct IconView: View {
    var body: some View {
        GeometryReader { g in
            let s = g.size.width, small = s <= 32      // tiny sizes need a heavier line and less margin
            ZStack {
                RoundedRectangle(cornerRadius: s * 0.185, style: .continuous).fill(dusk).padding(s * (small ? 0.04 : 0.09))
                PomoMark(line: cream, weight: small ? 0.105 : 0.07).frame(width: s * 0.50, height: s * (small ? 0.62 : 0.52))
            }.frame(width: s, height: s)
        }
    }
}
struct SocialView: View {      // 1280 × 640, GitHub → Settings → Social preview
    var body: some View {
        ZStack {
            Rectangle().fill(dusk)
            HStack(spacing: 70) {
                PomoMark(line: cream, weight: 0.06).frame(width: 220, height: 300)
                VStack(alignment: .leading, spacing: 14) {
                    Text("Pomo").font(.system(size: 150, weight: .semibold, design: .serif))
                    Text("Twenty-five minutes.\nOne thing that matters.").font(.system(size: 42, design: .serif).italic()).opacity(0.85)
                }.foregroundStyle(cream)
            }
        }
    }
}
let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out + "/AppIcon.iconset", withIntermediateDirectories: true)
MainActor.assumeIsolated {
    for (name, px) in [("16x16",16),("16x16@2x",32),("32x32",32),("32x32@2x",64),("128x128",128),("128x128@2x",256),
                       ("256x256",256),("256x256@2x",512),("512x512",512),("512x512@2x",1024)] {
        png(IconView(), px, px, "\(out)/AppIcon.iconset/icon_\(name).png")
    }
    png(IconView(), 256, 256, out + "/icon.png")
    png(SocialView(), 1280, 640, out + "/social.png")
}
