// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import IOKit.ps

/// Profiles that switch themselves by the time of day, so the island is laid
/// out for work in the morning and for the evening without a click.
enum NotchProfileSchedule {
    static let maximumRules = 6

    struct Rule: Equatable {
        var profile: String
        /// Minutes after midnight. A window may run past midnight.
        var start: Int
        var end: Int
        /// Calendar weekdays, 1 is Sunday. All of them by default.
        var days: Set<Int> = Set(1...7)

        func contains(minute: Int, weekday: Int = 1) -> Bool {
            guard days.contains(weekday) else { return false }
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
            let days = (entry["days"] as? [Int]).map { Set($0.filter { (1...7).contains($0) }) } ?? Set(1...7)
            return Rule(profile: profile, start: clamp(start), end: clamp(end), days: days)
        }
    }

    static func save(_ rules: [Rule], in defaults: UserDefaults = .standard) {
        let entries = rules.prefix(maximumRules).map {
            ["profile": $0.profile, "start": clamp($0.start), "end": clamp($0.end),
             "days": $0.days.sorted()] as [String: Any]
        }
        if entries.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchProfileSchedule) }
        else { defaults.set(entries, forKey: DefaultsKey.notchProfileSchedule) }
    }

    /// The profile whose window holds this moment. The first rule wins when
    /// windows overlap; a rule for a profile that was deleted is skipped.
    static func activeProfile(at date: Date, rules: [Rule], existing: [String],
                              calendar: Calendar = .current) -> String? {
        let parts = calendar.dateComponents([.hour, .minute, .weekday], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let weekday = parts.weekday ?? 1
        // The weekday is today's, so a window past midnight follows the day it is in.
        return rules.first { existing.contains($0.profile) && $0.contains(minute: minute, weekday: weekday) }?.profile
    }

    /// Whether the clock just moved into a different window. Only a change
    /// applies a profile, so an arrangement the user adjusts by hand inside a
    /// window is left alone until the next one begins.
    static func change(from previous: String?, to current: String?) -> String? {
        current != previous ? current : nil
    }
}

/// Looks at the clock twice a minute while there is at least one rule.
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
            timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.tick() }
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
            ) { [weak self] _ in self?.screensChanged() }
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

/// A profile for each chosen app: the island changes as that app comes to the front.
enum NotchAppProfiles {
    static let maximumRules = 8

    struct Rule: Equatable {
        var bundleID: String
        var appName: String
        var profile: String
    }

    static func rules(in defaults: UserDefaults = .standard) -> [Rule] {
        let stored = defaults.array(forKey: DefaultsKey.notchAppProfiles) as? [[String: String]] ?? []
        return stored.compactMap {
            guard let id = $0["bundleID"], !id.isEmpty, let profile = $0["profile"], !profile.isEmpty else { return nil }
            return Rule(bundleID: id, appName: $0["appName"] ?? id, profile: profile)
        }
    }

    static func save(_ rules: [Rule], in defaults: UserDefaults = .standard) {
        let entries = rules.prefix(maximumRules).map {
            ["bundleID": $0.bundleID, "appName": $0.appName, "profile": $0.profile]
        }
        if entries.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchAppProfiles) }
        else { defaults.set(entries, forKey: DefaultsKey.notchAppProfiles) }
    }

    /// The profile for the app that came to the front, when it has a rule whose
    /// profile is still saved and it is not the one applied last.
    static func profile(forFrontmost bundleID: String?, rules: [Rule], existing: [String],
                        lastApplied: String?) -> String? {
        guard let bundleID,
              let name = rules.first(where: { $0.bundleID == bundleID })?.profile,
              existing.contains(name), name != lastApplied else { return nil }
        return name
    }
}

/// Watches which app comes to the front.
final class NotchAppProfileWatcher {
    static let shared = NotchAppProfileWatcher()
    private var observer: NSObjectProtocol?
    private var lastApplied: String?

