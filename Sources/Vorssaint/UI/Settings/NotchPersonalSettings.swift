// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The part of the action chooser where the user makes a button of their own.
struct NotchPersonalChooser: View {
    var selected: NotchQuickAction?
    let choose: (NotchQuickAction) -> Void
    @ObservedObject private var l10n = L10n.shared
    @State private var web = ""
    @State private var shortcut = ""

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text.yours).font(.caption).foregroundStyle(.secondary)
            HStack {
                Button(text.app) { pickApp() }
                Button(text.item) { pickItem() }
            }
            .controlSize(.small)
            HStack {
                TextField(text.web, text: $web, prompt: Text(text.webPrompt))
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addWeb)
                Button(text.add, action: addWeb)
                    .disabled(NotchCustomLink.webAddress(web) == nil)
            }
            .controlSize(.small)
            HStack {
                TextField(text.shortcut, text: $shortcut, prompt: Text(text.shortcutPrompt))
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addShortcut)
                Button(text.add, action: addShortcut)
                    .disabled(shortcut.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .controlSize(.small)
            Text(text.systemSettings).font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(NotchCustomLink.settingsPaneOrder, id: \.self) { key in
                    let action = NotchQuickAction.custom(.settingsPane(key: key))
                    Button { choose(action) } label: {
                        Label(NotchCustomLink.paneTitle(key, language: l10n.language), systemImage: action.symbol)
                            .font(.system(size: 11)).lineLimit(1)
                            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                            .padding(.horizontal, 8)
                            .background(selected == action ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }
            }
            let airDrop = NotchQuickAction.custom(.airDrop)
            Button { choose(airDrop) } label: {
                Label("AirDrop", systemImage: airDrop.symbol)
                    .font(.system(size: 11)).lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                    .padding(.horizontal, 8)
                    .background(selected == airDrop ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
            let profiles = NotchProfiles.names()
            if profiles.count > 1 {
                let next = NotchQuickAction.custom(.nextProfile)
                Button { choose(next) } label: {
                    Label(text.nextProfile, systemImage: next.symbol)
                        .font(.system(size: 11)).lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                        .padding(.horizontal, 8)
                        .background(selected == next ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.07),
                                    in: RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
            }
            if !profiles.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(profiles, id: \.self) { name in
                        let action = NotchQuickAction.custom(.profile(name: name))
                        Button { choose(action) } label: {
                            Label(name, systemImage: action.symbol)
                                .font(.system(size: 11)).lineLimit(1)
                                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                                .padding(.horizontal, 8)
                                .background(selected == action ? Color.accentColor.opacity(0.14)
                                                : Color.secondary.opacity(0.07),
                                            in: RoundedRectangle(cornerRadius: 9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func addWeb() {
        guard let address = NotchCustomLink.webAddress(web) else { return }
        web = ""
        choose(.custom(.web(address: address)))
    }

    private func addShortcut() {
        let name = shortcut.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let link = NotchCustomLink(id: NotchCustomLink.shortcut(name: name).id) else { return }
        shortcut = ""
        choose(.custom(link))
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        present(panel) { .app(path: $0) }
    }

    private func pickItem() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        present(panel) { .item(path: $0) }
    }

    private func present(_ panel: NSOpenPanel, link: @escaping (String) -> NotchCustomLink) {
        let choose = choose
        NSApp.activate(ignoringOtherApps: true)
        panel.begin { response in
            guard response == .OK, let path = panel.url?.path,
                  let made = NotchCustomLink(id: link(path).id) else { return }
            choose(.custom(made))
        }
    }
}

/// The icons offered for a button.
struct NotchSymbolPicker: View {
    let selected: String?
    let choose: (String?) -> Void
    @ObservedObject private var l10n = L10n.shared

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(text.icon).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(text.originalIcon) { choose(nil) }
                    .controlSize(.mini)
                    .disabled(selected == nil)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 8), spacing: 2) {
                ForEach(NotchCustomLink.symbolChoices, id: \.self) { symbol in
                    Button { choose(symbol) } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 13))
                            .frame(width: 30, height: 26)
                            .background(selected == symbol ? Color.accentColor.opacity(0.2) : .clear,
                                        in: RoundedRectangle(cornerRadius: 6))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(symbol)
                }
            }
        }
    }
}

/// Saved arrangements of the island.
struct NotchProfilesCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var name = ""
    @State private var names = NotchProfiles.names()
    @State private var full = false
    @State private var note: String?

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        SettingsCard(title: text.profiles) {
            ForEach(names, id: \.self) { profile in
                HStack {
                    Image(systemName: "person.crop.rectangle.stack").foregroundStyle(.secondary)
                    Text(profile).lineLimit(1)
                    Spacer()
                    Button(text.apply) { NotchProfiles.apply(profile) }
                    Button(text.delete, role: .destructive) {
                        NotchProfiles.delete(profile)
                        names = NotchProfiles.names()
                        full = false
                    }
                }
            }
            HStack {
                TextField(text.profileName, text: $name)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(save)
                Button(text.save, action: save)
                    .disabled(NotchProfiles.cleanName(name).isEmpty)
            }
            HStack {
                Button(text.exportProfiles, action: exportFile).disabled(names.isEmpty)
                Button(text.importProfiles, action: importFile)
            }
            Text(note ?? (full ? text.full : text.profilesHint))
                .font(.caption)
                .foregroundStyle(note == nil && full ? .orange : .secondary)
        }
    }

    private func exportFile() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Isola-profili.plist"
        NSApp.activate(ignoringOtherApps: true)
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            NotchProfiles.export(to: url)
        }
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.propertyList]
        panel.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            let taken = NotchProfiles.importFile(at: url)
            DispatchQueue.main.async {
                names = NotchProfiles.names()
                note = taken.map { "\($0) \(text.imported)" } ?? text.importFailed
            }
        }
    }

    private func save() {
        guard !NotchProfiles.cleanName(name).isEmpty else { return }
        if NotchProfiles.save(name) {
            name = ""
            full = false
            names = NotchProfiles.names()
        } else {
            full = true
        }
    }
}

