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
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(true, false, false);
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
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(false, false, false);
    trade(m, 4);
    Test.assertEqual(winGames(m, THEM, 2), EV_SET);
    Test.assertEqual(m.setsSummary(), "6-4");
    return true;
}

(:test)
function testTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(true, false, false);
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
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(false, true, false);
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
    var m = new MatchScore(false, true, false);
    winGames(m, THEM, 6);
    winGames(m, US, 6);
    winPoints(m, US, 8);
    Test.assertEqual(winPoints(m, THEM, 10), EV_MATCH); // 10-8
    Test.assertEqual(m.setsSummary(), "6-0 0-6 10-8");
    return true;
}

(:test)
function testMatchEnd(logger as Logger) as Boolean {
    var m = new MatchScore(false, true, false);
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
    var m = new MatchScore(false, false, false);
    Test.assert(!m.undo());
    Test.assertEqual(m.pointLabel(THEM), "0");
    return true;
}

(:test)
function testUndoAcrossGame(logger as Logger) as Boolean {
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(false, false, false);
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
    var m = new MatchScore(true, true, false);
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
    var m = new MatchScore(true, false, false);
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
function validSet(a as Number, b as Number, stb as Boolean, proSet as Boolean) as Boolean {
    var hi = a > b ? a : b;
    var lo = a > b ? b : a;
    if (proSet) {
        return (hi == 9 && lo <= 8);
    }
    if (stb) {
        return (hi == 10 && lo <= 8) || (hi > 10 && hi - lo == 2);
    }
    return (hi == 6 && lo <= 4) || (hi == 7 && (lo == 5 || lo == 6));
}

// Plays full pseudo-random matches in all four setup combinations and checks the final score.
(:debug)
function simulate(golden as Boolean, superTb as Boolean, proSet as Boolean, seed as Number) as Boolean {
    var m = new MatchScore(golden, superTb, proSet);
    var x = seed;
    var guard = 0;
    while (!m.isOver() && guard < 2000) {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        m.point(((x >> 16) % 100) < 52 ? US : THEM);
        guard++;
    }
    Test.assert(m.isOver());
    var w = m.winner();
    Test.assertEqual(m.sets(w), m.setsToWin());
    Test.assert(m.sets(1 - w) < m.setsToWin());
    var n = m.completedSets();
    for (var i = 0; i < n; i++) {
        var stb = superTb && i == 2;
        Test.assertMessage(validSet(m.setScore(i, THEM), m.setScore(i, US), stb, proSet),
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
    var combos = [[false, false, false], [false, true, false], [true, false, false], [true, true, false],
                  [false, false, true], [true, false, true]];
    for (var c = 0; c < combos.size(); c++) {
        var g = combos[c][0] as Boolean;
        var t = combos[c][1] as Boolean;
        var p = combos[c][2] as Boolean;
        for (var seed = 1; seed <= 25; seed++) {
            simulate(g, t, p, seed * 7919);
        }
        logger.debug("golden=" + g + " superTb=" + t + " setTo9=" + p + " ok");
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
        var m = new MatchScore(g, t, false);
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

// Every set that reaches 6-6 is decided by a regular tiebreak (first, second and third set).
(:test)
function testTiebreakInEverySet(logger as Logger) as Boolean {
    var combos = [true, false];
    for (var c = 0; c < combos.size(); c++) {
        var m = new MatchScore(combos[c] as Boolean, false, false);
        for (var s = 0; s < 3; s++) {
            trade(m, 6);
            Test.assertEqual(m.mode(), MODE_TB);
            Test.assertEqual(m.statusLabel(), "TB");
            winPoints(m, s == 1 ? THEM : US, 7);
        }
        Test.assert(m.isOver());
        Test.assertEqual(m.setsSummary(), "6-7 7-6 6-7");
    }
    // With the super tiebreak option, sets 1 and 2 still use a regular tiebreak at 6-6.
    var t = new MatchScore(false, true, false);
    trade(t, 6);
    Test.assertEqual(t.mode(), MODE_TB);
    winPoints(t, US, 7);
    trade(t, 6);
    Test.assertEqual(t.mode(), MODE_TB);
    winPoints(t, THEM, 7);
    Test.assertEqual(t.mode(), MODE_STB);
    Test.assertEqual(t.setsSummary(), "6-7 7-6");
    return true;
}

// One set to 9: 9-7 wins, 8-8 goes to a regular tiebreak, 9-8 wins the match.
(:test)
function testSetToNine(logger as Logger) as Boolean {
    var m = new MatchScore(true, false, true);
    trade(m, 7);                                    // 7-7
    Test.assertEqual(winGames(m, THEM, 1), EV_GAME); // 8-7
    Test.assertEqual(winGames(m, THEM, 1), EV_MATCH); // 9-7
    Test.assertEqual(m.winner(), THEM);
    Test.assertEqual(m.setsSummary(), "9-7");

    var n = new MatchScore(false, false, true);
    trade(n, 5);
    Test.assertEqual(winGames(n, US, 2), EV_GAME);    // 5-7: no set at 6 or 7 games
    trade(n, 1);                                     // 6-8
    winGames(n, THEM, 2);                            // 8-8
    Test.assertEqual(n.mode(), MODE_TB);
    Test.assertEqual(n.statusLabel(), "TB");
    winPoints(n, US, 6);
    winPoints(n, THEM, 6);
    Test.assertEqual(n.pointLabel(THEM), "6");       // no golden point inside the tiebreak
    winPoints(n, US, 1);
    Test.assertEqual(n.point(US), EV_MATCH);         // 6-8 in the tiebreak
    Test.assertEqual(n.setsSummary(), "8-9");
    Test.assertEqual(n.sets(US), 1);
    Test.assert(n.undo());
    Test.assertEqual(n.mode(), MODE_TB);
    Test.assertEqual(n.games(US), 8);

    var r = MatchScore.fromDict(n.toDict()) as MatchScore;
    Test.assert(r.proSet);
    Test.assertEqual(r.mode(), MODE_TB);
    return true;
}

// A match stored by the earlier version (no "p" key) still loads as best of 3.
(:test)
function testLoadsOldStoredMatch(logger as Logger) as Boolean {
    var r = MatchScore.fromDict({"g" => false, "t" => true, "h" => [0, 0, 0, 0]}) as MatchScore;
    Test.assert(!r.proSet);
    Test.assertEqual(r.games(THEM), 1);
    return true;
}

// First serve is chosen once, is undoable, and survives a save / reload.
(:test)
function testChooseServer(logger as Logger) as Boolean {
    var m = new MatchScore(false, false, false);
    Test.assert(m.needsServer());
    Test.assertEqual(m.server(), -1);
    m.chooseServer(US);
    Test.assert(!m.needsServer());
    Test.assertEqual(m.server(), US);
    Test.assertEqual(m.pointLabel(THEM), "0"); // choosing the server is not a point
    m.chooseServer(THEM);                      // ignored once chosen
    Test.assertEqual(m.server(), US);
    Test.assert(m.undo());
    Test.assert(m.needsServer());
    m.chooseServer(THEM);
    winPoints(m, US, 2);
    var r = MatchScore.fromDict(m.toDict()) as MatchScore;
    Test.assertEqual(r.server(), THEM);
    Test.assertEqual(r.pointLabel(US), "30");
    return true;
}

// Serve alternates every game, also across a set won in a normal game.
(:test)
function testServeAlternatesByGame(logger as Logger) as Boolean {
    var m = new MatchScore(true, false, false);
    m.chooseServer(THEM);
    winPoints(m, US, 2);
    Test.assertEqual(m.server(), THEM); // unchanged within a game
    winPoints(m, US, 2);
    Test.assertEqual(m.server(), US);
    winGames(m, THEM, 1);
    Test.assertEqual(m.server(), THEM);
    winGames(m, US, 5);                 // set 1-6 after 7 games
    Test.assertEqual(m.setsSummary(), "1-6");
    Test.assertEqual(m.server(), US);   // 7 games played: THEM served games 1,3,5,7
    Test.assert(m.undo());
    Test.assertEqual(m.server(), THEM);
    return true;
}

// Tiebreak: one serve, then two each; the side receiving first serves the next set.
(:test)
function testServeInTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(false, false, false);
    m.chooseServer(US);
    trade(m, 6);                        // 12 games: US serves game 13 = first TB point
    Test.assertEqual(m.mode(), MODE_TB);
    var expected = [US, THEM, THEM, US, US, THEM, THEM, US];
    for (var i = 0; i < expected.size(); i++) {
        Test.assertEqual(m.server(), expected[i]);
        m.point(i % 2 == 0 ? THEM : US); // keep it level
    }
    winPoints(m, THEM, 3);              // 7-4: set to Them
    Test.assertEqual(m.sets(THEM), 1);
    Test.assertEqual(m.server(), THEM); // US served first in the TB, so Them serves set 2
    Test.assert(m.undo());
    Test.assertEqual(m.server(), THEM); // back in the TB at 6-4: points 10 and 11 are served by Them
    return true;
}

// Super tiebreak uses the tiebreak serve order; no server after the match.
(:test)
function testServeInSuperTiebreak(logger as Logger) as Boolean {
    var m = new MatchScore(true, true, false);
    m.chooseServer(THEM);
    winGames(m, THEM, 6);               // 6 games: Them serves game 7
    winGames(m, US, 6);                 // 12 games: Them serves first STB point
    Test.assertEqual(m.mode(), MODE_STB);
    Test.assertEqual(m.server(), THEM);
    m.point(US);
    Test.assertEqual(m.server(), US);
    m.point(US);
    Test.assertEqual(m.server(), US);
    m.point(US);
    Test.assertEqual(m.server(), THEM);
    winPoints(m, US, 7);
    Test.assert(m.isOver());
    Test.assertEqual(m.server(), -1);
    return true;
}

// Serve court side: right on even points, left on odd, in games and tiebreaks.
(:test)
function testServeSide(logger as Logger) as Boolean {
    var m = new MatchScore(false, false, false);
    Test.assertEqual(m.serveSide(), -1);  // no server yet
    m.chooseServer(THEM);
    Test.assertEqual(m.serveSide(), COURT_RIGHT);
    m.point(US);
    Test.assertEqual(m.serveSide(), COURT_LEFT);
    m.point(US);
    Test.assertEqual(m.serveSide(), COURT_RIGHT);
    winPoints(m, THEM, 3);                 // 40-30 (5 points): left
    Test.assertEqual(m.serveSide(), COURT_LEFT);
    m.point(US);                           // deuce: right
    Test.assertEqual(m.serveSide(), COURT_RIGHT);
    m.point(US);                           // AD: left
    Test.assertEqual(m.serveSide(), COURT_LEFT);
    m.point(THEM);                         // deuce again: right
    Test.assertEqual(m.serveSide(), COURT_RIGHT);

    // Tiebreak: first point right, then the other team left, right, then switch: left, right ...
    var t = new MatchScore(false, false, false);
    t.chooseServer(US);
    trade(t, 6);
    var servers = [US, THEM, THEM, US, US, THEM];
    var sides = [COURT_RIGHT, COURT_LEFT, COURT_RIGHT, COURT_LEFT, COURT_RIGHT, COURT_LEFT];
    for (var i = 0; i < servers.size(); i++) {
        Test.assertEqual(t.server(), servers[i]);
        Test.assertEqual(t.serveSide(), sides[i]);
        t.point(i % 2 == 0 ? THEM : US);
    }

    // Golden point: receivers choose, so no side is shown.
    var g = new MatchScore(true, false, false);
    g.chooseServer(THEM);
    winPoints(g, THEM, 3);
    winPoints(g, US, 3);
    Test.assertEqual(g.server(), THEM);
    Test.assertEqual(g.serveSide(), -1);
    return true;
}
