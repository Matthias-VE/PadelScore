import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const KEY_PRESET = "preset";
const KEY_CUSTOM = "custom";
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
        return setupViews();
    }

    // The first-launch note, then the setup menu.
    function setupViews() as [WatchUi.Views, WatchUi.InputDelegates] {
        if (!noteDone()) {
            return [new NoteView(), new NoteDelegate()];
        }
        var pair = buildSetupMenu(:start);
        return [pair[0], pair[1]];
    }

    function onStop(state as Dictionary?) as Void {
        saveMatchState();
    }

    // The system switched between full brightness and the dimmed always-on mode.
    function onDisplayModeChanged() as Void {
        WatchUi.requestUpdate();
    }

    // ---- Settings ----------------------------------------------------------

    // Last used preset (pre-selected on the setup menu).
    function presetIndex() as Number {
        var v = Storage.getValue(KEY_PRESET);
        if (v instanceof Number && v >= 0 && v < PRESET_NAMES.size()) {
            return v;
        }
        return 0;
    }

    function setPresetIndex(i as Number) as Void {
        Storage.setValue(KEY_PRESET, i);
    }

    // Custom preset values: [setTo9, golden, superTb].
    function customConfig() as Array<Boolean> {
        var v = Storage.getValue(KEY_CUSTOM);
        if (v instanceof Array && v.size() == 3) {
            var c = [false, false, false] as Array<Boolean>;
            for (var i = 0; i < 3; i++) {
                var b = v[i];
                c[i] = (b instanceof Boolean) ? b : false;
            }
            return c;
        }
        return [false, false, false] as Array<Boolean>;
    }

    function setCustomConfig(c as Array<Boolean>) as Void {
        Storage.setValue(KEY_CUSTOM, c as Storage.ValueType);
    }

    function currentConfig() as Array<Boolean> {
        var i = presetIndex();
        if (i == PRESET_CUSTOM) {
            return customConfig();
        }
        return PRESET_CONFIGS[i] as Array<Boolean>;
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

    function startMatch(cfg as Array<Boolean>) as Void {
        match = new MatchScore(cfg[CFG_GOLDEN], cfg[CFG_SUPER_TB], cfg[CFG_SET_TO_9]);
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
        showSetupMenu(:start);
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
        if (m.needsServer()) {
            // First UP / DOWN of a match picks who serves first; it is not a point.
            m.chooseServer(side);
            saveMatchState();
            buzz(100);
            WatchUi.requestUpdate();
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
        showSetupMenu(:start);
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
