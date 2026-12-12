# Connect IQ Store listing: Minimalism Face Pro

Text for the Pro store entry, a separate app from Minimalism Face Lite (`../listing.md`), and the images it needs.
Paid through KiezelPay (App id 37055665): free for 48 hours, then $0.99 (+VAT), one-time (owner, 2026-12-07; $1.99
without a trial until then). Store page:
https://apps.garmin.com/apps/674a3538-d6bc-479a-9c61-2aaba35ab485 (approved 2026-12-09). If the price changes, change it in the
description below and in KiezelPay's product.

## App name

Minimalism Face Pro

## Description for the store form

To paste as is: one line per paragraph and "•" bullets, as web forms break Markdown wrapping and "-" bullets. No
emoji: they have been reported to break submitting.

```text
A minimal analog watch face where the hands light the dial. The hour and minute hands shine like two narrow beams, and only the part of the dial they point at shows; the rest stays dark. Glance at your watch and the time stands out at once, with nothing else competing for your eye.

Minimalism Face Pro contains everything the free Minimalism Face Lite has to offer, plus two things you won't find there: the Flashlight and the Minute marks features.

Free for 48 hours, then a one-time purchase of $0.99 (+VAT) unlocks Minimalism Face Pro on your watch. No subscription.

Flashlight
• The hour and minute hands each light the dial 4 minutes either side of where they point: the marks, numbers and outline there show, everything else stays dark
• When the hands meet, their beams join into one
• On AMOLED watches each beam also shows as a faint cone of light from the centre of the watch
• The data fields always show, in or out of the beams
• Turn it off for the full dial at any time

Minute marks
• Small marks for every minute between the hour marks, with the Flashlight lighting only those in its beams
• Marks that would touch a number are left out, so the numbers stay clear

Everything from Minimalism Face Lite
• Five dials: outline and hour marks, the marks only, the marks with the numbers 12, 3, 6 and 9, all twelve numbers, or nothing at all
• Four places for data fields, at the top, right, bottom and left: weekday and date, battery level, step count and heart rate, each in one place at a time or not at all
• The battery number turns red at 10% or less
• Red seconds hand while you're looking at your watch, ticking or sweeping on AMOLED watches, or none if you prefer
• Dimmed always-on mode on AMOLED screens and the Venu Sq: just thin grey hands, moving slightly every minute to protect the screen
• On MIP screens, the full face stays on when you're not looking, just without the seconds hand

Settings
Change the settings on the watch, from the face's settings in the watch face menu, or in the Connect IQ app on your phone. On the Approach S62, the vívoactive 3 models and the vívolife, the settings are only in the Connect IQ app.

Buying Minimalism Face Pro
After the 48-hour trial, the face keeps telling the time but goes back to the free look, with a small padlock and a code where the bottom data field goes: enter the code at kzl.io/code to buy. To buy during the trial, turn on "Buy Pro now" in the face's settings: the code shows within a few minutes, and the trial keeps going until you've paid. Changed your mind? Turn it off again to hide the code, and the trial goes on as before. Payment is handled by KiezelPay, and the purchase unlocks Minimalism Face Pro on that watch. The trial and the purchase are checked through your phone, so the watch needs to be connected to it to unlock. KiezelPay refunds purchases within 30 days; ask them through their helpdesk.

Good to know
• Want to try the look first? The free Minimalism Face Lite has the same dials and data fields, without the Flashlight and minute marks.
• On the Instinct Crossover AMOLED, the watch's own hands tell the time; the face adds the dial, data fields and red seconds hand.
• The face is in English; weekday names follow your watch's language.

Feel free to contact me with requests on updates and new features!
```

## KiezelPay product note

The Custom Product Note of the Minimalism Face Pro product in KiezelPay's dashboard, in Dog Clicker's style. KiezelPay
puts it in the email the buyer gets after buying.

```text
Thank you for buying Minimalism Face Pro! Your support keeps the face growing, with new features to come.

Your watch will unlock in a moment, as long as it's connected to your phone. Once the code screen goes away, the face is yours on this watch for good, with no subscription.

If you ever reinstall the face, you can unlock it again for free at kzl.io/unlock with your purchase email.

Enjoy the light show on your wrist!
```

## What's new

1.1.2:
- Bug fixes and improvements to Buy Pro

1.1.1:
- Buy Pro no longer shows in the watch's settings once Pro is bought

