import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Shows the face in each look for the store screenshots, one after another, at 10:09:22 with
// made-up readings (run.sh puts them into a copy of the sources). A watch face gets no button
// presses, so a timer moves on every HOLD_MS and logs "SHOT <n> <name>" when a look is ready.
// Only module variables change: nothing is written to the face's stored settings.

const HOLD_MS = 40000;

// Stands in for System.getClockTime() in the copy of the view
class HarnessClock {
    var hour as Number = 10;
    var min as Number = 9;
    var sec as Number = 22;
}

function harnessClockTime() as HarnessClock {
    return new HarnessClock();
}

class ScreenshotHarnessApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        Settings.load();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new HarnessView()];
    }
}

class HarnessView extends MinimalismFaceView {
    // [name, top, right, bottom, left, dial, seconds hand, asleep]
    private const SHOTS = [
        ["classic", 0, 0, 1, 0, 0, true, false],
        ["four-fields", 1, 4, 2, 3, 3, true, false],
        ["numbers", 0, 1, 0, 2, 4, true, false],
        ["marks-steps", 3, 0, 1, 0, 1, false, false],
        ["bare", 0, 0, 0, 0, 2, true, false],
        ["always-on", 0, 0, 1, 0, 0, true, true]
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
        _shot += 1;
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
        Settings.smoothSeconds = false;
        if (s[7] as Boolean) {
            onEnterSleep();
        } else {
            onExitSleep();
        }
        WatchUi.requestUpdate();
        System.println("SHOT " + (_shot + 1) + " " + s[0]);
    }
}
