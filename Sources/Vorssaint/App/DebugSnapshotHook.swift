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
            // Pinned, so the island stays open while a script drives it.
            NotchService.shared.open(nil, pinned: true, takeFocus: true)
        })
        tokens.append(center.addObserver(forName: Notification.Name("it.simocc99.debug.page"), object: nil, queue: .main) { note in
            if let name = note.userInfo?["name"] as? String, let module = NotchModule(rawValue: name) {
                NotchService.shared.select(module)
            }
        })
        tokens.append(center.addObserver(forName: Notification.Name("it.simocc99.debug.tap"), object: nil, queue: .main) { note in
            let x = (note.userInfo?["x"] as? NSNumber)?.doubleValue ?? 0
            let y = (note.userInfo?["y"] as? NSNumber)?.doubleValue ?? 0
            let right = (note.userInfo?["right"] as? NSNumber)?.boolValue ?? false
            tap(x: CGFloat(x), y: CGFloat(y), rightClick: right)
        })
        tokens.append(center.addObserver(forName: Notification.Name("it.simocc99.debug.snapshot"), object: nil, queue: .main) { note in
            let path = (note.userInfo?["path"] as? String) ?? "/tmp/isola-snapshot.png"
            save(to: path)
        })
    }

    /// Sends a click straight to the panel's window, in points from its
    /// top-left corner, so no accessibility permission is needed.
    private static func tap(x: CGFloat, y: CGFloat, rightClick: Bool) {
        guard let window = NSApp.windows.first(where: { $0 is NotchPanel && $0.isVisible }),
              let content = window.contentView else { return }
        let point = NSPoint(x: x, y: content.bounds.height - y)
        let down: NSEvent.EventType = rightClick ? .rightMouseDown : .leftMouseDown
        let up: NSEvent.EventType = rightClick ? .rightMouseUp : .leftMouseUp
        for (index, type) in [down, up].enumerated() {
            guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                                                 timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil,
                                                 eventNumber: index, clickCount: 1, pressure: 1) else { continue }
            window.sendEvent(event)
        }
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
