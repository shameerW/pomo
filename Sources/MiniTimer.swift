import AppKit
import SwiftUI

/// Always-on-top desk ornament: a brass hourglass standing on a walnut plinth. The sand in the glass
/// *is* the timer; the brass plate on the plinth carries the time, music and pause controls.
/// Works regardless of whether the menu-bar item is visible (notch / Menu Bar settings can hide it).
struct MiniTimerView: View {
    @Environment(Engine.self) private var engine
    @State private var angle = 0.0          // hourglass rotation during a flip
    @State private var lift: CGFloat = 0    // it rises off the table while turning
    @State private var flipping = false
    @State private var hovering = false
    var onOpen: () -> Void

    /// Overall size of the ornament; every dimension below derives from it.
    /// Base dimensions at 100%; the user's size setting (drag grip or slider, 70–180%) scales everything.
    static func glass(_ s: CGFloat) -> CGSize { CGSize(width: 78 * s, height: 108 * s) }
    static func tableWidth(_ s: CGFloat) -> CGFloat { 172 * s }
    static let sizeRange: ClosedRange<Double> = 0.7...1.8
    /// The bonsai stands on the left of the tabletop, between the edge and the hourglass.
    static func plantInset(_ s: CGFloat) -> CGFloat { 2 * s }
    private var s: CGFloat { engine.settings.widgetScale }
    var onResize: () -> Void = {}
    @State private var dragStartScale: Double?

    var body: some View {
        VStack(spacing: -10 * s) {   // glass base overlaps the tabletop: it stands *on* it
            ZStack(alignment: .bottom) {
                RealHourglass(progress: flipping ? 1 : engine.progress, flowing: engine.isRunning && !flipping)
                    .frame(width: Self.glass(s).width, height: Self.glass(s).height)
                    .rotationEffect(.degrees(angle))
                    .offset(y: lift)
                    .contentShape(Rectangle())
                    .onTapGesture { tapGlass() }
                    .help(glassHelp)
                    .contextMenu {
                        Button("Minimal: only the line") { engine.settings.deskStyle = .line }
                        Button("Hide (⌃⌥P)") { engine.toggleWidget() }
                    }
                if engine.settings.plantOn {
                    DeskPlant(blocks: engine.plantBlocks, health: engine.plantHealth, scale: s)
                        .help(Plant.tooltip(blocks: engine.plantBlocks, health: engine.plantHealth))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, Self.plantInset(s))
                        .offset(y: 4 * s)
                }
                if engine.phase != .focus {
                    DeskTea(left: engine.remaining / max(1, engine.length), steaming: engine.isRunning, scale: s)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 7 * s)
                        .offset(y: 3 * s)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.9), value: engine.phase)
            .frame(width: Self.tableWidth(s))
            .zIndex(1)
            Plinth(width: Self.tableWidth(s), glassWidth: Self.glass(s).width, scale: s) {
                HStack(spacing: 5 * s) {
                    BrassKnob(symbol: audioSymbol, dimmed: !engine.audioOn, size: 22 * s) { engine.toggleMusic() }
                        .help(audioHelp)
                        .contextMenu { SoundMenu() }
                    BrassPlate(text: engine.clock, caption: engine.phase == .focus ? "FOCUS" : "REST", scale: s)
                        .onTapGesture { onOpen() }
                        .help("Open Pomo")
                    BrassKnob(symbol: engine.isRunning ? "pause.fill" : "play.fill",
                              ring: engine.phase.tint, size: 22 * s) { engine.toggle() }
                        .help(engine.isRunning ? "Pause" : "Resume")
                    BrassKnob(symbol: "goforward.5", size: 22 * s) { engine.extend(minutes: 5) }
                        .help("+5 min more \(engine.extendTarget.title.lowercased()) (right-click: +3 / +10)")
                        .contextMenu {
                            ForEach([3, 5, 10], id: \.self) { m in
                                Button("+\(m) min more \(engine.extendTarget.title.lowercased())") { engine.extend(minutes: m) }
                            }
                        }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 3 * s) {
            if engine.settings.quoteOnWidget && engine.settings.quotesOn {
                QuoteSlip(quote: engine.quote, width: Self.tableWidth(s) - 10, scale: s)
                    .onTapGesture { onOpen() }
            }
        }
        .padding(8)
        .overlay(alignment: .topTrailing) {
            // Hide button: appears on hover (⌃⌥P does the same from anywhere).
            Button { engine.toggleWidget() } label: {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(Color.black.opacity(0.55), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.6))
            }
            .buttonStyle(.plain)
            .help("Hide the hourglass (⌃⌥P)")
            .opacity(hovering ? 1 : 0)
        }
        .overlay(alignment: .bottomTrailing) {
            // Resize grip: drag to scale the whole ornament. A native handle, because the
            // panel is "movable by background" and would otherwise start a window drag instead.
            ZStack {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(Color.black.opacity(0.55), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.6))
                ResizeGrip(
                    began: { dragStartScale = engine.settings.widgetScale },
                    dragged: { dx, dy in
                        let start = dragStartScale ?? engine.settings.widgetScale
                        let delta = (dx + dy) / 2 / 172
                        engine.settings.widgetScale = min(max(start + delta, Self.sizeRange.lowerBound), Self.sizeRange.upperBound)
                    },
                    ended: { dragStartScale = nil })
            }
            .frame(width: 22, height: 22)
            .opacity(hovering || dragStartScale != nil ? 1 : 0)
            .help("Drag to resize")
        }
        .onHover { h in withAnimation(.easeInOut(duration: 0.15)) { hovering = h } }
        .onChange(of: engine.settings.widgetScale) { _, _ in onResize() }
        .environment(\.decor, engine.settings.decor)
        .onChange(of: engine.phase) { _, _ in flip() }
    }

    private var audioSymbol: String {
        guard engine.audioOn else { return "speaker.slash.fill" }
        return engine.phase == .focus ? "music.note" : "megaphone.fill"
    }

    private var audioHelp: String {
        engine.phase == .focus
            ? (engine.settings.musicOn ? "Music off" : "Music on")
            : (engine.settings.breakTalksOn ? "Motivational talks off" : "Motivational talks on")
    }

    private var glassHelp: String {
        if engine.phase != .focus { return "Click: flip — end the break and start focusing" }
        return engine.isRunning ? "Click: open Pomo · Drag: move" : "Click: flip — start focusing"
    }

    /// Clicking the glass "turns it over": start an idle focus block, or cut a break short.
    private func tapGlass() {
        if engine.phase != .focus { engine.skip() }          // phase change triggers the flip
        else if !engine.isRunning { flip(); engine.start() }
        else { onOpen() }
    }

    /// Lift, turn 180° and set down. The finished state (bottom full) turned upside down looks exactly like
    /// a fresh phase (top full), so the sand is swapped back without animation once the turn completes.
    private func flip() {
        guard !flipping else { return }
        flipping = true
        withAnimation(.easeOut(duration: 0.25)) { lift = -10 * s }
        withAnimation(.spring(response: 0.75, dampingFraction: 0.78)) { angle = 180 } completion: {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { angle = 0; flipping = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { lift = 0 }
        }
    }
}

// MARK: - Materials

