import Toybox.Lang;
import Toybox.Test;

// Unit tests for MatchScore. Run with: ./scripts/test.sh

(:debug)
function winPoints(m as MatchScore, side as Number, n as Number) as Number {
    var ev = EV_NONE;
    for (var i = 0; i < n; i++) {
        ev = m.point(side);
    }
    return ev;
}

(:debug)
function winGames(m as MatchScore, side as Number, n as Number) as Number {
    var ev = EV_NONE;
    for (var i = 0; i < n; i++) {
        ev = winPoints(m, side, 4);
    }
    return ev;
}

// Plays games alternately until both sides have n games (no set is won while n <= 5 or n == 6 reaching TB).
(:debug)
function trade(m as MatchScore, n as Number) as Void {
    for (var i = 0; i < n; i++) {
        winGames(m, THEM, 1);
        winGames(m, US, 1);
    }
}

(:test)
function testNormalGame(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    Test.assertEqual(m.pointLabel(THEM), "0");
    Test.assertEqual(m.point(THEM), EV_POINT);
    Test.assertEqual(m.pointLabel(THEM), "15");
    m.point(THEM);
    Test.assertEqual(m.pointLabel(THEM), "30");
    m.point(US);
    Test.assertEqual(m.pointLabel(US), "15");
    m.point(THEM);
    Test.assertEqual(m.pointLabel(THEM), "40");
    Test.assertEqual(m.point(THEM), EV_GAME);
    Test.assertEqual(m.games(THEM), 1);
    Test.assertEqual(m.games(US), 0);
    Test.assertEqual(m.pointLabel(THEM), "0");
    Test.assertEqual(m.pointLabel(US), "0");
    return true;
}

(:test)
function testDeuceAndAdvantage(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    winPoints(m, THEM, 3);
    winPoints(m, US, 3);
    Test.assertEqual(m.pointLabel(THEM), "40");
    Test.assertEqual(m.pointLabel(US), "40");
    Test.assertEqual(m.statusLabel(), "");
    Test.assertEqual(m.point(US), EV_POINT);
    Test.assertEqual(m.pointLabel(US), "AD");
    Test.assertEqual(m.pointLabel(THEM), "40");
    m.point(THEM); // back to deuce
    Test.assertEqual(m.pointLabel(US), "40");
    Test.assertEqual(m.pointLabel(THEM), "40");
    m.point(THEM);
    Test.assertEqual(m.pointLabel(THEM), "AD");
    Test.assertEqual(m.point(THEM), EV_GAME);
    Test.assertEqual(m.games(THEM), 1);
    return true;
}

(:test)
function testGoldenPoint(logger as Logger) as Boolean {
    var m = new MatchScore(true, false);
    winPoints(m, THEM, 3);
    winPoints(m, US, 3);
    Test.assert(m.isGoldenPoint());
    Test.assertEqual(m.statusLabel(), "GP");
    Test.assertEqual(m.point(US), EV_GAME);
    Test.assertEqual(m.games(US), 1);
    Test.assert(!m.isGoldenPoint());
    return true;
}

(:test)
function testSevenFiveSet(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    trade(m, 5);                                   // 5-5
    Test.assertEqual(winGames(m, US, 1), EV_GAME); // 5-6, not yet a set
    Test.assertEqual(winGames(m, US, 1), EV_SET);  // 5-7
    Test.assertEqual(m.sets(US), 1);
    Test.assertEqual(m.setScore(0, THEM), 5);
    Test.assertEqual(m.setScore(0, US), 7);
    Test.assertEqual(m.games(US), 0);
    Test.assertEqual(m.setsSummary(), "5-7");
    return true;
}

(:test)
function testSixFourSet(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    trade(m, 4);
    Test.assertEqual(winGames(m, THEM, 2), EV_SET);
    Test.assertEqual(m.setsSummary(), "6-4");
    return true;
}

(:test)
function testTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(true, false);
    trade(m, 6); // 6-6
    Test.assertEqual(m.mode(), MODE_TB);
    Test.assertEqual(m.statusLabel(), "TB");
    winPoints(m, THEM, 6);
    winPoints(m, US, 6); // 6-6 in the tiebreak: no golden point, no win yet
    Test.assertEqual(m.pointLabel(THEM), "6");
    Test.assert(!m.isGoldenPoint());
    Test.assertEqual(m.point(THEM), EV_POINT); // 7-6, needs 2 clear
    Test.assertEqual(m.point(US), EV_POINT);   // 7-7
    m.point(US);                               // 7-8
    Test.assertEqual(m.point(US), EV_SET);     // 7-9
    Test.assertEqual(m.setScore(0, THEM), 6);
    Test.assertEqual(m.setScore(0, US), 7);
    Test.assertEqual(m.mode(), MODE_GAME);
    return true;
}

