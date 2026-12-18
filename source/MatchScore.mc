import Toybox.Lang;

// Pure padel scoring engine: no UI, storage or device calls, so it can be unit tested.
// Input: point(side). Output: the new state plus the kind of change (ScoreEvent).

enum Side {
    THEM = 0,
    US = 1
}

enum ScoreEvent {
    EV_NONE = 0,   // nothing happened (match already over)
    EV_POINT = 1,  // a point inside a game or tiebreak
    EV_GAME = 2,   // the point won a game
    EV_SET = 3,    // the point won a set (including a tiebreak)
    EV_MATCH = 4   // the point won the match
}

enum PlayMode {
    MODE_GAME = 0, // normal game
    MODE_TB = 1,   // tiebreak at 6-6, first to 7
    MODE_STB = 2   // super tiebreak as deciding set, first to 10
}

// Layout of the flat state array (one snapshot = one copy of this array).
const I_P = 0;      // points Them, Us   (raw point counts)
const I_G = 2;      // games Them, Us    (current set)
const I_S = 4;      // sets Them, Us
const I_MODE = 6;   // PlayMode
const I_WIN = 7;    // winner side, -1 while playing
const I_HIST = 8;   // completed sets: [them, us] x 3, -1 when not played
const STATE_LEN = 14;

class MatchScore {
    var golden as Boolean;
    var superTb as Boolean;
    var state as Array<Number>;
    // Full snapshots, one pushed before every point.
    var undoStack as Array<Array<Number> >;
    // Side that won each point; used to persist and rebuild the match.
    var history as Array<Number>;

    function initialize(goldenPoint as Boolean, superTiebreak as Boolean) {
        golden = goldenPoint;
        superTb = superTiebreak;
        state = [0, 0, 0, 0, 0, 0, MODE_GAME, -1, -1, -1, -1, -1, -1, -1] as Array<Number>;
        undoStack = [] as Array<Array<Number> >;
        history = [] as Array<Number>;
    }

    // ---- Input -------------------------------------------------------------

    function point(side as Number) as Number {
        if (isOver()) {
            return EV_NONE;
        }
        undoStack.add(state.slice(0, null));
        history.add(side);
        return applyPoint(side);
    }

    // Restores the previous snapshot exactly. Returns false when there is nothing to undo.
    function undo() as Boolean {
        var n = undoStack.size();
        if (n == 0) {
            return false;
        }
        state = undoStack[n - 1];
        undoStack = undoStack.slice(0, n - 1);
        history = history.slice(0, n - 1);
        return true;
    }

    function canUndo() as Boolean {
        return undoStack.size() > 0;
    }

    // ---- Rules -------------------------------------------------------------

    private function applyPoint(side as Number) as Number {
        var other = 1 - side;
        state[I_P + side] += 1;
        var p = state[I_P + side];
        var o = state[I_P + other];
        var mode = state[I_MODE];

        if (mode == MODE_GAME) {
            if (golden) {
                // First to 4 points; at 40-40 the next point wins.
                if (p >= 4) {
                    return winGame(side);
                }
                return EV_POINT;
            }
            if (p >= 4 && p - o >= 2) {
                return winGame(side);
            }
            if (p >= 4 && p == o) {
                // Advantage lost: back to deuce.
                state[I_P] = 3;
                state[I_P + 1] = 3;
            }
            return EV_POINT;
        }

        var target = (mode == MODE_STB) ? 10 : 7;
        if (p >= target && p - o >= 2) {
            return winSet(side);
        }
        return EV_POINT;
    }

    private function winGame(side as Number) as Number {
        var other = 1 - side;
        state[I_P] = 0;
        state[I_P + 1] = 0;
        state[I_G + side] += 1;
        var g = state[I_G + side];
        var go = state[I_G + other];
        if (g >= 6 && g - go >= 2) {
            return winSet(side);
        }
        if (g == 6 && go == 6) {
            state[I_MODE] = MODE_TB;
        }
        return EV_GAME;
    }