enum FrameMaterial: String, CaseIterable, Codable {
    case brass, silver, cream, oak, walnut, ebony, mahogany
    var label: String { rawValue.capitalized }
    var metal: Metal? { self == .brass ? .brass : self == .silver ? .silver : self == .cream ? .cream : nil }
    var texture: String { rawValue }
}

enum TableMaterial: String, CaseIterable, Codable {
    case walnut, cream, oak, ebony, mahogany, slate, marble
    var label: String { rawValue.capitalized }
    var texture: String { rawValue }
    var isLight: Bool { self == .oak || self == .marble || self == .cream }
}

enum SandColor: String, CaseIterable, Codable {
    case golden, white, rose, obsidian
    var label: String { rawValue.capitalized }
    var colors: (light: Color, mid: Color, dark: Color) {
        switch self {
        case .golden: (Color(red: 0.98, green: 0.89, blue: 0.68), Color(red: 0.92, green: 0.77, blue: 0.51), Color(red: 0.73, green: 0.55, blue: 0.32))
        case .white: (Color(white: 0.99), Color(red: 0.92, green: 0.91, blue: 0.88), Color(red: 0.74, green: 0.73, blue: 0.70))
        case .rose: (Color(red: 0.98, green: 0.84, blue: 0.82), Color(red: 0.91, green: 0.67, blue: 0.66), Color(red: 0.72, green: 0.47, blue: 0.47))
        case .obsidian: (Color(white: 0.42), Color(white: 0.22), Color(white: 0.08))
        }
    }
}

/// The ornament's look, chosen in Settings and passed down through the environment.
struct Decor: Equatable {
    var frame: FrameMaterial = .brass
    var table: TableMaterial = .walnut
    var sand: SandColor = .golden
    /// Plate and knobs match a silver frame; otherwise they stay brass.
    var fittings: Metal { frame == .silver ? .silver : .brass }
}

private struct DecorKey: EnvironmentKey { static let defaultValue = Decor() }
extension EnvironmentValues {
    var decor: Decor {
        get { self[DecorKey.self] }
        set { self[DecorKey.self] = newValue }
    }
}

struct Metal: Equatable {
    let shadow: Color, dark: Color, mid: Color, bright: Color, ink: Color
    static let brass = Metal(shadow: Color(red: 0.30, green: 0.20, blue: 0.07), dark: Color(red: 0.50, green: 0.36, blue: 0.13),
                             mid: Color(red: 0.80, green: 0.62, blue: 0.29), bright: Color(red: 0.99, green: 0.91, blue: 0.64),
                             ink: Color(red: 0.24, green: 0.15, blue: 0.05))
    static let silver = Metal(shadow: Color(red: 0.22, green: 0.24, blue: 0.27), dark: Color(red: 0.47, green: 0.49, blue: 0.53),
                              mid: Color(red: 0.74, green: 0.76, blue: 0.80), bright: Color(red: 0.98, green: 0.99, blue: 1.0),
                              ink: Color(red: 0.14, green: 0.15, blue: 0.17))

    /// Cream lacquer: the same turning, painted, so the edges stay soft.
    static let cream = Metal(shadow: Color(red: 0.62, green: 0.54, blue: 0.43), dark: Color(red: 0.80, green: 0.73, blue: 0.62),
                             mid: Color(red: 0.945, green: 0.905, blue: 0.825), bright: Color(red: 1.0, green: 0.985, blue: 0.945),
                             ink: Color(red: 0.24, green: 0.15, blue: 0.05))

    /// Polished-cylinder look: dark edges, a sharp highlight left of centre, a softer reflection on the right.
    func cylinder(from x0: CGFloat, to x1: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(Gradient(stops: [
            .init(color: shadow, location: 0), .init(color: mid, location: 0.16), .init(color: bright, location: 0.30),
            .init(color: mid, location: 0.46), .init(color: dark, location: 0.70), .init(color: mid, location: 0.84),
            .init(color: shadow, location: 1)]),
            startPoint: CGPoint(x: x0, y: 0), endPoint: CGPoint(x: x1, y: 0))
    }
}

/// Procedural wood/stone textures (tools/make_textures.py), loaded once.
enum Texture {
    static let images: [String: NSImage] = {
        var out: [String: NSImage] = [:]
        let dir = ProcessInfo.processInfo.environment["POMO_TEXTURES"]
        for name in TableMaterial.allCases.map(\.texture) {
            if let url = Bundle.main.url(forResource: "Texture-\(name)", withExtension: "png"), let img = NSImage(contentsOf: url) { out[name] = img }
            else if let dir, let img = NSImage(contentsOfFile: "\(dir)/Texture-\(name).png") { out[name] = img }
        }
        return out
    }()

    /// Draw a texture into `path`, sampling `region` so different parts don't repeat the same grain.
    static func fill(_ ctx: inout GraphicsContext, _ path: Path, texture: String, region: CGRect, shade: Double = 0) {
        ctx.drawLayer { g in
            g.clip(to: path)
            if texture == "cream" { g.fill(path, with: .color(Color(red: 0.95, green: 0.91, blue: 0.83))) }      // paint has no grain
            else if let img = images[texture] { g.draw(Image(nsImage: img).resizable(), in: region) }
            else { g.fill(path, with: .color(Color(red: 0.45, green: 0.28, blue: 0.14))) }
            if shade > 0 { g.fill(path, with: .color(.black.opacity(shade))) }
            if shade < 0 { g.fill(path, with: .color(.white.opacity(-shade))) }
        }
    }
}

/// Fine sand grain: dark and bright specks laid over the shaded sand, so it reads as thousands of grains, not dots.
private let sandGrain: Image = {
    let w = 640, h = 1160
    var s: UInt64 = 0x9E3779B97F4A7C15
    var px = [UInt8](repeating: 0, count: w * h * 4)      // premultiplied: black or white specks with alpha
    for i in 0..<w * h {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        let r = Int(s >> 40 & 0xFF), rare = Int(s >> 52 & 0xFF)
        let v = (r - 128) * 26 / 100 + (rare < 9 ? -70 : rare > 246 ? 95 : 0)
        let a = UInt8(min(255, abs(v))), c = v > 0 ? a : 0
        px[i * 4] = c; px[i * 4 + 1] = c; px[i * 4 + 2] = c; px[i * 4 + 3] = a
    }
    let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    return Image(decorative: ctx!.makeImage()!, scale: 1)
}()

/// Blown-glass profile and the sand volumes inside it. Distances run 0 (neck) … 1 (end of a bulb),
/// radii are fractions of half the glass width. Equal time drains equal volume.
private enum Bulb {
    static let knots: [(Double, Double)] = [(0, 0.05), (0.05, 0.062), (0.13, 0.17), (0.26, 0.45), (0.40, 0.735), (0.54, 0.925), (0.66, 1.0), (0.78, 0.985), (0.88, 0.87), (0.95, 0.68), (1, 0.50)]
    static let n = 300
    static let table: [Double] = (0...n).map { i in
        let u = Double(i) / Double(n)
        let k = min(knots.count - 2, max(0, knots.lastIndex { $0.0 <= u } ?? 0))
        let p1 = knots[k], p2 = knots[k + 1], p0 = knots[max(0, k - 1)], p3 = knots[min(knots.count - 1, k + 2)]
        let h = p2.0 - p1.0, t = (u - p1.0) / h
        let m1 = k == 0 ? 0 : (p2.1 - p0.1) / (p2.0 - p0.0) * h, m2 = (p3.1 - p1.1) / (p3.0 - p1.0) * h
        return (2*t*t*t - 3*t*t + 1) * p1.1 + (t*t*t - 2*t*t + t) * m1 + (3*t*t - 2*t*t*t) * p2.1 + (t*t*t - t*t) * m2
    }
    static func radius(_ u: Double) -> Double {
        let x = min(max(u, 0), 1) * Double(n), i = min(n - 1, Int(x))
        return table[i] + (table[i + 1] - table[i]) * (x - Double(i))
    }

