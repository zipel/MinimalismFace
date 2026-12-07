# MinimalismFace

Shared rules for all the owner's Garmin apps are in `../CLAUDE.md`, which Claude Code loads on its own. This file adds what is specific to this app, and wins where the two differ.

A minimal analog Garmin Connect IQ watch face, written in Monkey C. It runs on about 100 colour watches from 2019 onward (`manifest.xml`, minApiLevel 1.2.0).

## Two editions: Lite and Pro (2026-11-30)
- From 2026-12-01 every new feature goes into Pro only, marked `(:pro)` or in `*-pro/` folders. Lite gets bug fixes only, when needed (owner). Don't ask which edition a feature is for.
- Minimalism Face (Lite, free) and Minimalism Face Pro (paid, KiezelPay) come from this one tree. They are separate Connect IQ Store entries with their own app ids: `manifest.xml` (Lite, never change its id) and `manifest-pro.xml` (Pro). Both list the same watches: change the product list in both.
- Jungles: `monkey.jungle` (Lite) or `pro.jungle` (Pro), always built together with `common.jungle`, which holds the shared watch lines: `-f "monkey.jungle;common.jungle"` or `-f "pro.jungle;common.jungle"`. monkeyc refuses to set `project.manifest` twice, so the shared lines can't simply live in `monkey.jungle` with Pro overriding it. `.vscode/settings.json` points the Monkey C extension at Lite's pair.
- Both compile `source/`; Pro also `source-pro/` (KiezelPay and Pro's app class) and `resources-pro/` (after `resources/`: the app name and Pro's settings). In shared code, mark Pro-only code `(:pro)` and Lite-only code `(:lite)`: each edition excludes the other's annotation.
- KiezelPay (2026-12-07): `source-pro/kpay/KPayClock.mc` is KiezelPay's watch-face library 2.0.0 (`clock-kpay.mc` from `barrels/kpay/kpay-clock.barrel`, KiezelPay's download for faces, not the app one), copied in because the barrel fails `-l 3`; changes marked "Minimalism Face" (typed, getProperty fallback and drawDialog removed). `source-pro/kpay_config.mc` holds the App id and `TEST_MODE` (true for testing: a 30-second trial and free test purchases; `tools/export.sh --pro` refuses to build until it's false). Pro has `Background` and `Communications`; its app class is `source-pro/ProApp.mc`, `(:background)`, as KiezelPay's background service asks KiezelPay every 5 minutes through the phone. Lite keeps `source/MinimalismFaceApp.mc` (`(:lite)`): a background-annotated class needs the Background permission. The background has no `Settings`, so Pro loads the settings in `getInitialView`, not `onStart`.
- After the trial (owner's pick, 2026-12-07): `Pro.isLocked()` (trial over or a payment code, and not licensed; remembered in Storage `pro_locked` until bought) sets `Settings.locked`, which turns Minute marks and Flashlight off, so the face looks like Lite. `drawLock` puts a padlock (pulsing red while awake), the purchase code and "kzl.io/code" in the bottom data field's place. KiezelPay's own dialog, which replaces the whole face, isn't used.
- Simulator and builds: `tools/simulator.sh --pro <device>` and `tools/export.sh --pro` (writes `bin/MinimalismFacePro.iq`). Pro's test build is `MinimalismFacePro.prg`, with its own settings store.
- Pro's settings (2026-11-30): Minute marks (`MinuteMarks`, on) and Flashlight (`Flashlight`, on). `Settings.loadPro()` reads them in Pro and is empty in Lite, so they stay off there. Their switches come after Seconds hand, on the watch and the phone alike (the phone lists `resources-pro/settings` after `resources/settings`).
- Minute marks: 46 to 48 lines, cached per Dial choice (`_minuteMarks`), leaving out any that would touch a number's box. Flashlight: after `drawDial` and before the data fields and hands, `hideOutsideBeams` paints black sectors (one `fillPolygon` from the centre each, out past the screen's corners) everywhere but 25 degrees either side of the hour and minute hands (4 minutes plus 1 degree, so a mark 4 minutes away shows whole; 3 minutes until 2026-12-04). With the flashlight on, minute marks outside the beams aren't drawn at all, to save frame time.
- Flashlight's light (owner's pick, 2026-12-04, `docs/flashlight-light-cone.md`): on AMOLED screens (the sizes with Smooth seconds: `Rez.Strings has :SmoothSecondsTitle`) the face in high power is cleared to `BEAM_LIGHT` 0x181818 instead of black, so what the mask leaves is one faint grey cone from the centre across each beam, at no extra drawing cost. MIP's 64 colours can't show it. Not `requiresBurnInProtection`: on the original Venu models and the D2 Air it means low power. As `_isAwake` is a guess until the first sleep event, `backgroundColor()` also asks the watch (`getDisplayMode`, or that flag where there is none). Nothing drawn after the mask may paint black inside a beam: Pro's battery leaves its inside undrawn (`fillBatteryOutline`, four fills clipped with `setClip`).
- Store: `store/` is Lite's listing; `store/pro/` is Pro's ($0.99 after a 48-hour trial, KiezelPay App id 37055665; privacy notice `store/pro/privacy.html`, published at zipel.github.io/minimalismfacepro/privacy), with its screenshots in `store/pro/screenshots/` from `tools/store-screenshots/run.sh --pro` (`ProScreenshotHarnessApp.mc`; `ONLY=<n>` for one shot, as for the Venu X1).
- Lite keeps the name "Minimalism Face" on the watch and in the store, without "Lite" (owner, 2026-11-30). "Lite" is only this repo's word for it.