/// When the island's small buttons grow for a finger.
struct NotchTouchCard: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.notchTouchTargets) private var mode = NotchTouchTargets.automatic.rawValue

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        SettingsCard(title: text.touch) {
            Picker(text.touch, selection: $mode) {
                Text(text.touchAutomatic).tag(NotchTouchTargets.automatic.rawValue)
                Text(text.touchAlways).tag(NotchTouchTargets.always.rawValue)
                Text(text.touchNever).tag(NotchTouchTargets.never.rawValue)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Text(text.touchHint).font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// Lets a Mac without a cutout try the pill-shaped island.
struct NotchPillPreviewCard: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.notchPillPreview) private var preview = false

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        if !NotchSupport.hasNotchedDisplay {
            SettingsCard(title: text.preview) {
                Toggle(text.previewToggle, isOn: $preview)
                    .toggleStyle(.switch)
                Text(text.previewHint).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// Whether volume and charging belong to Apple's island, on a Mac that has one.
struct NotchAppleIslandCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var yields = NotchSystemYield.isOn()

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        if NotchSystemYield.hasPillDisplay {
            SettingsCard(title: text.apple) {
                Toggle(text.appleToggle, isOn: $yields)
                    .toggleStyle(.switch)
                    .onChange(of: yields) { _, value in
                        UserDefaults.standard.set(value, forKey: DefaultsKey.notchYieldsToSystem)
                    }
                Text(text.appleHint).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// Time windows for the saved profiles.
struct NotchProfileScheduleCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var rules = NotchProfileSchedule.rules()
    @State private var names = NotchProfiles.names()

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        SettingsCard(title: text.schedule) {
            if names.isEmpty && rules.isEmpty {
                Text(text.scheduleNeedsProfile).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(rules.indices, id: \.self) { index in
                HStack {
                    Picker("", selection: binding(index, \.profile)) {
                        ForEach(names, id: \.self) { Text($0).tag($0) }
                    }
                    .labelsHidden().frame(maxWidth: 150)
                    Text(text.scheduleFrom).foregroundStyle(.secondary)
                    DatePicker("", selection: time(index, \.start), displayedComponents: .hourAndMinute).labelsHidden()
                    Text(text.scheduleTo).foregroundStyle(.secondary)
                    DatePicker("", selection: time(index, \.end), displayedComponents: .hourAndMinute).labelsHidden()
                    Spacer()
                    Button(role: .destructive) { rules.remove(at: index); store() } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                }
                HStack(spacing: 4) {
                    ForEach(weekdayOrder, id: \.self) { day in
                        let on = rules.indices.contains(index) && rules[index].days.contains(day)
                        Button(Calendar.current.veryShortWeekdaySymbols[day - 1]) { toggle(day, at: index) }
                            .buttonStyle(.bordered)
                            .tint(on ? .accentColor : .secondary)
                            .controlSize(.small)
                    }
                }
            }
            Button(text.scheduleAdd) {
                guard let first = names.first else { return }
                rules.append(.init(profile: first, start: 9 * 60, end: 18 * 60))
                store()
            }
            .disabled(names.isEmpty || rules.count >= NotchProfileSchedule.maximumRules)
            Text(text.scheduleHint).font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { names = NotchProfiles.names(); rules = NotchProfileSchedule.rules() }
    }

    /// Starts the week where the Mac's calendar does.
    private var weekdayOrder: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func toggle(_ day: Int, at index: Int) {
        guard rules.indices.contains(index) else { return }
        if rules[index].days.contains(day) {
            // A rule with no day would never apply: the last one stays.
            if rules[index].days.count > 1 { rules[index].days.remove(day) }
        } else {
            rules[index].days.insert(day)
        }
        store()
    }

    private func store() {
        NotchProfileSchedule.save(rules)
        NotchProfileScheduler.shared.sync()
    }

    private func binding(_ index: Int, _ path: WritableKeyPath<NotchProfileSchedule.Rule, String>) -> Binding<String> {
        Binding(get: { rules.indices.contains(index) ? rules[index][keyPath: path] : "" },
                set: { guard rules.indices.contains(index) else { return }
                       rules[index][keyPath: path] = $0; store() })
    }

    private func time(_ index: Int, _ path: WritableKeyPath<NotchProfileSchedule.Rule, Int>) -> Binding<Date> {
        Binding(get: {
            let minutes = rules.indices.contains(index) ? rules[index][keyPath: path] : 0
            return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        }, set: {
            guard rules.indices.contains(index) else { return }
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            rules[index][keyPath: path] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            store()
        })
    }
}

/// Which profile belongs to the MacBook alone and which to a monitor attached.
struct NotchDisplayProfilesCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var choice = NotchDisplayProfiles.choice()
    @State private var names = NotchProfiles.names()

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        SettingsCard(title: text.displays) {
            row(text.displaysWithMonitor, \.withMonitor)
            row(text.displaysAlone, \.alone)
            Text(text.displaysHint).font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { names = NotchProfiles.names(); choice = NotchDisplayProfiles.choice() }
    }

    private func row(_ title: String, _ path: WritableKeyPath<NotchDisplayProfiles.Choice, String?>) -> some View {
        Picker(title, selection: Binding(
            get: { choice[keyPath: path] ?? "" },
            set: {
                choice[keyPath: path] = $0.isEmpty ? nil : $0
                NotchDisplayProfiles.save(choice)
                NotchDisplayProfileWatcher.shared.sync()
            })) {
            Text(text.displaysNone).tag("")
            ForEach(names, id: \.self) { Text($0).tag($0) }
        }
        .disabled(names.isEmpty)
    }
}

/// A profile for each app that comes to the front.
struct NotchAppProfilesCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var rules = NotchAppProfiles.rules()
    @State private var names = NotchProfiles.names()

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        SettingsCard(title: text.apps) {
            ForEach(rules.indices, id: \.self) { index in
                HStack {
                    Text(rules[index].appName).lineLimit(1)
                    Spacer()
                    Picker("", selection: Binding(
                        get: { rules.indices.contains(index) ? rules[index].profile : "" },
                        set: { guard rules.indices.contains(index) else { return }
                               rules[index].profile = $0; store() })) {
                        ForEach(names, id: \.self) { Text($0).tag($0) }
                    }
                    .labelsHidden().frame(maxWidth: 160)
                    Button(role: .destructive) { rules.remove(at: index); store() } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                }
            }
            Button(text.appsAdd, action: pickApp)
                .disabled(names.isEmpty || rules.count >= NotchAppProfiles.maximumRules)
            Text(text.appsHint).font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { names = NotchProfiles.names(); rules = NotchAppProfiles.rules() }
    }

    private func store() {
        NotchAppProfiles.save(rules)
        NotchAppProfileWatcher.shared.sync()
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        panel.begin { response in
            guard response == .OK, let url = panel.url, let bundle = Bundle(url: url),
                  let id = bundle.bundleIdentifier, let profile = NotchProfiles.names().first else { return }
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            DispatchQueue.main.async {
                guard !rules.contains(where: { $0.bundleID == id }) else { return }
                rules.append(.init(bundleID: id, appName: name, profile: profile))
                store()
            }
        }
    }
}

/// Which profile belongs to the charger and which to the battery.
struct NotchPowerProfilesCard: View {
    @ObservedObject private var l10n = L10n.shared
    @State private var choice = NotchPowerProfiles.choice()
    @State private var names = NotchProfiles.names()

    private var text: NotchPersonalStrings { FeatureStrings.notchPersonal(l10n.language) }

    var body: some View {
        if NotchPowerProfiles.hasBattery {
            SettingsCard(title: text.power) {
                row(text.powerPluggedIn, \.pluggedIn)
                row(text.powerOnBattery, \.onBattery)
                Text(text.powerHint).font(.caption).foregroundStyle(.secondary)
            }
            .onAppear { names = NotchProfiles.names(); choice = NotchPowerProfiles.choice() }
        }
    }

    private func row(_ title: String, _ path: WritableKeyPath<NotchPowerProfiles.Choice, String?>) -> some View {
        Picker(title, selection: Binding(
            get: { choice[keyPath: path] ?? "" },
            set: {
                choice[keyPath: path] = $0.isEmpty ? nil : $0
                NotchPowerProfiles.save(choice)
                NotchPowerProfileWatcher.shared.sync()
            })) {
            Text(FeatureStrings.notchPersonal(l10n.language).displaysNone).tag("")
            ForEach(names, id: \.self) { Text($0).tag($0) }
        }
        .disabled(names.isEmpty)
    }
}