    static let slope = 2.9     // heap radius gained per unit of depth: about 32°, dry sand's angle of repose
    static func heap(_ d: Double) -> Double { d <= 0 ? 0 : slope * (d * d + 0.03 * d).squareRoot() }
    private static let filled: [Double] = table.reduce(into: [0]) { $0.append($0.last! + $1 * $1) }
    private static let full = filled[Int(0.71 * Double(n))]
    private static let heaps: [Double] = (0...n).map { a in
        (a...n).reduce(0) { let r = min(table[$1], heap(Double($1 - a) / Double(n))); return $0 + r * r }
    }
    /// Height of the sand surface above the neck in the top bulb.
    static func level(_ p: Double) -> Double { Double(filled.firstIndex { $0 >= full * (1 - p) } ?? 0) / Double(n) }
    /// Depth of the heap's tip below the neck in the bottom bulb.
    static func tip(_ p: Double) -> Double { Double(heaps.lastIndex { $0 >= full * p } ?? 0) / Double(n) }
}


// MARK: - Hourglass

struct RealHourglass: View {
    var progress: Double
    var flowing: Bool

    var body: some View {
        ZStack {
            HourglassFrame(layer: .back)
            // Sand bodies change once a second; only the falling stream animates (15 fps, frozen while paused).
            SandLayer(progress: progress, flowing: flowing, time: 0, part: .bodies)
            TimelineView(.animation(minimumInterval: 1 / 15, paused: !flowing)) { ctx in
                SandLayer(progress: progress, flowing: flowing, time: ctx.date.timeIntervalSinceReferenceDate, part: .stream)
            }
            GlassFront()
            HourglassFrame(layer: .front)
        }
        .drawingGroup()
    }
}

/// Geometry shared by every layer of the hourglass.
private struct HG {
    let w: CGFloat, h: CGFloat
    var disc: CGFloat { h * 0.085 }                 // disc thickness
    var face: CGFloat { disc * 0.62 }               // visible top face (ellipse height)
    var glassRect: CGRect { CGRect(x: w * 0.17, y: disc * 0.75, width: w * 0.66, height: h - disc * 1.55) }
    var neckY: CGFloat { glassRect.midY }
    var glass: Path { HourglassShape().path(in: glassRect) }
    init(_ size: CGSize) { w = size.width; h = size.height }
}

struct HourglassFrame: View {
    enum Layer { case back, front }
    let layer: Layer
    @Environment(\.decor) private var decor

    var body: some View {
        Canvas { ctx, size in
            let g = HG(size)
            if layer == .back {
                // Rear pillars, seen through the glass: thinner and dimmer, clear of the falling sand.
                for x in [0.30, 0.70] { spindle(&ctx, x: g.w * x, top: g.disc * 0.6, bottom: g.h - g.disc * 0.6, r: g.w * 0.026, alpha: 0.42, g: g) }
                return
            }
            spindle(&ctx, x: g.w * 0.075, top: g.disc * 0.6, bottom: g.h - g.disc * 0.6, r: g.w * 0.042, alpha: 1, g: g)
            spindle(&ctx, x: g.w * 0.925, top: g.disc * 0.6, bottom: g.h - g.disc * 0.6, r: g.w * 0.042, alpha: 1, g: g)
            disc(&ctx, y: 0, g: g, seed: 0.1)
            disc(&ctx, y: g.h - g.disc, g: g, seed: 0.6)
            collar(&ctx, y: g.disc * 0.98, height: g.disc * 0.62, g: g)
            collar(&ctx, y: g.h - g.disc - g.disc * 0.22, height: g.disc * 0.62, g: g)
        }
    }

