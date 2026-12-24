import SwiftUI

extension Phase {
    var tint: Color {
        switch self {
        case .focus: Color(red: 0.96, green: 0.38, blue: 0.31)       // tomato
        case .shortBreak: Color(red: 0.20, green: 0.72, blue: 0.62)  // sea green
        case .longBreak: Color(red: 0.36, green: 0.52, blue: 0.95)   // calm blue
        }
    }
}

/// The window's paper. Cream unless asked otherwise.
enum Theme: String, CaseIterable, Codable {
    case cream, dark, mac
    var label: String { self == .cream ? "Cream" : self == .dark ? "Dark" : "Like Mac" }
    @MainActor func apply() {
        let want: NSAppearance? = self == .mac ? nil : NSAppearance(named: self == .cream ? .aqua : .darkAqua)
        if NSApp.appearance?.name != want?.name { NSApp.appearance = want }
    }
}

/// The Pomo window, reduced: the mark, the time, the one thing, one button. Everything else waits until it is needed.
struct PopoverView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.colorScheme) private var scheme
    @State var showSettings = false
    @State var page: SettingsPanel.Page?
    @State private var showMusic = false
    @State private var hovering = false

    private var dark: Bool { scheme == .dark }
    private var ink: Color { dark ? Color(red: 0.97, green: 0.94, blue: 0.88) : Color(red: 0.20, green: 0.13, blue: 0.11) }
    private var resting: Bool { engine.phase != .focus }
    private var paper: [Color] {
        switch (dark, resting) {
        case (true, false): [Color(red: 0.25, green: 0.145, blue: 0.135), Color(red: 0.12, green: 0.075, blue: 0.085)]
        case (true, true): [Color(red: 0.10, green: 0.19, blue: 0.19), Color(red: 0.05, green: 0.09, blue: 0.10)]
        case (false, false): [Color(red: 0.985, green: 0.965, blue: 0.925), Color(red: 0.955, green: 0.915, blue: 0.85)]
        case (false, true): [Color(red: 0.93, green: 0.965, blue: 0.945), Color(red: 0.85, green: 0.915, blue: 0.895)]
        }
    }
    /// Extra minutes are offered only when they matter: the last minute, and just after a phase ends.
    private var offerMore: Bool { engine.isRunning && engine.remaining <= 60 || engine.extendTarget != engine.phase }

    var body: some View {
        content
        .foregroundStyle(ink)
        .background(LinearGradient(colors: paper, startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .onHover { hovering = $0 }
        .animation(.easeInOut(duration: 0.6), value: engine.phase)
        .animation(.easeInOut(duration: 0.25), value: offerMore)
        .animation(.easeInOut(duration: 0.2), value: hovering)
    }

    @ViewBuilder private var content: some View {
        if showSettings {
            VStack(spacing: 24) {
                Button { withAnimation { showSettings = false } } label: { PomoMark(line: ink, progress: engine.progress, weight: 0.06).frame(width: 36, height: 50).contentShape(Rectangle()) }
                    .buttonStyle(.plain).keyboardShortcut(.cancelAction).help("Back to the timer (esc)").accessibilityLabel("Back to the timer")
                SettingsPanel(page: $page)
                Button("Done") { withAnimation { showSettings = false } }.buttonStyle(.plain).font(.system(size: 17, design: .serif).italic()).help("Back to the timer (esc)")
            }
            .padding(.horizontal, 26).padding(.top, 34).padding(.bottom, 26)
            .frame(width: 320, height: 490, alignment: .top)      // the size of the timer, so the window holds still
        } else { timer }
    }

    private var timer: some View {
        VStack(spacing: 0) {
            PomoMark(line: ink, progress: engine.progress, weight: 0.036)
                .frame(width: 104, height: 144)
                .padding(.top, 40)
                .contentShape(Rectangle())
                .contextMenu { menu }
                .help("\(engine.phase.title) · \(engine.completedInCycle) of \(engine.settings.longEvery) blocks in this cycle")
            Text(engine.clock)
                .font(.system(size: 74, weight: .regular, design: .serif)).monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .padding(.top, 20)
            thing.padding(.top, 2)
            buttons.padding(.top, 26)
            more.frame(height: 24).padding(.top, 14)
            footer.padding(.top, 16)
            if showMusic { MusicRow().padding(.top, 12) }
        }
        .padding(.horizontal, 22).padding(.bottom, 16)
        .frame(width: 320)
    }

    @ViewBuilder private var thing: some View {
        @Bindable var engine = engine
        let font = Font.system(size: 18, design: .serif).italic()
        if resting {
            Text(engine.pausedRemaining != nil ? "paused" : engine.phase == .longBreak ? "a long rest" : "rest").font(font).opacity(0.7)
        } else if engine.isIdle {
            TextField("What is the one thing?", text: $engine.intention)
                .textFieldStyle(.plain).font(font).multilineTextAlignment(.center)
                .onSubmit { engine.start() }
        } else {
            Text(engine.isRunning ? (engine.intention.isEmpty ? " " : engine.intention) : "paused")      // nothing named, nothing shown
                .font(font).opacity(0.75).lineLimit(2).multilineTextAlignment(.center)
        }
    }

    /// Reset and skip stay out of sight until the pointer is near.
    private var buttons: some View {
        HStack(spacing: 26) {
            quiet("arrow.counterclockwise", "Reset cycle") { engine.reset() }
            button
            quiet("forward.end", "Skip to the next phase") { engine.skip() }
        }
    }

    private func quiet(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 14)).frame(width: 34, height: 34).contentShape(Circle()) }
            .buttonStyle(.plain).help(help).accessibilityLabel(help).opacity(hovering ? 0.6 : 0)
    }

    private var button: some View {
        Button { engine.toggle() } label: {
            Image(systemName: engine.isRunning ? "pause.fill" : "play.fill")
                .font(.system(size: 19)).offset(x: engine.isRunning ? 0 : 1.5)
                .foregroundStyle(Color(red: 0.24, green: 0.14, blue: 0.05))
                .frame(width: 58, height: 58)
                .background(Circle().fill(LinearGradient(colors: [Color(red: 0.99, green: 0.82, blue: 0.48), Color(red: 0.83, green: 0.56, blue: 0.20)], startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.8))
                .shadow(color: .black.opacity(dark ? 0.45 : 0.18), radius: 9, y: 4)
        }
        .buttonStyle(.plain).keyboardShortcut(.space, modifiers: [])
        .help(engine.isRunning ? "Pause (space)" : "Start (space)")
    }

    @ViewBuilder private var more: some View {
        if offerMore {
            HStack(spacing: 18) {
                ForEach([3, 5, 10], id: \.self) { m in
                    Button("+\(m)") { engine.extend(minutes: m) }.buttonStyle(.plain).help("\(m) more minutes of \(engine.extendTarget.title.lowercased())")
                }
            }.font(.system(size: 15, design: .serif)).opacity(0.75).transition(.opacity)
        } else { Color.clear }
    }

    private var soundName: String { !engine.audioOn ? "Quiet" : !engine.audio.status.isEmpty ? engine.audio.status : engine.audio.current?.title ?? engine.audio.mood }

    private var footer: some View {
        HStack(spacing: 8) {
            // Music is a daily choice, so it lives here: the note switches it on and off, the name changes it, the arrows play another.
            Button { engine.toggleMusic() } label: {
                Image(systemName: engine.audioOn ? (resting ? "waveform" : "music.note") : "speaker.slash").frame(width: 16, height: 20).contentShape(Rectangle())
            }
            .help(engine.audioOn ? "Sound off" : "Sound on").accessibilityLabel(engine.audioOn ? "Sound off" : "Sound on")
            if Screenshots.isActive { Text(soundName).lineLimit(1) } else {      // native menus can't be rendered to an image
                Menu {
                    SoundMenu()
                    Divider()
                    Button(showMusic ? "Hide volume and player" : "Volume and player…") { withAnimation { showMusic.toggle() } }
                } label: { Text(soundName).lineLimit(1) }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).help("Change what plays")
            }
            Button { SoundMenu.another() } label: { Image(systemName: "shuffle").font(.system(size: 10.5)).frame(width: 20, height: 20).contentShape(Rectangle()) }
                .help(resting ? "Another talk" : "Play something else").accessibilityLabel("Play something else")
            Spacer(minLength: 12)
            Text("\(engine.today.count) today").help(String(format: "%d min focused · 7-day average %.1f", engine.todayMinutes, engine.sevenDayAverage))
            if engine.settings.quietOn, Quiet.shared.ready == false || Quiet.shared.problem != nil {
                Button { page = .time; withAnimation { showSettings = true } } label: { Image(systemName: "bell.badge").foregroundStyle(.orange) }
                    .padding(.leading, 4).help(Quiet.shared.problem ?? "Notifications aren't being silenced yet: finish the setup in Settings")
            }
            if !engine.settings.miniTimerOn {      // hidden: always offer the way back
                Button { engine.toggleWidget() } label: { Image(systemName: "eye.slash") }
                    .padding(.leading, 4).help("Show the floating hourglass (⌃⌥P)").accessibilityLabel("Show the floating hourglass")
            }
            Button { withAnimation { showSettings.toggle() } } label: { Image(systemName: "gearshape") }.padding(.leading, 4).help("Settings")
        }
        .buttonStyle(.plain).font(.system(size: 12)).opacity(0.72)
    }

    @ViewBuilder private var menu: some View {
        Button("Skip") { engine.skip() }
        Button("Reset cycle") { engine.reset() }
        Divider()
        ForEach([3, 5, 10], id: \.self) { m in Button("+\(m) min") { engine.extend(minutes: m) } }
        Divider()
        Button(engine.settings.miniTimerOn ? "Hide the hourglass" : "Show the hourglass") { engine.toggleWidget() }
    }
}

