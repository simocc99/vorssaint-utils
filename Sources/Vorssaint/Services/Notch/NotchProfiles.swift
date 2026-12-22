// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Named arrangements of the island: which pages and controls it has and in
/// what order, where the buttons sit, and how big it is. Applying one writes
/// the same preferences the settings pages write, so nothing else has to know.
enum NotchProfiles {
    static let maximumCount = 8
    static let maximumNameLength = 30

    /// What a profile remembers. Anything about permissions, privacy or which
    /// features are installed stays out: a profile only arranges the island.
    static let keys = [
        DefaultsKey.notchModuleOrder, DefaultsKey.notchHiddenModules,
        DefaultsKey.notchControlOrder, DefaultsKey.notchHiddenControls,
        DefaultsKey.notchQuickAccessLayout,
        DefaultsKey.notchSize, DefaultsKey.notchCustomWidth, DefaultsKey.notchCustomHeight,
        DefaultsKey.notchCameraFitWidth, DefaultsKey.notchCameraFitHeight,
        DefaultsKey.notchSilhouette, DefaultsKey.notchCapsuleFitWidth,
        DefaultsKey.notchCapsuleFitHeight, DefaultsKey.notchCapsuleFitDrop,
        DefaultsKey.notchOutlineEnabled, DefaultsKey.notchRestingBrightness,
        DefaultsKey.notchRestingGlass, DefaultsKey.notchRestingGlassTint, DefaultsKey.notchRestingGlassFrost,
    ]

    static func cleanName(_ typed: String) -> String {
        String(String(typed.components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines).prefix(maximumNameLength))
            .trimmingCharacters(in: .whitespaces))
    }

    private static func all(in defaults: UserDefaults) -> [String: [String: Any]] {
        defaults.dictionary(forKey: DefaultsKey.notchProfiles) as? [String: [String: Any]] ?? [:]
    }

    static func names(in defaults: UserDefaults = .standard) -> [String] {
        all(in: defaults).keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// Saves the current arrangement, replacing a profile of the same name.
    /// False for an empty name or when there is no room for another.
    @discardableResult
    static func save(_ typed: String, in defaults: UserDefaults = .standard) -> Bool {
        let name = cleanName(typed)
        var profiles = all(in: defaults)
        guard !name.isEmpty, profiles[name] != nil || profiles.count < maximumCount else { return false }
        var snapshot: [String: Any] = [:]
        for key in keys {
            if let value = defaults.object(forKey: key) { snapshot[key] = value }
        }
        profiles[name] = snapshot
        defaults.set(profiles, forKey: DefaultsKey.notchProfiles)
        return true
    }

    /// Puts a saved arrangement back. A preference the profile does not hold
    /// returns to its default, so the result is the same every time.
    @discardableResult
    static func apply(_ name: String, in defaults: UserDefaults = .standard) -> Bool {
        guard let snapshot = all(in: defaults)[name] else { return false }
        let before = NotchQuickAccessConfiguration.stored(in: defaults)
        for key in keys {
            if let value = snapshot[key] {
                defaults.set(value, forKey: key)
            } else {
                defaults.removeObject(forKey: key)
            }
        }
        keepSwitches(from: before, in: defaults)
        defaults.set(name, forKey: DefaultsKey.notchActiveProfile)
        return true
    }

    /// The buttons that switch profiles stay on the island, on their own side
    /// or the first with room, so a profile saved before one was added can
    /// never take away the way back.
    private static func keepSwitches(from before: NotchQuickAccessConfiguration, in defaults: UserDefaults) {
        var layout = NotchQuickAccessConfiguration.stored(in: defaults)
        var changed = false
        for button in before.buttons {
            guard button.action?.switchesProfiles == true,
                  !layout.buttons.contains(where: { $0.actionID == button.actionID }),
                  let side = ([button.side] + NotchQuickAccessSide.allCases).first(where: { layout.hasRoom(on: $0) })
            else { continue }
            var kept = button
            kept.side = side
            if layout.buttons.contains(where: { $0.id == kept.id }) { kept.id = UUID() }
            layout.buttons.append(kept)
            changed = true
        }
        if changed { defaults.set(layout.encoded, forKey: DefaultsKey.notchQuickAccessLayout) }
    }

    /// The profile after this one in name order, and the first after the last.
    static func following(_ current: String?, in names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        guard let current, let index = names.firstIndex(of: current) else { return names.first }
        return names[(index + 1) % names.count]
    }

    @discardableResult
    static func applyNext(in defaults: UserDefaults = .standard) -> Bool {
        guard let name = following(defaults.string(forKey: DefaultsKey.notchActiveProfile),
                                   in: names(in: defaults)) else { return false }
        return apply(name, in: defaults)
    }

    static func delete(_ name: String, in defaults: UserDefaults = .standard) {
        var profiles = all(in: defaults)
        profiles[name] = nil
        defaults.set(profiles, forKey: DefaultsKey.notchProfiles)
        // Rules that still name the deleted profile would point at nothing.
        if defaults.string(forKey: DefaultsKey.notchActiveProfile) == name {
            defaults.removeObject(forKey: DefaultsKey.notchActiveProfile)
        }
        if var schedule = defaults.array(forKey: DefaultsKey.notchProfileSchedule) as? [[String: Any]] {
            schedule.removeAll { ($0["profile"] as? String) == name }
            if schedule.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchProfileSchedule) }
            else { defaults.set(schedule, forKey: DefaultsKey.notchProfileSchedule) }
        }
        if var apps = defaults.array(forKey: DefaultsKey.notchAppProfiles) as? [[String: String]] {
            apps.removeAll { $0["profile"] == name }
            if apps.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchAppProfiles) }
            else { defaults.set(apps, forKey: DefaultsKey.notchAppProfiles) }
        }
        if var power = defaults.dictionary(forKey: DefaultsKey.notchPowerProfiles) as? [String: String] {
            power = power.filter { $0.value != name }
            if power.isEmpty { defaults.removeObject(forKey: DefaultsKey.notchPowerProfiles) }
            else { defaults.set(power, forKey: DefaultsKey.notchPowerProfiles) }
        }
    }
}

