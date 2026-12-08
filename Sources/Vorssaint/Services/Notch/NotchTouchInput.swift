// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// When the island's small buttons grow.
enum NotchTouchTargets: String, CaseIterable {
    /// Only while a finger is what the user is using.
    case automatic, always, never

    func enlarges(touching: Bool) -> Bool {
        switch self {
        case .automatic: return touching
        case .always: return true
        case .never: return false
        }
    }
}

/// Which of finger and pointer was used last.
struct NotchTouchState {
    /// A tap is also reported as mouse events, which must not read as the
    /// pointer taking over again.
    static let pointerGrace: TimeInterval = 1

    private(set) var touching = false
    private var lastTouch: TimeInterval = 0

    mutating func touched(at time: TimeInterval) {
        touching = true
        lastTouch = time
    }

    mutating func pointerMoved(at time: TimeInterval) {
        guard touching, time - lastTouch >= Self.pointerGrace else { return }
        touching = false
    }
}

/// Follows direct touches on the island. It only watches: no touch is taken
/// away from the buttons underneath.
final class NotchTouchInput: ObservableObject {
    static let shared = NotchTouchInput()

    @Published private(set) var touching = false
    private var state = NotchTouchState()
    private var monitor: Any?

    private init() {}

    /// Watches one island window's content. Safe to call for each new window.
    func watch(_ view: NSView?) {
        view?.addGestureRecognizer(NotchTouchWatcher())
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .mouseMoved, .scrollWheel]) { [weak self] event in
            self?.note(event)
            return event
        }
    }

    private func note(_ event: NSEvent) {
        if event.type != .scrollWheel, event.subtype == .touch {
            touched()
        } else if event.type == .mouseMoved, event.deltaX != 0 || event.deltaY != 0 {
            state.pointerMoved(at: event.timestamp)
            publish()
        }
    }

    fileprivate func touched() {
        state.touched(at: ProcessInfo.processInfo.systemUptime)
        publish()
    }

    private func publish() {
        if touching != state.touching { touching = state.touching }
    }
}

/// Sees a finger land and steps aside at once.
private final class NotchTouchWatcher: NSGestureRecognizer {
    init() {
        super.init(target: nil, action: nil)
        allowedTouchTypes = .direct
        delaysPrimaryMouseButtonEvents = false
    }

    required init?(coder: NSCoder) { fatalError() }

    override func touchesBegan(with event: NSEvent) {
        NotchTouchInput.shared.touched()
        state = .failed
    }

    // Required of custom recognizers since macOS 27; this one has no place.
    override func location(in view: NSView?) -> NSPoint { .zero }
}