## Where things are
- `source/MinimalismFaceView.mc`: draws the dial, hands, data fields and the dimmed always-on face. It's about 600 lines, so search it rather than reading all of it.
- `source/Settings.mc`: settings stored as app properties, including migration. `source/SettingsMenu.mc`: the on-watch settings menu (CIQ 3.2 and later only).
- `resources/`: the defaults. `resources-amoled/` adds the Smooth seconds setting (the screen sizes it applies to are listed in `common.jungle`). `resources-venu445mm/` and `resources-vivoactive5/` hold per-watch drawables. `personality/` holds launcher icon sizes for older watches.
- `README.md` (user docs) and `store/listing.md` (store text) describe every setting. Update both when a feature changes, and add a line to "What's new" in the listing for each release.

## Settings and design decisions
- Dial values: 0 outline and marks, 1 marks only, 2 none, 3 marks and numbers, 4 numbers only. The menu and phone list show them in the order 0, 1, 3, 4, 2. Stored values never change meaning: add new choices at the end and reorder only the lists.
- With marks and numbers, 12, 3, 6 and 9 replace their marks. Numbers only shows all twelve numbers and never the outline. Number positions are computed once and cached (`_hourNumbers`).
- Four data field places (top, right, bottom, left), each showing one of date, battery, steps or heart rate, or nothing. A field shows in one place at a time: picking one that's already shown elsewhere swaps the two places (`withoutDuplicates` in `Settings.mc`). Test it with several changes at once, not only single changes. All four sit at 47% of the radius.
- Steps read as the number up to 999, then whole thousands rounded down (1K, 6K, 12K). This keeps the field narrow enough for the small screens.
- The heart icon is one outline polygon, cached after the first draw so the face stays within the frame budget. Watch the frame budget when adding drawing work: Smooth seconds on the slowest AMOLED watches is the tight case.
- The tightest fit is the date next to the 3 or 9 on the vívoactive 3, at about 3 px. Check that watch first when anything gets wider.
- Data fields need no extra permissions, and new settings don't need a reinstall: `Settings.mc` migrates old values.

## Build and run
The developer key is `../developer_key`. The SDK comes from `$CONNECTIQ_SDK` or the SDK Manager.
- Simulator: `tools/simulator.sh <product-id>`, for example `fenix847mm`. It builds `bin/simulator/MinimalismFace.prg` and keeps running until the face closes.
- Store package: `tools/export.sh`, which writes `bin/MinimalismFace.iq`.
- To build for every watch at once, add `-e -r` (about 180 builds for 110 watches). It should finish with 0 warnings.
- Before committing, build both editions with strict type checking: `"$SDK/bin/monkeyc" -d fenix847mm -f "monkey.jungle;common.jungle" -o bin/check.prg -y ../developer_key -l 3 -w`, and again with `pro.jungle;common.jungle`.

## Simulator quirks (SDK 9.3.0)
- Only the first monkeydo run after a simulator restart responds. Quit the simulator (`osascript -e 'quit app "ConnectIQ"'`) before each run.
- Always name test builds `MinimalismFace.prg` (Pro: `MinimalismFacePro.prg`). The simulator remembers the first name an app was installed under, and the settings editor breaks if the name differs ("No settings file found for this app"). To fix it, quit the simulator and delete the wrong name's files from `$TMPDIR/com.garmin.connectiq/GARMIN/APPS/` (`MEDIA`, `SETTINGS` and `DATA`).
- To test with a given step count, try Simulation > Activity Monitoring > Set Activity Monitor Info (not yet confirmed by clicking it). Otherwise hard-code the value temporarily in `refreshReadings`, and revert it before exporting.
- `Properties.setValue` values are only saved reliably on a clean quit, not a kill.
- There is one settings store per app, shared by every device, so test values carry over into the owner's own runs. Say what a test leaves behind.
- The simulator reports steps as 0 and heart rate as 80. There's no screen capture permission, so the owner checks the rendering by eye.

## Releases and the store
- The owner's own watch is the fēnix 8 AMOLED 47mm (`fenix847mm`), so test there first.
- The app version lives only in the top line of "What's new" in `store/listing.md` and in the version the owner types when uploading to the Connect IQ developer dashboard. `manifest.xml` has no app version, the face shows none, and there are no git tags. For a release, add a "What's new" line; there's nothing else to bump. The current release is 1.5.0.
- `store/listing.md` holds the text the owner pastes into the dashboard by hand, so changes there don't reach the store until they do. The Description ends with a PayPal donation line, so the dashboard's monetization question needs a Yes. Garmin counts tips and donations, and a No can get the app delisted. A Yes puts a payment notice on the listing. The store has no donate button, only description text.
- The Forerunner 45 (Connect IQ 1.4.5) and Swim 2 are left out: the settings need `Application.Properties` (CIQ 2.4) and `Menu2` (CIQ 3.0). Supporting them would mean a separate code path, so they stay out unless users ask.
- Store images (2026-11-30): `tools/store-screenshots/run.sh` shows six looks in the simulator for File > Save Screen Capture, and `hero.sh` renders the hero, square and cover. Order and limits in `store/listing.md` under Images.
