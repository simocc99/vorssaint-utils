// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// A button the user made: it opens an app, a file or folder, or a web page,
/// runs one of their Shortcuts, or switches to a saved island profile. The
/// whole choice lives in the button's action ID, so the saved layout, its
/// backup and the drag editor handle it like any built-in action.
enum NotchCustomLink: Hashable {
    case app(path: String)
    case item(path: String)
    case web(address: String)
    case shortcut(name: String)
    case profile(name: String)
    /// One button that steps through the saved profiles in turn.
    case nextProfile
    /// A page of System Settings, from the fixed list in `settingsPanes`.
    case settingsPane(key: String)
    /// Picks files and hands them to AirDrop.
    case airDrop

    static let prefix = "my."
    /// Long enough for any real path or address, short enough that twelve
    /// buttons stay well inside the layout's size limit.
    static let maximumValueLength = 1024

    private var kind: String {
        switch self {
        case .app: return "app"
        case .item: return "item"
        case .web: return "web"
        case .shortcut: return "shortcut"
        case .profile: return "profile"
        case .nextProfile: return "cycle"
        case .settingsPane: return "settings"
        case .airDrop: return "airdrop"
        }
    }

    var value: String {
        switch self {
        case .app(let path), .item(let path): return path
        case .web(let address): return address
        case .shortcut(let name), .profile(let name): return name
        case .nextProfile: return "next"
        case .settingsPane(let key): return key
        case .airDrop: return "send"
        }
    }

    var id: String { Self.prefix + kind + ":" + value }

    init?(id: String) {
        guard id.hasPrefix(Self.prefix) else { return nil }
        let rest = id.dropFirst(Self.prefix.count)
        guard let colon = rest.firstIndex(of: ":") else { return nil }
        let value = String(rest[rest.index(after: colon)...])
        guard Self.isValid(value) else { return nil }
        switch String(rest[..<colon]) {
        case "app" where value.hasPrefix("/"): self = .app(path: value)
        case "item" where value.hasPrefix("/"): self = .item(path: value)
        case "web" where Self.webAddress(value) == value: self = .web(address: value)
        case "shortcut": self = .shortcut(name: value)
        case "profile": self = .profile(name: value)
        case "cycle" where value == "next": self = .nextProfile
        case "settings" where Self.settingsPanes[value] != nil: self = .settingsPane(key: value)
        case "airdrop" where value == "send": self = .airDrop
        default: return nil
        }
    }

    private static func isValid(_ value: String) -> Bool {
        !value.isEmpty && value.count <= maximumValueLength
            && value.rangeOfCharacter(from: .newlines) == nil
    }

    /// What the user typed as a web address, made complete: `example.com`
    /// becomes `https://example.com`. Only web pages are accepted, so a button
    /// can never be a disguised command for another app.
    static func webAddress(_ typed: String) -> String? {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValid(text), text.rangeOfCharacter(from: .whitespaces) == nil else { return nil }
        let complete = text.contains("://") ? text : "https://" + text
        guard let parts = URLComponents(string: complete),
              let scheme = parts.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = parts.host, !host.isEmpty else { return nil }
        return complete
    }

    /// Where opening the button leads; nil for a profile, which stays inside.
    var url: URL? {
        switch self {
        case .app(let path), .item(let path):
            return URL(fileURLWithPath: path)
        case .web(let address):
            return URL(string: address)
        case .shortcut(let name):
            var parts = URLComponents()
            parts.scheme = "shortcuts"
            parts.host = "run-shortcut"
            parts.queryItems = [URLQueryItem(name: "name", value: name)]
            return parts.url
        case .profile, .nextProfile, .airDrop:
            return nil
        case .settingsPane(let key):
            return Self.settingsPanes[key].flatMap { URL(string: "x-apple.systempreferences:" + $0.identifier) }
        }
    }

    var symbol: String {
        switch self {
        case .app: return "app.dashed"
        case .item: return "folder"
        case .web: return "globe"
        case .shortcut: return "wand.and.rays"
        case .profile: return "person.crop.rectangle.stack"
        case .nextProfile: return "arrow.triangle.2.circlepath"
        case .airDrop: return "airdrop"
        case .settingsPane(let key): return Self.settingsPanes[key]?.symbol ?? "gearshape"
        }
    }

    /// The name shown until the user types their own.
    var defaultTitle: String {
        switch self {
        case .app(let path):
            return ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        case .item(let path):
            return (path as NSString).lastPathComponent
        case .web(let address):
            let host = URLComponents(string: address)?.host ?? address
            return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        case .shortcut(let name), .profile(let name):
            return name
        case .nextProfile:
            return FeatureStrings.notchPersonal(L10n.shared.language).nextProfile
        case .airDrop:
            return "AirDrop"
        case .settingsPane(let key):
            return Self.paneTitle(key, language: L10n.shared.language)
        }
    }

    /// The System Settings pages a button can open. A fixed list, so a saved
    /// button can never name anything else.
    static let settingsPanes: [String: (identifier: String, symbol: String)] = [
        "wifi": ("com.apple.wifi-settings-extension", "wifi"),
        "bluetooth": ("com.apple.BluetoothSettings", "dot.radiowaves.left.and.right"),
        "sound": ("com.apple.Sound-Settings.extension", "speaker.wave.2"),
        "displays": ("com.apple.Displays-Settings.extension", "display"),
        "battery": ("com.apple.Battery-Settings.extension", "battery.100percent"),
        "keyboard": ("com.apple.Keyboard-Settings.extension", "keyboard"),
        "trackpad": ("com.apple.Trackpad-Settings.extension", "rectangle.and.hand.point.up.left"),
        "notifications": ("com.apple.Notifications-Settings.extension", "bell.badge"),
    ]
    static let settingsPaneOrder = ["wifi", "bluetooth", "sound", "displays", "battery", "keyboard", "trackpad", "notifications"]

    static func paneTitle(_ key: String, language: AppLanguage) -> String {
        let italian = ["wifi": "Wi-Fi", "bluetooth": "Bluetooth", "sound": "Suono", "displays": "Schermi",
                       "battery": "Batteria", "keyboard": "Tastiera", "trackpad": "Trackpad", "notifications": "Notifiche"]
        let english = ["wifi": "Wi-Fi", "bluetooth": "Bluetooth", "sound": "Sound", "displays": "Displays",
                       "battery": "Battery", "keyboard": "Keyboard", "trackpad": "Trackpad", "notifications": "Notifications"]
        return ((language == .it ? italian : english)[key]) ?? key
    }

    /// Symbols offered for any button, besides its own.
    static let symbolChoices = [
        "star", "heart", "house", "briefcase", "gamecontroller", "book", "graduationcap", "cart",
        "music.note", "film", "camera", "paintbrush", "hammer", "wrench.and.screwdriver", "terminal", "chevron.left.forwardslash.chevron.right",
        "envelope", "message", "phone", "calendar", "bell", "bolt", "flame", "leaf",
        "moon", "sun.max", "lightbulb", "tv", "wifi", "lock.shield", "airplane", "car",
    ]
}