    func sync(defaults: UserDefaults = .standard) {
        guard !NotchAppProfiles.rules(in: defaults).isEmpty else { stop(); return }
        guard observer == nil else { return }
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.activated(app?.bundleIdentifier)
        }
    }

    func stop() {
        if let observer { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        observer = nil
        lastApplied = nil
    }

    private func activated(_ bundleID: String?, defaults: UserDefaults = .standard) {
        // The same profile twice in a row is not applied again, so what the
        // user adjusts by hand is kept until a different app's profile comes.
        guard let name = NotchAppProfiles.profile(
            forFrontmost: bundleID, rules: NotchAppProfiles.rules(in: defaults),
            existing: NotchProfiles.names(in: defaults), lastApplied: lastApplied) else { return }
        lastApplied = name
        NotchProfiles.apply(name, in: defaults)
    }
}

/// A profile for the charger plugged in and one for the battery.
enum NotchPowerProfiles {
    struct Choice: Equatable {
        var pluggedIn: String?
        var onBattery: String?
    }

    static func choice(in defaults: UserDefaults = .standard) -> Choice {
        let stored = defaults.dictionary(forKey: DefaultsKey.notchPowerProfiles) as? [String: String] ?? [:]
        return Choice(pluggedIn: stored["pluggedIn"], onBattery: stored["onBattery"])
    }

    static func save(_ choice: Choice, in defaults: UserDefaults = .standard) {
        var stored: [String: String] = [:]
        if let name = choice.pluggedIn { stored["pluggedIn"] = name }
        if let name = choice.onBattery { stored["onBattery"] = name }
        if stored.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchPowerProfiles) }
        else { defaults.set(stored, forKey: DefaultsKey.notchPowerProfiles) }
    }

    /// Whether this Mac runs on a battery of its own at all.
    static var hasBattery: Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return false }
        return list.contains { source in
            let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any]
            return description?[kIOPSTypeKey] as? String == kIOPSInternalBatteryType
        }
    }

    static var isPluggedIn: Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return false }
        return IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == kIOPSACPowerValue
    }

    static func profile(pluggedIn: Bool, choice: Choice, existing: [String]) -> String? {
        let name = pluggedIn ? choice.pluggedIn : choice.onBattery
        return name.flatMap { existing.contains($0) ? $0 : nil }
    }

    /// Only a change of source is news, not every battery percentage.
    static func change(from previous: Bool?, to current: Bool) -> Bool? {
        previous != current ? current : nil
    }
}

/// Watches the power source on a Mac with a battery.
final class NotchPowerProfileWatcher {
    static let shared = NotchPowerProfileWatcher()
    private var source: CFRunLoopSource?
    private var lastPluggedIn: Bool?

    func sync(defaults: UserDefaults = .standard) {
        let choice = NotchPowerProfiles.choice(in: defaults)
        guard NotchPowerProfiles.hasBattery, choice.pluggedIn != nil || choice.onBattery != nil else {
            stop()
            return
        }
        guard source == nil else { return }
        let callback: IOPowerSourceCallbackType = { context in
            guard let context else { return }
            Unmanaged<NotchPowerProfileWatcher>.fromOpaque(context).takeUnretainedValue().sourceChanged()
        }
        guard let created = IOPSNotificationCreateRunLoopSource(
            callback, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue() else { return }
        source = created
        CFRunLoopAddSource(CFRunLoopGetMain(), created, .commonModes)
        lastPluggedIn = NotchPowerProfiles.isPluggedIn
    }

    func stop() {
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            CFRunLoopSourceInvalidate(source)
        }
        source = nil
        lastPluggedIn = nil
    }

    private func sourceChanged(defaults: UserDefaults = .standard) {
        let pluggedIn = NotchPowerProfiles.isPluggedIn
        guard let now = NotchPowerProfiles.change(from: lastPluggedIn, to: pluggedIn) else { return }
        lastPluggedIn = now
        if let name = NotchPowerProfiles.profile(
            pluggedIn: now, choice: NotchPowerProfiles.choice(in: defaults),
            existing: NotchProfiles.names(in: defaults)) {
            NotchProfiles.apply(name, in: defaults)
        }
    }
}