/// Settings: four folded lines, each saying how things stand now. Opening one folds the others.
/// Every control is drawn here, so it matches in light and dark.
struct SettingsPanel: View {
    enum Page: String, CaseIterable { case time = "Time", sound = "Sound", desk = "Desk", mac = "Mac" }

    @Environment(Engine.self) private var engine
    @Binding var page: Page?
    @State private var launchAtLogin = Engine.shared.launchAtLogin
    @State private var apiKey = Secrets.youtubeAPIKey

    var body: some View {
        // Only the settings themselves scroll, and only when they don't fit.
        Group {
            if Screenshots.isActive { groups.frame(maxHeight: .infinity, alignment: .top) } else {      // ImageRenderer can't draw a ScrollView
                ScrollView(.vertical) { groups }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.automatic)
            }
        }
        .font(.system(size: 13))
        .toggleStyle(BrassSwitch())
    }

    private var groups: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Page.allCases, id: \.self) { p in
                let open = p == page
                Button { withAnimation(.easeInOut(duration: 0.25)) { page = open ? nil : p } } label: {
                    HStack(spacing: 8) {
                        Text(p.rawValue).font(.system(size: 17, design: .serif)).opacity(open || page == nil ? 1 : 0.55)
                        if open { Circle().fill(PomoMark.gold).frame(width: 5, height: 5) }
                        Spacer(minLength: 16)
                        if !open { Text(now(p)).font(.system(size: 13, design: .serif).italic()).lineLimit(1).opacity(page == nil ? 0.6 : 0.35) }
                    }
                    .padding(.vertical, page == nil ? 13 : 5).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel(p.rawValue).accessibilityValue(open ? "open" : now(p))
                if open {
                    VStack(alignment: .leading, spacing: 11) {
                        switch p {
                        case .time: time
                        case .sound: sound
                        case .desk: desk
                        case .mac: mac
                        }
                    }
                    .padding(.top, 7).padding(.bottom, 10)
                    .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, page == nil ? 10 : 0)
    }

    /// The group in a few words, so most of the time there is no need to open it.
    private func now(_ p: Page) -> String {
        let s = engine.settings
        switch p {
        case .time: return "\(s.focusMin) · \(s.shortMin) · \(s.longMin) min"
        case .sound: return s.musicOn ? (s.breakTalksOn ? "music, then talks" : "music, quiet rests") : s.breakTalksOn ? "talks in rests" : "quiet"
        case .desk: return !s.miniTimerOn ? "hidden" : s.deskStyle == .line ? "only the line" : "\(s.frameMaterial.label.lowercased()) on \(s.tableMaterial.label.lowercased())"
        case .mac: return s.theme.label.lowercased() + (s.summaryOn ? String(format: ", summary at %02d:%02d", s.summaryHour, s.summaryMinute) : "")
        }
    }

    @ViewBuilder private var time: some View {
        StepRow("Focus", "\(engine.settings.focusMin) min") { engine.settings.focusMin = clamp(engine.settings.focusMin + 5 * $0, 5, 120) }
        StepRow("Short rest", "\(engine.settings.shortMin) min") { engine.settings.shortMin = clamp(engine.settings.shortMin + $0, 1, 30) }
        StepRow("Long rest", "\(engine.settings.longMin) min") { engine.settings.longMin = clamp(engine.settings.longMin + 5 * $0, 5, 60) }
        StepRow("Long rest after", "\(engine.settings.longEvery) blocks") { engine.settings.longEvery = clamp(engine.settings.longEvery + $0, 2, 8) }
        StepRow("Starts by itself", engine.settings.autoStartBreaks ? (engine.settings.autoStartFocus ? "Both" : "Rests") : engine.settings.autoStartFocus ? "Focus" : "Neither") {
            let all = [(true, true), (true, false), (false, true), (false, false)]
            let i = all.firstIndex { $0 == (engine.settings.autoStartBreaks, engine.settings.autoStartFocus) } ?? 0
            (engine.settings.autoStartBreaks, engine.settings.autoStartFocus) = all[(i + $0 + 4) % 4]
        }
        QuietRow()
    }

    @ViewBuilder private var sound: some View {
        @Bindable var engine = engine
        Toggle("New music every block", isOn: $engine.settings.newTrackEachBlock)
            .help("Off: a long set keeps playing across blocks until it ends")
        Toggle("Motivational talks in rests", isOn: $engine.settings.breakTalksOn)
        HStack {
            Text("YouTube API key")
            Spacer()
            if !Screenshots.isActive {
                SecureField("optional", text: $apiKey).textFieldStyle(.plain).multilineTextAlignment(.trailing).frame(width: 120)
                    .onChange(of: apiKey) { _, v in Secrets.youtubeAPIKey = v }
            } else { Text("optional").opacity(0.5) }
        }
        .help("With a key, search uses the official YouTube Data API instead of the public results page.")
    }

    @ViewBuilder private var desk: some View {
        @Bindable var engine = engine
        StepRow("Hourglass", !engine.settings.miniTimerOn ? "Hidden" : engine.settings.deskStyle == .line ? "Line" : "Brass") {
            let now = !engine.settings.miniTimerOn ? 2 : engine.settings.deskStyle == .line ? 1 : 0, to = (now + $0 + 3) % 3
            if to < 2 { engine.settings.deskStyle = to == 1 ? .line : .real }
            engine.settings.miniTimerOn = to < 2
        }
        .help("Brass: the full hourglass. Line: only the mark and its falling grain. ⌃⌥P hides either")
        if engine.settings.deskStyle == .real {
            StepRow("Frame", engine.settings.frameMaterial.label) { engine.settings.frameMaterial = next(engine.settings.frameMaterial, $0) }
            StepRow("Table", engine.settings.tableMaterial.label) { engine.settings.tableMaterial = next(engine.settings.tableMaterial, $0) }
            StepRow("Sand", engine.settings.sandColor.label) { engine.settings.sandColor = next(engine.settings.sandColor, $0) }
            Toggle("Bonsai", isOn: $engine.settings.plantOn).help("Grows with every focus block. Left alone it goes bare and sleeps, but it never loses a block")
        }
        if engine.settings.deskStyle == .line {      // the line has no paper under it, so quotes come with the banners
            StepRow("Quotes", engine.settings.quotesOn ? "Banners" : "Off") { _ in engine.settings.quotesOn.toggle() }
        } else { StepRow("Quotes", !engine.settings.quotesOn ? "Off" : engine.settings.quoteOnWidget ? "On desk" : "Banners") {
            let now = !engine.settings.quotesOn ? 0 : engine.settings.quoteOnWidget ? 2 : 1, to = (now + $0 + 3) % 3
            engine.settings.quotesOn = to > 0
            engine.settings.quoteOnWidget = to == 2
        } }
    }

    @ViewBuilder private var mac: some View {
        @Bindable var engine = engine
        StepRow("Window", engine.settings.theme.label) { engine.settings.theme = next(engine.settings.theme, $0) }
            .help("Cream, dark, or whatever the Mac is set to")
        StepRow("Daily summary", engine.settings.summaryOn ? String(format: "%02d:%02d", engine.settings.summaryHour, engine.settings.summaryMinute) : "Off") {
            // Off sits between 23 and 12, so one row holds both the switch and the hour.
            let now = engine.settings.summaryOn ? engine.settings.summaryHour - 11 : 0, to = (now + $0 + 13) % 13
            engine.settings.summaryOn = to > 0
            if to > 0 { engine.settings.summaryHour = to + 11 }
        }
        Toggle("Show in the Dock", isOn: $engine.settings.showInDock)
        Toggle("Open at login", isOn: $launchAtLogin).onChange(of: launchAtLogin) { _, v in engine.launchAtLogin = v }
        if !engine.notificationsAllowed {
            Text("Notifications are off. Allow Pomo in System Settings › Notifications.")
                .font(.system(size: 11.5)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
        }
        Button("Quit Pomo") { NSApplication.shared.terminate(nil) }.buttonStyle(.plain).opacity(0.6)
    }

    private func clamp(_ v: Int, _ lo: Int, _ hi: Int) -> Int { min(max(v, lo), hi) }
    private func next<M: CaseIterable & Equatable>(_ m: M, _ by: Int) -> M {
        let all = Array(M.allCases), i = all.firstIndex(of: m) ?? 0
        return all[(i + by + all.count) % all.count]
    }
}

/// "Focus   ‹ 25 min ›"
private struct StepRow: View {
    let label: String, value: String, step: (Int) -> Void
    init(_ label: String, _ value: String, step: @escaping (Int) -> Void) { self.label = label; self.value = value; self.step = step }

    var body: some View {
        HStack(spacing: 0) {
            Text(label)
            Spacer()
            arrow("chevron.left", -1)
            Text(value).font(.system(size: 14, design: .serif)).monospacedDigit().lineLimit(1).frame(width: 78)
            arrow("chevron.right", 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label).accessibilityValue(value)
        .accessibilityAdjustableAction { step($0 == .increment ? 1 : -1) }
    }
    private func arrow(_ symbol: String, _ by: Int) -> some View {
        Button { step(by) } label: { Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).opacity(0.55).frame(width: 22, height: 20).contentShape(Rectangle()) }
            .buttonStyle(.plain)
    }
}

/// A small switch whose knob is the golden grain.
private struct BrassSwitch: ToggleStyle {
    func makeBody(configuration c: Configuration) -> some View {
        Button { withAnimation(.easeInOut(duration: 0.18)) { c.isOn.toggle() } } label: {
            HStack {
                c.label
                Spacer()
                Capsule().strokeBorder(.primary.opacity(0.001)).background(Capsule().strokeBorder(lineWidth: 1.3).opacity(c.isOn ? 0.9 : 0.4))
                    .frame(width: 34, height: 19)
                    .overlay(alignment: c.isOn ? .trailing : .leading) {
                        Circle().fill(c.isOn ? AnyShapeStyle(PomoMark.gold) : AnyShapeStyle(.foreground.opacity(0.4))).frame(width: 11, height: 11).padding(4)
                    }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: c.$isOn) { c.label } }
    }
}

/// Quiet mode, with the one-time setup shown only until it is done.
struct QuietRow: View {
    @Environment(Engine.self) private var engine
    private var quiet: Quiet { Quiet.shared }

    var body: some View {
        @Bindable var engine = engine
        Toggle("Silence notifications", isOn: $engine.settings.quietOn)
            .help("Turns on Do Not Disturb while a focus block runs, and off for breaks, pauses and when Pomo quits")
            .onAppear { if engine.settings.quietOn { quiet.check() } }
            .onChange(of: engine.settings.quietOn) { _, on in if on { quiet.check() } }
        if engine.settings.quietOn, quiet.ready == false {
            VStack(alignment: .leading, spacing: 4) {
                Text("One-time setup: in Shortcuts, make two shortcuts with the “Set Focus” action.")
                Text("“\(Quiet.onName)”: turn Do Not Disturb On until Turned Off")
                Text("“\(Quiet.offName)”: turn Do Not Disturb Off")
                HStack {
                    Button("Open Shortcuts") { NSWorkspace.shared.open(URL(string: "shortcuts://create-shortcut")!) }
                    Button("Check again") { quiet.check() }
                }
            }
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else if engine.settings.quietOn, quiet.problem == nil {
            Text("Uses Do Not Disturb, and switches it off after each block, even if you had turned it on yourself.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else if engine.settings.quietOn, let p = quiet.problem {
            Label(p, systemImage: "bell.slash").font(.caption).foregroundStyle(.orange)
        }
    }
}

/// What plays: the same menu in the window and on the hourglass's note knob.
struct SoundMenu: View {
    @Environment(Engine.self) private var engine

    var body: some View {
        let music = engine.audio
        // Choosing a mood changes what is playing now, not just the next block.
        Picker(music.isTalks ? "Talks" : "Music", selection: Binding(get: { music.mood }, set: { music.mood = $0; Self.another() })) {
            Text("Mix").tag("Mix")
            ForEach(music.moods, id: \.name) { Text($0.name).tag($0.name) }
        }
        .pickerStyle(.inline)
        Divider()
        Button(music.isTalks ? "Another talk" : "Play something else") { Self.another() }
        Button("Open in YouTube") { music.openInBrowser() }.disabled(music.current == nil)
    }

    @MainActor static func another() {
        let e = Engine.shared, m = e.audio
        if !e.audioOn { e.toggleMusic() }      // asking for music is asking for sound
        // The phase may change during the search, so make sure this is still the player that should be heard.
        Task { m.forget(); await m.shuffle(); if e.audio === m, e.audioOn, e.isRunning { m.play() } }
    }
}

struct MusicRow: View {
    @Environment(Engine.self) private var engine
    @State private var editingMoods = false

    var body: some View {
        @Bindable var music = engine.audio
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Button { engine.toggleMusic() } label: {
                    Image(systemName: engine.audioOn ? (music.isTalks ? "megaphone.fill" : "music.note") : "speaker.slash.fill")
                        .foregroundStyle(engine.audioOn ? PomoMark.gold : .secondary)
                        .frame(width: 18)
                }
                .buttonStyle(.plain)
                .help(music.isTalks ? (engine.audioOn ? "Motivational talks off" : "Motivational talks on")
                                    : (engine.audioOn ? "Music off" : "Music on"))
                VStack(alignment: .leading, spacing: 1) {
                    Text(music.current?.title ?? (music.status.isEmpty ? placeholder(music) : music.status))
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if let c = music.current {
                        Text("\(music.isPlaying ? "Playing" : "Paused") · \(c.minutes / 60 > 0 ? "\(c.minutes / 60)h " : "")\(c.minutes % 60)m")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 4)
                if Screenshots.isActive {   // native menus can't be rendered to an image
                    Text(music.mood).font(.caption2).foregroundStyle(.secondary)
                } else {
                    Menu {
                        SoundMenu()
                        Button(music.isTalks ? "Edit talk topics…" : "Edit moods…") { editingMoods = true }
                    } label: {
                        Text(music.mood).font(.caption2)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                Button { SoundMenu.another() } label: {
                    Image(systemName: "shuffle")
                }
                .buttonStyle(.plain)
                .help(music.isTalks ? "Another talk" : "Play something else")
                Button { engine.settings.showPlayer.toggle() } label: {
                    Image(systemName: engine.settings.showPlayer ? "play.rectangle.fill" : "play.rectangle")
                        .foregroundStyle(engine.settings.showPlayer ? PomoMark.gold : .secondary)
                }
                .buttonStyle(.plain)
                .help(engine.settings.showPlayer ? "Hide the video player (sound keeps playing)" : "Show the video player")
            }
            if let r = music.raga ?? (music.mood == RagaClock.moodName && music.current == nil ? RagaClock.ragas(at: Calendar.current.component(.hour, from: Date())).first : nil) {
                Label(r.note, systemImage: "sun.horizon")
                    .font(.caption2)
                    .foregroundStyle(PomoMark.gold)
                    .lineLimit(1)
                    .help("Raga of the hour: chosen by the traditional time of day for each raga")
            }
            HStack(spacing: 6) {
                Image(systemName: "speaker.fill").font(.caption2).foregroundStyle(.secondary)
                if Screenshots.isActive {
                    Capsule().fill(Color.secondary.opacity(0.25)).frame(height: 3)
                        .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(PomoMark.gold).frame(width: g.size.width * music.volume / 100, height: 3) } }
                } else {
                    Slider(value: $music.volume, in: 0...100).controlSize(.mini)
                }
                Image(systemName: "speaker.wave.3.fill").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
        .sheet(isPresented: $editingMoods) { MoodEditor(music: engine.audio) }
    }

    private func placeholder(_ m: Music) -> String {
        if m.isTalks { return engine.audioOn ? "A motivational talk plays during the break" : "Motivational talks are off" }
        return "Music starts with your next focus block"
    }
}
