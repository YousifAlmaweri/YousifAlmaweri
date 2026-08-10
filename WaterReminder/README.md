# HydrateNag

An iPhone app + Apple Watch app that reminds you to drink water on a
schedule, and keeps nagging — escalating reminders every few minutes —
until you actually log a cup. Works from either device independently, and
syncs your log between iPhone and Watch.

This was written on Linux, without Xcode, so it has **not been compiled**.
The code is complete and should build cleanly on a Mac, but budget 10-15
minutes for first-build troubleshooting (bundle IDs, signing, maybe a typo
Xcode's compiler catches that a human reading Swift wouldn't).

## What's here

```
WaterReminder/
  project.yml                      XcodeGen spec — generates the .xcodeproj
  Shared/WaterKit/                 Swift package shared by all 4 targets
    Sources/WaterKit/
      Models/                      WaterEntry (SwiftData), HydrationSettings
      Store/HydrationStore.swift   SwiftData CRUD + today/weekly totals
      Notifications/NagScheduler.swift   the whole nagging engine
      Connectivity/WatchConnectivityBridge.swift  iPhone <-> Watch sync
      Views/ProgressRing.swift     shared ring gauge (app + widgets)
      SharedDefaults.swift         App Group + widget cache
  iOS/HydrateNag/                  iPhone app (SwiftUI, iOS 17+)
  iOS/HydrateNagWidget/            Home Screen / Lock Screen widget
  watchOS/HydrateNag Watch App/    Watch app (watchOS 10+, works on Ultra)
  watchOS/HydrateNagWatchWidget/   Watch face complication
```

## How the nagging actually works

iOS caps an app at **64 pending local notifications** at a time, so you
can't just schedule "every hour forever." Instead:

1. `NagScheduler` schedules a rolling window of the next 6 reminder slots
   (based on your interval and active hours).
2. Each slot also pre-schedules its own escalating "nag" follow-ups
   (default: nag after 12 min of silence, every 8 min after that, up to 3
   times) — all queued up front, since there's no way to run code
   mid-flight to check "did they drink yet?" without the app running.
3. The moment you log water (tapping a Quick Add button, tapping **Log a
   cup** right on the notification, or logging from the Watch), every
   *pending* nag gets cancelled immediately — `removePendingNotificationRequests`
   — so you don't get nagged for something you just did.
4. The window gets rebuilt whenever the app opens, water is logged,
   settings change, or a `BGAppRefreshTask` (iOS) / `WKApplicationRefreshBackgroundTask`
   (watchOS) fires in the background.

Notifications carry two actions you can act on without opening the app:
**Log a cup** and **Snooze 15 min**.

Background refresh timing on both platforms is opportunistic (iOS/watchOS
decide when to actually run it based on usage patterns) — it's not a
hard guarantee, which is an OS-level limitation, not a bug here. Opening
either app rebuilds the window immediately, so reminders stay accurate
whenever you actually use your phone or watch.

## iPhone <-> Watch sync

An **App Group** (`group.com.yousifalmaweri.hydratenag`) shares data
*on-device* between the iPhone app and its widget, and separately between
the Watch app and its complication. It does **not** sync between the
iPhone and the Watch — those are different devices. That's handled by
`WatchConnectivityBridge`:

- New water entries go over `transferUserInfo` (queued, delivered even if
  the peer isn't reachable right now).
- Settings changes go over `updateApplicationContext` (last-write-wins).

Both apps schedule their own local notifications independently, so you'll
get nagged by whichever device is on you, watch or phone, even if the
other is out of range.

## Building it

You'll need a Mac with Xcode 15+ and an Apple ID (free or paid — a free
account is enough to run on your own devices for 7 days at a time, a paid
$99/yr Apple Developer account removes that limit).

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) (one-time):
   ```
   brew install xcodegen
   ```
