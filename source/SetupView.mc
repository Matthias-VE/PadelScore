import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// A match configuration: [setTo9, golden, superTb].
const CFG_SET_TO_9 = 0;
const CFG_GOLDEN = 1;
const CFG_SUPER_TB = 2;

// Fixed presets: name, then the configuration. The last preset is Custom.
const PRESET_NAMES = ["1 set to 9 · GP", "3 sets · deuce", "2 sets + STB · GP", "Custom"];
const PRESET_CONFIGS = [
    [true, true, false],
    [false, false, false],
    [false, true, true]
];
const PRESET_CUSTOM = 3;

function describeConfig(cfg as Array<Boolean>) as String {
    var format = "3 sets";
    if (cfg[CFG_SET_TO_9]) {
        format = "1 set to 9";
    } else if (cfg[CFG_SUPER_TB]) {
        format = "2 sets + super TB";
    }
    return format + ", " + (cfg[CFG_GOLDEN] ? "golden point" : "deuce");
}

// Setup menu: Start (with a summary), Preset, and for Custom the individual options.
// Works with UP / DOWN / START and touch. BACK leaves the app.
function buildSetupMenu(focus as Symbol) as [WatchUi.Menu2, WatchUi.Menu2InputDelegate] {
    var app = getApp();
    var preset = app.presetIndex();
    var cfg = app.currentConfig();
    var menu = new WatchUi.Menu2({:title => "New match"});
    var ids = [:start, :preset] as Array<Symbol>;

    menu.addItem(new WatchUi.MenuItem("Start", describeConfig(cfg), :start, null));
    menu.addItem(new WatchUi.MenuItem("Preset", PRESET_NAMES[preset] as String, :preset, null));
    if (preset == PRESET_CUSTOM) {
        menu.addItem(new WatchUi.MenuItem("Format", cfg[CFG_SET_TO_9] ? "1 set to 9" : "Best of 3 sets", :format, null));
        ids.add(:format);
        menu.addItem(new WatchUi.ToggleMenuItem("Golden point", {:enabled => "On", :disabled => "Off (deuce)"},
            :golden, cfg[CFG_GOLDEN], null));
        ids.add(:golden);
        if (!cfg[CFG_SET_TO_9]) {
            menu.addItem(new WatchUi.MenuItem("Deciding set", cfg[CFG_SUPER_TB] ? "Super tiebreak" : "Third set", :decider, null));
            ids.add(:decider);
        }
    }
    var idx = ids.indexOf(focus);
    menu.setFocus(idx >= 0 ? idx : 0);
    return [menu, new SetupMenuDelegate()];
}

function showSetupMenu(focus as Symbol) as Void {
    var pair = buildSetupMenu(focus);
    WatchUi.switchToView(pair[0], pair[1], WatchUi.SLIDE_IMMEDIATE);
}

class SetupMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var app = getApp();
        var id = item.getId();
        if (id == :start) {
            app.startMatch(app.currentConfig());
            return;
        }
        if (id == :preset) {
            app.setPresetIndex((app.presetIndex() + 1) % PRESET_NAMES.size());
        } else {
            var c = app.customConfig();
            if (id == :format) {
                c[CFG_SET_TO_9] = !c[CFG_SET_TO_9];
            } else if (id == :golden) {
                c[CFG_GOLDEN] = (item as WatchUi.ToggleMenuItem).isEnabled();
            } else if (id == :decider) {
                c[CFG_SUPER_TB] = !c[CFG_SUPER_TB];
            }
            app.setCustomConfig(c);
        }
        showSetupMenu(id as Symbol);
    }
}

// One-time note on the very first launch: set the activity display to Always On.
class NoteView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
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
}

class NoteDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    private function dismiss() as Boolean {
        getApp().setNoteDone();
        showSetupMenu(:start);
        return true;
    }

    // Any button or tap closes the tip, except BACK, which leaves the app.
    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        if (evt.getKey() == WatchUi.KEY_ESC) {
            return false;
        }
        return dismiss();
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        return dismiss();
    }

    // Behaviour fallbacks, in case a press arrives only as a behaviour.
    function onSelect() as Boolean {
        return dismiss();
    }

    function onNextPage() as Boolean {
        return dismiss();
    }

    function onPreviousPage() as Boolean {
        return dismiss();
    }

    function onMenu() as Boolean {
        return dismiss();
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        return true;
    }
}
