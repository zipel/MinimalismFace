import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pro's store screenshots: the Flashlight in several dial styles and hand positions, with made-up
// readings (run.sh --pro puts this into a copy of Pro's sources). Like ScreenshotHarnessApp.mc, a
// timer moves on every HOLD_MS and logs "SHOT <n> <name>" when a look is ready. ONLY (set by
// run.sh from ONLY=<n>) shows just that shot, as for the Venu X1. Only module variables change:
// nothing is written to the face's stored settings.

const HOLD_MS = 40000;
const ONLY = 0;

// The time shown, set per shot. Stands in for System.getClockTime() in the copy of the view.
var harnessTime as Array<Number> = [10, 9, 22];

class HarnessClock {
    var hour as Number;
    var min as Number;
    var sec as Number;

    function initialize() {
        hour = harnessTime[0];
        min = harnessTime[1];
        sec = harnessTime[2];
    }
}

function harnessClockTime() as HarnessClock {
    return new HarnessClock();
}

// :background as Pro has KiezelPay's background service (2026-12-07), though the harness never starts
// it: kpay stays null, so the face is never locked here.
(:background :typecheck(disableBackgroundCheck))
class ScreenshotHarnessApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        Settings.load();
        return [new HarnessView()];
    }
}

class HarnessView extends MinimalismFaceView {
    // [name, top, right, bottom, left, dial, seconds hand, minute marks, flashlight, hour, minute, second]
    // Fields: 1 date, 2 battery, 3 steps, 4 heart rate. Dial: 0 outline and marks, 1 marks only,
    // 3 marks and numbers, 4 numbers only.
    private const SHOTS = [
        ["classic", 0, 0, 1, 0, 0, true, true, true, 10, 9, 37],
        ["six-oclock", 1, 4, 2, 3, 3, true, true, true, 6, 0, 44],
        ["numbers", 0, 1, 0, 2, 4, true, true, true, 7, 52, 18],
        ["hands-together", 1, 0, 0, 0, 0, true, true, true, 3, 16, 46],
        ["marks-only", 3, 0, 2, 0, 1, true, true, true, 1, 38, 8],
        ["no-minute-marks", 0, 0, 1, 0, 0, true, false, true, 4, 47, 9],
        ["heart-rate", 0, 4, 0, 1, 3, true, true, true, 11, 20, 52],
        ["no-seconds", 0, 0, 1, 0, 0, false, true, true, 8, 24, 0],
        ["numbers-together", 2, 0, 1, 0, 4, true, false, true, 2, 10, 38],
        ["venu-x1", 1, 4, 2, 3, 3, true, true, true, 10, 9, 37]
    ];
    private var _shot as Number = -1;
    private var _timer as Timer.Timer?;

    function initialize() {
        MinimalismFaceView.initialize();
    }

    function onShow() as Void {
        MinimalismFaceView.onShow();
        if (_timer == null) {
            var timer = new Timer.Timer();
            timer.start(method(:next), HOLD_MS, true);
            _timer = timer;
            next();
        }
    }

    function next() as Void {
        _shot = (ONLY > 0) ? ((_shot == -1) ? ONLY - 1 : SHOTS.size()) : _shot + 1;
        if (_shot >= SHOTS.size()) {
            System.println("SHOTS DONE");
            System.exit();
            // A watch face doesn't end at System.exit() (simulator, 2026-12-01)
            return;
        }
        var s = SHOTS[_shot] as Array;
        Settings.fields = [s[1], s[2], s[3], s[4]] as Array<Settings.Field>;
        Settings.dial = s[5] as Settings.Dial;
        Settings.secondsHand = s[6] as Boolean;
        Settings.minuteMarks = s[7] as Boolean;
        Settings.flashlight = s[8] as Boolean;
        Settings.smoothSeconds = false;
        harnessTime = [s[9], s[10], s[11]] as Array<Number>;
        onExitSleep();
        WatchUi.requestUpdate();
        System.println("SHOT " + (_shot + 1) + " " + s[0]);
    }
}
