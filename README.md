MinimalismFace — Simple Watch Face

Overview
- A minimal analog Connect IQ watch face for Garmin's colour-screen watches from 2019 onward (AMOLED, MIP and LCD): hour, minute and seconds hands plus up to four data fields: the weekday and date, battery level, step count and heart rate. AMOLED screens (and the Venu Sq's LCD) get a dimmed always-on mode; MIP screens keep the full face on, without the seconds hand.
- Settings, on the watch or in the Connect IQ app on the phone, pick which data field shows at the top, right, bottom and left of the centre, each in one place at a time or not at all, choose what the dial shows (its outline and hour marks, only the marks, the marks with the numbers 12, 3, 6 and 9 replacing four of them, all twelve numbers, or nothing), turn off the seconds hand, and, on AMOLED watches, make it sweep smoothly instead of ticking. Watches with Connect IQ older than 3.2 (the Approach S62, the vívoactive 3 models and the vívolife) only have them in the app.

Two editions
- The face comes in two editions from this one codebase, each its own Connect IQ Store entry with its own app id: Minimalism Face Lite (free, `manifest.xml`) and Minimalism Face Pro (paid through KiezelPay, `manifest-pro.xml`, the same watches). Pro adds two settings, each marked Pro ("(Pro)" in the phone app, "Pro" under the switch on the watch), both on the watch and in the phone app: Minute marks, small marks for the minutes between the hour marks (on by default), and Flashlight (on by default), where the hour and minute hands light the dial like two narrow beams, 4 minutes either side of where each points, and the rest of the dial (outline, marks and numbers) stays dark. On AMOLED watches each beam also shows as a faint cone of light from the centre. The seconds hand lights nothing. A third switch, Buy Pro now, last in the list, shows the purchase code during the 48-hour trial, to buy before it ends; turned off again, it hides the code and the trial goes on.
- `monkey.jungle` builds Lite and `pro.jungle` builds Pro; both are built together with `common.jungle`, which holds the watch settings they share. Both compile `source/`; Pro adds `source-pro/` and `resources-pro/`. In shared code, `(:pro)` marks what only Pro gets and `(:lite)` what only Lite gets.
- Add `--pro` to either script below to build Pro.

Prerequisites
- Install the Connect IQ SDK: https://developer.garmin.com/connect-iq/sdk/
- Install Visual Studio Code and the Connect IQ/Monkey C extension (recommended).

Build & Run in the Simulator (command line)
- Run these from this folder. Both scripts find the SDK through `CONNECTIQ_SDK` or the SDK Manager, and sign with `../developer_key` unless you pass your key's path as the last argument.

Build the .iq package for the Connect IQ Store:

```bash
tools/export.sh
```

Pro, `bin/MinimalismFacePro.iq`:

```bash
tools/export.sh --pro
```

Run the simulator for Fēnix 8 AMOLED 47mm (any product id from `manifest.xml` works):

```bash
tools/simulator.sh fenix847mm
```

The script builds the face for that watch, opens the simulator and sends the face to it with the SDK's `monkeydo` tool; the simulator only shows a watch once an app is sent to it. It keeps running, showing the face's output, until the face is closed.

Run in VS Code (recommended)
- Open this folder in VS Code.
- Configure the Connect IQ SDK path in the extension settings.
- Use the Connect IQ extension Run/Debug commands (Command Palette) to launch the simulator targeting `fenix847mm` (Fēnix 8 47mm / 51mm). These build Lite: `.vscode/settings.json` gives the extension `monkey.jungle;common.jungle`. Use the Pro task below for Pro.

VS Code Tasks
- The tasks run the scripts above and sign with the developer key set in the Monkey C extension (`monkeyC.developerKeyPath`), or with `../developer_key` when that setting is empty.
- `Tasks: Run Task` → `Build & Run Simulator (Lite)` or `(Pro)`: pick the watch from the list (type part of its id, e.g. `fenix847`), and the face opens in the simulator on that watch. The list comes from the Monkey C extension. The task keeps running while the face is open; running it again stops that run, asks for the watch again and shows your latest code.
- `Tasks: Run Task` → `Export for Connect IQ Store (Lite)` or `(Pro)`: builds `bin/MinimalismFaceLite.iq` or `bin/MinimalismFacePro.iq`, the file to upload.

Files added to help:
- `.vscode/tasks.json` — the tasks above.
- `tools/simulator.sh` — builds the face for one watch and shows it in the simulator.
- `tools/export.sh` — builds the package for the Connect IQ Store.

Install on a Fēnix 8 AMOLED 47mm device
- The usual method for users is to publish the app through the Connect IQ Store and install it from Garmin Connect Mobile.
- For local testing on your paired device, follow Garmin's developer documentation for side-loading and device deployment:
  https://developer.garmin.com/connect-iq/dev-guides/overview/

Files of interest
- `source/MinimalismFaceView.mc` — watch face view; draws the dial, hands and data fields, plus the dimmed always-on face.
- `source/Settings.mc` — the settings (which data field goes where, what the dial shows, and the seconds hand and its sweep), stored as app properties.
- `source/SettingsMenu.mc` — the settings menu on the watch.
- `resources/settings/` — the same settings for the Connect IQ app on the phone.
- `resources-amoled/` — the Smooth seconds setting, which only AMOLED watches get; `monkey.jungle` and `pro.jungle` add this folder for their screen sizes. `resources-pro-buy/` — Pro's "Buy Pro now" switch, kept last on the phone.
- `manifest.xml` — app manifest (targets Garmin's colour-screen watches from 2019 onward; not the black-and-white Instinct models and Descent G1, or the Forerunner 45 and Swim 2).
- `common.jungle` and `personality/` — the launcher icon's size on older watches whose Garmin profile doesn't give one.
- `source-pro/`, `resources-pro/` and `manifest-pro.xml` — what only Pro has: its name and its two settings. The drawing for them is in `source/MinimalismFaceView.mc`, marked `(:pro)`. `source-pro/kpay/` — KiezelPay's library for watch faces (2.0.0, from `barrels/kpay/kpay-clock.barrel`), for Pro's purchase: free for 48 hours, then the face turns into the free look with a padlock and the purchase code until it's bought.
