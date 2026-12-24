import SwiftUI

/// A cup of tea on the table while you rest. The steam is the timer: it thins as the rest runs out.
struct DeskTea: View {
    var left: Double          // 1 at the start of the rest, 0 at its end
    var steaming = true
    var frozen: Double? = nil      // a fixed moment, for pictures
    var scale: CGFloat = 1

    var body: some View {
        ZStack {
            Canvas { ctx, z in cup(&ctx, z) }
            if let frozen { TeaSteam(left: left, time: frozen) } else {
                TimelineView(.animation(minimumInterval: 1 / 15, paused: !steaming)) { c in
                    TeaSteam(left: left, time: c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000))
                }
            }
        }
        .frame(width: 34 * scale, height: 44 * scale)
        .allowsHitTesting(false)
        .accessibilityHidden(true)      // the clock plate already says how much rest is left
    }

    private func cup(_ ctx: inout GraphicsContext, _ z: CGSize) {
        let w = z.width, h = z.height, china = Color(red: 0.93, green: 0.90, blue: 0.84)
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
        func oval(_ x: Double, _ y: Double, _ a: Double, _ b: Double) -> Path { Path(ellipseIn: CGRect(x: (x - a) * w, y: (y - b) * h, width: 2 * a * w, height: 2 * b * h)) }
        ctx.drawLayer { l in l.addFilter(.blur(radius: w * 0.05)); l.fill(oval(0.47, 0.955, 0.42, 0.035), with: .color(.black.opacity(0.6))) }
        ctx.fill(oval(0.46, 0.93, 0.36, 0.05), with: .linearGradient(Gradient(colors: [china, Color(red: 0.50, green: 0.47, blue: 0.43)]), startPoint: pt(0.1, 0.9), endPoint: pt(0.85, 0.97)))
        ctx.fill(oval(0.46, 0.92, 0.27, 0.032), with: .color(.black.opacity(0.22)))
        var handle = Path(); handle.move(to: pt(0.69, 0.66)); handle.addCurve(to: pt(0.62, 0.85), control1: pt(0.90, 0.63), control2: pt(0.86, 0.86))
        ctx.stroke(handle, with: .color(Color(red: 0.62, green: 0.58, blue: 0.53)), style: StrokeStyle(lineWidth: w * 0.045, lineCap: .round))
        var cup = Path(); cup.move(to: pt(0.21, 0.60)); cup.addCurve(to: pt(0.36, 0.925), control1: pt(0.22, 0.78), control2: pt(0.27, 0.89))
        cup.addQuadCurve(to: pt(0.56, 0.925), control: pt(0.46, 0.945)); cup.addCurve(to: pt(0.71, 0.60), control1: pt(0.65, 0.89), control2: pt(0.70, 0.78)); cup.closeSubpath()
        ctx.fill(cup, with: .linearGradient(Gradient(stops: [.init(color: Color(red: 0.70, green: 0.66, blue: 0.60), location: 0), .init(color: .white, location: 0.24), .init(color: china, location: 0.55), .init(color: Color(red: 0.46, green: 0.42, blue: 0.38), location: 1)]), startPoint: pt(0.21, 0.75), endPoint: pt(0.71, 0.75)))
        ctx.fill(oval(0.46, 0.60, 0.25, 0.042), with: .color(Color(red: 0.97, green: 0.95, blue: 0.91)))
        ctx.fill(oval(0.46, 0.604, 0.232, 0.034), with: .linearGradient(Gradient(colors: [Color(red: 0.46, green: 0.21, blue: 0.07), Color(red: 0.80, green: 0.45, blue: 0.16)]), startPoint: pt(0.24, 0.6), endPoint: pt(0.70, 0.62)))
    }
}

struct TeaSteam: View {
    var left: Double, time: Double

    var body: some View {
        Canvas { ctx, z in
            let heat = min(1, max(0, left)), w = z.width, h = z.height
            guard heat > 0.01 else { return }
            ctx.addFilter(.blur(radius: w * 0.03))
            for k in 0..<3 {
                // The threads go out one after another, and each one rises less as the tea cools.
                let own = min(1, max(0, heat * 3 - Double(2 - k) * 0.8)), x0 = 0.38 + 0.08 * Double(k)
                guard own > 0 else { continue }
                for m in 0..<32 {
                    let u = Double(m) / 32, y = 0.58 - 0.54 * u * (0.45 + 0.55 * heat)
                    let x = x0 + 0.045 * u * sin(u * 7 + Double(k) * 2 - time * 1.6) + 0.02 * u
                    let a = 0.42 * own * sin(.pi * min(1, u * 1.05)) * (1 - 0.6 * u), r = 0.014 + 0.024 * u
                    ctx.fill(Path(ellipseIn: CGRect(x: (x - r) * w, y: (y - 0.018) * h, width: 2 * r * w, height: 0.036 * h)), with: .color(.white.opacity(max(0, a))))
                }
            }
        }
    }
}