    /// A turned disc: metal (polished rim, brushed face) or wood (textured rim and face).
    private func disc(_ ctx: inout GraphicsContext, y: CGFloat, g: HG, seed: CGFloat) {
        let rim = Path(roundedRect: CGRect(x: 0, y: y + g.face / 2, width: g.w, height: g.disc - g.face / 2), cornerRadius: g.disc * 0.35)
        let face = Path(ellipseIn: CGRect(x: 0, y: y, width: g.w, height: g.face))
        if let metal = decor.frame.metal {
            ctx.fill(rim, with: metal.cylinder(from: 0, to: g.w))
            ctx.fill(rim, with: .linearGradient(Gradient(colors: [.white.opacity(0.10), .clear, .black.opacity(0.25)]),
                                                startPoint: CGPoint(x: 0, y: y + g.face / 2), endPoint: CGPoint(x: 0, y: y + g.disc)))
            ctx.fill(face, with: .linearGradient(Gradient(colors: [metal.bright, metal.mid, metal.dark]),
                                                 startPoint: CGPoint(x: g.w * 0.2, y: y), endPoint: CGPoint(x: g.w * 0.9, y: y + g.face)))
            ctx.drawLayer { l in
                l.clip(to: face)
                for k in 1...3 {
                    let inset = CGFloat(k) * g.w * 0.09
                    l.stroke(Path(ellipseIn: CGRect(x: inset, y: y + CGFloat(k) * g.face * 0.09, width: g.w - inset * 2, height: g.face * (1 - CGFloat(k) * 0.18))),
                             with: .color(.black.opacity(0.10)), lineWidth: 0.5)
                }
                l.addFilter(.blur(radius: 1.2))
                l.fill(Path(ellipseIn: CGRect(x: g.w * 0.18, y: y + g.face * 0.15, width: g.w * 0.30, height: g.face * 0.35)), with: .color(.white.opacity(0.55)))
            }
            ctx.stroke(face, with: .color(metal.shadow.opacity(0.8)), lineWidth: 0.6)
        } else {
            let tex = decor.frame.texture
            Texture.fill(&ctx, rim, texture: tex, region: CGRect(x: -g.w * seed * 4, y: y - 20, width: g.w * 5, height: 60), shade: 0.30)
            ctx.fill(rim, with: .linearGradient(Gradient(stops: [
                .init(color: .black.opacity(0.35), location: 0), .init(color: .white.opacity(0.12), location: 0.35),
                .init(color: .clear, location: 0.55), .init(color: .black.opacity(0.45), location: 1)]),
                startPoint: .zero, endPoint: CGPoint(x: g.w, y: 0)))
            Texture.fill(&ctx, face, texture: tex, region: CGRect(x: -g.w * seed * 3, y: y - 30, width: g.w * 4, height: 70), shade: 0.04)
            ctx.fill(face, with: .linearGradient(Gradient(colors: [.white.opacity(0.18), .clear, .black.opacity(0.20)]),
                                                 startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: g.w, y: y + g.face)))
            ctx.stroke(face, with: .color(.black.opacity(0.35)), lineWidth: 0.6)
        }
        var groove = Path()
        groove.move(to: CGPoint(x: 1.5, y: y + g.disc * 0.78)); groove.addLine(to: CGPoint(x: g.w - 1.5, y: y + g.disc * 0.78))
        ctx.stroke(groove, with: .color(.black.opacity(0.35)), lineWidth: 0.6)
    }

    /// A turned pillar: beads at the ends and the middle; metal or wood shading.
    private func spindle(_ ctx: inout GraphicsContext, x: CGFloat, top: CGFloat, bottom: CGFloat, r: CGFloat, alpha: Double, g: HG) {
        let len = bottom - top
        func radius(_ t: CGFloat) -> CGFloat {
            let bead = { (c: CGFloat, w: CGFloat) -> CGFloat in let d = (t - c) / w; return abs(d) < 1 ? sqrt(1 - d * d) : 0 }
            let shaft = 0.60 + 0.16 * exp(-pow((abs(t - 0.5) - 0.20) / 0.13, 2))
            return r * max(shaft, 0.95 * bead(0.5, 0.03), 0.80 * bead(0.445, 0.018), 0.80 * bead(0.555, 0.018),
                           1.12 * bead(0.055, 0.035), 0.92 * bead(0.112, 0.018), 1.12 * bead(0.945, 0.035), 0.92 * bead(0.888, 0.018))
        }
        var p = Path()
        let steps = 160
        p.move(to: CGPoint(x: x - radius(0), y: top))
        for i in 0...steps { let t = CGFloat(i) / CGFloat(steps); p.addLine(to: CGPoint(x: x - radius(t), y: top + len * t)) }
        for i in stride(from: steps, through: 0, by: -1) { let t = CGFloat(i) / CGFloat(steps); p.addLine(to: CGPoint(x: x + radius(t), y: top + len * t)) }
        p.closeSubpath()
        ctx.opacity = alpha
        if let metal = decor.frame.metal {
            ctx.fill(p, with: metal.cylinder(from: x - r * 1.4, to: x + r * 1.4))
        } else {
            Texture.fill(&ctx, p, texture: decor.frame.texture, region: CGRect(x: x - 40, y: top - 10, width: 80, height: len + 20), shade: 0.12)
            ctx.fill(p, with: .linearGradient(Gradient(stops: [
                .init(color: .black.opacity(0.55), location: 0), .init(color: .white.opacity(0.22), location: 0.38),
                .init(color: .clear, location: 0.6), .init(color: .black.opacity(0.6), location: 1)]),
                startPoint: CGPoint(x: x - r * 1.4, y: 0), endPoint: CGPoint(x: x + r * 1.4, y: 0)))
        }
        // Shadow in the creases beside each bead.
        for t in [0.093, 0.133, 0.425, 0.468, 0.532, 0.575, 0.867, 0.907] as [CGFloat] {
            var c = Path(); c.move(to: CGPoint(x: x - radius(t), y: top + len * t)); c.addLine(to: CGPoint(x: x + radius(t), y: top + len * t))
            ctx.stroke(c, with: .color(.black.opacity(0.42)), lineWidth: 0.5)
        }
        ctx.opacity = 1
    }

    /// The turned cup that holds each end of the glass.
    private func collar(_ ctx: inout GraphicsContext, y: CGFloat, height: CGFloat, g: HG) {
        for (dy, k) in [(CGFloat(0), CGFloat(0.30)), (height * 0.5, 0.265)] {
            let up = y > g.neckY
            let rect = CGRect(x: g.w * (0.5 - k), y: up ? y + height * 0.5 - dy : y + dy, width: g.w * k * 2, height: height * 0.56)
            let p = Path(roundedRect: rect, cornerRadius: height * 0.24)
            if let metal = decor.frame.metal { ctx.fill(p, with: metal.cylinder(from: rect.minX, to: rect.maxX)) }
            else {
                Texture.fill(&ctx, p, texture: decor.frame.texture, region: CGRect(x: -g.w, y: y - 20, width: g.w * 4, height: 60), shade: 0.2)
                ctx.fill(p, with: .linearGradient(Gradient(colors: [.black.opacity(0.4), .white.opacity(0.15), .black.opacity(0.5)]), startPoint: CGPoint(x: rect.minX, y: 0), endPoint: CGPoint(x: rect.maxX, y: 0)))
            }
            ctx.fill(p, with: .linearGradient(Gradient(colors: [.white.opacity(0.22), .clear, .black.opacity(0.42)]), startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
        }
    }
}

struct SandLayer: View {
    enum Part { case bodies, stream }
    var progress: Double
    var flowing: Bool
    var time: Double
    var part: Part
    @Environment(\.decor) private var decor

    var body: some View {
        Canvas { ctx, size in
            let g = HG(size)
            ctx.clip(to: g.glass)
            let p = min(max(progress, 0), 1)
            if part == .bodies { bodies(&ctx, g, p) } else if flowing && p > 0.002 && p < 0.998 { stream(&ctx, g, p) }
        }
    }

    private func bodies(_ ctx: inout GraphicsContext, _ g: HG, _ p: Double) {
        let (light, mid, dark) = decor.sand.colors
        let gr = g.glassRect, half = gr.height / 2, rad = gr.width / 2 - 0.9, cx = gr.midX
        let round = GraphicsContext.Shading.linearGradient(Gradient(stops: [
            .init(color: dark, location: 0), .init(color: mid, location: 0.14), .init(color: light, location: 0.34),
            .init(color: mid, location: 0.62), .init(color: dark, location: 1)]),
            startPoint: CGPoint(x: gr.minX, y: 0), endPoint: CGPoint(x: gr.maxX, y: 0))
        let tilt: CGFloat = 0.085      // we look down on the sand very slightly, as on the brass discs

        if p < 0.995 {
            let u = Bulb.level(p), y = g.neckY - half * CGFloat(u), r = max(1, rad * CGFloat(Bulb.radius(u)))
            let rim = CGRect(x: cx - r, y: y - r * tilt, width: r * 2, height: r * tilt * 2)
            var body = Path(); body.move(to: CGPoint(x: gr.minX, y: y)); body.addLine(to: CGPoint(x: cx - r, y: y))
            body.addQuadCurve(to: CGPoint(x: cx + r, y: y), control: CGPoint(x: cx, y: y + r * tilt * 2))
            body.addLine(to: CGPoint(x: gr.maxX, y: y)); body.addLine(to: CGPoint(x: gr.maxX, y: g.neckY + 1)); body.addLine(to: CGPoint(x: gr.minX, y: g.neckY + 1)); body.closeSubpath()
            sand(&ctx, body, shading: round, in: gr)
            ctx.fill(body, with: .linearGradient(Gradient(colors: [.clear, .black.opacity(0.26)]), startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: g.neckY)))
            // The surface: far side catches light, the middle sinks into a crater while it drains.
            let top = Path(ellipseIn: rim)
            sand(&ctx, top, shading: .linearGradient(Gradient(colors: [mid, light]), startPoint: CGPoint(x: 0, y: rim.maxY), endPoint: CGPoint(x: 0, y: rim.minY)), in: gr)
            if flowing && r > 3 {
                ctx.drawLayer { l in
                    l.clip(to: top); l.addFilter(.blur(radius: r * 0.05))
                    l.fill(Path(ellipseIn: CGRect(x: cx - r * 0.42, y: y - r * tilt * 0.45, width: r * 0.84, height: r * tilt * 1.2)), with: .color(dark.opacity(0.85)))
                    l.fill(Path(ellipseIn: CGRect(x: cx - r * 0.18, y: y - r * tilt * 0.15, width: r * 0.36, height: r * tilt * 0.7)), with: .color(.black.opacity(0.30)))
                }
            }
        }

        if p > 0.003 {
            let tip = Bulb.tip(p), steps = 120
            func edge(_ d: Double) -> CGFloat { rad * CGFloat(min(Bulb.radius(d), Bulb.heap(d - tip))) }
            let ds = (0...steps).map { tip + (1 - tip) * Double($0) / Double(steps) }
            func pt(_ d: Double, _ side: CGFloat) -> CGPoint { CGPoint(x: cx + side * edge(d), y: g.neckY + half * CGFloat(d)) }
            var heap = Path(); heap.move(to: pt(tip, -1))
            for d in ds { heap.addLine(to: pt(d, -1)) }
            for d in ds.reversed() { heap.addLine(to: pt(d, 1)) }
            heap.closeSubpath()
            // Lit slope on the left, shaded slope on the right.
            sand(&ctx, heap, shading: .linearGradient(Gradient(stops: [.init(color: mid, location: 0), .init(color: light, location: 0.36), .init(color: mid, location: 0.56), .init(color: dark, location: 1)]),
                                                      startPoint: CGPoint(x: gr.minX, y: 0), endPoint: CGPoint(x: gr.maxX, y: 0)), in: gr)
            // Below the line where the slope meets the glass, the sand is pressed against the wall.
            if let wall = ds.first(where: { Bulb.heap($0 - tip) >= Bulb.radius($0) }) {
                let y = g.neckY + half * CGFloat(wall), r = rad * CGFloat(Bulb.radius(wall))
                var packed = Path(); packed.move(to: CGPoint(x: gr.minX, y: y)); packed.addLine(to: CGPoint(x: cx - r, y: y))
                packed.addQuadCurve(to: CGPoint(x: cx + r, y: y), control: CGPoint(x: cx, y: y + r * tilt * 2.6))
                packed.addLine(to: CGPoint(x: gr.maxX, y: y)); packed.addLine(to: CGPoint(x: gr.maxX, y: gr.maxY)); packed.addLine(to: CGPoint(x: gr.minX, y: gr.maxY)); packed.closeSubpath()
                sand(&ctx, packed, shading: round, in: gr)
                ctx.fill(packed, with: .linearGradient(Gradient(colors: [.black.opacity(0.05), .black.opacity(0.30)]), startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: gr.maxY)))
            }
        }
    }

    private func sand(_ ctx: inout GraphicsContext, _ path: Path, shading: GraphicsContext.Shading, in rect: CGRect) {
        ctx.fill(path, with: shading)
        ctx.drawLayer { l in l.clip(to: path); l.draw(sandGrain, in: rect) }
    }

    /// A thread of sand: solid at the neck, breaking into fine streaks as it speeds up, with grains skipping off the heap.
    private func stream(_ ctx: inout GraphicsContext, _ g: HG, _ p: Double) {
        let (light, mid, dark) = decor.sand.colors
        let gr = g.glassRect, cx = gr.midX, start = g.neckY - 1.5
        let land = g.neckY + gr.height / 2 * CGFloat(Bulb.tip(p)) + 0.4, fall = land - start
        guard fall > 1 else { return }
        var thread = Path()
        thread.move(to: CGPoint(x: cx - 0.62, y: start)); thread.addLine(to: CGPoint(x: cx + 0.62, y: start))
        thread.addLine(to: CGPoint(x: cx + 0.34, y: land)); thread.addLine(to: CGPoint(x: cx - 0.34, y: land)); thread.closeSubpath()
        ctx.fill(thread, with: .linearGradient(Gradient(colors: [mid, light.opacity(0.75)]), startPoint: CGPoint(x: 0, y: start), endPoint: CGPoint(x: 0, y: land)))
        for i in 0..<34 {
            let seed = Double(i) * 0.61803398875, lane = (seed * 7.13).truncatingRemainder(dividingBy: 1) - 0.5
            let ph = (time * 2.1 + seed).truncatingRemainder(dividingBy: 1), y = start + fall * CGFloat(ph * ph)
            let x = cx + CGFloat(lane) * (1.0 + 0.7 * CGFloat(ph))
            var s = Path(); s.move(to: CGPoint(x: x, y: y)); s.addLine(to: CGPoint(x: x, y: min(land, y + 0.4 + 1.9 * CGFloat(ph))))
            ctx.stroke(s, with: .color(i % 3 == 0 ? dark.opacity(0.7) : light), lineWidth: 0.28)
        }
        for i in 0..<16 {
            let seed = Double(i) * 0.7548776662, ph = (time * 1.9 + seed).truncatingRemainder(dividingBy: 1)
            let reach = 2.0 + 4.5 * (seed * 3.7).truncatingRemainder(dividingBy: 1), side: Double = i % 2 == 0 ? -1 : 1
            let x = cx + CGFloat(side * reach * ph), y = land + CGFloat(reach * ph * 0.62 - 7 * ph * (1 - ph))
            ctx.fill(Path(ellipseIn: CGRect(x: x - 0.22, y: y - 0.22, width: 0.44, height: 0.44)), with: .color(light.opacity(1 - ph * ph)))
        }
    }
}

