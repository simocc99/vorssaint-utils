// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The texts for the user's own buttons and the island profiles. Italian and
/// English only; the other languages read English.
struct NotchPersonalStrings {
    let yours: String
    let app: String
    let item: String
    let web: String
    let webPrompt: String
    let shortcut: String
    let shortcutPrompt: String
    let add: String
    let icon: String
    let originalIcon: String
    let profiles: String
    let profilesHint: String
    let profileName: String
    let save: String
    let apply: String
    let delete: String
    let full: String
    let touch: String
    let touchAutomatic: String
    let touchAlways: String
    let touchNever: String
    let touchHint: String
    let preview: String
    let previewToggle: String
    let previewHint: String
    let apple: String
    let appleToggle: String
    let appleHint: String
    let schedule: String
    let scheduleHint: String
    let scheduleFrom: String
    let scheduleTo: String
    let scheduleAdd: String
    let scheduleNeedsProfile: String
    let displays: String
    let displaysWithMonitor: String
    let displaysAlone: String
    let displaysNone: String
    let displaysHint: String
    let apps: String
    let appsAdd: String
    let appsHint: String
    let exportProfiles: String
    let importProfiles: String
    let importFailed: String
    let nextProfile: String
    let systemSettings: String
    let power: String
    let powerPluggedIn: String
    let powerOnBattery: String
    let powerHint: String
    let imported: String
}

extension FeatureStrings {
    static func notchPersonal(_ language: AppLanguage) -> NotchPersonalStrings {
        switch language {
        case .it: return .it
        case .nl: return .nl
        default: return .enUS
        }
    }
}

