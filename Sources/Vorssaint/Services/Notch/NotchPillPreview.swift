// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Draws the island as on a MacBook with a pill camera, on one without any
/// camera cutout, so the shape can be tried before owning such a Mac. It
/// imitates only the screen's shape: Apple's own island is not there.
enum NotchPillPreview {
    /// A pill housing as measured on the real hardware, in points.
    static let safeAreaTop: CGFloat = 40
    static let cameraWidth: CGFloat = 59

    /// Never on a Mac whose display already has a cutout, so a preference
    /// carried to the real machine does nothing there.
    static func applies(enabled: Bool, hasCutout: Bool) -> Bool {
        enabled && !hasCutout
    }
}
