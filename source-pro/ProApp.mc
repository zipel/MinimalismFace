import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Pro's app class (Lite's is in source/MinimalismFaceApp.mc, the same but for KiezelPay). It also
// runs in KiezelPay's background service (2026-12-07), hence :background. There only onStart,
// onStop and getServiceDelegate run, so the settings are loaded in getInitialView: the background
// has no Settings module.
(:background :typecheck(disableBackgroundCheck))
class MinimalismFaceApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up, in the background service too
    function onStart(state as Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting. KiezelPay stops its background checks
    // (kpay is null in the background service).
    function onStop(state as Dictionary?) as Void {
        var core = kpay;
        if (core != null) {
            core.onStop();
        }
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        Settings.load();
        Pro.start();
        return [ new MinimalismFaceView() ];
    }

    // The face's settings menu on the watch
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var menu = new SettingsMenu();
        return [menu, new SettingsMenuDelegate(menu)];
    }

    // Settings were changed in the Connect IQ app on the phone while the face is running
    function onSettingsChanged() as Void {
        Settings.load();
        WatchUi.requestUpdate();
    }

    // KiezelPay's background service, and its answers
    function getServiceDelegate() as [System.ServiceDelegate] {
        return [ new KPayClock.KPay.KPayBackgroundServiceDelegate(null, null) ];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Dictionary) {
            Pro.onBackgroundData(data as Dictionary);
        }
        WatchUi.requestUpdate();
    }

}
