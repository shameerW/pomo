import SwiftUI

/// Add, edit, rename and remove music moods (or break-talk topics). Each mood is a name plus YouTube
/// searches, one per line; Pomo picks one search at random and plays a long result.
struct MoodEditor: View {
    let music: Music
    @Environment(\.dismiss) private var dismiss

    private struct Draft: Identifiable {
        let id = UUID()
        var name: String
        var queries: String
        var isRaga: Bool { name == RagaClock.moodName }
    }

    @State private var drafts: [Draft] = []
    @State private var expanded: UUID?
    @FocusState private var focused: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(music.isTalks ? "Break talk topics" : "Music moods").font(.headline)
            Text("One YouTube search per line. Pomo picks a search at random and plays a \(music.isTalks ? "3–15 min talk" : "long (25 min+) video").")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 6) {
                    ForEach($drafts) { $d in row($d) }
                }
            }
            .frame(minHeight: 220, maxHeight: 380)
            Button {
                let d = Draft(name: "", queries: "")
                drafts.append(d)
                expanded = d.id
                DispatchQueue.main.async { focused = d.id }
            } label: { Label(music.isTalks ? "Add topic" : "Add mood", systemImage: "plus") }
            if let problem { Label(problem, systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.red) }
            HStack {
                Button("Restore defaults") {
                    music.restoreDefaultMoods()
                    dismiss()
                }
                .help("Delete your custom list and go back to the built-in moods")
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    music.setMoods(cleaned)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(problem != nil)
            }
        }
        .padding(16)
        .frame(width: 400)
        .onAppear {
            drafts = music.moods.map { Draft(name: $0.name, queries: $0.queries.joined(separator: "\n")) }
        }
    }

    private func row(_ d: Binding<Draft>) -> some View {
        let open = expanded == d.wrappedValue.id
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Button { expanded = open ? nil : d.wrappedValue.id } label: {
                    Image(systemName: open ? "chevron.down" : "chevron.right").frame(width: 12)
                }
                .buttonStyle(.plain)
                .disabled(d.wrappedValue.isRaga)
                if d.wrappedValue.isRaga {
                    Text(d.wrappedValue.name)
                    Text("picked by the hour").font(.caption2).foregroundStyle(.secondary)
                } else {
                    TextField("Mood name, e.g. Mozart", text: d.name)
                        .textFieldStyle(.roundedBorder)
                        .focused($focused, equals: d.wrappedValue.id)
                }
                Spacer(minLength: 4)
                if !d.wrappedValue.isRaga {
                    Text("\(lines(d.wrappedValue.queries).count)").font(.caption2).foregroundStyle(.secondary)
                        .help("Number of searches")
                }
                Button(role: .destructive) {
                    drafts.removeAll { $0.id == d.wrappedValue.id }
                } label: { Image(systemName: "trash") }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Remove")
            }
            if open && !d.wrappedValue.isRaga {
                TextEditor(text: d.queries)
                    .font(.caption)
                    .frame(height: 90)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.secondary.opacity(0.3)))
                    .overlay(alignment: .topLeading) {
                        if d.wrappedValue.queries.isEmpty {
                            Text("YouTube searches, one per line, e.g.\nMozart piano sonatas for studying\nBeethoven symphonies full\n(leave empty to search for the name)")
                                .font(.caption).foregroundStyle(.tertiary)
                                .padding(.leading, 5).padding(.top, 1)
                                .allowsHitTesting(false)
                        }
                    }
            }
        }
        .padding(8)
        .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }

    private func lines(_ s: String) -> [String] {
        s.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Forgiving clean-up so Save almost never has to refuse: blank rows are dropped, a name without
    /// searches searches for the name itself, searches without a name are named after the first search,
    /// and two rows with the same name are merged.
    private var cleaned: [Mood] {
        var out: [Mood] = []
        for d in drafts {
            var name = d.name.trimmingCharacters(in: .whitespaces)
            var queries = d.isRaga ? [] : lines(d.queries)
            if name.isEmpty && queries.isEmpty { continue }
            if name.isEmpty { name = String(queries[0].prefix(30)) }
            if queries.isEmpty && name != RagaClock.moodName { queries = [name] }
            if let i = out.firstIndex(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
                out[i] = Mood(name: out[i].name, queries: out[i].queries + queries.filter { !out[i].queries.contains($0) })
            } else {
                out.append(Mood(name: name, queries: queries))
            }
        }
        return out
    }

    private var problem: String? {
        let moods = cleaned
        if moods.isEmpty { return "Keep at least one \(music.isTalks ? "topic" : "mood")." }
        if moods.contains(where: { $0.name.caseInsensitiveCompare("Mix") == .orderedSame }) {
            return "\"Mix\" is taken (it plays from all moods). Pick another name."
        }
        return nil
    }
}
