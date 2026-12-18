import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pixel offsets cycled once a minute so no pixel stays lit in the same place (AMOLED burn-in).
const SHIFTS = [[0, 0], [4, 0], [4, 4], [0, 4], [-4, 4], [-4, 0], [-4, -4], [0, -4], [4, -4]];

// Match screen: Them in the top half, Us in the bottom half.
class MatchView extends WatchUi.View {
    private var _m as MatchScore;
    private var _timer as Timer.Timer?;
    private var _shift as Number = 0;
    private var _bigFont as Graphics.FontType?;
    private var _dimFont as Graphics.FontType?;

    function initialize(m as MatchScore) {
        View.initialize();
        _m = m;
    }

    function onLayout(dc as Dc) as Void {
        _bigFont = Fonts.vector("RobotoCondensedBold", 104, Graphics.FONT_NUMBER_HOT);
        _dimFont = Fonts.vector("RobotoCondensedRegular", 92, Graphics.FONT_NUMBER_MEDIUM);
    }

    function onShow() as Void {
        var t = new Timer.Timer();
        t.start(method(:onShiftTimer), 60000, true);
        _timer = t;
    }

    function onHide() as Void {
        var t = _timer;
        if (t != null) {
            t.stop();
        }
        _timer = null;
    }

    function onShiftTimer() as Void {
        _shift = (_shift + 1) % SHIFTS.size();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var off = SHIFTS[_shift] as Array<Number>;
        var cx = dc.getWidth() / 2 + off[0];
        var cy = dc.getHeight() / 2 + off[1];
        if (isLowPower()) {
            drawDim(dc, cx, cy);
        } else {
            drawFull(dc, cx, cy);
        }
    }

    private function isLowPower() as Boolean {
        if (System has :getDisplayMode) {
            return System.getDisplayMode() == System.DISPLAY_MODE_LOW_POWER;
        }
        return false;
    }

    private function drawFull(dc as Dc, cx as Number, cy as Number) as Void {
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // Them (top)
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - h * 42 / 100, Graphics.FONT_XTINY, "THEM", vc);
        dc.drawText(cx, cy - h * 32 / 100, Graphics.FONT_TINY, infoLine(THEM), vc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - h * 16 / 100, pointsFont(THEM, _bigFont), _m.pointLabel(THEM), vc);

        // Us (bottom)
        dc.drawText(cx, cy + h * 16 / 100, pointsFont(US, _bigFont), _m.pointLabel(US), vc);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + h * 32 / 100, Graphics.FONT_TINY, infoLine(US), vc);
        dc.drawText(cx, cy + h * 42 / 100, Graphics.FONT_XTINY, "US", vc);

        drawDivider(dc, cx, cy);
    }

    // Middle line: completed sets and GP / TB / STB.
    private function drawDivider(dc as Dc, cx as Number, cy as Number) as Void {
        var text = _m.setsSummary();
        var status = _m.statusLabel();
        if (status.length() > 0) {
            text = (text.length() > 0) ? text + " | " + status : status;
        }
        var w = dc.getWidth();
        var margin = w * 8 / 100;
        var half = 0;
        if (text.length() > 0) {
            half = dc.getTextWidthInPixels(text, Graphics.FONT_XTINY) / 2 + 8;
            dc.setColor((status.length() > 0) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        if (cx - half > margin) {
            dc.drawLine(margin, cy, cx - half, cy);
            dc.drawLine(cx + half, cy, w - margin, cy);
        }
    }

    // Always-on dimmed screen: points and games only, thin font, very few lit pixels.
    private function drawDim(dc as Dc, cx as Number, cy as Number) as Void {
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - h * 17 / 100, pointsFont(THEM, _dimFont), _m.pointLabel(THEM), vc);
        dc.drawText(cx, cy + h * 17 / 100, pointsFont(US, _dimFont), _m.pointLabel(US), vc);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - h * 36 / 100, Graphics.FONT_XTINY, gamesText(THEM), vc);
        dc.drawText(cx, cy + h * 36 / 100, Graphics.FONT_XTINY, gamesText(US), vc);
        var status = _m.statusLabel();
        if (status.length() > 0) {
            dc.drawText(cx, cy, Graphics.FONT_XTINY, status, vc);
        }
    }

    private function infoLine(side as Number) as String {
        if (_m.mode() == MODE_STB) {
            return "sets " + _m.sets(side);
        }
        return "sets " + _m.sets(side) + "   games " + _m.games(side);
    }

    private function gamesText(side as Number) as String {
        if (_m.mode() == MODE_STB) {
            return "sets " + _m.sets(side);
        }
        return "games " + _m.games(side);
    }

    // "AD" needs letters; number-only system fonts may lack them, so fall back to a text font.
    private function pointsFont(side as Number, font as Graphics.FontType?) as Graphics.FontType {
        if (font != null && font instanceof Graphics.VectorFont) {
            return font;
        }
        if (_m.pointLabel(side).equals("AD")) {
            return Graphics.FONT_LARGE;
        }
        return (font != null) ? font : Graphics.FONT_NUMBER_HOT;
    }
}

// Scoring input. Physical keys are handled in onKey (not onNextPage / onPreviousPage),
// so swipes can never add points.
class MatchDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var key = evt.getKey();
        var app = getApp();
        if (key == WatchUi.KEY_UP) {
            app.scorePoint(THEM);
        } else if (key == WatchUi.KEY_DOWN) {
            app.scorePoint(US);
        } else if (key == WatchUi.KEY_ESC) {
            app.undoPoint();
        } else if (key == WatchUi.KEY_ENTER) {
            app.openPauseMenu();
        }
        return true; // everything else (MENU, hold UP, ...) is ignored
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var y = evt.getCoordinates()[1];
        var h = System.getDeviceSettings().screenHeight;
        getApp().scorePoint(y < h / 2 ? THEM : US);
        return true;
    }

    // Swallow everything else so nothing scores or exits by accident.
    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean { return true; }
    function onFlick(evt as WatchUi.FlickEvent) as Boolean { return true; }
    function onDrag(evt as WatchUi.DragEvent) as Boolean { return true; }
    function onHold(evt as WatchUi.ClickEvent) as Boolean { return true; }
    function onRelease(evt as WatchUi.ClickEvent) as Boolean { return true; }
    function onBack() as Boolean { return true; }
    function onMenu() as Boolean { return true; }
    function onSelect() as Boolean { return true; }
    function onNextPage() as Boolean { return true; }
    function onPreviousPage() as Boolean { return true; }
}
