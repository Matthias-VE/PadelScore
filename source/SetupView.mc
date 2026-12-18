import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const ROW_GOLDEN = 0;
const ROW_DECIDER = 1;
const ROW_START = 2;
const ROW_COUNT = 3;

// Row centres as a share of screen height.
const ROW_Y = [37, 58, 79];

// Match setup: golden point and deciding set, chosen fresh for every match.
// Also shows the one-time Always On note on the very first launch.
class SetupView extends WatchUi.View {
    var golden as Boolean;
    var superTb as Boolean;
    var focus as Number = ROW_START;
    var showNote as Boolean;

    function initialize() {
        View.initialize();
        var app = getApp();
        golden = app.lastGolden();
        superTb = app.lastSuperTb();
        showNote = !app.noteDone();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (showNote) {
            drawNote(dc);
            return;
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 17 / 100, Graphics.FONT_SMALL, "New match", vc);

        drawRow(dc, ROW_GOLDEN, "Golden point", golden ? "On" : "Off");
        drawRow(dc, ROW_DECIDER, "Deciding set", superTb ? "Super tiebreak" : "Third set");

        var y = h * (ROW_Y[ROW_START] as Number) / 100;
        var focused = focus == ROW_START;
        dc.setColor(focused ? Graphics.COLOR_GREEN : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        if (focused) {
            dc.setPenWidth(3);
            dc.drawRoundedRectangle(cx - 70, y - 24, 140, 48, 24);
        }
        dc.drawText(cx, y, Graphics.FONT_SMALL, "START", vc);
    }

    private function drawRow(dc as Dc, row as Number, label as String, value as String) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var y = h * (ROW_Y[row] as Number) / 100;
        var focused = focus == row;
        if (focused) {
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRoundedRectangle(w * 12 / 100, y - 36, w * 76 / 100, 72, 16);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y - 14, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(focused ? Graphics.COLOR_GREEN : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + 14, Graphics.FONT_SMALL, value, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawNote(dc as Dc) as Void {
        var cx = dc.getWidth() / 2;
        var h = dc.getHeight();
        var vc = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 20 / 100, Graphics.FONT_SMALL, "Tip", vc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 50 / 100, Graphics.FONT_XTINY,
            "To keep the score visible,\nset the watch display\nduring activities to\nAlways On:\nSettings > System >\nDisplay > During Activity", vc);
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 84 / 100, Graphics.FONT_XTINY, "Press START", vc);
    }

    function dismissNote() as Void {
        showNote = false;
        getApp().setNoteDone();
        WatchUi.requestUpdate();
    }

    function move(delta as Number) as Void {
        focus = (focus + delta + ROW_COUNT) % ROW_COUNT;
        WatchUi.requestUpdate();
    }

    function activate(row as Number) as Void {
        focus = row;
        if (row == ROW_GOLDEN) {
            golden = !golden;
        } else if (row == ROW_DECIDER) {
            superTb = !superTb;
        } else {
            getApp().startMatch(golden, superTb);
            return;
        }
        WatchUi.requestUpdate();
    }

    // Row under a tap, or -1.
    function rowAt(y as Number) as Number {
        var h = System.getDeviceSettings().screenHeight;
        var pct = y * 100 / h;
        if (pct >= 26 && pct < 48) {
            return ROW_GOLDEN;
        }
        if (pct >= 48 && pct < 69) {
            return ROW_DECIDER;
        }
        if (pct >= 69) {
            return ROW_START;
        }
        return -1;
    }
}

class SetupDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    private function view() as SetupView {
        return WatchUi.getCurrentView()[0] as SetupView;
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var v = view();
        var key = evt.getKey();
        if (v.showNote) {
            if (key == WatchUi.KEY_ESC) {
                return false; // leave the app
            }
            v.dismissNote();
            return true;
        }
        if (key == WatchUi.KEY_UP) {
            v.move(-1);
            return true;
        }
        if (key == WatchUi.KEY_DOWN) {
            v.move(1);
            return true;
        }
        if (key == WatchUi.KEY_ENTER) {
            v.activate(v.focus);
            return true;
        }
        return false; // BACK exits the app from the setup screen
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var v = view();
        if (v.showNote) {
            v.dismissNote();
            return true;
        }
        var row = v.rowAt(evt.getCoordinates()[1]);
        if (row >= 0) {
            v.activate(row);
        }
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        return true;
    }

    function onSelect() as Boolean {
        return true;
    }

    function onNextPage() as Boolean {
        return true;
    }

    function onPreviousPage() as Boolean {
        return true;
    }
}
