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
        String(typed.components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines).prefix(maximumNameLength))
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
        return true
    }

    /// The buttons that switch profiles stay on the island, on their own side
    /// or the first with room, so a profile saved before one was added can
    /// never take away the way back.
    private static func keepSwitches(from before: NotchQuickAccessConfiguration, in defaults: UserDefaults) {
        var layout = NotchQuickAccessConfiguration.stored(in: defaults)
        var changed = false
        for button in before.buttons {
            guard case .custom(.profile)? = button.action,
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

    static func delete(_ name: String, in defaults: UserDefaults = .standard) {
        var profiles = all(in: defaults)
        profiles[name] = nil
        defaults.set(profiles, forKey: DefaultsKey.notchProfiles)
    }
}
