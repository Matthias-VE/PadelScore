import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pixel offsets cycled once a minute so no pixel stays lit in the same place (AMOLED burn-in).
const SHIFTS = [[0, 0], [4, 0], [4, 4], [0, 4], [-4, 4], [-4, 0], [-4, -4], [0, -4], [4, -4]];

// Match screen: Them on top, Us below; each row shows games, then the current game score,
// then the serve marker for the serving side.
//            6-4  3-6          finished sets
//   THEM
//    4   |   30   ● R          games | points | serve (court side)
//  ──────── GP ────────        status: GP / TB / STB
//    3   |   15
//    US
class MatchView extends WatchUi.View {
    private var _m as MatchScore;
    private var _timer as Timer.Timer?;
    private var _shift as Number = 0;
    private var _bigFont as Graphics.FontType?;
    private var _dimFont as Graphics.FontType?;
    private var _gamesFont as Graphics.FontType?;

    function initialize(m as MatchScore) {
        View.initialize();
        _m = m;
    }

    function onLayout(dc as Dc) as Void {
        _bigFont = Fonts.vector("RobotoCondensedBold", 92, Graphics.FONT_NUMBER_HOT);
        _dimFont = Fonts.vector("RobotoCondensedRegular", 84, Graphics.FONT_NUMBER_MEDIUM);
        _gamesFont = Fonts.vector("RobotoCondensedRegular", 56, Graphics.FONT_LARGE);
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
        drawScore(dc, cx, cy, isLowPower());
    }

    private function isLowPower() as Boolean {
        if (System has :getDisplayMode) {
            return System.getDisplayMode() == System.DISPLAY_MODE_LOW_POWER;
        }
        return false;
    }

    // Full view, or the dimmed always-on view (no sets line or labels, greys only, thin font).
    private function drawScore(dc as Dc, cx as Number, cy as Number, dim as Boolean) as Void {
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var rowThem = cy - h * 18 / 100;
        var rowUs = cy + h * 18 / 100;

        if (!dim) {
            // Finished sets, or the serve prompt at the start
            if (_m.needsServer()) {
                dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
                dc.drawText(cx, cy - h * 39 / 100, Graphics.FONT_XTINY, "Who serves first?", vc);
            } else {
                dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.drawText(cx, cy - h * 39 / 100, Graphics.FONT_XTINY, _m.setsSummary(), vc);
            }
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - h * 26 / 100, rowThem - h * 13 / 100, Graphics.FONT_XTINY, "THEM", vc);
            dc.drawText(cx - h * 26 / 100, rowUs + h * 13 / 100, Graphics.FONT_XTINY, "US", vc);
        }

        drawRow(dc, cx, rowThem, THEM, dim);
        drawRow(dc, cx, rowUs, US, dim);
        drawMiddle(dc, cx, cy, dim);
    }

    // games | points  (serve marker)
    private function drawRow(dc as Dc, cx as Number, y as Number, side as Number, dim as Boolean) as Void {
        var w = dc.getWidth();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var gamesX = cx - w * 26 / 100;
        var pointsX = cx + w * 6 / 100;
        var stb = _m.mode() == MODE_STB;
        var games = stb ? _m.sets(side) : _m.games(side); // sets during a super tiebreak

        dc.setColor(dim ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(gamesX, y, _gamesFont != null ? _gamesFont : Graphics.FONT_LARGE, games.toString(), vc);

        if (!dim) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawLine(cx - w * 15 / 100, y - w * 8 / 100, cx - w * 15 / 100, y + w * 8 / 100);
        }

        dc.setColor(dim ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(pointsX, y, pointsFont(side, dim ? _dimFont : _bigFont), _m.pointLabel(side), vc);

        if (_m.server() == side) {
            drawServeMarker(dc, cx + w * 32 / 100, y, dim ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_YELLOW);
        }
    }

    // Divider line with GP / TB / STB (and SETS during a super tiebreak) in the middle.
    private function drawMiddle(dc as Dc, cx as Number, cy as Number, dim as Boolean) as Void {
        var w = dc.getWidth();
        var text = _m.statusLabel();
        if (_m.mode() == MODE_STB) {
            text = "STB · sets";
        }
        var half = 0;
        if (text.length() > 0) {
            half = dc.getTextWidthInPixels(text, Graphics.FONT_XTINY) / 2 + 10;
            dc.setColor(dim ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        if (!dim) {
            var margin = w * 10 / 100;
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawLine(margin, cy, cx - half, cy);
            dc.drawLine(cx + half, cy, w - margin, cy);
        }
    }

    // A small dot followed by R or L (court side), or just the dot at a golden point.
    private function drawServeMarker(dc as Dc, x as Number, y as Number, color as Number) as Void {
        var sideCode = _m.serveSide();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (sideCode < 0) {
            dc.fillCircle(x, y, 7);
            return;
        }
        dc.fillCircle(x - 10, y, 7);
        dc.drawText(x + 10, y, Graphics.FONT_TINY, sideCode == COURT_RIGHT ? "R" : "L",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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

// Scoring input. A plain InputDelegate (not BehaviorDelegate) on purpose: a BehaviorDelegate first
// turns input into behaviours, so a tap becomes onSelect (pause) and a swipe becomes
// onNextPage / onPreviousPage (a point). Here only the raw events arrive.
class MatchDelegate extends WatchUi.InputDelegate {
    function initialize() {
        InputDelegate.initialize();
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var key = evt.getKey();
        var app = getApp();
        if (key == WatchUi.KEY_UP) {
            app.scorePoint(THEM);
        } else if (key == WatchUi.KEY_DOWN) {
            app.scorePoint(US);
        } else if (key == WatchUi.KEY_ESC) {
            app.undoPoint(); // BACK never exits during a match
        } else if (key == WatchUi.KEY_ENTER) {
            app.openPauseMenu();
        }
        return true; // everything else (MENU, hold UP, ...) is ignored
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var y = evt.getCoordinates()[1];
        var h = System.getDeviceSettings().screenHeight;
        getApp().scorePoint(y < h / 2 ? THEM : US); // top half Them, bottom half Us
        return true;
    }

    // Swallow gestures so nothing scores or exits by accident.
    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        return true;
    }

    function onFlick(evt as WatchUi.FlickEvent) as Boolean { return true; }
    function onDrag(evt as WatchUi.DragEvent) as Boolean { return true; }
    function onHold(evt as WatchUi.ClickEvent) as Boolean { return true; }
    function onRelease(evt as WatchUi.ClickEvent) as Boolean { return true; }
}
