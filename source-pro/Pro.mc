// Code only the Pro edition has: the KiezelPay purchase (2026-12-07). Pro builds compile this
// folder (pro.jungle); Lite builds don't. Small differences in shared code in source/ use (:pro)
// and (:lite) annotations instead.
//
// Pro is free for 48 hours (KiezelPay's trial), then $0.99. After the trial, until it's bought,
// the face is "locked": it keeps telling the time, but with the Pro features off (it looks like
// the free Minimalism Face), and shows a padlock and the purchase code where the bottom data
// field goes. KiezelPay's own example draws its dialog instead of the whole face; this doesn't.
// "Buy Pro now" in the settings (2026-12-08) gets the purchase code during the trial, while the
// trial's features keep working until it ends. Turned off again, it hides the code (2026-12-11).
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

using KPayClock.KPay as KPay;

// KiezelPay's state. Its background service (KPayBackgroundServiceDelegate) asks KiezelPay every
// 5 minutes through the phone, and MinimalismFaceApp.onBackgroundData passes the answer on.
// :background because the app's onStop, which also runs in the background service, reads it (null there).
(:background)
var kpay as KPay.Core?;

module Pro {

    // Set once the face has been locked, until it is bought: KiezelPay forgets a purchase code
    // after 5 hours, and a reinstall after the trial never gets a trial length, so neither may
    // unlock the face on its own.
    const LOCKED_KEY = "pro_locked";

    // Starts KiezelPay (the trial starts at the first answer) and its background checks.
    function start() as Void {
        var core = new KPay.Core(KPAY_CONFIG);
        kpay = core;
        if (System has :ServiceDelegate) {
            Background.registerForTemporalEvent(core.updateFrequency);
        }
    }

    // Sets Settings.locked (the trial is over and Pro isn't bought: Pro's features off) and
    // Settings.showCode (the padlock and purchase code in the bottom field's place: locked, or
    // "Buy Pro now" chosen during the trial). Before KiezelPay's first answer, neither.
    function update() as Void {
        var core = kpay;
        if (core == null) {
            Settings.locked = false;
            Settings.showCode = false;
            return;
        }
        if (core.isLicensed()) {
            if (Storage.getValue(LOCKED_KEY) != null) {
                Storage.deleteValue(LOCKED_KEY);
            }
            if (Settings.buyPro) {
                Settings.setBuyPro(false);
            }
            Settings.licensed = true;
            Settings.locked = false;
            Settings.showCode = false;
            return;
        }
        // "Buy Pro now": the next background check asks KiezelPay for a purchase code at once,
        // and every check after it whether it's paid (the library writes this only once)
        if (Settings.buyPro && !buying(core)) {
            core.startPurchase();
        }
        Settings.locked = isLocked(core);
        // Turning "Buy Pro now" off again hides the code, and the trial goes on to its end (owner, 2026-12-11).
        // The purchase stays started for KiezelPay, so the background still sees a payment, and a code won't
        // end the trial early (isLocked).
        Settings.showCode = Settings.locked || Settings.buyPro;
    }

    // Whether "Buy Pro now" has started the purchase
    function buying(core as KPay.Core) as Boolean {
        var started = core.kpayStorage[KPayClock.KPAY_STARTED_PURCHASE];
        return started instanceof Boolean ? started : false;
    }

    // Whether the trial is over and Pro isn't bought, remembered until it is
    function isLocked(core as KPay.Core) as Boolean {
        var stored = Storage.getValue(LOCKED_KEY);
        if (stored instanceof Boolean && stored) {
            return true;
        }
        var store = core.kpayStorage;
        var length = store[KPayClock.KPAY_TRIAL_LENGTH];
        var started = store[KPayClock.KPAY_INSTALL_MOMENT];
        // A purchase code ends the trial, except one asked for with "Buy Pro now" during a trial
        // KiezelPay had confirmed: that trial runs on to its end. Without a confirmed trial (as
        // after a reinstall), the code locks the face, so a reinstall can't start a new trial.
        var over = false;
        if (core.hasPaymentCode() && (length == null || !buying(core))) {
            over = true;
        } else if (length != null && started != null) {
            over = (started as Number) + toNumber(length as Object) <= Time.now().value();
        }
        if (over) {
            Storage.setValue(LOCKED_KEY, true);
        }
        return over;
    }

    // The code to enter at kzl.io/code, or null while KiezelPay hasn't sent one. KiezelPay's
    // shouldShowDialog() also drops a code after its 5 hours, so a fresh one gets fetched.
    function paymentCode() as String? {
        var core = kpay;
        if (core != null && core.shouldShowDialog()) {
            // The JSON answer gives it as a number (simulator, 2026-12-07), though the library says String
            var code = core.kpayStorage[KPayClock.KPAY_PAYMENTCODE];
            return code != null ? (code as Object).toString() : null;
        }
        return null;
    }

    function onBackgroundData(data as Dictionary) as Void {
        var core = kpay;
        if (core != null) {
            core.onBackgroundData(data);
        }
    }

    // KiezelPay's JSON may give the trial length as a number or a string
    function toNumber(value as Object) as Number {
        if (value instanceof Number) {
            return value;
        }
        var number = (value instanceof String || value instanceof Float || value instanceof Long) ? value.toNumber() : null;
        return number != null ? number : 0;
    }
}