/// Clear blown glass: no outline, only what light does at its edges, plus the window it reflects.
struct GlassFront: View {
    var body: some View {
        Canvas { ctx, size in
            let g = HG(size), glass = g.glass, gr = g.glassRect
            let half = gr.height / 2, rad = gr.width / 2, cx = gr.midX
            ctx.drawLayer { l in
                l.clip(to: glass)
                l.fill(glass, with: .linearGradient(Gradient(stops: [.init(color: .white.opacity(0.13), location: 0), .init(color: .white.opacity(0.015), location: 0.3), .init(color: .white.opacity(0.015), location: 0.75), .init(color: .white.opacity(0.10), location: 1)]),
                                                    startPoint: CGPoint(x: gr.minX, y: 0), endPoint: CGPoint(x: gr.maxX, y: 0)))
                // The wall seen edge-on: dark, then a bright inner line.
                l.drawLayer { b in b.addFilter(.blur(radius: 1.7)); b.stroke(glass, with: .color(Color(red: 0.07, green: 0.06, blue: 0.06).opacity(0.55)), lineWidth: 4.6) }
                l.stroke(glass, with: .linearGradient(Gradient(stops: [.init(color: .white.opacity(0.62), location: 0), .init(color: .white.opacity(0.20), location: 0.5), .init(color: .white.opacity(0.42), location: 1)]),
                                                      startPoint: CGPoint(x: gr.minX, y: gr.minY), endPoint: CGPoint(x: gr.maxX, y: gr.maxY)), lineWidth: 1.5)
            }
            ctx.stroke(glass, with: .color(.black.opacity(0.42)), lineWidth: 0.45)

            // Reflections hug the curve of the bulb: `a`…`b` are positions across it, u runs from neck to end.
            func patch(_ a: Double, _ b: Double, _ u0: Double, _ u1: Double, top: Bool, _ from: Double, _ to: Double, blur: CGFloat) {
                func pt(_ k: Double, _ u: Double) -> CGPoint { CGPoint(x: cx + rad * CGFloat(k * Bulb.radius(u)), y: g.neckY + half * CGFloat(top ? -u : u)) }
                let us = (0...24).map { u0 + (u1 - u0) * Double($0) / 24 }
                var p = Path(); p.move(to: pt(a, u0)); us.forEach { p.addLine(to: pt(a, $0)) }; us.reversed().forEach { p.addLine(to: pt(b, $0)) }; p.closeSubpath()
                ctx.drawLayer { l in
                    l.addFilter(.blur(radius: blur))
                    l.fill(p, with: .linearGradient(Gradient(colors: [.white.opacity(from), .white.opacity(to)]), startPoint: pt(a, u1), endPoint: pt(b, u0)))
                }
            }
            patch(-0.80, -0.62, 0.66, 0.90, top: true, 0.85, 0.50, blur: 0.35)     // window, upper pane
            patch(-0.80, -0.62, 0.36, 0.63, top: true, 0.48, 0.12, blur: 0.35)     // window, lower pane
            patch(-0.56, -0.49, 0.42, 0.88, top: true, 0.22, 0.05, blur: 0.4)
            patch(0.83, 0.90, 0.40, 0.88, top: true, 0.42, 0.10, blur: 0.4)
            patch(-0.82, -0.70, 0.45, 0.86, top: false, 0.20, 0.42, blur: 0.4)
            patch(0.70, 0.86, 0.50, 0.88, top: false, 0.34, 0.10, blur: 0.8)
            patch(-0.55, 0.15, 0.03, 0.12, top: true, 0.55, 0.25, blur: 0.3)       // glints on the neck
            patch(-0.55, 0.05, 0.03, 0.10, top: false, 0.35, 0.20, blur: 0.3)
        }
    }
}

