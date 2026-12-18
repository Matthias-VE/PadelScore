import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;

// Records the match as an activity (HR, calories, duration) and writes the score to FIT session fields.
class Recorder {
    private var _session as ActivityRecording.Session?;
    private var _setFields as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _winnerField as FitContributor.Field?;

    function initialize() {
    }

    function start() as Void {
        if (!(Toybox has :ActivityRecording)) {
            return;
        }
        if (_session == null) {
            var opts = {:name => "Padel"};
            if ((Activity has :SPORT_RACKET) && (Activity has :SUB_SPORT_PADEL)) {
                opts[:sport] = Activity.SPORT_RACKET;
                opts[:subSport] = Activity.SUB_SPORT_PADEL;
            } else {
                opts[:sport] = Activity.SPORT_GENERIC;
                opts[:subSport] = Activity.SUB_SPORT_GENERIC;
            }
            var session = ActivityRecording.createSession(opts);
            _session = session;
            createFields(session);
        }
        resume();
    }

    // Field ids match resources/fitcontributions/fitcontributions.xml.
    private function createFields(session as ActivityRecording.Session) as Void {
        _setFields = [] as Array<FitContributor.Field>;
        var names = ["set1_them", "set1_us", "set2_them", "set2_us", "set3_them", "set3_us"];
        for (var i = 0; i < names.size(); i++) {
            _setFields.add(session.createField(names[i], i, FitContributor.DATA_TYPE_UINT8,
                {:mesgType => FitContributor.MESG_TYPE_SESSION}));
        }
        _winnerField = session.createField("winner", 6, FitContributor.DATA_TYPE_STRING,
            {:mesgType => FitContributor.MESG_TYPE_SESSION, :count => 8});
    }

    function isActive() as Boolean {
        return _session != null;
    }

    function pause() as Void {
        var s = _session;
        if (s != null && s.isRecording()) {
            s.stop();
        }
    }

    function resume() as Void {
        var s = _session;
        if (s != null && !s.isRecording()) {
            s.start();
        }
    }

    function save(match as MatchScore) as Void {
        var s = _session;
        if (s == null) {
            return;
        }
        for (var setIdx = 0; setIdx < 3; setIdx++) {
            for (var side = 0; side < 2; side++) {
                var v = match.setScore(setIdx, side);
                if (v >= 0) {
                    _setFields[setIdx * 2 + side].setData(v);
                }
            }
        }
        var w = _winnerField;
        if (w != null) {
            var text = "-";
            if (match.winner() == US) {
                text = "Us";
            } else if (match.winner() == THEM) {
                text = "Them";
            }
            w.setData(text);
        }
        if (s.isRecording()) {
            s.stop();
        }
        s.save();
        clear();
    }

    function discard() as Void {
        var s = _session;
        if (s == null) {
            return;
        }
        if (s.isRecording()) {
            s.stop();
        }
        s.discard();
        clear();
    }

    private function clear() as Void {
        _session = null;
        _setFields = [] as Array<FitContributor.Field>;
        _winnerField = null;
    }
}
