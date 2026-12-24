import AppKit
import SwiftUI

/// `Pomo --screenshots <dir>` renders README images from the real views with demo data, then quits.
/// It never touches the running app's state: Engine skips resume/persistence in this mode.
enum Screenshots {
    static let isActive = CommandLine.arguments.contains("--screenshots")

    @MainActor static func run() {
        let args = CommandLine.arguments
        let dir = args.firstIndex(of: "--screenshots").flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } ?? "screenshots"
        try? FileManager.default.createDirectory(atPath: dir + "/frames", withIntermediateDirectories: true)

        let engine = Engine.shared
        engine.demo(phase: .focus, progress: 0.42, running: true, intention: "how to reach the Moon", today: 5)
        Music.shared.demo(Track(id: "demo", title: "Raag Yaman · bansuri", minutes: 43),
                          raga: Raga(name: "Yaman", time: "evening", mood: "serene, devotional"))

        // Style sheet: a few material combinations side by side.
        let combos: [(FrameMaterial, TableMaterial, SandColor, String)] = [
            (.brass, .walnut, .golden, "Brass · Walnut"), (.silver, .slate, .white, "Silver · Slate"),
            (.cream, .cream, .golden, "Cream · Cream"), (.ebony, .marble, .obsidian, "Ebony · Marble"),
        ]
        let sheet = HStack(spacing: 6) {
            ForEach(combos, id: \.3) { f, t, sand, label in
                VStack(spacing: 2) {
                    Shot(phase: .focus, progress: 0.45, clock: "13:46", showQuote: false)
                        .environment(\.decor, Decor(frame: f, table: t, sand: sand))
                    Text(label).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
        save(sheet, to: "\(dir)/styles.png", scale: 2, background: true)

        // Main window.
        engine.demo(phase: .focus, progress: 0.42, running: true, intention: "how to reach the Moon", today: 5)
        let window = PopoverView().environment(engine)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .windowBackgroundColor)))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(1)
        for (name, scheme) in [("window-dark", ColorScheme.dark), ("window-light", .light)] {
            save(window.environment(\.colorScheme, scheme), to: "\(dir)/\(name).png", scale: 2)
        }

        engine.demo(phase: .shortBreak, progress: 0.3, running: true, intention: "", today: 6)
        save(window.environment(\.colorScheme, .light), to: "\(dir)/window-rest.png", scale: 2)
        engine.demo(phase: .focus, progress: 0.42, running: true, intention: "", today: 5)
        save(PopoverView(showSettings: true).environment(engine).clipShape(RoundedRectangle(cornerRadius: 14)).padding(1).environment(\.colorScheme, .light),
             to: "\(dir)/settings.png", scale: 2)
        for p in SettingsPanel.Page.allCases {
            save(PopoverView(showSettings: true, page: p).environment(engine).clipShape(RoundedRectangle(cornerRadius: 14)).padding(1).environment(\.colorScheme, .light),
                 to: "\(dir)/settings-\(p.rawValue.lowercased()).png", scale: 2)
        }

        // Rest: the tea cools while the sand runs.
        engine.demo(phase: .shortBreak, progress: 0.3, running: true, intention: "", today: 6)
        let rest = HStack(alignment: .center, spacing: 90) {
            Shot(phase: .shortBreak, progress: 0.3, clock: "3:30", time: 2.1, showQuote: false, plant: (34, 0.95))
                .scaleEffect(1.55).frame(width: 300, height: 380).shadow(color: .black.opacity(0.45), radius: 24, y: 14)
            PopoverView().environment(engine)
                .clipShape(RoundedRectangle(cornerRadius: 16)).environment(\.colorScheme, .light).compositingGroup()
                .shadow(color: .black.opacity(0.4), radius: 30, y: 18)
        }
        .padding(44).frame(width: 860)
        .background(LinearGradient(colors: [Color(red: 0.05, green: 0.13, blue: 0.16), Color(red: 0.12, green: 0.30, blue: 0.29), Color(red: 0.42, green: 0.50, blue: 0.38)], startPoint: .topLeading, endPoint: .bottomTrailing))
        save(rest, to: "\(dir)/rest.png", scale: 2)

        // Minimal mode: focus, rest, and the last minute.
        var lines: [NSImage] = []
        for (phase, p) in [(Phase.focus, 0.2), (.shortBreak, 0.3), (.focus, 0.97)] {
            engine.demo(phase: phase, progress: p, running: true, intention: "", today: 5)
            let r = ImageRenderer(content: LineTimer(onOpen: {}).environment(engine)); r.scale = 6
            if let i = r.nsImage { lines.append(i) }
        }
        save(HStack(spacing: 150) { ForEach(lines.indices, id: \.self) { Image(nsImage: lines[$0]).resizable().aspectRatio(contentMode: .fit).frame(height: 176) } }.frame(width: 860, height: 230),
             to: "\(dir)/minimal.png", scale: 2, background: true)