/// Two blown bulbs meeting at a narrow neck.
struct HourglassShape: Shape {
    func path(in r: CGRect) -> Path {
        let half = r.height / 2, rad = r.width / 2, steps = 90
        func pt(_ v: Int, _ side: CGFloat) -> CGPoint {     // v runs -steps (top) … steps (bottom)
            let u = Double(abs(v)) / Double(steps)
            return CGPoint(x: r.midX + side * rad * CGFloat(Bulb.radius(u)), y: r.midY + half * CGFloat(v) / CGFloat(steps))
        }
        var p = Path(); p.move(to: pt(-steps, -1))
        for v in -steps...steps { p.addLine(to: pt(v, -1)) }
        for v in stride(from: steps, through: -steps, by: -1) { p.addLine(to: pt(v, 1)) }
        p.closeSubpath()
        return p
    }
}

// MARK: - Plinth

/// Plinth (wood or stone): polished top in perspective (with a faint reflection of the hourglass base),
/// bevelled front face carrying the brass controls.
struct Plinth<Content: View>: View {
    let width: CGFloat
    let glassWidth: CGFloat
    var scale: CGFloat = 1
    @ViewBuilder var content: Content
    private var topH: CGFloat { 18 * scale }
    private var frontH: CGFloat { 38 * scale }
    @Environment(\.decor) private var decor

    var body: some View {
        ZStack(alignment: .bottom) {
            Canvas { ctx, size in
                let w = size.width
                let inset: CGFloat = 10
                var top = Path()
                top.move(to: CGPoint(x: inset, y: 0)); top.addLine(to: CGPoint(x: w - inset, y: 0))
                top.addLine(to: CGPoint(x: w, y: topH)); top.addLine(to: CGPoint(x: 0, y: topH)); top.closeSubpath()
                Texture.fill(&ctx, top, texture: decor.table.texture, region: CGRect(x: -40, y: -60, width: w + 260, height: 150), shade: -0.04)
                // Perspective light: far edge darker, near edge lighter; varnish gloss band.
                ctx.fill(top, with: .linearGradient(Gradient(colors: [.black.opacity(0.30), .clear, .white.opacity(0.08)]),
                                                    startPoint: .zero, endPoint: CGPoint(x: 0, y: topH)))
                ctx.fill(top, with: .linearGradient(Gradient(stops: [.init(color: .clear, location: 0.15), .init(color: .white.opacity(0.16), location: 0.45), .init(color: .clear, location: 0.75)]),
                                                    startPoint: .zero, endPoint: CGPoint(x: w, y: topH)))
                // Contact shadow + soft reflection of the hourglass foot on the varnish.
                let cx = w / 2
                ctx.drawLayer { l in
                    l.addFilter(.blur(radius: 3))
                    l.fill(Path(ellipseIn: CGRect(x: cx - glassWidth * 0.62, y: topH * 0.18, width: glassWidth * 1.24, height: topH * 0.7)),
                           with: .color(.black.opacity(0.55)))
                }
                ctx.drawLayer { l in
                    l.clip(to: top)
                    l.addFilter(.blur(radius: 1.2))
                    l.fill(Path(roundedRect: CGRect(x: cx - glassWidth / 2, y: topH * 0.55, width: glassWidth, height: topH * 0.45), cornerRadius: 3),
                           with: .linearGradient(Gradient(colors: [Color(red: 0.4, green: 0.25, blue: 0.12).opacity(0.5), .clear]),
                                                 startPoint: CGPoint(x: 0, y: topH * 0.55), endPoint: CGPoint(x: 0, y: topH)))
                }
                // Front face.
                let front = Path(roundedRect: CGRect(x: 0, y: topH, width: w, height: frontH), cornerRadii: .init(bottomLeading: 5, bottomTrailing: 5))
                Texture.fill(&ctx, front, texture: decor.table.texture, region: CGRect(x: -120, y: topH - 90, width: w + 300, height: 190),
                             shade: decor.table.isLight ? 0.14 : 0.30)
                ctx.fill(front, with: .linearGradient(Gradient(colors: [.white.opacity(0.06), .clear, .black.opacity(0.35)]),
                                                      startPoint: CGPoint(x: 0, y: topH), endPoint: CGPoint(x: 0, y: topH + frontH)))
                // Bevel: bright arris on the top edge, thin dark line under it.
                var arris = Path(); arris.move(to: CGPoint(x: 0.5, y: topH + 0.6)); arris.addLine(to: CGPoint(x: w - 0.5, y: topH + 0.6))
                ctx.stroke(arris, with: .color(Color(red: 1, green: 0.86, blue: 0.62).opacity(0.75)), lineWidth: 1.1)
                var under = Path(); under.move(to: CGPoint(x: 0.5, y: topH + 2)); under.addLine(to: CGPoint(x: w - 0.5, y: topH + 2))
                ctx.stroke(under, with: .color(.black.opacity(0.35)), lineWidth: 0.7)
                // Side edges catch a little light.
                ctx.stroke(Path(CGRect(x: 0.5, y: topH, width: 0.1, height: frontH - 4)), with: .color(.white.opacity(0.12)), lineWidth: 1)
            }
            .frame(width: width, height: topH + frontH)
            .shadow(color: .black.opacity(0.5), radius: 7, y: 5)

            content
                .frame(height: frontH)
        }
    }
}

