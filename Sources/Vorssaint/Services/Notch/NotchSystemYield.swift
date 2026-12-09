// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Around a pill camera macOS shows volume and charging in its own island,
/// which this one covers. For those moments this island steps out of the way.
enum NotchSystemYield {
    /// About as long as macOS keeps each indicator up, fade included.
    static let volumeDuration: TimeInterval = 2.5
    static let chargingDuration: TimeInterval = 5

    static func isOn(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: DefaultsKey.notchYieldsToSystem) == nil
            || defaults.bool(forKey: DefaultsKey.notchYieldsToSystem)
    }

    /// Only for a key macOS handled: a level set any other way draws nothing
    /// of the system's, so this island keeps showing those.
    static func leavesVolume(enabled: Bool, coversSystemIsland: Bool) -> Bool {
        enabled && coversSystemIsland
    }

    /// A low battery is a warning of this island's own, so it stays.
    static func leavesPower(enabled: Bool, coversSystemIsland: Bool, pluggedIn: Bool, low: Bool) -> Bool {
        enabled && coversSystemIsland && pluggedIn && !low
    }

    static var hasPillDisplay: Bool {
        NSScreen.screens.contains { screen in
            guard let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea else { return false }
            return right.minX - left.maxX < screen.safeAreaInsets.top * NotchLayout.pillCameraMaximumAspect
        }
    }
}
