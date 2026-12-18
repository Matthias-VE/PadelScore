import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Shown at launch when an unfinished match was found in storage.
class ResumeView extends WatchUi.View {
    private var _m as MatchScore;

    function initialize(m as MatchScore) {
        View.initialize();
        _m = m;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var cx = dc.getWidth() / 2;
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 18 / 100, Graphics.FONT_XTINY, "Unfinished match", vc);
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 30 / 100, Graphics.FONT_SMALL, "Resume (START)", vc);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 50 / 100, Graphics.FONT_SMALL, scoreText(), vc);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 72 / 100, Graphics.FONT_SMALL, "New match (BACK)", vc);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(dc.getWidth() * 15 / 100, h * 61 / 100, dc.getWidth() * 85 / 100, h * 61 / 100);
    }

    private function scoreText() as String {
        if (_m.isOver()) {
            return _m.setsSummary();
        }
        var s = _m.setsSummary();
        if (s.length() > 0) {
            s += "  ";
        }
        if (_m.mode() != MODE_STB) {
            s += _m.games(THEM) + "-" + _m.games(US) + "  ";
        }
        return s + _m.pointLabel(THEM) + "-" + _m.pointLabel(US);
    }
}

class ResumeDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var key = evt.getKey();
        if (key == WatchUi.KEY_ENTER) {
            getApp().resumeStoredMatch();
        } else if (key == WatchUi.KEY_ESC) {
            getApp().discardStoredMatch();
        }
        return true;
    }

    // Top half resumes, bottom half starts a new match.
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var y = evt.getCoordinates()[1];
        if (y < System.getDeviceSettings().screenHeight * 61 / 100) {
            getApp().resumeStoredMatch();
        } else {
            getApp().discardStoredMatch();
        }
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean { return true; }
    function onBack() as Boolean { return true; }
    function onSelect() as Boolean { return true; }
    function onNextPage() as Boolean { return true; }
    function onPreviousPage() as Boolean { return true; }
}

// Final score. START goes on to Save / Discard; BACK undoes the last point.
class FinalView extends WatchUi.View {
    private var _m as MatchScore;

    function initialize(m as MatchScore) {
        View.initialize();
        _m = m;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var cx = dc.getWidth() / 2;
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 20 / 100, Graphics.FONT_XTINY, "MATCH OVER", vc);
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 36 / 100, Graphics.FONT_LARGE, _m.winner() == US ? "US WIN" : "THEM WIN", vc);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var n = _m.completedSets();
        var line = "";
        var line2 = "";
        for (var i = 0; i < n; i++) {
            line += (i > 0 ? "   " : "") + _m.setScore(i, THEM);
            line2 += (i > 0 ? "   " : "") + _m.setScore(i, US);
        }
        dc.drawText(cx - 90, h * 52 / 100, Graphics.FONT_XTINY, "Them", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx - 90, h * 62 / 100, Graphics.FONT_XTINY, "Us", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx + 95, h * 52 / 100, Graphics.FONT_SMALL, line, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx + 95, h * 62 / 100, Graphics.FONT_SMALL, line2, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 78 / 100, Graphics.FONT_XTINY, "START: save\nBACK: undo", vc);
    }
}

class FinalDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var key = evt.getKey();
        if (key == WatchUi.KEY_ENTER) {
            getApp().openSaveMenu(false);
        } else if (key == WatchUi.KEY_ESC) {
            getApp().undoPoint();
        }
        return true;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        getApp().openSaveMenu(false);
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean { return true; }
    function onBack() as Boolean { return true; }
    function onSelect() as Boolean { return true; }
    function onNextPage() as Boolean { return true; }
    function onPreviousPage() as Boolean { return true; }
}

// Pause menu: Resume / End match. Recording is paused while it is open.
class PauseMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == :end) {
            getApp().openSaveMenu(true);
        } else {
            getApp().resumeFromPause();
        }
    }

    function onBack() as Void {
        getApp().resumeFromPause();
    }
}

// Save / Discard after the match ends or is ended from the pause menu.
class SaveMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        getApp().finishMatch(item.getId() == :save);
    }

    function onBack() as Void {
        getApp().cancelSaveMenu();
    }
}