/// Engraved brass name plate: the time, and whether this is focus or rest.
struct BrassPlate: View {
    let text: String
    var caption = ""
    var scale: CGFloat = 1
    @Environment(\.decor) private var decor

    var body: some View {
        VStack(spacing: -1.5 * scale) {
            Text(text)
                .font(.system(size: 16 * scale, weight: .heavy, design: .rounded))
                .monospacedDigit()
            if !caption.isEmpty {
                Text(caption).font(.system(size: 7.5 * scale, weight: .heavy, design: .rounded)).tracking(1.6 * scale)
            }
        }
            .foregroundStyle(decor.fittings.ink)
            .shadow(color: .white.opacity(0.55), radius: 0, y: 0.8)          // engraved: light catches the lower lip
            .contentTransition(.numericText(countsDown: true))
            .frame(width: 66 * scale, height: (caption.isEmpty ? 24 : 31) * scale)
            .background {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(LinearGradient(colors: [decor.fittings.bright, decor.fittings.mid, decor.fittings.dark], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(LinearGradient(stops: [.init(color: .clear, location: 0.2), .init(color: .white.opacity(0.35), location: 0.42), .init(color: .clear, location: 0.6)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
                    .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(decor.fittings.shadow, lineWidth: 0.8))
                    .overlay(alignment: .leading) { screw.padding(.leading, 3) }
                    .overlay(alignment: .trailing) { screw.padding(.trailing, 3) }
                    .shadow(color: .black.opacity(0.5), radius: 1.2, y: 1)
            }
    }

    private var screw: some View {
        Circle()
            .fill(RadialGradient(colors: [decor.fittings.bright, decor.fittings.dark], center: .topLeading, startRadius: 0, endRadius: 3))
            .frame(width: 3.2, height: 3.2)
            .overlay(Rectangle().fill(.black.opacity(0.45)).frame(width: 2.4, height: 0.5).rotationEffect(.degrees(35)))
    }
}

/// Round brass knob with an engraved glyph; optional coloured ring shows the phase.
struct BrassKnob: View {
    let symbol: String
    var ring: Color? = nil
    var dimmed = false
    var size: CGFloat = 24
    let action: () -> Void
    @Environment(\.decor) private var decor

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(RadialGradient(colors: [decor.fittings.bright, decor.fittings.mid, decor.fittings.dark],
                                             center: UnitPoint(x: 0.35, y: 0.3), startRadius: 1, endRadius: size * 0.62))
                Circle().strokeBorder(ring ?? decor.fittings.shadow, lineWidth: ring == nil ? 0.8 : 1.6)
                Image(systemName: symbol)
                    .font(.system(size: size * 0.4, weight: .heavy))
                    .foregroundStyle(decor.fittings.ink.opacity(dimmed ? 0.45 : 1))
                    .shadow(color: .white.opacity(0.5), radius: 0, y: 0.7)
            }
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.55), radius: 1.5, y: 1.2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Resize grip

/// AppKit drag handle: claims the mouse (so the panel doesn't move) and reports the drag distance in points,
/// positive = right / down.
struct ResizeGrip: NSViewRepresentable {
    var began: () -> Void
    var dragged: (CGFloat, CGFloat) -> Void
    var ended: () -> Void

    func makeNSView(context: Context) -> GripView { GripView() }
    func updateNSView(_ v: GripView, context: Context) {
        v.began = began; v.dragged = dragged; v.ended = ended
    }

    final class GripView: NSView {
        var began: () -> Void = {}
        var dragged: (CGFloat, CGFloat) -> Void = { _, _ in }
        var ended: () -> Void = {}
        private var start: NSPoint?

        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() {
            if #available(macOS 15.0, *) {
                addCursorRect(bounds, cursor: .frameResize(position: .bottomRight, directions: .all))
            } else {
                addCursorRect(bounds, cursor: .crosshair)
            }
        }
        override func mouseDown(with event: NSEvent) { start = NSEvent.mouseLocation; began() }
        override func mouseDragged(with event: NSEvent) {
            guard let s = start else { return }
            let now = NSEvent.mouseLocation                    // screen coordinates: y grows upwards
            dragged(now.x - s.x, s.y - now.y)
        }
        override func mouseUp(with event: NSEvent) { start = nil; ended() }
    }
}

// MARK: - Quote slip

/// A parchment note tucked in front of the plinth. Fixed height (4 lines) so the panel never resizes.
/// The paper is cut to the quote: a short line gets a small slip, a long one a larger slip. The space it hangs in stays
/// the same, so the hourglass never moves when the quote changes.
struct QuoteSlip: View {
    let quote: Quote
    let width: CGFloat
    var scale: CGFloat = 1

    /// The same words always land on the same sheet.
    private var seed: UInt64 { quote.text.utf8.reduce(1469598103934665603) { ($0 ^ UInt64($1)) &* 1099511628211 } }
    private let ink = Color(red: 0.19, green: 0.13, blue: 0.10)

    var body: some View {
        VStack(alignment: .leading, spacing: 3 * scale) {
            Text("“\(quote.text)”")
                .font(.custom("HoeflerText-Italic", size: 12 * scale))
                .lineLimit(4)
                .minimumScaleFactor(0.7)
            // Just the name on the slip ("Seneca, Letters to Lucilius" → "Seneca").
            Text("— \(quote.author.components(separatedBy: ",").first ?? quote.author)")
                .font(.custom("HoeflerText-Regular", size: 9.5 * scale))
                .lineLimit(1)
                .opacity(0.8)
        }
        .foregroundStyle(ink.opacity(0.88))      // ink soaks in, so a little paper shows through
        .padding(.horizontal, 11 * scale).padding(.vertical, 8 * scale)
        .background { Paper(seed: seed, scale: scale) }
        .rotationEffect(.degrees(-1.2))
        .frame(width: width, height: 84 * scale, alignment: .top)
        .id(quote)
        .transition(.opacity.combined(with: .offset(y: 3)))
        .animation(.easeInOut(duration: 0.6), value: quote)
    }
}

/// A torn scrap of cotton paper: rough edge, fibres, an old fold and one corner that won't lie flat.
private struct Paper: View {
    let seed: UInt64
    let scale: CGFloat

    private struct Dice {
        var s: UInt64
        mutating func next() -> CGFloat { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return CGFloat(s % 10_000) / 10_000 }
        mutating func next(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * next() }
    }

    var body: some View {
        let room = 9 * scale
        Canvas { ctx, size in
            var d = Dice(s: seed | 1)
            let r = CGRect(origin: .zero, size: size).insetBy(dx: room, dy: room), s = scale
            // Edge: small tears on top of a slow wander, so no side is ruler-straight.
            var pts: [CGPoint] = []
            func side(_ a: CGPoint, _ b: CGPoint, _ nx: CGFloat, _ ny: CGFloat) {
                let n = max(6, Int(hypot(b.x - a.x, b.y - a.y) / (2.2 * s))), phase = d.next(0, 6)
                for k in 0..<n {
                    let u = CGFloat(k) / CGFloat(n), off = (sin(u * 7 + phase) * 0.45 + d.next(-0.42, 0.42)) * s
                    pts.append(CGPoint(x: a.x + (b.x - a.x) * u + nx * off, y: a.y + (b.y - a.y) * u + ny * off))
                }
            }
            let tl = CGPoint(x: r.minX, y: r.minY), tr = CGPoint(x: r.maxX, y: r.minY), br = CGPoint(x: r.maxX, y: r.maxY), bl = CGPoint(x: r.minX, y: r.maxY)
            side(tl, tr, 0, 1); side(tr, br, 1, 0); side(br, bl, 0, 1); side(bl, tl, 1, 0)
            var sheet = Path(); sheet.addLines(pts); sheet.closeSubpath()

            // It touches the desk along the top and lifts at the bottom corners, so the shadow is not even.
            ctx.drawLayer { l in
                l.addFilter(.blur(radius: 2.6 * s))
                var lift = Path(); lift.move(to: CGPoint(x: tl.x + 2 * s, y: tl.y + 3 * s)); lift.addLine(to: CGPoint(x: tr.x - 1 * s, y: tr.y + 3 * s))
                lift.addLine(to: CGPoint(x: br.x + 1.5 * s, y: br.y + 4 * s)); lift.addQuadCurve(to: CGPoint(x: bl.x + 1 * s, y: bl.y + 3 * s), control: CGPoint(x: r.midX, y: r.maxY - 0.5 * s)); lift.closeSubpath()
                l.fill(lift, with: .color(.black.opacity(0.5)))
            }
            ctx.fill(sheet, with: .linearGradient(Gradient(colors: [Color(red: 0.965, green: 0.935, blue: 0.86), Color(red: 0.925, green: 0.88, blue: 0.775)]), startPoint: tl, endPoint: br))
            ctx.drawLayer { l in
                l.clip(to: sheet)
                for _ in 0..<5 {      // uneven colour, like tea long dried
                    let w = d.next(0.25, 0.6) * r.width, c = CGPoint(x: d.next(r.minX, r.maxX), y: d.next(r.minY, r.maxY))
                    l.fill(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - w / 3, width: w, height: w * 0.66)),
                           with: .radialGradient(Gradient(colors: [Color(red: 0.60, green: 0.42, blue: 0.20).opacity(0.10), .clear]), center: c, startRadius: 0, endRadius: w / 2))
                }
                for _ in 0..<Int(r.width * r.height / (s * s) / 170) {      // a few long, faint fibres
                    let a = CGPoint(x: d.next(r.minX, r.maxX), y: d.next(r.minY, r.maxY)), len = d.next(3, 11) * s, w = d.next(0, 6.28)
                    var f = Path(); f.move(to: a)
                    f.addQuadCurve(to: CGPoint(x: a.x + cos(w) * len, y: a.y + sin(w) * len), control: CGPoint(x: a.x + cos(w + 0.7) * len * 0.5, y: a.y + sin(w + 0.7) * len * 0.5))
                    l.stroke(f, with: .color(d.next() < 0.5 ? .white.opacity(0.30) : Color(red: 0.42, green: 0.29, blue: 0.15).opacity(0.13)), lineWidth: d.next(0.15, 0.32) * s)
                }
                var pale = Path(), dark = Path()      // grain
                for k in 0..<Int(r.width * r.height / (s * s) / 5) {
                    let g = CGRect(x: d.next(r.minX, r.maxX), y: d.next(r.minY, r.maxY), width: d.next(0.3, 0.9) * s, height: d.next(0.3, 0.7) * s)
                    if k.isMultiple(of: 2) { pale.addRect(g) } else { dark.addRect(g) }
                }
                l.fill(pale, with: .color(.white.opacity(0.28)))
                l.fill(dark, with: .color(Color(red: 0.42, green: 0.30, blue: 0.16).opacity(0.10)))
                if r.width > 90 * s {      // only a sheet worth folding has a fold, and nobody folds quite straight
                    l.drawLayer { f in
                        let x = r.minX + r.width * d.next(0.36, 0.64), soft = d.next(0.6, 1)
                        f.translateBy(x: x, y: r.midY); f.rotate(by: .degrees(d.next(-2.4, 2.4)))
                        let h = r.height * 1.3
                        f.fill(Path(CGRect(x: 0, y: -h / 2, width: 7 * s, height: h)), with: .linearGradient(Gradient(colors: [.black.opacity(0.085 * soft), .clear]), startPoint: .zero, endPoint: CGPoint(x: 7 * s, y: 0)))
                        f.fill(Path(CGRect(x: -5 * s, y: -h / 2, width: 5 * s, height: h)), with: .linearGradient(Gradient(colors: [.clear, .white.opacity(0.28 * soft)]), startPoint: CGPoint(x: -5 * s, y: 0), endPoint: .zero))
                    }
                }
                let c = CGPoint(x: br.x, y: br.y), k = min(20 * s, r.height * 0.5)      // the corner that lifts catches light, then falls away
                l.fill(Path(CGRect(x: c.x - k, y: c.y - k, width: k, height: k)), with: .linearGradient(Gradient(stops: [.init(color: .clear, location: 0.45), .init(color: .white.opacity(0.38), location: 0.62), .init(color: .black.opacity(0.13), location: 1)]), startPoint: CGPoint(x: c.x - k, y: c.y - k), endPoint: c))
            }
            ctx.stroke(sheet, with: .color(Color(red: 1, green: 0.985, blue: 0.94).opacity(0.75)), lineWidth: 0.55 * s)      // torn cotton shows white
            ctx.stroke(sheet.offsetBy(dx: 0.25 * s, dy: 0.35 * s), with: .color(Color(red: 0.45, green: 0.32, blue: 0.17).opacity(0.28)), lineWidth: 0.3 * s)
        }
        .padding(-room)
    }
}