(:test)
function testThirdSet(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    winGames(m, THEM, 6); // 6-0
    winGames(m, US, 6);   // 0-6
    Test.assertEqual(m.mode(), MODE_GAME); // full third set, no super tiebreak
    trade(m, 6);
    Test.assertEqual(m.mode(), MODE_TB);
    Test.assertEqual(winPoints(m, US, 7), EV_MATCH);
    Test.assertEqual(m.winner(), US);
    Test.assertEqual(m.setsSummary(), "6-0 0-6 6-7");
    return true;
}

(:test)
function testSuperTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(false, true);
    winGames(m, THEM, 6);
    Test.assertEqual(m.mode(), MODE_GAME);
    winGames(m, US, 6);
    Test.assertEqual(m.mode(), MODE_STB);
    Test.assertEqual(m.statusLabel(), "STB");
    winPoints(m, THEM, 9);
    winPoints(m, US, 9);                       // 9-9
    Test.assertEqual(m.point(THEM), EV_POINT); // 10-9 is not enough
    Test.assertEqual(m.point(US), EV_POINT);   // 10-10
    m.point(US);                               // 10-11
    Test.assertEqual(m.point(US), EV_MATCH);   // 10-12
    Test.assertEqual(m.winner(), US);
    Test.assertEqual(m.sets(US), 2);
    Test.assertEqual(m.sets(THEM), 1);
    Test.assertEqual(m.setScore(2, THEM), 10);
    Test.assertEqual(m.setScore(2, US), 12);
    Test.assertEqual(m.setsSummary(), "6-0 0-6 10-12");
    return true;
}

(:test)
function testSuperTiebreakStraightWin(logger as Logger) as Boolean {
    var m = new MatchScore(false, true);
    winGames(m, THEM, 6);
    winGames(m, US, 6);
    winPoints(m, US, 8);
    Test.assertEqual(winPoints(m, THEM, 10), EV_MATCH); // 10-8
    Test.assertEqual(m.setsSummary(), "6-0 0-6 10-8");
    return true;
}

(:test)
function testMatchEnd(logger as Logger) as Boolean {
    var m = new MatchScore(false, true);
    winGames(m, THEM, 6);
    Test.assertEqual(winGames(m, THEM, 6), EV_MATCH); // straight sets, no super tiebreak
    Test.assert(m.isOver());
    Test.assertEqual(m.winner(), THEM);
    Test.assertEqual(m.point(US), EV_NONE); // no points after the match
    Test.assertEqual(m.games(US), 0);
    Test.assertEqual(m.setsSummary(), "6-0 6-0");
    return true;
}

(:test)
function testUndoEmptyStack(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    Test.assert(!m.undo());
    Test.assertEqual(m.pointLabel(THEM), "0");
    return true;
}

(:test)
function testUndoAcrossGame(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    winPoints(m, THEM, 3);
    winPoints(m, US, 4); // deuce, then AD Us
    Test.assertEqual(m.point(US), EV_GAME);
    Test.assert(m.undo());
    Test.assertEqual(m.games(US), 0);
    Test.assertEqual(m.pointLabel(US), "AD");
    Test.assertEqual(m.pointLabel(THEM), "40");
    return true;
}

(:test)
function testUndoAcrossSetAndTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(false, false);
    trade(m, 6);
    winPoints(m, THEM, 6);
    Test.assertEqual(m.point(THEM), EV_SET);
    Test.assertEqual(m.mode(), MODE_GAME);
    Test.assert(m.undo());
    Test.assertEqual(m.mode(), MODE_TB);
    Test.assertEqual(m.sets(THEM), 0);
    Test.assertEqual(m.games(THEM), 6);
    Test.assertEqual(m.games(US), 6);
    Test.assertEqual(m.points(THEM), 6);
    Test.assertEqual(m.setScore(0, THEM), -1);
    return true;
}

