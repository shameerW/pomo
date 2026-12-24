import SwiftUI

/// What floats on the desktop: the brass hourglass, or only the line it can be reduced to.
enum DeskStyle: String, CaseIterable, Codable { case real, line }

struct DeskTimer: View {
    @Environment(Engine.self) private var engine
    var onOpen: () -> Void
    var onResize: () -> Void = {}

    var body: some View {
        Group {
            if engine.settings.deskStyle == .line { LineTimer(onOpen: onOpen, onResize: onResize) }
            else { MiniTimerView(onOpen: onOpen, onResize: onResize) }
        }
        .onChange(of: engine.settings.deskStyle) { _, _ in DispatchQueue.main.async { onResize() } }
    }
}

/// Minimal mode: one line and the grain that is falling. The time sits small beneath it and grows when you point at it,
/// when it is paused, and in the last minute, when the number matters most. Everything else is a right-click away.
struct LineTimer: View {
    @Environment(Engine.self) private var engine
    var onOpen: () -> Void
    var onResize: () -> Void = {}
    @State var hovering = false
    @State private var angle = 0.0
    @State private var dragStartScale: Double?

    private var s: CGFloat { engine.settings.widgetScale }
    private var resting: Bool { engine.phase != .focus }
    private var paused: Bool { !engine.isRunning && !engine.isIdle }
    private var bigTime: Bool { hovering || paused || engine.remaining <= 60 }
    private var line: Color { resting ? Color(red: 0.66, green: 0.91, blue: 0.83) : Color(red: 0.98, green: 0.955, blue: 0.90) }

    var body: some View {
        VStack(spacing: 5 * s) {
            ZStack {
                // A dark edge drawn just outside the line, so it reads on a white page as well as on a dark one.
                PomoMark(line: .black.opacity(0.68), grain: .black.opacity(0.68), progress: engine.progress, weight: 0.083).frame(width: 43.4 * s, height: 60 * s)
                PomoMark(line: line, progress: engine.progress, weight: 0.05).frame(width: 42 * s, height: 58 * s)
            }
                .rotationEffect(.degrees(angle))
                .opacity(paused ? 0.55 : 1)
            Text(engine.clock)
                .font(.system(size: 19 * s, weight: .medium, design: .serif)).monospacedDigit()
                .foregroundStyle(line)
                .padding(.horizontal, 7 * s).padding(.vertical, 1.5 * s)
                .background(Capsule().fill(Color(red: 0.13, green: 0.09, blue: 0.09).opacity(0.58)))      // readable on a white page too
                .scaleEffect(bigTime ? 1 : 0.58, anchor: .top)      // room for the large size is always kept, so nothing moves
                .fixedSize()
                .frame(width: 74 * s)      // wide enough for 120:00, so 9:59 stands where 10:00 stood
                .animation(.spring(response: 0.32, dampingFraction: 0.75), value: bigTime)
        }
        // A tight dark edge and a soft one, so a pale line reads on any wallpaper.
        .shadow(color: .black.opacity(0.35), radius: 1.2 * s)
        .shadow(color: .black.opacity(0.40), radius: 5 * s, y: 1.5 * s)
        .padding(.horizontal, 16 * s).padding(.vertical, 10 * s)
        .background(RoundedRectangle(cornerRadius: 14 * s).fill(.black.opacity(hovering ? 0.22 : 0.015)))      // never fully clear, so it can always be grabbed
        .contentShape(Rectangle())
        .onTapGesture { tap() }
        .contextMenu { menu }
        .overlay(alignment: .bottomTrailing) {
            ZStack {
                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 7, weight: .bold)).foregroundStyle(line.opacity(0.8))
                ResizeGrip(
                    began: { dragStartScale = engine.settings.widgetScale },
                    dragged: { dx, dy in
                        let to = (dragStartScale ?? engine.settings.widgetScale) + (dx + dy) / 2 / 74
                        engine.settings.widgetScale = min(max(to, MiniTimerView.sizeRange.lowerBound), MiniTimerView.sizeRange.upperBound)
                    },
                    ended: { dragStartScale = nil })
            }
            .frame(width: 18, height: 18)
            .opacity(hovering || dragStartScale != nil ? 1 : 0)
            .help("Drag to resize")
        }
        .help(resting ? "Click: end the rest and focus · Right-click: everything else" : engine.isRunning ? "Click: open Pomo · Right-click: everything else" : "Click: start")
        .onHover { h in withAnimation(.easeInOut(duration: 0.2)) { hovering = h } }
        .animation(.easeInOut(duration: 0.6), value: engine.phase)
        .onChange(of: engine.settings.widgetScale) { _, _ in onResize() }
        .onChange(of: engine.phase) { _, _ in turn() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(engine.phase.title), \(engine.clock) left")
    }

    /// The same as clicking the brass hourglass: turn it to begin, open Pomo while it runs.
    private func tap() {
        if resting { engine.skip() } else if engine.isRunning { onOpen() } else { engine.start() }
    }

    private func turn() {
        withAnimation(.spring(response: 0.75, dampingFraction: 0.78)) { angle = 180 } completion: {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { angle = 0 }      // the line looks the same either way up
        }
    }

    @ViewBuilder private var menu: some View {
        Button(engine.isRunning ? "Pause" : "Resume") { engine.toggle() }
        Menu("\(engine.extendTarget == .focus ? "More focus" : "More rest")") {
            ForEach([3, 5, 10], id: \.self) { m in Button("+\(m) min") { engine.extend(minutes: m) } }
        }
        Button("Skip") { engine.skip() }
        Divider()
        Button(engine.audioOn ? "Sound off" : "Sound on") { engine.toggleMusic() }
        Menu("Change what plays") { SoundMenu() }
        Divider()
        Button("Brass hourglass") { engine.settings.deskStyle = .real }
        Button("Hide (⌃⌥P)") { engine.toggleWidget() }
        Button("Open Pomo") { onOpen() }
    }
}
