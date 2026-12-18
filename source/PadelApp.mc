import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const KEY_GOLDEN = "setGolden";
const KEY_SUPER_TB = "setSuperTb";
const KEY_NOTE_DONE = "noteDone";
const KEY_MATCH = "match";

// App entry point and the controller that ties the engine, views, recording and feedback together.
class PadelApp extends Application.AppBase {
    var match as MatchScore?;
    var recorder as Recorder = new Recorder();

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var stored = Storage.getValue(KEY_MATCH);
        if (stored instanceof Dictionary) {
            var m = MatchScore.fromDict(stored as Dictionary);
            if (m != null) {
                match = m;
                return [new ResumeView(m), new ResumeDelegate()];
            }
        }
        return [new SetupView(), new SetupDelegate()];
    }

    function onStop(state as Dictionary?) as Void {
        saveMatchState();
    }

    // The system switched between full brightness and the dimmed always-on mode.
    function onDisplayModeChanged() as Void {
        WatchUi.requestUpdate();
    }

    // ---- Settings ----------------------------------------------------------

    function lastGolden() as Boolean {
        return storedBool(KEY_GOLDEN);
    }

    function lastSuperTb() as Boolean {
        return storedBool(KEY_SUPER_TB);
    }

    function noteDone() as Boolean {
        return storedBool(KEY_NOTE_DONE);
    }

    private function storedBool(key as String) as Boolean {
        var v = Storage.getValue(key);
        return (v instanceof Boolean) ? v : false;
    }

    function setNoteDone() as Void {
        Storage.setValue(KEY_NOTE_DONE, true);
    }

    // ---- Match flow --------------------------------------------------------

    function startMatch(golden as Boolean, superTb as Boolean) as Void {
        Storage.setValue(KEY_GOLDEN, golden);
        Storage.setValue(KEY_SUPER_TB, superTb);
        match = new MatchScore(golden, superTb);
        saveMatchState();
        recorder.start();
        showScore(true);
    }

    // Resume a match restored from storage (after a crash or accidental exit).
    function resumeStoredMatch() as Void {
        recorder.start();
        showScore(true);
    }

    function discardStoredMatch() as Void {
        match = null;
        Storage.deleteValue(KEY_MATCH);
        WatchUi.switchToView(new SetupView(), new SetupDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }

    // Shows the match screen, or the final screen when the match is over.
    function showScore(replace as Boolean) as Void {
        var m = match;
        if (m == null) {
            return;
        }
        if (m.isOver()) {
            WatchUi.switchToView(new FinalView(m), new FinalDelegate(), WatchUi.SLIDE_IMMEDIATE);
        } else {
            WatchUi.switchToView(new MatchView(m), new MatchDelegate(), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function scorePoint(side as Number) as Void {
        var m = match;
        if (m == null) {
            return;
        }
        var ev = m.point(side);
        if (ev == EV_NONE) {
            return;
        }
        saveMatchState();
        if (ev == EV_POINT) {
            buzz(100);
        } else {
            buzz(450); // game, set or match
        }
        if (ev == EV_MATCH) {
            showScore(true);
        } else {
            WatchUi.requestUpdate();
        }
    }

    function undoPoint() as Void {
        var m = match;
        if (m == null) {
            return;
        }
        var wasOver = m.isOver();
        if (!m.undo()) {
            return; // empty stack: do nothing
        }
        saveMatchState();
        buzz(100);
        if (wasOver) {
            showScore(true);
        } else {
            WatchUi.requestUpdate();
        }
    }

    function openPauseMenu() as Void {
        recorder.pause();
        var menu = new WatchUi.Menu2({:title => "Paused"});
        menu.addItem(new WatchUi.MenuItem("Resume", null, :resume, null));
        menu.addItem(new WatchUi.MenuItem("End match", null, :end, null));
        WatchUi.pushView(menu, new PauseMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }

    function resumeFromPause() as Void {
        recorder.resume();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    // Replaces the score screen with the Save / Discard choice.
    function openSaveMenu(fromPauseMenu as Boolean) as Void {
        if (fromPauseMenu) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        recorder.pause();
        var m = match;
        var title = "Save match?";
        if (m != null && m.completedSets() > 0) {
            title = m.setsSummary();
        }
        var menu = new WatchUi.Menu2({:title => title});
        menu.addItem(new WatchUi.MenuItem("Save", null, :save, null));
        menu.addItem(new WatchUi.MenuItem("Discard", null, :discard, null));
        WatchUi.switchToView(menu, new SaveMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }

    // BACK on the Save / Discard menu returns to the match.
    function cancelSaveMenu() as Void {
        recorder.resume();
        showScore(true);
    }

    function finishMatch(save as Boolean) as Void {
        var m = match;
        if (save && m != null) {
            recorder.save(m);
        } else {
            recorder.discard();
        }
        match = null;
        Storage.deleteValue(KEY_MATCH);
        buzz(100);
        WatchUi.switchToView(new SetupView(), new SetupDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }

    // ---- Helpers -----------------------------------------------------------

    function saveMatchState() as Void {
        var m = match;
        if (m == null) {
            return;
        }
        try {
            Storage.setValue(KEY_MATCH, m.toDict() as Storage.ValueType);
        } catch (e) {
            System.println("Could not save match: " + e.getErrorMessage());
        }
    }

    function buzz(ms as Number) as Void {
        if (!(Attention has :vibrate)) {
            return;
        }
        if (!System.getDeviceSettings().vibrateOn) {
            return; // respect the watch's vibration setting
        }
        Attention.vibrate([new Attention.VibeProfile(100, ms)]);
    }
}

function getApp() as PadelApp {
    return Application.getApp() as PadelApp;
}