    private function winSet(side as Number) as Number {
        var mode = state[I_MODE];
        var setIdx = state[I_S] + state[I_S + 1];
        var h = I_HIST + setIdx * 2;

        if (mode == MODE_STB) {
            // Super tiebreak counts as the third set; keep its points (e.g. 10-8).
            state[h] = state[I_P];
            state[h + 1] = state[I_P + 1];
        } else {
            if (mode == MODE_TB) {
                state[I_G + side] += 1; // 7-6
            }
            state[h] = state[I_G];
            state[h + 1] = state[I_G + 1];
        }

        state[I_P] = 0;
        state[I_P + 1] = 0;
        state[I_G] = 0;
        state[I_G + 1] = 0;
        state[I_MODE] = MODE_GAME;
        state[I_S + side] += 1;

        if (state[I_S + side] >= 2) {
            state[I_WIN] = side;
            return EV_MATCH;
        }
        if (superTb && state[I_S] == 1 && state[I_S + 1] == 1) {
            state[I_MODE] = MODE_STB;
        }
        return EV_SET;
    }

    // ---- Queries -----------------------------------------------------------

    function isOver() as Boolean {
        return state[I_WIN] >= 0;
    }

    function winner() as Number {
        return state[I_WIN];
    }

    function mode() as Number {
        return state[I_MODE];
    }

    function points(side as Number) as Number {
        return state[I_P + side];
    }

    function games(side as Number) as Number {
        return state[I_G + side];
    }

    function sets(side as Number) as Number {
        return state[I_S + side];
    }

    function completedSets() as Number {
        return state[I_S] + state[I_S + 1];
    }

    // Score of a completed set (games, or super tiebreak points); -1 if not played.
    function setScore(setIdx as Number, side as Number) as Number {
        return state[I_HIST + setIdx * 2 + side];
    }

    function isGoldenPoint() as Boolean {
        return golden && state[I_MODE] == MODE_GAME && state[I_P] == 3 && state[I_P + 1] == 3;
    }

    // "0", "15", "30", "40", "AD", or the tiebreak count.
    function pointLabel(side as Number) as String {
        var p = state[I_P + side];
        if (state[I_MODE] != MODE_GAME) {
            return p.toString();
        }
        var o = state[I_P + 1 - side];
        if (p >= 3 && o >= 3) {
            return (p > o) ? "AD" : "40";
        }
        return ["0", "15", "30", "40"][p] as String;
    }

    // "GP", "TB", "STB" or "".
    function statusLabel() as String {
        var m = state[I_MODE];
        if (m == MODE_TB) {
            return "TB";
        }
        if (m == MODE_STB) {
            return "STB";
        }
        if (isGoldenPoint()) {
            return "GP";
        }
        return "";
    }

    // Completed sets, Them first, e.g. "6-4 3-6 10-8".
    function setsSummary() as String {
        var s = "";
        var n = completedSets();
        for (var i = 0; i < n; i++) {
            if (i > 0) {
                s += " ";
            }
            s += setScore(i, THEM).toString() + "-" + setScore(i, US).toString();
        }
        return s;
    }

    // ---- Persistence -------------------------------------------------------

    function toDict() as Dictionary<String, Boolean or Array<Number> > {
        return {"g" => golden, "t" => superTb, "h" => history};
    }

    // Rebuilds a match (state and undo stack) by replaying the stored points.
    static function fromDict(d as Dictionary) as MatchScore? {
        var g = d["g"];
        var t = d["t"];
        var h = d["h"];
        if (!(g instanceof Boolean) || !(t instanceof Boolean) || !(h instanceof Array)) {
            return null;
        }
        var m = new MatchScore(g as Boolean, t as Boolean);
        var pts = h as Array;
        for (var i = 0; i < pts.size(); i++) {
            var side = pts[i];
            if (side == THEM || side == US) {
                m.point(side as Number);
            }
        }
        return m;
    }
}
