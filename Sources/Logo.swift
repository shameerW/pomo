import AppKit
import SwiftUI

/// The Pomo mark: an hourglass drawn as one unbroken line, and the single grain that is falling now.
/// The same drawing serves the menu bar, the window, the app icon and the docs.
struct PomoMark: View {
    var line: Color = .primary
    var grain: Color = PomoMark.gold
    var progress: Double = 0.24     // how far the block has run; the logo keeps its grain up, with the time still ahead
    var drawn: Double = 1           // how much of the line has been drawn, for animation
    var weight: CGFloat = 0.075     // line width as a share of the height

    static let gold = Color(red: 0.96, green: 0.70, blue: 0.28)
    static let aspect: CGFloat = 0.72

    var body: some View {
        Canvas { ctx, size in
            let h = min(size.height, size.width / Self.aspect), w = h * Self.aspect
            let lw = h * weight, x0 = (size.width - w) / 2 + lw / 2, y0 = (size.height - h) / 2 + lw / 2
            let iw = w - lw, ih = h - lw
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x0 + x * iw, y: y0 + y * ih) }

            var p = Path()
            p.move(to: pt(0, 0))
            p.addLine(to: pt(1, 0))
            p.addCurve(to: pt(0, 1), control1: pt(1, 0.43), control2: pt(0, 0.57))
            p.addLine(to: pt(1, 1))
            p.addCurve(to: pt(0, 0), control1: pt(1, 0.57), control2: pt(0, 0.43))
            if drawn >= 1 { p.closeSubpath() }
            ctx.stroke(drawn >= 1 ? p : p.trimmedPath(from: 0, to: max(0.001, drawn)), with: .color(line),
                       style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

            // The grain sinks through the top bulb, drops through the neck at half time, and settles in the bottom one.
            let q = CGFloat(min(max(progress, 0), 1)), d = h * max(0.125, weight * 1.35) * CGFloat(min(1, max(0, (drawn - 0.85) / 0.15)))
            let y: CGFloat = q < 0.48 ? 0.16 + 0.25 * q : q > 0.52 ? 0.72 + 0.25 * (q - 0.52) : 0.28 + 11 * (q - 0.48)
            let c = pt(0.5, y)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d)), with: .color(grain))
        }
    }
}

enum Logo {
    @MainActor private static var cache: [Int: NSImage] = [:]

    /// Template image for the menu bar: the grain falls as the phase runs. Quantised to 24 steps so few images are rendered.
    @MainActor static func menuBar(progress: Double) -> NSImage {
        let level = Int((min(max(progress, 0), 1) * 24).rounded())
        if let img = cache[level] { return img }
        let renderer = ImageRenderer(content:
            PomoMark(line: .black, grain: .black, progress: Double(level) / 24, weight: 0.085).frame(width: 14, height: 17))
        renderer.scale = 2
        let img = renderer.nsImage ?? NSImage()
        img.isTemplate = true
        cache[level] = img
        return img
    }
}
