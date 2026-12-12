import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

class MinimalismFaceView extends WatchUi.WatchFace {

    // How often the face redraws while the seconds hand sweeps, in milliseconds
    private const SWEEP_INTERVAL_MS = 50;

    // True while the watch is in high-power mode (about 10 seconds after a wrist gesture).
    // While asleep, onUpdate() is only called once a minute.
    private var _isAwake as Boolean = true;

    // True when the watch's own mechanical hands point at the time (Instinct Crossover
    // AMOLED). The face then leaves the hour and minute hands to them.
    private var _physicalHandsShowTime as Boolean = false;

    // True on rectangular screens (Venu Sq, Venu Sq 2, Venu X1), where the dial follows the screen's shape
    private var _rectangular as Boolean = false;

    // Redraws the face between the system's once-a-second updates. Watch faces only get timers
    // in high-power mode, so it runs while awake, with the seconds hand on and set to sweep.
    private var _sweepTimer as Timer.Timer? = null;

    // The clock only gives whole seconds, so the hand's position within a second comes from the
    // system timer: the second last drawn, and the timer's value when that second was first seen.
    private var _lastSecond as Number = -1;
    private var _secondStartedAt as Number = 0;

    // The step count and heart rate as they show, read at most once a second as the face can redraw
    // much more often, and the time of that reading
    private var _stepsText as String = "--";
    private var _heartRateText as String = "--";
    private var _readingsTime as Number = 0;

    // The heart's outline and where it was worked out for. It only changes when the heart moves, and
    // working it out takes more than drawing it, which the face can do about 20 times a second.
    private var _heartOutline as Array<Graphics.Point2D>? = null;
    private var _heartLeft as Number = 0;
    private var _heartTop as Number = 0;

    // Where the hour numbers go, worked out once as they never move and the face can redraw about 20
    // times a second
    private var _hourNumbers as Array<[Number, Number, String]>? = null;

    // Pro: the minute marks' lines, each [x1, y1, x2, y2, minute], worked out once for the Dial choice
    // they were made for, as the marks next to the numbers depend on it
    (:pro) private var _minuteMarks as Array<[Float, Float, Float, Float, Number]>? = null;
    (:pro) private var _minuteMarksDial as Number = -1;

