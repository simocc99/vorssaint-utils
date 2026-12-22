// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Developer-only hook, off unless the `debugSnapshotHook` default is true.
/// Lets a local script open the island and save what its panel shows to a
/// PNG, because the island hides itself from screen captures.
enum DebugSnapshotHook {
    private static var tokens: [NSObjectProtocol] = []

    static func installIfEnabled() {
        guard UserDefaults.standard.bool(forKey: "debugSnapshotHook"), tokens.isEmpty else { return }
        let center = DistributedNotificationCenter.default()
        tokens.append(center.addObserver(forName: Notification.Name("it.simocc99.debug.open"), object: nil, queue: .main) { _ in
            NotchService.shared.open(nil, pinned: false, takeFocus: true)
        })
        tokens.append(center.addObserver(forName: Notification.Name("it.simocc99.debug.snapshot"), object: nil, queue: .main) { note in
            let path = (note.userInfo?["path"] as? String) ?? "/tmp/isola-snapshot.png"
            save(to: path)
        })
    }

    private static func save(to path: String) {
        let panels = NSApp.windows.filter { $0 is NotchPanel && $0.isVisible }
        guard let view = panels.first?.contentView else {
            try? "nessun pannello visibile".write(toFile: path + ".txt", atomically: true, encoding: .utf8)
            return
        }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }
}
