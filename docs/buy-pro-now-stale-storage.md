# "Buy Pro now" shows no code until the face restarts (2026-12-11)

## What happened
- Pro 1.0.0/1.0.1 from the store. A fēnix 8 43mm (iPhone) and a Venu 3 (Android) turned on "Buy Pro now"
  during the trial. Both showed the padlock with "Unlock Pro" and no code, the fēnix for over 4 hours.
- On the Venu 3, switching to another face and back brought the code at once. KiezelPay's dashboard then counted
  2 codes displayed: a curl test of 2026-12-11 and the Venu 3. The fēnix 8's watch never got one.
- KiezelPay's live server gives a code for `skiptrial=true` during a trial (curl, 2026-12-11), so the server is fine.

## Cause (most likely)
- "Buy Pro now" reaches the background check only through `Application.Storage`: the face sets
  `kpay_storage[KPAY_STARTED_PURCHASE]` (`startPurchase()`), and the background service reads it to decide whether to
  ask KiezelPay with `skiptrial`. During the trial, without it, the background asks nothing ("trial in progress").
- Forum reports say a background service on a real watch can read an older `Application.Storage` than the foreground
  wrote, until the app restarts or the watch reboots. The simulator doesn't show this, and our test was there.
  - fēnix 9 Pro, firmware 6.49: the background kept reading the old value for 25+ minutes, until a reboot.
    https://forums.garmin.com/developer/connect-iq/f/discussion/446676/
  - Approach S60 watch face: the background kept the old value until the face exited and was loaded again.
    https://forums.garmin.com/developer/connect-iq/f/discussion/6503/
- Switching faces restarts the face, after which the background saw the flag: this matches.
- The same gap would hold back the unlock after paying during the trial (the background only asks again once it
  sees the flag), but after a restart, or once the trial's time is up, it asks every 5 minutes.
- Trial end and payment after the trial don't depend on a foreground write reaching the background, which is why
  the real-watch test of 2026-12-08 (test mode, trial ran out) worked.

## Fix (2026-12-11, not released yet)
- The background service (`KPayBackgroundServiceDelegate.startedPurchase()` in `source-pro/kpay/KPayClock.mc`)
  counts the purchase as started when the Storage flag or the `BuyPro` setting (`Application.Properties`) says so,
  for both whether to ask KiezelPay during the trial and for `skiptrial`.
- A change on the phone reaches the watch as a settings update; whether the background sees a change made in the
  watch's own menu (`Properties.setValue` from the face) without a restart is what the real-watch test has to show.
- Test build: live mode under a throwaway app id (`MF Pro Test`, `bin/MFProTest.prg`, fēnix 8 47mm), as KiezelPay's
  test mode gives a 30-second trial, after which the background asks KiezelPay anyway and the bug can't show. It
  adds a trial and a code to the live dashboard's counts. Sideloaded apps' settings can't be changed in the phone app,
  so it tests the watch-menu path only.