    function initialize() {
        WatchFace.initialize();
        _rectangular = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_RECTANGLE;
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        // No static layout required; we draw directly in onUpdate.
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
        _physicalHandsShowTime = usePhysicalHands();
        // Pick up changes made in the face's settings menu on the watch
        Settings.load();
        // The face can start awake, without an onExitSleep() call. But _isAwake is only a guess until
        // the first sleep event, and starting a timer in low power crashes the face, so check first.
        if (_isAwake && watchConfirmsAwake()) {
            startSweep();
        }
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Smooth edges where the watch supports it (older ones like the Approach S62 don't)
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        updateLock();
        dc.setColor(Graphics.COLOR_WHITE, backgroundColor());
        dc.clear();

        var clockTime = System.getClockTime();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var radius = (w < h ? w : h) / 2 - 6;

        // Hand angles in degrees: 90 is 12 o'clock, decreasing clockwise
        var hourAngleDeg = 90 - ((clockTime.hour % 12) * 30 + clockTime.min * 0.5);
        var minuteAngleDeg = 90 - (clockTime.min * 6 + clockTime.sec * 0.1);

        // Always-on mode on AMOLED screens (and the Venu Sq's LCD) has burn-in rules, so draw the
        // reduced face instead (with mechanical hands telling the time, the screen can stay dark).
        // MIP screens have no such rules and keep the full face, without the seconds hand.
        if (!_isAwake && needsBurnInProtection()) {
            if (!_physicalHandsShowTime) {
                drawAlwaysOn(dc, cx, cy, radius, hourAngleDeg, minuteAngleDeg, clockTime.min);
            }
            return;
        }

        drawDial(dc, cx, cy, radius);
        drawMinuteMarks(dc, cx, cy, radius, hourAngleDeg, minuteAngleDeg);
        hideOutsideBeams(dc, cx, cy, hourAngleDeg, minuteAngleDeg);
        drawFields(dc, cx, cy, radius);

        // Hour and minute hands, unless the watch's mechanical hands already show them
        if (!_physicalHandsShowTime) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

            // Hour hand
            dc.setPenWidth(4);
            drawRadialLine(dc, cx, cy, hourAngleDeg, 0, radius * 0.5);

            // Minute hand
            dc.setPenWidth(3);
            drawRadialLine(dc, cx, cy, minuteAngleDeg, 0, radius * 0.75);
        }

        // Seconds hand only while awake (asleep it would sit frozen between once-a-minute updates)
        // and when the Seconds hand setting is on. Red, with a short tail behind the centre like
        // on a classic watch.
        var showSeconds = _isAwake && Settings.secondsHand;
        if (showSeconds) {
            var seconds = (_sweepTimer != null) ? sweepSeconds(clockTime.sec) : clockTime.sec;
            var secondAngleDeg = 90 - seconds * 6;
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            drawRadialLine(dc, cx, cy, secondAngleDeg, 0, radius * 0.88);
            drawRadialLine(dc, cx, cy, secondAngleDeg + 180, 0, radius * 0.15);
        }

        // center cap, with a red dot on top while the seconds hand is showing
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 6);
        if (showSeconds) {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(cx, cy, 3);
        }
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
        stopSweep();
    }

    // The user has just looked at their watch: back to the full face, updated every second.
    function onExitSleep() as Void {
        _isAwake = true;
        startSweep();
        WatchUi.requestUpdate();
    }

    // The watch is entering low-power mode. Redraw right away so the always-on
    // face replaces the bright one immediately, not at the next minute.
    function onEnterSleep() as Void {
        _isAwake = false;
        stopSweep();
        WatchUi.requestUpdate();
    }

    // Called by the sweep timer
    function onSweepTick() as Void {
        WatchUi.requestUpdate();
    }

    // True if the watch says it's in high-power mode. The Venu, Venu Mercedes-Benz and D2 Air can't
    // say, so on them the sweep only starts from onExitSleep(), at the next wrist raise.
    private function watchConfirmsAwake() as Boolean {
        if ((System has :getDisplayMode) && (System has :DISPLAY_MODE_HIGH_POWER)) {
            return System.getDisplayMode() == System.DISPLAY_MODE_HIGH_POWER;
        }
        return false;
    }

    private function startSweep() as Void {
        if (_sweepTimer == null && Settings.secondsHand && Settings.smoothSeconds) {
            // Forget the last second, so a stale start time isn't used for this one
            _lastSecond = -1;
            var timer = new Timer.Timer();
            timer.start(method(:onSweepTick), SWEEP_INTERVAL_MS, true);
            _sweepTimer = timer;
        }
    }

    private function stopSweep() as Void {
        var timer = _sweepTimer;
        if (timer != null) {
            timer.stop();
            _sweepTimer = null;
        }
    }

    // The current second with its fraction, e.g. 12.4. Held just short of the next second, so the
    // hand never runs ahead of the clock and jumps back.
    private function sweepSeconds(second as Number) as Float {
        var now = System.getTimer();
        if (second != _lastSecond) {
            _lastSecond = second;
            _secondStartedAt = now;
        }
        var fraction = (now - _secondStartedAt) / 1000.0;
        return second + (fraction < 0.99 ? fraction : 0.99);
    }

    // Outer ring and a mark for every hour, or only the marks, or the marks with the numbers 12, 3, 6
    // and 9 replacing theirs, or all twelve numbers, or nothing, as the Dial setting says. On
    // rectangular screens the ring follows the screen's own rounded-rectangle shape, 6 px in from the
    // edge, and the marks and numbers run along it.
    private function drawDial(dc as Dc, cx as Number, cy as Number, radius as Number) as Void {
        var dial = Settings.dial;
        if (dial == Settings.DIAL_NONE) {
            return;
        }
        var outline = (dial == Settings.DIAL_OUTLINE_AND_MARKS);
        var marks = (dial != Settings.DIAL_NUMBERS_ONLY);
        var numbers = (dial == Settings.DIAL_MARKS_AND_NUMBERS || dial == Settings.DIAL_NUMBERS_ONLY);
        dc.setPenWidth(2);

        if (_rectangular) {
            var w = dc.getWidth();
            var h = dc.getHeight();
            var corner = screenCornerRadius(w, h) - 6;
            if (outline) {
                dc.drawRoundedRectangle(6, 6, w - 12, h - 12, corner);
            }

            // Each mark ends just inside the outline, where its hour's direction meets it
            var gap = radius * 0.03;
            var reachX = cx - 6 - gap;
            var reachY = cy - 6 - gap;
            dc.setPenWidth(3);
            for (var i = 0; i < 12; i += 1) {
                if (marks && (!numbers || i % 3 != 0)) {
                    var edge = distanceToRoundedRect(i * 30, reachX, reachY, corner - gap);
                    drawRadialLine(dc, cx, cy, i * 30, edge - radius * 0.07, edge);
                }
            }
            if (numbers) {
                drawHourNumbers(dc, cx, cy, reachX, reachY, marks ? 3 : 1);
            }
            return;
        }

        if (outline) {
            dc.drawCircle(cx, cy, radius);
        }

        // Hour marks just inside the ring. Counting from 3 o'clock, every third one is where a number goes.
        dc.setPenWidth(3);
        for (var i = 0; i < 12; i += 1) {
            if (marks && (!numbers || i % 3 != 0)) {
                drawRadialLine(dc, cx, cy, i * 30, radius * 0.90, radius * 0.97);
            }
        }
        if (numbers) {
            drawHourNumbers(dc, cx, cy, radius * 0.97, radius * 0.97, marks ? 3 : 1);
        }
    }

    // Pro: small marks for the minutes between the hour marks, if the Minute marks setting is on. A
    // mark that would touch a number is left out. With the flashlight on, only marks in a beam are drawn.
    (:pro)
    private function drawMinuteMarks(dc as Dc, cx as Number, cy as Number, radius as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric) as Void {
        var dial = Settings.dial;
        if (!Settings.minuteMarks || Settings.locked || dial == Settings.DIAL_NONE) {
            return;
        }
        var lines = _minuteMarks;
        if (lines == null || _minuteMarksDial != dial) {
            lines = minuteMarkLines(dc, cx, cy, radius, dial);
            _minuteMarks = lines;
            _minuteMarksDial = dial;
        }
        var beams = Settings.flashlight && !Settings.locked;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = 0; i < lines.size(); i += 1) {
            var line = lines[i];
            if (!beams || inBeam(line[4], hourAngleDeg) || inBeam(line[4], minuteAngleDeg)) {
                dc.drawLine(line[0], line[1], line[2], line[3]);
            }
        }
    }

    (:lite)
    private function drawMinuteMarks(dc as Dc, cx as Number, cy as Number, radius as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric) as Void {
    }

    // Pro: the minute marks' lines, ending where the hour marks end and half their length, or at least 4 px
    (:pro)
    private function minuteMarkLines(dc as Dc, cx as Number, cy as Number, radius as Number, dial as Settings.Dial) as Array<[Float, Float, Float, Float, Number]> {
        var length = radius * 0.035;
        if (length < 4) {
            length = 4;
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        var gap = radius * 0.03;
        var corner = screenCornerRadius(w, h) - 6 - gap;

        // The numbers showing, as boxes around their digits with 2 px to spare: [x, y, half width, half height]
        var boxes = [] as Array<[Numeric, Numeric, Numeric, Numeric]>;
        var places = _hourNumbers;
        if (places != null && (dial == Settings.DIAL_MARKS_AND_NUMBERS || dial == Settings.DIAL_NUMBERS_ONLY)) {
            var font = Graphics.FONT_TINY;
            var halfDigit = dc.getFontHeight(font) * 0.3 + 2;
            var every = (dial == Settings.DIAL_NUMBERS_ONLY) ? 1 : 3;
            for (var i = every - 1; i < places.size(); i += every) {
                var place = places[i];
                boxes.add([place[0], place[1], dc.getTextWidthInPixels(place[2], font) / 2.0 + 2, halfDigit]);
            }
        }

        var lines = [] as Array<[Float, Float, Float, Float, Number]>;
        for (var minute = 1; minute < 60; minute += 1) {
            if (minute % 5 == 0) {
                continue;
            }
            var angleDeg = 90 - minute * 6;
            var outer = _rectangular ? distanceToRoundedRect(angleDeg, cx - 6 - gap, cy - 6 - gap, corner) : radius * 0.97;
            var rad = angleDeg * Math.PI / 180.0;
            var cos = Math.cos(rad);
            var sin = Math.sin(rad);
            var line = [(cx + cos * outer).toFloat(), (cy - sin * outer).toFloat(),
                (cx + cos * (outer - length)).toFloat(), (cy - sin * (outer - length)).toFloat(), minute];
            if (!touchesBox(line, boxes)) {
                lines.add(line);
            }
        }
        return lines;
    }

    // Pro: true if either end or the middle of the line lies in one of the boxes
    (:pro)
    private function touchesBox(line as [Float, Float, Float, Float, Number], boxes as Array<[Numeric, Numeric, Numeric, Numeric]>) as Boolean {
        for (var i = 0; i < boxes.size(); i += 1) {
            var box = boxes[i];
            for (var t = 0; t <= 2; t += 1) {
                var x = line[0] + (line[2] - line[0]) * t / 2.0;
                var y = line[1] + (line[3] - line[1]) * t / 2.0;
                if ((x - box[0]).abs() <= box[2] && (y - box[1]).abs() <= box[3]) {
                    return true;
                }
            }
        }
        return false;
    }

    // Pro: the flashlight. The hour and minute hands each light the dial 4 minutes either side of
    // where they point (24 degrees, plus 1 so a mark 4 minutes away shows whole), and the rest of the
    // dial is painted over in black. The seconds hand lights nothing. This runs after the dial is drawn
    // and before the data fields and hands, so it covers only the dial. On AMOLED screens the screen
    // was cleared to BEAM_LIGHT, so what this leaves is a faint cone of light from the centre across
    // each beam.
    (:pro) private const BEAM_HALF_DEG = 25;

    // Pro: the beams' light, one faint grey. Channels that are multiples of 8 stay grey in the AMOLED
    // screens' 16-bit colour.
    (:pro) private const BEAM_LIGHT = 0x181818;

    // The colour the screen is cleared to: black, or in Pro with the flashlight on, the beams' light,
    // which hideOutsideBeams then paints black everywhere outside the beams. Only on AMOLED screens,
    // the ones with the Smooth seconds setting (common.jungle lists their sizes): MIP's 64 colours
    // would turn the grey black, and requiresBurnInProtection can't tell, as on the original Venu
    // models and the D2 Air it means low power (Garmin's AMOLED FAQ in the SDK). The always-on face
    // needs black, and _isAwake is only a guess until the first sleep event, so the watch is asked
    // too: newer ones give their display mode, the older ones that flag.
    (:pro)
    private function backgroundColor() as Graphics.ColorType {
        if (!_isAwake || !Settings.flashlight || Settings.locked || Settings.dial == Settings.DIAL_NONE || !(Rez.Strings has :SmoothSecondsTitle)) {
            return Graphics.COLOR_BLACK;
        }
        var highPower = (System has :getDisplayMode) ? watchConfirmsAwake() : !needsBurnInProtection();
        return highPower ? BEAM_LIGHT : Graphics.COLOR_BLACK;
    }

    (:lite)
    private function backgroundColor() as Graphics.ColorType {
        return Graphics.COLOR_BLACK;
    }

    (:pro)
    private function hideOutsideBeams(dc as Dc, cx as Number, cy as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric) as Void {
        if (!Settings.flashlight || Settings.locked || Settings.dial == Settings.DIAL_NONE) {
            return;
        }
        var b = BEAM_HALF_DEG;
        // Clock angles, clockwise from 12: the hour beam's, and the minute beam's from it, 0 to 360
        var a = 90 - hourAngleDeg;
        var d = (hourAngleDeg - minuteAngleDeg).toFloat();
        d = d - 360 * Math.floor(d / 360.0);

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (d < 2 * b) {
            // The minute beam overlaps the hour beam just clockwise of it: one dark sector
            fillSector(dc, cx, cy, a + d + b, a + 360 - b);
        } else if (d > 360 - 2 * b) {
            // ... or just anticlockwise of it
            fillSector(dc, cx, cy, a + b, a + d - b);
        } else {
            fillSector(dc, cx, cy, a + b, a + d - b);
            fillSector(dc, cx, cy, a + d + b, a + 360 - b);
        }
    }

    (:lite)
    private function hideOutsideBeams(dc as Dc, cx as Number, cy as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric) as Void {
    }

    // Pro: true if a minute's place on the dial is in the beam of the hand at angleDeg (90 is 12
    // o'clock, decreasing clockwise)
    (:pro)
    private function inBeam(minute as Number, angleDeg as Numeric) as Boolean {
        var d = (90 - minute * 6 - angleDeg).toFloat();
        d = d - 360 * Math.floor(d / 360.0 + 0.5);
        return d.abs() <= BEAM_HALF_DEG + 1;
    }

    // Pro: fills the sector of the screen from clock angle `from` clockwise to `to` (degrees clockwise
    // from 12), out past the screen's corners. One polygon from the centre, with a point at least
    // every 45 degrees so its straight edges stay outside the screen.
    (:pro)
    private function fillSector(dc as Dc, cx as Number, cy as Number, from as Numeric, to as Numeric) as Void {
        var span = to - from;
        if (span <= 0) {
            return;
        }
        var pieces = (span / 45.0).toNumber() + 1;
        var step = span / pieces.toFloat();
        // Half the screen's diagonal, over cos(22.5 degrees), plus a little
        var far = Math.sqrt(cx * cx + cy * cy) * 1.0824 + 4;
        var points = new [pieces + 2] as Array<Graphics.Point2D>;
        points[0] = [cx, cy];
        for (var i = 0; i <= pieces; i += 1) {
            var rad = (from + step * i) * Math.PI / 180.0;
            points[i + 1] = [cx + far * Math.sin(rad), cy - far * Math.cos(rad)];
        }
        dc.fillPolygon(points);
    }

    // Draws every hour's number, or every third one (3, 6, 9 and 12), with its outer edge as far out as
    // the marks reach: reachX to the sides, and reachY up and down
    private function drawHourNumbers(dc as Dc, cx as Number, cy as Number, reachX as Numeric, reachY as Numeric, every as Number) as Void {
        var places = _hourNumbers;
        if (places == null) {
            places = hourNumberPlaces(dc, cx, cy, reachX, reachY);
            _hourNumbers = places;
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        for (var i = every - 1; i < places.size(); i += every) {
            var place = places[i];
            dc.drawText(place[0], place[1], Graphics.FONT_TINY, place[2], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Where the numbers 1 to 12 go, each as [x, y, text]: along its hour's direction, with its outer
    // edge at the reach
    private function hourNumberPlaces(dc as Dc, cx as Number, cy as Number, reachX as Numeric, reachY as Numeric) as Array<[Number, Number, String]> {
        var font = Graphics.FONT_TINY;
        // Digits are about 60% of the font's height, in the middle of it
        var halfDigit = dc.getFontHeight(font) * 0.3;
        var places = new [12] as Array<[Number, Number, String]>;
        for (var hour = 1; hour <= 12; hour += 1) {
            var text = hour.toString();
            var halfWidth = dc.getTextWidthInPixels(text, font) / 2.0;
            var angleDeg = 90 - hour * 30;
            var rad = angleDeg * Math.PI / 180.0;
            var cos = Math.cos(rad);
            var sin = Math.sin(rad);
            var distance = _rectangular
                ? distanceToRoundedRect(angleDeg, reachX - halfWidth, reachY - halfDigit, 0)
                : reachX - cos.abs() * halfWidth - sin.abs() * halfDigit;
            places[hour - 1] = [rounded(cx + cos * distance), rounded(cy - sin * distance), text];
        }
        return places;
    }

    // The data fields in their places around the centre, as the settings have them
    private function drawFields(dc as Dc, cx as Number, cy as Number, radius as Number) as Void {
        refreshReadings();
        var distance = radius * 0.47;
        drawField(dc, Settings.fields[Settings.LOCATION_TOP], cx, cy - distance);
        drawField(dc, Settings.fields[Settings.LOCATION_RIGHT], cx + distance, cy);
        if (Settings.showCode) {
            drawLock(dc, cx, cy + distance);
        } else {
            drawField(dc, Settings.fields[Settings.LOCATION_BOTTOM], cx, cy + distance);
        }
        drawField(dc, Settings.fields[Settings.LOCATION_LEFT], cx - distance, cy);
    }

    // Pro: whether the trial is over and Pro isn't bought, and whether to show the purchase code (source-pro/Pro.mc)
    (:pro)
    private function updateLock() as Void {
        Pro.update();
    }

    (:lite)
    private function updateLock() as Void {
    }

    // Pro, locked or buying: a padlock and the purchase code in the bottom data field's place, with where to
    // enter the code below, or why there's no code yet (Pro.statusLine). The padlock pulses, dark and bright
    // red each second, while the watch is awake (a watch face updates each second then, once a minute otherwise).
    (:pro)
    private function drawLock(dc as Dc, x as Numeric, y as Numeric) as Void {
        var code = Pro.paymentCode();
        var font = Graphics.FONT_TINY;
        var fontHeight = dc.getFontHeight(font);
        var size = rounded(fontHeight * 0.62);
        // All in whole pixels around one middle column, so the shackle and keyhole sit exactly centred on the
        // body (2026-12-09: rounding each part on its own left the shackle up to a pixel off): an odd body
        // width and pen, legs as rectangles mirrored about the middle column, whose centre drawArc uses too.
        var half = rounded(size * 0.4);
        var width = half * 2 + 1;
        var lineY = y - fontHeight * 0.3;
        var left = drawTextAfterIcon(dc, x, lineY, code != null ? code : "Unlock Pro", width);

        var bright = !_isAwake || System.getClockTime().sec % 2 == 0;
        dc.setColor(bright ? Graphics.COLOR_RED : 0xAA0000, Graphics.COLOR_TRANSPARENT);
        var middle = left + half;
        var top = rounded(lineY - size / 2.0);
        var pen = rounded(size * 0.12) | 1;
        var penHalf = pen / 2;
        var radius = rounded(width * 0.3);
        var arcY = top + radius + penHalf;
        var bodyTop = arcY + rounded(size * 0.12);
        var bodyHeight = top + size - bodyTop;
        dc.setPenWidth(pen);
        dc.drawArc(middle, arcY, radius, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.fillRectangle(middle - radius - penHalf, arcY, pen, bodyTop - arcY + 1);
        dc.fillRectangle(middle + radius - penHalf, arcY, pen, bodyTop - arcY + 1);
        dc.fillRoundedRectangle(left, bodyTop, width, bodyHeight, 2);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        var hole = size < 20 ? 1 : 2;
        var holeY = bodyTop + rounded(bodyHeight * 0.4);
        dc.fillCircle(middle, holeY, hole);
        dc.fillRectangle(middle - hole / 2, holeY, (hole / 2) * 2 + 1, rounded(bodyHeight * 0.3));

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, lineY + fontHeight * 0.8, Graphics.FONT_XTINY, Pro.statusLine(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    (:lite)
    private function drawLock(dc as Dc, x as Numeric, y as Numeric) as Void {
    }

    // One data field, centred on (x, y)
    private function drawField(dc as Dc, field as Settings.Field, x as Numeric, y as Numeric) as Void {
        if (field == Settings.FIELD_DATE) {
            drawDate(dc, x, y);
        } else if (field == Settings.FIELD_BATTERY) {
            drawBattery(dc, x, y);
        } else if (field == Settings.FIELD_STEPS) {
            drawSteps(dc, x, y);
        } else if (field == Settings.FIELD_HEART_RATE) {
            drawHeartRate(dc, x, y);
        }
    }

    // Reads the step count and heart rate if they are showing and haven't been read this second
    private function refreshReadings() as Void {
        var now = Time.now().value();
        if (now != _readingsTime) {
            _readingsTime = now;
            if (Settings.fields.indexOf(Settings.FIELD_STEPS) != -1) {
                _stepsText = stepsText(ActivityMonitor.getInfo().steps);
            }
            if (Settings.fields.indexOf(Settings.FIELD_HEART_RATE) != -1) {
                var heartRate = readHeartRate();
                _heartRateText = (heartRate != null) ? heartRate.toString() : "--";
            }
        }
    }

    // The step count as it shows: the number up to 999, then in whole thousands, rounded down, e.g. "1K",
    // "6K", "12K". "--" if there is no reading.
    private function stepsText(steps as Number?) as String {
        if (steps == null) {
            return "--";
        }
        if (steps < 1000) {
            return steps.toString();
        }
        return (steps / 1000).toString() + "K";
    }

    // The current heart rate, or else the newest one in the last 10 minutes of the watch's history.
    // Null if there is neither, for example when the watch has been off the wrist for a while.
    private function readHeartRate() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var history = ActivityMonitor.getHeartRateHistory(new Time.Duration(600), true);
            var sample = history.next();
            while (sample != null) {
                if (sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    return sample.heartRate;
                }
                sample = history.next();
            }
        }
        return null;
    }

    // Weekday and day of the month, e.g. "Thu 23"
    private function drawDate(dc as Dc, x as Numeric, y as Numeric) as Void {
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateStr = Lang.format("$1$ $2$", [info.day_of_week, info.day]);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_TINY, dateStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Battery level: a horizontal battery outline with the charge inside it, e.g. "22", centred
    // on (x, y). The battery is sized to fit "100" in the small font, and the number turns red
    // at 10% or less.
    private function drawBattery(dc as Dc, x as Numeric, y as Numeric) as Void {
        var font = Graphics.FONT_XTINY;
        var level = (System.getSystemStats().battery + 0.5).toNumber();
        var text = level.toString();

        // Body just taller than the digits and at least twice as wide, with a terminal on the right
        var line = 2;
        var pad = 1;
        var digitHeight = dc.getFontHeight(font) * 0.6;
        var h = (digitHeight + 2 * (line + pad) + 2.5).toNumber();
        var w = dc.getTextWidthInPixels("100", font) + 2 * (line + pad) + 4;
        if (w < 2 * h) {
            w = 2 * h;
        }
        var nubWidth = (h / 6 > 2) ? h / 6 : 2;
        var nubHeight = h / 2;

        var left = (x - (w + nubWidth) / 2.0 + 0.5).toNumber();
        var top = (y - h / 2.0 + 0.5).toNumber();

        // Outline drawn as a filled body without its inside (fillBatteryOutline), so it is the same on
        // every watch
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left + w, top + (h - nubHeight) / 2, nubWidth, nubHeight);
        fillBatteryOutline(dc, left, top, w, h, line);

        dc.setColor(level <= 10 ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + w / 2, top + h / 2, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The battery's body as an outline `line` px wide, in the current colour. Lite fills the body and
    // clears its inside to black.
    (:lite)
    private function fillBatteryOutline(dc as Dc, left as Number, top as Number, w as Number, h as Number, line as Number) as Void {
        dc.fillRoundedRectangle(left, top, w, h, line + 1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left + line, top + line, w - 2 * line, h - 2 * line);
    }

    // Pro leaves the inside alone, so the flashlight's light shows through it: it fills the same body
    // four times, each time clipped to one side of the outline.
    (:pro)
    private function fillBatteryOutline(dc as Dc, left as Number, top as Number, w as Number, h as Number, line as Number) as Void {
        dc.setClip(left, top, w, line);
        dc.fillRoundedRectangle(left, top, w, h, line + 1);
        dc.setClip(left, top + h - line, w, line);
        dc.fillRoundedRectangle(left, top, w, h, line + 1);
        dc.setClip(left, top + line, line, h - 2 * line);
        dc.fillRoundedRectangle(left, top, w, h, line + 1);
        dc.setClip(left + w - line, top + line, line, h - 2 * line);
        dc.fillRoundedRectangle(left, top, w, h, line + 1);
        dc.clearClip();
    }

    // Step count: two footprints and the count, e.g. "6K", centred on (x, y). The left foot is
    // ahead of the right one, and each is an elongated sole with a smaller heel below it.
    private function drawSteps(dc as Dc, x as Numeric, y as Numeric) as Void {
        var height = rounded(dc.getFontHeight(Graphics.FONT_TINY) * 0.8);
        var width = rounded(height * 0.82);
        var left = drawTextAfterIcon(dc, x, y, _stepsText, width);
        var top = (y - height / 2.0 + 0.5).toNumber();

        var footHeight = rounded(height * 0.8);
        var behind = height - footHeight;
        var soleWidth = rounded(height * 0.17);
        var soleHeight = rounded(footHeight * 0.31);
        var heelWidth = rounded(height * 0.12);
        var heelHeight = rounded(footHeight * 0.13);
        var heelY = footHeight - heelHeight - 1;
        var heelIn = rounded(height * 0.03);
        var leftFoot = left + soleWidth;
        var rightFoot = left + width - soleWidth - 1;

        dc.fillEllipse(leftFoot, top + soleHeight, soleWidth, soleHeight);
        dc.fillEllipse(leftFoot + heelIn, top + heelY, heelWidth, heelHeight);
        dc.fillEllipse(rightFoot, top + behind + soleHeight, soleWidth, soleHeight);
        dc.fillEllipse(rightFoot - heelIn, top + behind + heelY, heelWidth, heelHeight);
    }

    // Heart rate: a heart and the number, e.g. "62", centred on (x, y)
    private function drawHeartRate(dc as Dc, x as Numeric, y as Numeric) as Void {
        var size = rounded(dc.getFontHeight(Graphics.FONT_TINY) * 0.65);
        var halfWidth = rounded(size * 0.558);
        var left = drawTextAfterIcon(dc, x, y, _heartRateText, 2 * halfWidth);
        var top = (y - size / 2.0 + 0.5).toNumber();

        var outline = _heartOutline;
        if (outline == null || left != _heartLeft || top != _heartTop) {
            outline = heartOutline(left + halfWidth, top, size);
            _heartOutline = outline;
            _heartLeft = left;
            _heartTop = top;
        }
        dc.fillPolygon(outline);
    }

    // The heart as one outline, as separate shapes don't line up exactly where they join: from the
    // point up and round the left lobe to the dip in the middle, then the same on the right in reverse.
    private function heartOutline(middle as Number, top as Number, size as Number) as Array<Graphics.Point2D> {
        var r = size * 0.28;
        var steps = 12;
        var outline = new [2 * steps + 2] as Array<Graphics.Point2D>;
        outline[0] = [middle, top + size];
        for (var i = 0; i <= steps; i += 1) {
            // Round a lobe's circle, in degrees with y running down: 137.5 is where the straight side
            // from the point meets the circle, and 360 is the dip
            var angle = (137.5 + 222.5 * i / steps) * Math.PI / 180;
            var sideways = rounded(r - r * Math.cos(angle));
            var down = rounded(r + r * Math.sin(angle));
            outline[1 + i] = [middle - sideways, top + down];
            outline[2 * steps + 1 - i] = [middle + sideways, top + down];
        }
        return outline;
    }

    // Draws a reading, leaving room before it for an icon of the given width, so that together they
    // are centred on (x, y). Returns where the icon goes, with the colour already set for it.
    private function drawTextAfterIcon(dc as Dc, x as Numeric, y as Numeric, text as String, iconWidth as Number) as Number {
        var font = Graphics.FONT_TINY;
        var gap = rounded(dc.getFontHeight(font) * 0.15);
        var left = (x - (iconWidth + gap + dc.getTextWidthInPixels(text, font)) / 2.0 + 0.5).toNumber();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + iconWidth + gap, y, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        return left;
    }

    private function rounded(value as Numeric) as Number {
        return (value + 0.5).toNumber();
    }

    // Always-on face for AMOLED screens and the Venu Sq. Garmin requires it to stay under
    // 10% of the screen's brightness and recommends avoiding pixels that stay lit, so this
    // draws only thin grey hour and minute hands that start away from the pivot, and moves
    // them to a different spot (within 2 px) every minute.
    private function drawAlwaysOn(dc as Dc, cx as Number, cy as Number, radius as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric, minute as Number) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);

        // The first always-on watches (Venu, D2 Air, Venu Sq) are stricter. They are the ones
        // without System.getDisplayMode, which came with the Venu 2's brightness rule.
        if (!(System has :getDisplayMode)) {
            drawStrictAlwaysOn(dc, cx, cy, radius, hourAngleDeg, minuteAngleDeg, minute);
            return;
        }

        var shift = minute % 9;
        var x = cx + (shift % 3 - 1) * 2;
        var y = cy + (shift / 3 - 1) * 2;

        dc.setPenWidth(3);
        drawRadialLine(dc, x, y, hourAngleDeg, 10, radius * 0.5);
        dc.setPenWidth(2);
        drawRadialLine(dc, x, y, minuteAngleDeg, 10, radius * 0.75);
    }

    // Always-on hands for the first always-on watches, which turn the screen off if any pixel
    // stays lit for more than 3 minutes. Every minute both hands move 3 px to the other side of
    // their line, so their pixels go dark the next minute. They start 24 px out, because nearer
    // the pivot they move too little. And the minute hand leaves out the part that runs within
    // 12 px of the hour hand, so it can't relight the hour hand's pixels in the minute between.
    // Simulated minute by minute over 12 hours, no pixel stays lit for more than 3 minutes.
    private function drawStrictAlwaysOn(dc as Dc, cx as Number, cy as Number, radius as Number, hourAngleDeg as Numeric, minuteAngleDeg as Numeric, minute as Number) as Void {
        var side = (minute % 2 == 0) ? -3 : 3;

        // Where the minute hand starts: 24 px out, or further while it lies close to the hour hand
        // (12 px from the hour hand's line, or just past its tip when the hands are nearly in line)
        var minuteInner = 24.0;
        var between = (hourAngleDeg - minuteAngleDeg) * Math.PI / 180.0;
        var spread = Math.sin(between).abs();
        if (Math.cos(between) > 0 && spread * minuteInner < 12) {
            var pastHourHand = radius * 0.5 + 4;
            minuteInner = (spread * pastHourHand > 12) ? 12 / spread : pastHourHand;
        }

        dc.setPenWidth(3);
        drawRadialLineToSide(dc, cx, cy, hourAngleDeg, side, 24, radius * 0.5);
        dc.setPenWidth(2);
        drawRadialLineToSide(dc, cx, cy, minuteAngleDeg, side, minuteInner, radius * 0.75);
    }

    // Draws a line along angleDeg (hands, hour marks), from `inner` to `outer` pixels out from the centre
    private function drawRadialLine(dc as Dc, cx as Numeric, cy as Numeric, angleDeg as Numeric, inner as Numeric, outer as Numeric) as Void {
        var rad = angleDeg * Math.PI / 180.0;
        var cos = Math.cos(rad);
        var sin = Math.sin(rad);
        dc.drawLine(cx + cos * inner, cy - sin * inner, cx + cos * outer, cy - sin * outer);
    }

    // drawRadialLine moved `side` px sideways: to the right of the line's direction, or to the left when negative
    private function drawRadialLineToSide(dc as Dc, cx as Numeric, cy as Numeric, angleDeg as Numeric, side as Numeric, inner as Numeric, outer as Numeric) as Void {
        var rad = angleDeg * Math.PI / 180.0;
        drawRadialLine(dc, cx + side * Math.sin(rad), cy + side * Math.cos(rad), angleDeg, inner, outer);
    }

    // Corner radius of the rectangular screens, measured from Garmin's device images:
    // Venu X1 (448x486) about 68 px; Venu Sq 2 and Sq 2 Music (320x360), and Venu Sq and Sq Music
    // (240x240), about 10 px
    private function screenCornerRadius(w as Number, h as Number) as Number {
        return (w == 448 && h == 486) ? 68 : 10;
    }

    // Distance from the centre to the edge of a centred rounded rectangle (half-width hw,
    // half-height hh, corner radius r) along angleDeg (90 is 12 o'clock, decreasing clockwise)
    private function distanceToRoundedRect(angleDeg as Numeric, hw as Numeric, hh as Numeric, r as Numeric) as Numeric {
        var rad = angleDeg * Math.PI / 180.0;
        var ux = Math.cos(rad).abs();
        var uy = Math.sin(rad).abs();

        // Where the direction meets the straight edges: whichever edge it reaches first
        var t = (ux * hh > uy * hw) ? hw / ux : hh / uy;

        // If that point lies on a rounded corner, meet the corner's circle instead
        if (r > 0 && ux * t > hw - r && uy * t > hh - r) {
            var ccx = hw - r;
            var ccy = hh - r;
            var b = ux * ccx + uy * ccy;
            t = b + Math.sqrt(b * b - (ccx * ccx + ccy * ccy - r * r));
        }
        return t;
    }

    // On a watch with mechanical hands over the screen, asks the system to point them at the
    // current time (left alone they are reported to rest flat at 9 and 3 o'clock under a
    // Connect IQ face). Returns true only if that worked; otherwise the face draws its own hands.
    private function usePhysicalHands() as Boolean {
        // Both checks are needed: the compiler rejects the clock state on watches whose software
        // predates it (Approach S62, vívoactive 3 models) unless the code checks for it first
        if ((WatchUi.View has :setClockHandPosition) && (WatchUi has :ANALOG_CLOCK_STATE_SYSTEM_TIME)) {
            try {
                return setClockHandPosition({:clockState => WatchUi.ANALOG_CLOCK_STATE_SYSTEM_TIME});
            } catch (e instanceof Lang.Exception) {
                // Some watch software has refused this request; draw our own hands instead
            }
        }
        return false;
    }

    // True on screens that need the always-on burn-in rules (AMOLED, and the Venu Sq's LCD)
    private function needsBurnInProtection() as Boolean {
        var settings = System.getDeviceSettings();
        return (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
    }

}