(:test)
function testUndoOutOfMatchEnd(logger as Logger) as Boolean {
    var m = new MatchScore(true, true);
    winGames(m, THEM, 6);
    winGames(m, US, 6);
    winPoints(m, US, 9);
    Test.assertEqual(m.point(US), EV_MATCH);
    Test.assert(m.isOver());
    Test.assert(m.undo());
    Test.assert(!m.isOver());
    Test.assertEqual(m.mode(), MODE_STB);
    Test.assertEqual(m.points(US), 9);
    Test.assertEqual(m.sets(US), 1);
    Test.assertEqual(m.setScore(2, US), -1);
    // and every point can be undone back to 0-0
    var n = 0;
    while (m.undo()) {
        n++;
    }
    Test.assertEqual(n, 24 + 24 + 9);
    Test.assertEqual(m.sets(THEM), 0);
    Test.assertEqual(m.games(THEM), 0);
    return true;
}

(:test)
function testPersistReplay(logger as Logger) as Boolean {
    var m = new MatchScore(true, false);
    winGames(m, THEM, 6);
    trade(m, 3);
    winPoints(m, US, 2);
    var r = MatchScore.fromDict(m.toDict());
    Test.assert(r != null);
    var c = r as MatchScore;
    Test.assertEqual(c.golden, true);
    Test.assertEqual(c.superTb, false);
    Test.assertEqual(c.setsSummary(), "6-0");
    Test.assertEqual(c.games(THEM), 3);
    Test.assertEqual(c.games(US), 3);
    Test.assertEqual(c.pointLabel(US), "30");
    Test.assert(c.undo());
    Test.assertEqual(c.pointLabel(US), "15");
    return true;
}

// A set score is valid: 6-0..6-4, 7-5 or 7-6; a super tiebreak is to 10 with 2 clear.
(:debug)
function validSet(a as Number, b as Number, stb as Boolean) as Boolean {
    var hi = a > b ? a : b;
    var lo = a > b ? b : a;
    if (stb) {
        return (hi == 10 && lo <= 8) || (hi > 10 && hi - lo == 2);
    }
    return (hi == 6 && lo <= 4) || (hi == 7 && (lo == 5 || lo == 6));
}

// Plays full pseudo-random matches in all four setup combinations and checks the final score.
(:debug)
function simulate(golden as Boolean, superTb as Boolean, seed as Number) as Boolean {
    var m = new MatchScore(golden, superTb);
    var x = seed;
    var guard = 0;
    while (!m.isOver() && guard < 2000) {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        m.point(((x >> 16) % 100) < 52 ? US : THEM);
        guard++;
    }
    Test.assert(m.isOver());
    var w = m.winner();
    Test.assertEqual(m.sets(w), 2);
    Test.assert(m.sets(1 - w) <= 1);
    var n = m.completedSets();
    for (var i = 0; i < n; i++) {
        var stb = superTb && i == 2;
        Test.assertMessage(validSet(m.setScore(i, THEM), m.setScore(i, US), stb),
            "bad set " + m.setsSummary());
    }
    // the replayed copy gives the same result and undo walks back to 0-0
    var c = MatchScore.fromDict(m.toDict()) as MatchScore;
    Test.assertEqual(c.setsSummary(), m.setsSummary());
    while (c.undo()) {
    }
    Test.assertEqual(c.completedSets(), 0);
    Test.assertEqual(c.pointLabel(THEM), "0");
    return true;
}

(:test)
function testFullMatchesAllCombinations(logger as Logger) as Boolean {
    var combos = [[false, false], [false, true], [true, false], [true, true]];
    for (var c = 0; c < combos.size(); c++) {
        var g = combos[c][0] as Boolean;
        var t = combos[c][1] as Boolean;
        for (var seed = 1; seed <= 25; seed++) {
            simulate(g, t, seed * 7919);
        }
        logger.debug("golden=" + g + " superTb=" + t + " ok");
    }
    return true;
}

// Fixed scripted match per combination with a known final score.
(:test)
function testScriptedMatchesAllCombinations(logger as Logger) as Boolean {
    var combos = [[false, false], [false, true], [true, false], [true, true]];
    for (var c = 0; c < combos.size(); c++) {
        var g = combos[c][0] as Boolean;
        var t = combos[c][1] as Boolean;
        var m = new MatchScore(g, t);
        trade(m, 4);
        winGames(m, THEM, 2);            // 6-4
        trade(m, 5);
        winGames(m, US, 2);              // 5-7
        if (t) {
            winPoints(m, THEM, 8);
            winPoints(m, US, 8);
            winPoints(m, US, 2);         // 8-10
            Test.assertEqual(m.setsSummary(), "6-4 5-7 8-10");
        } else {
            trade(m, 6);
            winPoints(m, THEM, 7);       // 7-6
            Test.assertEqual(m.setsSummary(), "6-4 5-7 7-6");
        }
        Test.assert(m.isOver());
    }
    return true;
}