1.1.0:
- Minute marks and Flashlight are marked Pro in the settings
- The Dial choice Numbers only is now called All numbers
- Buy Pro now shows your purchase code within a few minutes (with your phone connected)

1.0.1:
- Bug fix

1.0.0:
- First release

## Other form fields

- Category: Watch Faces
- Devices: the same watches as Minimalism Face Lite (the store lists them from the upload)
- Languages: English (weekday names follow your watch's language)
- Does your app collect user data? Yes: KiezelPay gets the watch's identifier. Privacy policy:
  https://zipel.github.io/minimalismfacepro/privacy
- ANT+ profiles: No
- Monetization: Yes, Other > Third-Party Payments (KiezelPay)

## Images

| Image | File | Limit |
|---|---|---|
| Cover image | `cover.png`, 500 x 500, 99 KB (`cover.gif` if the PNG is refused) | 500 x 500, 300 KB |
| Screenshots | the ten below, 5 to 11 KB each | 150 KB each |
| Hero image | `hero.png`, 1440 x 720, 355 KB, from `hero.html` | exactly 1440 x 720, at most 2048 KB |
| KiezelPay product image | `square.png`, 1000 x 1000, 262 KB, from `square.html` | not uploaded to the store |

`tools/store-screenshots/hero.sh store/pro` renders the hero, the square and the cover from screenshots 1, 2 and 4.
The store icon is Lite's `../icon.png` unless Pro gets its own.

## Screenshots

In `screenshots/`, taken 2026-12-04 with `tools/store-screenshots/run.sh --pro` (the Flashlight on in all of them,
with its faint cone of light; 1 to 9 on the fēnix 8 AMOLED 47mm, 454 x 454; 10 with `ONLY=10 ... --pro venux1`,
448 x 486) and the simulator's File > Save Screen Capture. Readings are made up: 78% battery, 6,234 steps, 62 bpm.
6 to 12 KB each (limit 150 KB). Upload them in this order:

1. `minimalismpro-1-classic.png`: 10:09, outline and marks with minute marks, date at the bottom
2. `minimalismpro-2-six-oclock.png`: 6:00, marks and numbers: only 57 to 04 and 26 to 34 lit, four data fields
3. `minimalismpro-3-numbers.png`: 7:52, all numbers, the 7 cut by the beam's edge
4. `minimalismpro-4-hands-together.png`: 3:16, both hands on one spot, their beams joined
5. `minimalismpro-5-marks-only.png`: 1:38, marks only, steps and battery
6. `minimalismpro-6-no-minute-marks.png`: 4:47, outline and hour marks without minute marks
7. `minimalismpro-7-heart-rate.png`: 11:20, marks and numbers, heart rate and date
8. `minimalismpro-8-no-seconds.png`: 8:24, seconds hand off
9. `minimalismpro-9-numbers-together.png`: 2:10, all numbers, hands together on the 2
10. `minimalismpro-10-venu-x1.png`: Venu X1, 10:09, the beams along the rectangular screen's edge

## Before submitting

- [x] KiezelPay wired in (2026-12-07): `source-pro/kpay/`, App id 37055665, the `Background` and `Communications`
      permissions. After the trial the face shows the free look, a padlock and the code (seen in the simulator, test
      mode); the "Buying" paragraph says so.
- [x] A test purchase in test mode (2026-12-07, simulator): code entered at kzl.io/code, and the next background
      check unlocked the face.
- [x] Then `"TEST_MODE" => false` in `source-pro/kpay_config.mc` (export refuses otherwise), 2026-12-08. KiezelPay's
      live server gave a new watch `trialDurationInSeconds` 172800, 48 hours (curl, 2026-12-08).
- [x] Privacy notice published at https://zipel.github.io/minimalismfacepro/privacy (2026-12-04), from
      `privacy.html` here: change both together.
- [x] The privacy notice names everything KiezelPay sends: the watch's identifier, its model number and the
      phone's IP address (2026-12-07).
- [x] Real-watch test on the fēnix 8 AMOLED 47mm, unpaid and paid (owner, 2026-12-08, test mode). "Buy Pro now"
      was checked in the simulator only.
- [x] `tools/export.sh --pro`: `bin/MinimalismFacePro.iq`, version 1.0.0 (2026-12-08), 1.0.1 (2026-12-09), live mode, 180 builds.
- [x] Upload with the text above, the cover, the hero and the screenshots in order; monetization Yes. Uploaded as
      1.0.0 on 2026-12-08, approved 2026-12-09; 1.0.1 uploaded 2026-12-10, pending review.