extension NotchPersonalStrings {
    static let enUS = NotchPersonalStrings(
        yours: "Your own", app: "App…", item: "File or folder…", web: "Website", webPrompt: "example.com",
        shortcut: "Shortcut", shortcutPrompt: "Exact name in the Shortcuts app", add: "Add",
        icon: "Icon", originalIcon: "Original", profiles: "Island profiles",
        profilesHint: "Save how the island is arranged now, then switch back with one click, here or from a button you add to the island.",
        profileName: "Name, for example Work", save: "Save", apply: "Use", delete: "Delete",
        full: "There is no room for another profile. Delete one first.",
        touch: "Bigger buttons for touch", touchAutomatic: "When I touch", touchAlways: "Always", touchNever: "Never",
        touchHint: "On a touchscreen the island’s small buttons grow while you use a finger. If they don’t, choose Always.",
        preview: "MacBook OLED preview", previewToggle: "Draw the island as a pill",
        previewHint: "Shows the shape it takes around the pill camera. It imitates only the screen: Apple’s own island and touch are not simulated.",
        apple: "Apple’s island", appleToggle: "Leave volume and charging to it",
        appleHint: "For a few seconds this island steps aside, so the system’s indicator shows.",
        schedule: "Profiles by time", scheduleHint: "A profile is applied when its time window begins. What you change by hand stays until the next window begins.",
        scheduleFrom: "From", scheduleTo: "to", scheduleAdd: "Add a time window",
        scheduleNeedsProfile: "Save a profile first, then give it a time window.",
        displays: "Profiles by display", displaysWithMonitor: "With a monitor attached", displaysAlone: "MacBook alone",
        displaysNone: "None", displaysHint: "The profile is applied as soon as you attach or remove a monitor.",
        apps: "Profiles by app", appsAdd: "Choose an app…",
        appsHint: "The profile is applied when that app comes to the front. It stays when you leave the app.",
        exportProfiles: "Export…", importProfiles: "Import…",
        importFailed: "That file is not a profiles file.", nextProfile: "Next profile", systemSettings: "System Settings",
        power: "Profiles by power", powerPluggedIn: "On the charger", powerOnBattery: "On battery",
        powerHint: "The profile is applied as soon as you plug in or unplug the charger.", imported: "profiles added")
    static let it = NotchPersonalStrings(
        yours: "I tuoi", app: "App…", item: "File o cartella…", web: "Sito web", webPrompt: "esempio.it",
        shortcut: "Comando rapido", shortcutPrompt: "Nome esatto nell’app Comandi", add: "Aggiungi",
        icon: "Icona", originalIcon: "Originale", profiles: "Profili dell’isola",
        profilesHint: "Salva com’è disposta l’isola adesso e richiamala con un clic, da qui o da un pulsante che aggiungi sull’isola.",
        profileName: "Nome, per esempio Lavoro", save: "Salva", apply: "Usa", delete: "Elimina",
        full: "Non c’è posto per un altro profilo. Eliminane prima uno.",
        touch: "Pulsanti più grandi per il touch", touchAutomatic: "Quando tocco", touchAlways: "Sempre", touchNever: "Mai",
        touchHint: "Sul touchscreen i pulsanti piccoli dell’isola si ingrandiscono mentre usi il dito. Se non succede, scegli Sempre.",
        preview: "Anteprima MacBook OLED", previewToggle: "Disegna l’isola a pillola",
        previewHint: "Mostra la forma che prende attorno alla fotocamera a pillola. Imita solo lo schermo: l’isola di Apple e il touch non sono simulati.",
        apple: "Isola di Apple", appleToggle: "Lascia a lei volume e ricarica",
        appleHint: "Per qualche secondo questa isola si fa da parte, così si vede l’indicatore di sistema.",
        schedule: "Profili a orario", scheduleHint: "Un profilo si applica quando inizia la sua fascia oraria. Quello che cambi a mano resta fino all’inizio della fascia successiva.",
        scheduleFrom: "Dalle", scheduleTo: "alle", scheduleAdd: "Aggiungi una fascia oraria",
        scheduleNeedsProfile: "Prima salva un profilo, poi dagli una fascia oraria.",
        displays: "Profili per schermo", displaysWithMonitor: "Con un monitor collegato", displaysAlone: "MacBook da solo",
        displaysNone: "Nessuno", displaysHint: "Il profilo si applica appena colleghi o scolleghi un monitor.",
        apps: "Profili per app", appsAdd: "Scegli un’app…",
        appsHint: "Il profilo si applica quando quell’app passa in primo piano. Resta anche quando esci dall’app.",
        exportProfiles: "Esporta…", importProfiles: "Importa…",
        importFailed: "Quel file non contiene profili.", nextProfile: "Profilo successivo", systemSettings: "Impostazioni di Sistema",
        power: "Profili per alimentazione", powerPluggedIn: "Con il caricabatterie", powerOnBattery: "A batteria",
        powerHint: "Il profilo si applica appena colleghi o scolleghi il caricabatterie.", imported: "profili aggiunti")
    static let nl = NotchPersonalStrings(
        yours: "Je eigen", app: "App…", item: "Bestand of map…", web: "Website", webPrompt: "voorbeeld.nl",
        shortcut: "Opdracht", shortcutPrompt: "Exacte naam in de Opdrachten-app", add: "Voeg toe",
        icon: "Icoon", originalIcon: "Origineel", profiles: "Eilandprofielen",
        profilesHint: "Bewaar hoe het eiland nu is ingedeeld en schakel er met één klik naar terug, hier of met een knop die je aan het eiland toevoegt.",
        profileName: "Naam, bijvoorbeeld Werk", save: "Bewaar", apply: "Gebruik", delete: "Verwijder",
        full: "Er is geen ruimte voor nog een profiel. Verwijder eerst een profiel.",
        touch: "Grotere knoppen voor aanraking", touchAutomatic: "Als ik aanraak", touchAlways: "Altijd", touchNever: "Nooit",
        touchHint: "Op een aanraakscherm worden de kleine knoppen van het eiland groter zodra je een vinger gebruikt. Gebeurt dat niet, kies dan Altijd.",
        preview: "Voorvertoning MacBook OLED", previewToggle: "Teken het eiland als pil",
        previewHint: "Toont de vorm die het rond de pilvormige camera aanneemt. Het bootst alleen het scherm na: het eiland van Apple en aanraking worden niet gesimuleerd.",
        apple: "Eiland van Apple", appleToggle: "Laat volume en opladen aan dat eiland over",
        appleHint: "Dit eiland gaat een paar seconden opzij, zodat de systeemindicator zichtbaar is.",
        schedule: "Profielen op tijd", scheduleHint: "Een profiel wordt toegepast zodra het tijdvak begint. Wat je met de hand wijzigt, blijft staan tot het volgende tijdvak begint.",
        scheduleFrom: "Van", scheduleTo: "tot", scheduleAdd: "Voeg een tijdvak toe",
        scheduleNeedsProfile: "Bewaar eerst een profiel en geef het dan een tijdvak.",
        displays: "Profielen per scherm", displaysWithMonitor: "Met een monitor aangesloten", displaysAlone: "MacBook alleen",
        displaysNone: "Geen", displaysHint: "Het profiel wordt toegepast zodra je een monitor aansluit of loskoppelt.",
        apps: "Profielen per app", appsAdd: "Kies een app…",
        appsHint: "Het profiel wordt toegepast zodra die app vooraan komt. Het blijft staan als je de app verlaat.",
        exportProfiles: "Exporteer…", importProfiles: "Importeer…",
        importFailed: "Dat bestand bevat geen profielen.", nextProfile: "Volgend profiel", systemSettings: "Systeeminstellingen",
        power: "Profielen per voeding", powerPluggedIn: "Aan de lader", powerOnBattery: "Op de accu",
        powerHint: "Het profiel wordt toegepast zodra je de lader aansluit of loskoppelt.", imported: "profielen toegevoegd")
}