extension NotchQuickAction {
    var switchesProfiles: Bool {
        if case .custom(let link) = self {
            switch link {
            case .profile, .nextProfile: return true
            default: return false
            }
        }
        return false
    }
}

/// Profiles as a file, to keep them aside or carry them to another Mac.
extension NotchProfiles {
    static let fileFormat = 1

    static func exported(in defaults: UserDefaults = .standard) -> Data? {
        let stored = defaults.dictionary(forKey: DefaultsKey.notchProfiles) ?? [:]
        guard !stored.isEmpty else { return nil }
        let file: [String: Any] = ["format": fileFormat, "profiles": stored]
        return try? PropertyListSerialization.data(fromPropertyList: file, format: .xml, options: 0)
    }

    @discardableResult
    static func export(to url: URL, from defaults: UserDefaults = .standard) -> Bool {
        guard let data = exported(in: defaults) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }

    static func importFile(at url: URL, in defaults: UserDefaults = .standard) -> Int? {
        (try? Data(contentsOf: url)).flatMap { imported($0, in: defaults) }
    }

    /// Adds the profiles in a file. A name already used is replaced, only the
    /// preferences a profile may hold are kept, and the limit still holds.
    /// Returns how many were taken, or nil when the file is not a profiles file.
    @discardableResult
    static func imported(_ data: Data, in defaults: UserDefaults = .standard) -> Int? {
        guard let file = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              file["format"] as? Int == fileFormat,
              let incoming = file["profiles"] as? [String: [String: Any]] else { return nil }
        var profiles = all(in: defaults)
        var taken = 0
        for (rawName, snapshot) in incoming.sorted(by: { $0.key < $1.key }) {
            let name = cleanName(rawName)
            guard !name.isEmpty, profiles[name] != nil || profiles.count < maximumCount else { continue }
            profiles[name] = snapshot.filter { keys.contains($0.key) }
            taken += 1
        }
        defaults.set(profiles, forKey: DefaultsKey.notchProfiles)
        return taken
    }
}