// MARK: - Panel

final class MiniTimerPanel: NSPanel {
    init(content: some View) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isMovableByWindowBackground = true
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        let host = NSHostingView(rootView: content)
        host.sizingOptions = [.intrinsicContentSize]
        contentView = host
        setContentSize(host.fittingSize)
        setFrameAutosaveName("PomoHourglass")
        if !setFrameUsingName("PomoHourglass"), let screen = NSScreen.main?.visibleFrame {
            // Default: top-right corner, just under the menu bar.
            setFrameOrigin(NSPoint(x: screen.maxX - frame.width - 16, y: screen.maxY - frame.height - 10))
        }
    }

    override var canBecomeKey: Bool { false }

    private var fittedStyle = Engine.shared.settings.deskStyle

    /// Resize the panel to its content (after a size change), keeping the top-left corner fixed.
    /// Changing between brass and line keeps the middle fixed, so one stands where the other stood.
    func fitContent() {
        let style = Engine.shared.settings.deskStyle, swapped = style != fittedStyle
        fittedStyle = style
        guard let size = contentView?.fittingSize, size != frame.size else { return }
        let top = frame.maxY
        setFrame(NSRect(x: swapped ? frame.midX - size.width / 2 : frame.minX, y: top - size.height, width: size.width, height: size.height), display: true)
        clampToScreen()
    }

    /// Keep the whole widget visible, e.g. after it grows or the display arrangement changes.
    func clampToScreen() {
        guard let vis = (screen ?? NSScreen.main)?.visibleFrame else { return }
        var o = frame.origin
        o.x = min(max(o.x, vis.minX + 4), vis.maxX - frame.width - 4)
        o.y = min(max(o.y, vis.minY + 4), vis.maxY - frame.height - 4)
        if o != frame.origin { setFrameOrigin(o) }
    }
}