2. From the `WaterReminder/` folder, generate the Xcode project:
   ```
   cd WaterReminder
   xcodegen generate
   open HydrateNag.xcodeproj
   ```
3. XcodeGen should wire the Watch app into the iPhone app's **Frameworks,
   Libraries, and Embedded Content** automatically (an "Embed Watch
   Content" build phase) since it can see `HydrateNag Watch App` is a
   watchOS target listed as a dependency of `HydrateNag`. If Xcode
   complains it can't find a companion watch app, or the Watch app doesn't
   install alongside the iPhone app, add that embed phase manually in the
   `HydrateNag` target's General tab — it's a two-click fix and the most
   likely single thing worth double-checking on first build.
4. In Xcode, select each of the four targets (`HydrateNag`,
   `HydrateNagWidgetExtension`, `HydrateNag Watch App`,
   `HydrateNagWatchWidgetExtension`) → **Signing & Capabilities** → set
   your **Team**. `project.yml` has a placeholder
   `DEVELOPMENT_TEAM: "REPLACE_WITH_YOUR_TEAM_ID"` — either fill in your
   real Team ID there and re-run `xcodegen generate`, or just set it per
   target in Xcode (either works; Xcode's version wins if they conflict).
5. Add your **App Group** capability if Xcode doesn't pick it up
   automatically from the entitlements files XcodeGen generated — it
   should, but if you see an App Groups provisioning error, go to
   [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list/application-group)
   and create `group.com.yousifalmaweri.hydratenag` under your account, or
   change the ID in `SharedDefaults.appGroupID` and every place in
   `project.yml` that references it (search for `application-groups`) to
   something under your own team.
6. Drop real app icons into
   `iOS/HydrateNag/Assets.xcassets/AppIcon.appiconset` and
   `watchOS/HydrateNag Watch App/Assets.xcassets/AppIcon.appiconset`
   (each just needs one 1024x1024 PNG dragged onto the empty slot in
   Xcode's asset editor — the catalogs are already wired up for the
   single-icon format, just missing the image itself).
7. Build & run `HydrateNag` on your iPhone 15 Pro Max, and separately run
   `HydrateNag Watch App` on your Apple Watch Ultra (pick the Watch as the
   run destination — Xcode installs the companion iPhone app for you the
   first time, or you can run the iPhone scheme once first).
8. On first launch of each app, allow notifications when prompted — that's
   what makes nagging possible.

## Tuning how annoying it is

All of this is editable in-app under **Settings** on either device (goal,
cup size, active hours, reminder interval, nag delay/repeat/max-count, or
turn nagging off entirely), no rebuild needed:

- `HydrationSettings.default` in
  `Shared/WaterKit/Sources/WaterKit/Models/HydrationSettings.swift` sets
  the starting defaults if you want different out-of-the-box behavior:
  2.5L/day goal, 250ml cups, active 7am-10pm, remind every 60 min, nag
  after 12 min of silence, every 8 min after that, up to 3 nags.

## Known limitations (being upfront about these)

- **Not compiled/tested** — written without access to Xcode. Swift syntax
  and API usage were written carefully against current SDKs, but there
  could be a build error I can't catch without a compiler. If `xcodegen
  generate` + build surfaces something, it's very likely a small, obvious
  fix (missing import, a renamed API in a newer/older SDK than I targeted).
- **No push/critical alerts** — nags use `.timeSensitive` interruption
  level, which breaks through most Focus modes without needing Apple's
  special (approval-gated) Critical Alerts entitlement. It still won't
  override a phone that's fully silenced/DND-locked-down by the user.
- **Background timing isn't exact** — iOS/watchOS throttle background
  refresh based on your usage patterns; the rolling-window design means
  worst case you get a burst of catch-up reminders next time you open the
  app rather than a missed silent gap.
- **App icons are placeholders** — the asset catalogs are set up but have
  no actual image; add your own (step 5 above) before shipping to a real
  device long-term (Simulator/dev builds work fine without one).
