// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Profiles that switch themselves by the time of day, so the island is laid
/// out for work in the morning and for the evening without a click.
enum NotchProfileSchedule {
    static let maximumRules = 6

    struct Rule: Equatable {
        var profile: String
        /// Minutes after midnight. A window may run past midnight.
        var start: Int
        var end: Int

        func contains(minute: Int) -> Bool {
            if start == end { return false }
            return start < end ? (start..<end).contains(minute) : (minute >= start || minute < end)
        }
    }

    static func clamp(_ minute: Int) -> Int { min(1439, max(0, minute)) }

    static func rules(in defaults: UserDefaults = .standard) -> [Rule] {
        let stored = defaults.array(forKey: DefaultsKey.notchProfileSchedule) as? [[String: Any]] ?? []
        return stored.compactMap { entry in
            guard let profile = entry["profile"] as? String, !profile.isEmpty,
                  let start = entry["start"] as? Int, let end = entry["end"] as? Int else { return nil }
            return Rule(profile: profile, start: clamp(start), end: clamp(end))
        }
    }

    static func save(_ rules: [Rule], in defaults: UserDefaults = .standard) {
        let entries = rules.prefix(maximumRules).map {
            ["profile": $0.profile, "start": clamp($0.start), "end": clamp($0.end)] as [String: Any]
        }
        if entries.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchProfileSchedule) }
        else { defaults.set(entries, forKey: DefaultsKey.notchProfileSchedule) }
    }

    /// The profile whose window holds this moment. The first rule wins when
    /// windows overlap; a rule for a profile that was deleted is skipped.
    static func activeProfile(at date: Date, rules: [Rule], existing: [String],
                              calendar: Calendar = .current) -> String? {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return rules.first { existing.contains($0.profile) && $0.contains(minute: minute) }?.profile
    }

    /// Whether the clock just moved into a different window. Only a change
    /// applies a profile, so an arrangement the user adjusts by hand inside a
    /// window is left alone until the next one begins.
    static func change(from previous: String?, to current: String?) -> String? {
        current != previous ? current : nil
    }
}

/// Looks at the clock once a minute while there is at least one rule.
@MainActor
final class NotchProfileScheduler {
    static let shared = NotchProfileScheduler()
    private var timer: Timer?
    private var last: String?
    private var started = false

    func sync(defaults: UserDefaults = .standard) {
        guard !NotchProfileSchedule.rules(in: defaults).isEmpty else {
            timer?.invalidate(); timer = nil; started = false; last = nil
            return
        }
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.tick() }
            }
            timer?.tolerance = 10
        }
        tick(defaults: defaults)
    }

    func stop() {
        timer?.invalidate(); timer = nil; started = false; last = nil
    }

    private func tick(defaults: UserDefaults = .standard) {
        let active = NotchProfileSchedule.activeProfile(
            at: Date(), rules: NotchProfileSchedule.rules(in: defaults),
            existing: NotchProfiles.names(in: defaults))
        // The first look applies the window the Mac wakes up in.
        let next = started ? NotchProfileSchedule.change(from: last, to: active) : active
        started = true
        last = active
        if let next { NotchProfiles.apply(next, in: defaults) }
    }
}

/// A profile for the MacBook alone and one for when a monitor is attached.
enum NotchDisplayProfiles {
    struct Choice: Equatable {
        var withMonitor: String?
        var alone: String?
    }

    static func choice(in defaults: UserDefaults = .standard) -> Choice {
        let stored = defaults.dictionary(forKey: DefaultsKey.notchDisplayProfiles) as? [String: String] ?? [:]
        return Choice(withMonitor: stored["withMonitor"], alone: stored["alone"])
    }

    static func save(_ choice: Choice, in defaults: UserDefaults = .standard) {
        var stored: [String: String] = [:]
        if let name = choice.withMonitor { stored["withMonitor"] = name }
        if let name = choice.alone { stored["alone"] = name }
        if stored.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchDisplayProfiles) }
        else { defaults.set(stored, forKey: DefaultsKey.notchDisplayProfiles) }
    }

    /// The profile for this number of displays, when one is chosen and still saved.
    static func profile(displayCount: Int, choice: Choice, existing: [String]) -> String? {
        let name = displayCount > 1 ? choice.withMonitor : choice.alone
        return name.flatMap { existing.contains($0) ? $0 : nil }
    }
}

/// Watches for a display being attached or removed.
@MainActor
final class NotchDisplayProfileWatcher {
    static let shared = NotchDisplayProfileWatcher()
    private var observer: NSObjectProtocol?
    private var lastCount: Int?

    func sync(defaults: UserDefaults = .standard) {
        let choice = NotchDisplayProfiles.choice(in: defaults)
        guard choice.withMonitor != nil || choice.alone != nil else { stop(); return }
        if observer == nil {
            observer = NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
            ) { [weak self] _ in MainActor.assumeIsolated { self?.screensChanged() } }
            lastCount = NSScreen.screens.count
        }
    }

    func stop() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        lastCount = nil
    }

    private func screensChanged(defaults: UserDefaults = .standard) {
        let count = NSScreen.screens.count
        // A resolution change posts the same notification. Only a different
        // number of displays is news.
        guard count != lastCount else { return }
        lastCount = count
        if let name = NotchDisplayProfiles.profile(displayCount: count,
                                                   choice: NotchDisplayProfiles.choice(in: defaults),
                                                   existing: NotchProfiles.names(in: defaults)) {
            NotchProfiles.apply(name, in: defaults)
        }
    }
}
