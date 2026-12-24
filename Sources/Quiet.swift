import Foundation
import Observation

/// Quiet mode: Do Not Disturb while a focus block runs. macOS gives apps no direct switch for Focus, so this
/// runs two small shortcuts the user makes once in the Shortcuts app. Pomo remembers when it was the one that
/// switched Do Not Disturb on, and only then switches it off again, including after a crash or restart.
@MainActor
@Observable
final class Quiet {
    static let shared = Quiet()
    nonisolated static let onName = "Pomo Focus On", offName = "Pomo Focus Off"

    /// nil until checked; false when one of the two shortcuts is missing.
    private(set) var ready: Bool?
    private(set) var problem: String?

    private let tool: String
    private let defaults: UserDefaults
    private let queue = DispatchQueue(label: "pomo.quiet")     // one at a time, so on and off never overtake each other
    private var asked: Bool?
    private static let key = "quiet.turnedOnByPomo"

    init(tool: String = "/usr/bin/shortcuts", defaults: UserDefaults = .standard) {
        self.tool = tool
        self.defaults = defaults
    }

    /// Call as often as you like: it acts only when the answer changes.
    func want(_ on: Bool) {
        guard on != asked else { return }
        asked = on
        if on {
            problem = nil
            if ready == nil { check() }
            defaults.set(true, forKey: Self.key)       // before running, so a crash in between is still cleaned up
            run(Self.onName) { ok in
                // A run that timed out may still have worked, so the note stays and "off" runs all the same.
                guard !ok, self.asked == true else { return }
                self.problem = "Couldn't silence notifications. Check the “\(Self.onName)” shortcut."
            }
        } else if defaults.bool(forKey: Self.key) {
            // On launch this undoes a block that never got to finish
            run(Self.offName) { ok in
                if ok { if self.asked == false { self.defaults.set(false, forKey: Self.key) } }
                else if self.ready == false { self.defaults.set(false, forKey: Self.key) }     // never set up, so nothing was silenced
                else { self.problem = "Do Not Disturb may still be on. Switch it off in Control Center." }
            }
        }
    }

    /// Quitting: wait briefly so notifications are back before the app is gone.
    func finish() {
        guard defaults.bool(forKey: Self.key) else { return }
        asked = false
        let tool = tool, done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var ok = false
        queue.async { ok = Self.call(tool, ["run", Self.offName], timeout: 4).ok; done.signal() }
        // Never hold up quitting for long; if this isn't done in time the next launch finishes the job.
        if done.wait(timeout: .now() + 4) == .success, ok { defaults.set(false, forKey: Self.key) }
    }

    func check() {
        let tool = tool
        queue.async {
            let names = Set(Self.call(tool, ["list"], timeout: 10).text.split(separator: "\n").map(String.init))
            let ok = names.contains(Self.onName) && names.contains(Self.offName)
            Task { @MainActor in
                let finishedSetup = ok && self.ready == false
                self.ready = ok
                if ok { self.problem = nil }
                if finishedSetup, self.asked == true { self.asked = nil; self.want(true) }      // set up in the middle of a block: silence the rest of it
            }
        }
    }

    private func run(_ name: String, then: @escaping @MainActor @Sendable (Bool) -> Void) {
        let tool = tool
        queue.async {
            let ok = Self.call(tool, ["run", name], timeout: 15).ok
            Task { @MainActor in then(ok) }
        }
    }

    nonisolated private static func call(_ tool: String, _ args: [String], timeout: TimeInterval) -> (ok: Bool, text: String) {
        let p = Process(), out = Pipe(), done = DispatchSemaphore(value: 0)
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        p.terminationHandler = { _ in done.signal() }
        do { try p.run() } catch { return (false, "") }
        let stop = DispatchWorkItem {
            guard p.isRunning else { return }
            p.terminate()
            DispatchQueue.global().asyncAfter(deadline: .now() + 1) { if p.isRunning { kill(p.processIdentifier, SIGKILL) } }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: stop)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        done.wait()
        stop.cancel()
        return (p.terminationReason == .exit && p.terminationStatus == 0, String(decoding: data, as: UTF8.self))
    }
}