        // The bonsai from first sprout to blossom.
        let stages = HStack(alignment: .bottom, spacing: 34) {
            ForEach([1, 6, 16, 40, 90], id: \.self) { n in
                VStack(spacing: 10) {
                    DeskPlant(blocks: n, health: 0.95, scale: 2.1)
                    Text("\(PlantStage.of(n).name)").font(.system(size: 15, design: .serif).italic()).foregroundStyle(.white.opacity(0.85))
                }
            }
        }.padding(24)
        save(stages, to: "\(dir)/plant-stages.png", scale: 2, background: true)

        // Hero: the ornament and the window on a desktop-like backdrop.
        engine.demo(phase: .focus, progress: 0.42, running: true, intention: "how to reach the Moon", today: 5)
        let hero = HStack(alignment: .center, spacing: 90) {
            Shot(phase: .focus, progress: 0.42, clock: "14:30", showQuote: false, plant: (34, 0.95))
                .scaleEffect(1.55)
                .frame(width: 300, height: 380)
                .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
            PopoverView().environment(engine)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(nsColor: .windowBackgroundColor)))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.12), lineWidth: 1))
                .environment(\.colorScheme, .light)
                .compositingGroup()
                .shadow(color: .black.opacity(0.5), radius: 30, y: 18)
        }
        .padding(.horizontal, 140).padding(.vertical, 36)
        .background {
            ZStack {
                LinearGradient(colors: [Color(red: 0.13, green: 0.10, blue: 0.22), Color(red: 0.32, green: 0.16, blue: 0.20), Color(red: 0.72, green: 0.38, blue: 0.24)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(red: 1.0, green: 0.72, blue: 0.40).opacity(0.45), .clear], center: UnitPoint(x: 0.22, y: 0.75), startRadius: 10, endRadius: 520)
                RadialGradient(colors: [Color(red: 0.35, green: 0.45, blue: 0.95).opacity(0.35), .clear], center: UnitPoint(x: 0.85, y: 0.1), startRadius: 10, endRadius: 480)
            }
        }
        save(hero, to: "\(dir)/hero.png", scale: 2)

        // On a MacBook, at true size.
        save(MacBook().environment(\.colorScheme, .light), to: "\(dir)/macbook.png", scale: 1.5)

        // Animated demo: a block draining (sped up), the flip, and the break starting.
        var i = 0
        func frame(_ v: some View) { save(v, to: String(format: "\(dir)/frames/f%03d.png", i), scale: 2, background: true); i += 1 }
        for k in 0..<48 {
            let p = Double(k) / 47
            frame(Shot(phase: .focus, progress: p, clock: clock(.focus, p), time: Double(k) / 15))
        }
        for k in 0..<14 {
            let t = Double(k) / 13
            let eased = 1 - pow(1 - t, 3)
            frame(Shot(phase: .shortBreak, progress: 1, clock: "5:00", angle: 180 * eased, lift: -9 * sin(.pi * t), flowing: false))
        }
        for k in 0..<22 {
            let p = Double(k) / 21 * 0.35
            frame(Shot(phase: .shortBreak, progress: p, clock: clock(.shortBreak, p), time: Double(k) / 15))
        }
        print("rendered \(i) frames + stills into \(dir)")
        exit(0)
    }

    private static func clock(_ phase: Phase, _ p: Double) -> String {
        let total = phase == .focus ? 1500.0 : (phase == .shortBreak ? 300 : 900)
        let s = Int((total * (1 - p)).rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    @MainActor private static func save(_ view: some View, to path: String, scale: CGFloat, background: Bool = false) {
        let content = background
            ? AnyView(view.padding(18).background(LinearGradient(colors: [Color(red: 0.27, green: 0.15, blue: 0.14), Color(red: 0.13, green: 0.08, blue: 0.09)],
                                                                 startPoint: .top, endPoint: .bottom)))
            : AnyView(view)
        let r = ImageRenderer(content: content)
        r.scale = scale
        guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }
}

/// Static composition of the floating ornament for rendering (mirrors MiniTimerView's layout).
private struct Shot: View {
    var phase: Phase
    var progress: Double
    var clock: String
    var time: Double = 0
    var angle: Double = 0
    var lift: CGFloat = 0
    var flowing = true
    var showQuote = true
    var plant: (blocks: Int, health: Double)? = (34, 0.9)

    var body: some View {
        let s: CGFloat = 1
        VStack(spacing: -10 * s) {
            ZStack(alignment: .bottom) {
                ZStack {
                    HourglassFrame(layer: .back)
                    SandLayer(progress: progress, flowing: flowing, time: time, part: .bodies)
                    SandLayer(progress: progress, flowing: flowing, time: time, part: .stream)
                    GlassFront()
                    HourglassFrame(layer: .front)
                }
                .frame(width: MiniTimerView.glass(s).width, height: MiniTimerView.glass(s).height)
                .rotationEffect(.degrees(angle))
                .offset(y: lift)
                if let p = plant {
                    DeskPlant(blocks: p.blocks, health: p.health, scale: s)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, MiniTimerView.plantInset(s))
                        .offset(y: 4 * s)
                }
                if phase != .focus && angle == 0 {
                    DeskTea(left: 1 - progress, frozen: time, scale: s)
                        .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 7 * s).offset(y: 3 * s)
                }
            }
            .frame(width: MiniTimerView.tableWidth(s))
            .zIndex(1)
            Plinth(width: MiniTimerView.tableWidth(s), glassWidth: MiniTimerView.glass(s).width, scale: s) {
                HStack(spacing: 5 * s) {
                    BrassKnob(symbol: phase == .focus ? "music.note" : "megaphone.fill", size: 22 * s) {}
                    BrassPlate(text: clock, caption: phase == .focus ? "FOCUS" : "REST", scale: s)
                    BrassKnob(symbol: "pause.fill", ring: phase.tint, size: 22 * s) {}
                    BrassKnob(symbol: "goforward.5", size: 22 * s) {}
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 3 * s) {
            if showQuote { QuoteSlip(quote: phase == .focus
                      ? Quote(text: "How we spend our days is, of course, how we spend our lives.", author: "Annie Dillard, The Writing Life")
                      : Quote(text: "Almost everything will work again if you unplug it for a few minutes, including you.", author: "Anne Lamott"),
                      width: MiniTimerView.tableWidth(s) - 10) }
        }
        .padding(8)
    }
}

/// The desk as it really is: a 14-inch MacBook's screen (1512 × 982 points) with the hourglass at its default size.
private struct MacBook: View {
    var body: some View {
        VStack(spacing: 0) {
            screen
                .frame(width: 1512, height: 982).clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10).fill(.black).frame(width: 186, height: 32)
                }
                .padding(EdgeInsets(top: 18, leading: 18, bottom: 26, trailing: 18))
                .background(RoundedRectangle(cornerRadius: 32).fill(.black))
                .padding(3)
                .background(RoundedRectangle(cornerRadius: 35).fill(LinearGradient(colors: [Color(white: 0.62), Color(white: 0.34)], startPoint: .top, endPoint: .bottom)))
            ZStack(alignment: .top) {
                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 3)
                    .fill(LinearGradient(stops: [.init(color: Color(white: 0.86), location: 0), .init(color: Color(white: 0.70), location: 0.35), .init(color: Color(white: 0.36), location: 1)], startPoint: .top, endPoint: .bottom))
                    .overlay(LinearGradient(stops: [.init(color: .black.opacity(0.35), location: 0), .init(color: .clear, location: 0.03), .init(color: .clear, location: 0.97), .init(color: .black.opacity(0.35), location: 1)], startPoint: .leading, endPoint: .trailing)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 3)))
                UnevenRoundedRectangle(bottomLeadingRadius: 12, bottomTrailingRadius: 12)
                    .fill(LinearGradient(colors: [Color(white: 0.42), Color(white: 0.62)], startPoint: .top, endPoint: .bottom)).frame(width: 250, height: 13)
            }
            .frame(width: 1800, height: 34)
        }
        .compositingGroup().shadow(color: .black.opacity(0.55), radius: 40, y: 30)
        .padding(.horizontal, 90).padding(.top, 80).padding(.bottom, 100)
        .background(LinearGradient(colors: [Color(red: 0.27, green: 0.15, blue: 0.14), Color(red: 0.13, green: 0.08, blue: 0.09)], startPoint: .top, endPoint: .bottom))
    }

    private var screen: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(red: 0.13, green: 0.10, blue: 0.22), Color(red: 0.32, green: 0.16, blue: 0.20), Color(red: 0.72, green: 0.38, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(red: 1, green: 0.72, blue: 0.4).opacity(0.42), .clear], center: UnitPoint(x: 0.86, y: 0.72), startRadius: 10, endRadius: 620)
            StudyPage(words: 400, path: 0.62, blink: 0, calm: true).scaleEffect(0.95, anchor: .topLeading).offset(x: 205, y: 84)
            HStack(spacing: 22) {
                Text("Notes").fontWeight(.bold); Text("File"); Text("Edit"); Text("View"); Text("Window"); Text("Help")
                Spacer()
                HStack(spacing: 4) { Image(nsImage: Logo.menuBar(progress: 0.42)); Text("14:30").monospacedDigit() }
                Image(systemName: "wifi"); Image(systemName: "battery.75percent"); Text("Tue 10:24")
            }
            .font(.system(size: 13.5, weight: .medium)).foregroundStyle(.white).padding(.horizontal, 26).frame(width: 1512, height: 34).background(.black.opacity(0.22))
            Shot(phase: .focus, progress: 0.42, clock: "14:30", plant: (34, 0.95))
                .compositingGroup().shadow(color: .black.opacity(0.4), radius: 12, y: 8)
                .frame(width: 1512 - 60, height: 982 - 96, alignment: .bottomTrailing)
        }
    }
}

