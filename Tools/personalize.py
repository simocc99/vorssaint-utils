#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Turns this checkout into "Isola", an unofficial personal build.

TRADEMARKS.md asks a modified build to use its own name, icon, bundle
identifier, signing identity and update feed. This script changes them in
place, so run it only on a throwaway checkout (the GitHub workflow does),
after the tests and right before ./build.sh.

It also switches off everything that would talk to the original author's
servers on this build's behalf: updates, feedback and temporary share links.
"""
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# KEEP_VORSSAINT=1 builds the same code as the user's own Vorssaint: same name, icon and
# bundle identifier, so it replaces the installed app and keeps its settings.
KEEP = os.environ.get("KEEP_VORSSAINT") == "1"
NAME = "Vorssaint" if KEEP else "Isola"
BUNDLE = "com.vorssaint.utils" if KEEP else "it.simocc99.isola"
HOME = "https://github.com/simocc99/vorssaint-utils"
NOWHERE = "https://disabled.invalid"


def edit(path, old, new, count=None):
    """Replaces `old`; fails when it is not there, so a change upstream is noticed."""
    file = ROOT / path
    text = file.read_text()
    found = text.count(old)
    if found == 0 or (count is not None and found != count):
        sys.exit(f"personalize: expected {old!r} in {path}, found {found}")
    file.write_text(text.replace(old, new))


def files(*patterns):
    for pattern in patterns:
        yield from (path for path in ROOT.glob(pattern) if path.is_file())


# 1. Identity: bundle identifier and URL scheme, so it never shares
#    permissions, preferences or files with the official app.
for path in ([] if KEEP else files("Sources/**/*.swift", "Resources/**/*.plist", "Resources/*.entitlements", "build.sh")):
    text = path.read_text()
    changed = (text.replace("com.vorssaint.utils", BUNDLE)
               .replace("com.vorssaint.", BUNDLE + ".")
               .replace("vorssaint-dev-new-file", "isola-dev-new-file")
               .replace("vorssaint-new-file", "isola-new-file"))
    if changed != text:
        path.write_text(changed)
if not KEEP:
    (ROOT / "Resources/com.vorssaint.utils.fan-control.plist").rename(
        ROOT / f"Resources/{BUNDLE}.fan-control.plist")

# 2. Servers: nothing is sent to the original author from this build.
edit("Sources/Vorssaint/Services/Feedback/FeedbackService.swift",
     "https://screenshots.vorssaint.com", NOWHERE)
edit("Sources/Vorssaint/Services/QuickTools/ScreenshotSharingSupport.swift",
     "https://screenshots.vorssaint.com", NOWHERE)
edit("Sources/Vorssaint/Services/Recorder/RecordingSharingSupport.swift",
     "https://screenshots.vorssaint.com", NOWHERE)

# 3. Updates: never replace this build with the official app.
update = "Sources/Vorssaint/Services/Update/UpdateService.swift"
edit(update, "!AppInfo.isDeveloperBuild", "false")
edit(update, "AppInfo.isDeveloperBuild", "true")
edit(update, '"vorssaint/vorssaint-utils"', '"simocc99/vorssaint-utils"', count=1)
edit("Sources/Vorssaint/App/AppDelegate.swift", "!AppInfo.isDeveloperBuild", "false")

# 4. Links that would suggest official support point at this fork instead.
info = "Sources/Vorssaint/Core/AppInfo.swift"
for old in ([] if KEEP else ['"https://vorssaint.com"', '"https://github.com/vorssaint/vorssaint-utils"',
            '"https://discord.gg/M6BwWH4BJp"', '"https://x.com/vorssaint"']):
    edit(info, old, f'"{HOME}"', count=1)
if not KEEP:
    edit("Sources/Vorssaint/Services/Notch/NotchLyricsService.swift",
         "https://github.com/vorssaint/vorssaint-utils", HOME)

# 5. The visible name. Only inside text, so code and file headers keep theirs.
literal = re.compile(r'"(?:\\.|[^"\\\n])*"')
word = re.compile(r"\bVorssaint\b")
for path in files("Sources/**/*.swift"):
    lines = path.read_text().split("\n")
    changed = [line if line.lstrip().startswith("//")
               else literal.sub(lambda match: word.sub(NAME, match.group(0)), line)
               for line in lines]
    if changed != lines:
        path.write_text("\n".join(changed))
for path in files("Resources/Info.plist", "Resources/FinderNewFileExtension/Info.plist",
                  "Resources/*.lproj/*.strings"):
    raw = path.read_bytes()
    encoding = "utf-16" if raw[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8"
    text = raw.decode(encoding)
    changed = word.sub(NAME, text)
    if changed != text:
        path.write_bytes(changed.encode(encoding))

# The original copyright stays, as the license requires.
credit = "© 2026 Vorssaint · versione modificata (GPL-3.0)"
if not KEEP:
    edit(info, f'static let copyright = "© 2026 {NAME}"', f'static let copyright = "{credit}"', count=1)
    edit("Resources/Info.plist", f"© 2026 {NAME}", credit, count=1)

# 6. build.sh: the release variant takes the new name; the original adaptive
#    icon is left out, so the Dock uses the one drawn by MakeIsolaBrand.swift.
if not KEEP:
    edit("build.sh", '    APP_NAME="Vorssaint"\n    EXECUTABLE="Vorssaint"\n',
         f'    APP_NAME="{NAME}"\n    EXECUTABLE="{NAME}"\n', count=1)
if not KEEP:
    edit("build.sh", 'ACTOOL_BIN="$(xcrun --find actool 2>/dev/null || true)"', 'ACTOOL_BIN=""', count=1)

# 7. The island is the whole point of this build: the first launch installs
#    and switches on the Dynamic Island with its companions, once. After that
#    the user's own choices in Settings are never touched again.
edit("Sources/Vorssaint/Core/Defaults.swift",
     "        migrateNotchWatchAvailability(in: defaults)\n        defaults.register(defaults: registeredDefaults)\n",
     "        migrateNotchWatchAvailability(in: defaults)\n"
     "        if !defaults.bool(forKey: \"isolaIslandSetup\") {\n"
     "            defaults.set(true, forKey: \"isolaIslandSetup\")\n"
     "            for feature in AppFeature.allCases where feature.group == .dynamicIsland && feature != .notchMascot {\n"
     "                defaults.set(true, forKey: feature.availabilityKey)\n"
     "            }\n"
     "            defaults.set(true, forKey: DefaultsKey.notchEnabled)\n"
     "            defaults.set(true, forKey: DefaultsKey.notchOpenOnHover)\n"
     "            defaults.set(true, forKey: DefaultsKey.notchHideUntilHover)\n"
     "            defaults.set(0.9, forKey: DefaultsKey.notchHoverDelay)\n"
     "            defaults.set(true, forKey: DefaultsKey.notchOpenOnControlClick)\n"
     "            defaults.set(\"keyboardLight,panel,commandBar,scratchpad\", forKey: DefaultsKey.notchHiddenControls)\n"
     "            for key in [DefaultsKey.notchVolume, DefaultsKey.notchBrightness, DefaultsKey.notchBattery, DefaultsKey.notchKeyboardLight] {\n"
     "                defaults.set(false, forKey: key)\n"
     "            }\n"
     "        }\n"
     "        defaults.register(defaults: registeredDefaults)\n", count=1)

# 8. The open island starts at the small size, not the spacious one.
edit("Sources/Vorssaint/Core/Defaults.swift",
     "        DefaultsKey.notchControlOrder: \"\",\n        DefaultsKey.notchSize: NotchSize.spacious.rawValue,\n",
     "        DefaultsKey.notchControlOrder: \"\",\n        DefaultsKey.notchSize: NotchSize.compact.rawValue,\n", count=1)

# 9. The guided setup's starting set includes the Dynamic Island, switched on,
#    so it is not removed again when the setup finishes.
edit("Sources/Vorssaint/Core/FeaturePresets.swift",
     "            return [.mixer, .keepAwake,\n",
     "            return [.mixer, .keepAwake,\n"
     "                    .notch, .notchCalendar, .notchNotifications, .notchGestures, .notchTimer,\n"
     "                    .notchAccessories, .notchLyrics, .notchQueue, .notchDownloads,\n", count=1)
edit("Sources/Vorssaint/Core/FeaturePresets.swift",
     "        case .essential, .battery:\n            return []\n",
     "        case .essential:\n            return [DefaultsKey.notchEnabled]\n        case .battery:\n            return []\n", count=1)

# 10. A new setup is pinned to the spacious size by upstream: pin it small.
edit("Sources/Vorssaint/Core/Defaults.swift",
     "            defaults.set(NotchSize.spacious.rawValue, forKey: DefaultsKey.notchSize)\n",
     "            defaults.set(NotchSize.compact.rawValue, forKey: DefaultsKey.notchSize)\n", count=1)

print(f"personalize: this checkout now builds {NAME}.app ({BUNDLE})")
