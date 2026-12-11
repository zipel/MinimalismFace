# Connect IQ Store listing

Text for the Connect IQ Store submission form, and the images it needs.

## App name

Minimalism Face Lite (in the store since 2026-12-08, to point to Pro; on the watch too from the next release, 2026-12-11)

## Description

A clean analog watch face for Garmin watches.

- Clean dial with a mark for every hour
- Red seconds hand while you're looking at your watch, or none if you prefer
- Four places for data fields, at the top, right, bottom and left: weekday and date, battery level, step count and heart rate, each in one place at a time or not at all
- The battery number turns red at 10% or less
- Dial with its outline and hour marks, only the marks, the marks with the numbers 12, 3, 6 and 9 replacing four of them, all twelve numbers, or nothing at all
- Dimmed always-on mode on AMOLED screens and the Venu Sq: just thin grey hands, moving slightly every minute to protect the screen
- On MIP screens, the full face stays on when you're not looking, just without the seconds hand

Change these settings on the watch, from the face's settings in the watch face menu, or in the Connect IQ app on your phone. On the Approach S62, the vívoactive 3 models and the vívolife, the settings are only in the Connect IQ app.

No clutter: just the time, plus the data fields you want.

On the Instinct Crossover AMOLED, the watch's own hands tell the time; the face adds the hour marks, data fields and red seconds hand.

Want more features? If you'd like to support the development, consider purchasing Minimalism Face Pro: https://apps.garmin.com/apps/674a3538-d6bc-479a-9c61-2aaba35ab485

Enjoying this watch face? You can support its development with a donation: https://www.paypal.com/donate/?hosted_button_id=6XDD7G3PEFF4Y

## What's new

1.6.0: The face is now called Minimalism Face Lite on your watch as well, the same name as in the store. The Dial choice Numbers only is now called All numbers. Your settings carry over.

1.5.0: Two new Dial choices: the hour marks with the numbers 12, 3, 6 and 9 replacing four of them, or all twelve numbers. The step count is more minimal: from 1,000 steps on it shows whole thousands, like 1K, 6K or 12K.

1.4.0: Two new data fields, step count and heart rate, and two new locations. Top, right, bottom and left each have their own setting to pick what they show, or nothing. Your current date and battery layout carries over.

1.3.2: A Smooth seconds setting on AMOLED watches, to make the seconds hand sweep instead of ticking.

1.3.1: The number in the battery indicator turns red when the battery is at 10% or less.

1.3.0: Added support for Garmin's colour-screen watches from 2019 onward, like the fēnix 6 and 7, Forerunner 245, 255 and 955, vívoactive 4, Venu and Venu Sq.

1.2.0: A simpler battery indicator with the level inside the battery, a Dial setting to hide the outline, or the outline and the hour marks, and a setting to turn off the seconds hand.

1.1.0: Settings, on the watch or in the Connect IQ app: move the date above the centre or hide it, and show the battery level.

1.0.0: First release.

## Other form fields

- Category: Watch Faces
- Devices: Colour-screen watches from 2019 onward, except the Forerunner 45 and Swim 2 (the store lists them from the upload)
- Languages: English (weekday names follow your watch's language)

## Images

Screenshots in `screenshots/`, from the fēnix 8 AMOLED 47mm simulator (454 x 454), taken 2026-11-30 with
`tools/store-screenshots/run.sh` and the simulator's File > Save Screen Capture. The time (10:09:22) and readings
(78% battery, 6,234 steps, 62 bpm) are made up. Upload them in this order:

1. `minimalism-1-classic.png`: the default face, outline and hour marks, date at the bottom
2. `minimalism-2-four-fields.png`: marks and numbers, with date, heart rate, battery and steps around the centre
3. `minimalism-3-numbers.png`: all twelve numbers, battery on the left and date on the right
4. `minimalism-4-marks-steps.png`: marks only, steps and date, no seconds hand
5. `minimalism-5-bare.png`: no dial at all, just the hands
6. `minimalism-6-always-on.png`: the dimmed always-on face

| Image | File | Limit |
|---|---|---|
| Store icon | `icon.png` (edit `icon.svg`, then re-export) | 500 x 500, sRGB, no black or transparent background |
| Cover image | `cover.png`, 500 x 500, 108 KB (`cover.gif` if the PNG is refused) | 500 x 500, 300 KB |
| Screenshots | the six above, 1 to 10 KB each | 150 KB each |
| Hero image | `hero.png`, 1440 x 720, 373 KB, from `hero.html` | Hero Image (optional): exactly 1440 x 720, JPG, GIF or PNG, at most 2048 KB (form, 2026-11-30) |

`tools/store-screenshots/hero.sh` renders `hero.png` and `square.png` (1000 x 1000, from `square.html`) and makes
the cover from the square. `square.png` (288 KB) is only the cover's source; it isn't uploaded.

The older captures in `screenshots/` (2026-10-24 to 2026-10-31) stay out of git; the six above are in it.