private struct StudyPage: View {
    var words: Double, path: Double, blink: Double, calm = false
    static let notes = "To reach the Moon, do not aim at it.\nAim at where it will be.\n\nLeave Earth at 11 km a second.\nCoast for three days.\nArrive just as it does."
    var body: some View {
        let ink = Color(red: 0.17, green: 0.13, blue: 0.11)
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0.opacity(0.85)).frame(width: 15) }
                Text("Astronomy notes").font(.system(size: 26, weight: .semibold)).padding(.leading, 14); Spacer()
                Text("exam tomorrow").font(.system(size: 21, weight: .bold)).foregroundStyle(calm ? ink.opacity(0.6) : .white).padding(.horizontal, 16).padding(.vertical, 6).background(Capsule().fill(calm ? ink.opacity(0.08) : Color(red: 0.82, green: 0.24, blue: 0.2)))
            }.foregroundStyle(ink).padding(.horizontal, 18).frame(height: 62).background(Color(red: 0.91, green: 0.88, blue: 0.83))
            ZStack(alignment: .topLeading) {
                (Text(String(Self.notes.prefix(Int(words)))) + Text("|").foregroundStyle(.orange.opacity(Int(blink * 2) % 2 == 0 ? 1 : 0.15)))
                    .font(.system(size: 34, design: .serif)).lineSpacing(10).foregroundStyle(ink).padding(.leading, 60).padding(.top, 40)
                Canvas { ctx, _ in
                    let blue = Color(red: 0.20, green: 0.42, blue: 0.70)
                    let earth = CGPoint(x: 250, y: 590), moon = CGPoint(x: 1010, y: 220)
                    let e = Path(ellipseIn: CGRect(x: earth.x - 74, y: earth.y - 74, width: 148, height: 148))
                    ctx.fill(e, with: .color(blue.opacity(0.22))); ctx.stroke(e, with: .color(blue), lineWidth: 5)
                    ctx.draw(Text("Earth").font(.system(size: 28, design: .serif).italic()).foregroundStyle(blue), at: earth)
                    var orbit = Path(); orbit.addArc(center: earth, radius: 846, startAngle: .degrees(-58), endAngle: .degrees(-2), clockwise: false)
                    ctx.stroke(orbit, with: .color(ink.opacity(0.25)), style: StrokeStyle(lineWidth: 3, dash: [10, 12]))
                    var go = Path(); go.move(to: CGPoint(x: earth.x + 60, y: earth.y + 60)); go.addCurve(to: CGPoint(x: moon.x - 8, y: moon.y + 50), control1: CGPoint(x: 520, y: 740), control2: CGPoint(x: 1000, y: 610))
                    let done = go.trimmedPath(from: 0, to: max(0.001, min(1, path)))
                    ctx.stroke(done, with: .color(Color(red: 0.85, green: 0.36, blue: 0.16)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    if path > 0.01, let tip = done.currentPoint { ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 11, y: tip.y - 11, width: 22, height: 22)), with: .color(Color(red: 0.85, green: 0.36, blue: 0.16))) }
                    let m = 0.0
                    let mp = Path(ellipseIn: CGRect(x: moon.x - 46, y: moon.y - 46, width: 92, height: 92))
                    ctx.fill(mp, with: .color(ink.opacity(0.14 * m))); ctx.stroke(mp, with: .color(ink.opacity(0.25 + 0.65 * m)), lineWidth: 4)
                    ctx.draw(Text("Moon").font(.system(size: 26, design: .serif).italic()).foregroundStyle(ink.opacity(0.4 + 0.5 * m)), at: moon)
                }.frame(width: 1180, height: 748).clipped()
            }.frame(width: 1180, height: 748, alignment: .topLeading)
        }
        .frame(width: 1180, height: 810, alignment: .top).background(Color(red: 0.975, green: 0.955, blue: 0.915))
        .clipShape(RoundedRectangle(cornerRadius: 18)).compositingGroup().shadow(color: .black.opacity(0.5), radius: 36, y: 22)
    }
}
