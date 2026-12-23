using Toybox.Test;
using Toybox.Graphics as Gfx;
using Toybox.Lang;
using Toybox.Math;

// Unit tests, run in the simulator with tools/test.sh. Functions marked
// (:test) are left out of normal builds. Each guards against a bug that
// shipped once (see the commit history).

(:test)
function testLevelStartsAt4AndReaches100AtGoal(logger) {
    Test.assertEqual(Rules.level(0, 10000), 4);
    Test.assertEqual(Rules.level(300, 10000), 4);
    Test.assertEqual(Rules.level(5000, 10000), 50);
    Test.assertEqual(Rules.level(9999, 10000), 99);
    Test.assertEqual(Rules.level(10000, 10000), 100);
    // 1.5 dropped back to L99 past the goal
    Test.assertEqual(Rules.level(10500, 10000), 100);
    Test.assertEqual(Rules.level(35000, 10000), 100);
    return true;
}

(:test)
function testLevelWithMissingStepData(logger) {
    Test.assertEqual(Rules.level(null, 10000), 4);
    Test.assertEqual(Rules.level(5000, null), 4);
    Test.assertEqual(Rules.level(5000, 0), 4);
    return true;
}

// Missingno only shows up at twice the step goal, and the player always has
// the CHOICES opponents nearest its level to meet.
(:test)
function testOpponentChoice(logger) {
    Test.assertEqual(Rules.missingno(17999, 9000), false);
    Test.assertEqual(Rules.missingno(18000, 9000), true);
    Test.assertEqual(Rules.missingno(null, null), false);
    Test.assertEqual(Rules.firstChoice(0, 150, 6), 0);
    Test.assertEqual(Rules.firstChoice(6, 150, 6), 0);
    Test.assertEqual(Rules.firstChoice(7, 150, 6), 1);
    Test.assertEqual(Rules.firstChoice(150, 150, 6), 144);
    return true;
}

(:test)
function testClockHours(logger) {
    Test.assertEqual(Rules.displayHour(0, false), 12);
    Test.assertEqual(Rules.displayHour(9, false), 9);
    Test.assertEqual(Rules.displayHour(12, false), 12);
    Test.assertEqual(Rules.displayHour(13, false), 1);
    Test.assertEqual(Rules.displayHour(23, false), 11);
    Test.assertEqual(Rules.displayHour(0, true), 0);
    Test.assertEqual(Rules.displayHour(23, true), 23);
    return true;
}

(:test)
function testHealthBar(logger) {
    // Opponent bar: empty under 10%, red at 21% and below
    Test.assertEqual(Rules.healthWidth(72, 0.05, 0.1), -3);
    Test.assertEqual(Math.round(Rules.healthWidth(72, 1.0, 0.1)).toNumber(), 74);
    Test.assertEqual(Math.round(Rules.healthWidth(72, 0.5, 0.1)).toNumber(), 38);
    Test.assertEqual(Rules.healthColor(1.0, 0.21), Gfx.COLOR_GREEN);
    Test.assertEqual(Rules.healthColor(0.5, 0.21), Gfx.COLOR_YELLOW);
    Test.assertEqual(Rules.healthColor(0.3, 0.21), Gfx.COLOR_YELLOW);
    Test.assertEqual(Rules.healthColor(0.21, 0.21), Gfx.COLOR_RED);
    // Battery bar: empty only under 1%
    Test.assertEqual(Rules.healthWidth(72, 0.0, 0.01), -3);
    Test.assert(Rules.healthWidth(72, 0.02, 0.01) > 0);
    return true;
}

// Every opponent loads, levels only go up, and a player at any level meets
// at least 4 different opponents, none above its level once it can.
(:test)
function testPokedexOpponents(logger) {
    var ids = Pokedex.opponents();
    var count = ids.size() / Pokedex.ROW;
    var prev = 0;
    for (var i = 0; i < count; i++) {
        var mon = Pokedex.loadOpponent(i);
        Test.assertMessage(mon.name instanceof Lang.String && mon.name.length() > 0, "opponent " + i + " has no name");
        Test.assertMessage(mon.level >= prev && mon.level <= 100, "opponent " + i + " level " + mon.level);
        prev = mon.level;
        Test.assertMessage(mon.bitmap != null, "opponent " + i + " has no bitmap");
        var bdx = mon.ballX - Layout.OPP_X;
        var bdy = mon.ballY - Layout.OPP_Y;
        Test.assertMessage(bdx >= 0 && bdx <= 20 && bdy >= 0 && bdy <= 10,
            "opponent " + i + " pokeball offset " + bdx + "," + bdy);
        mon = null;
    }
    Test.assertEqual(Pokedex.loadOpponent(Pokedex.missingnoIndex()).name, "Missingno");
    var lowest = ids[Pokedex.ROW * (Pokedex.CHOICES - 1) + 2];
    for (var lvl = 4; lvl <= 100; lvl += 8) {
        var seen = {};
        for (var n = 0; n < 40; n++) {
            var idx = Pokedex.randomOpponent(lvl);
            var oppLevel = ids[Pokedex.ROW * idx + 2];
            Test.assertMessage(idx >= 0 && idx < Pokedex.missingnoIndex(), "level " + lvl + " picked opponent " + idx);
            Test.assertMessage(oppLevel <= lvl || oppLevel <= lowest, "level " + lvl + " met a level " + oppLevel);
            seen.put(idx, true);
        }
        Test.assertMessage(seen.size() >= 4, "level " + lvl + " met only " + seen.size() + " opponents");
    }
    return true;
}

// Every player pokemon loads; a bad setting value falls back to the first one.
(:test)
function testPokedexPlayers(logger) {
    var count = Pokedex.players().size() / 2;
    for (var i = 0; i < count; i++) {
        var mon = Pokedex.loadPlayer(i);
        Test.assertMessage(mon.bitmap != null, "player " + i + " has no bitmap");
        Test.assertMessage(mon.attack >= 0 && mon.attack <= 3, "player " + i + " attack " + mon.attack);
        mon = null;
    }
    Test.assertEqual(Pokedex.loadPlayer(count).name, Pokedex.loadPlayer(0).name);
    Test.assertEqual(Pokedex.loadPlayer(null).name, Pokedex.loadPlayer(0).name);
    return true;
}

// Waking up starts one repeating timer and a fresh battle, even when the
// previous animation was interrupted halfway (health bar stuck empty, or a
// second timer piling up: the 1.5.0 "IQ logo" bug).
(:test)
function testWakeUpResetsBattleAndReusesTimer(logger) {
    var view = new PokeWatchView();
    view.onExitSleep();
    var timer = view.timer;
    Test.assertMessage(timer != null, "no timer after waking up");
    Test.assertMessage(view.isAnimating, "not animating after waking up");

    // Interrupted mid-battle
    view.sceneIdx = 7;
    view.healthRemaining = 0.0;
    view.yOffset = 4;
    view.onEnterSleep();
    Test.assertMessage(!view.isAnimating, "still animating after sleep");

    view.onExitSleep();
    Test.assertEqual(view.sceneIdx, 0);
    Test.assertEqual(view.healthRemaining, 1.0);
    Test.assertEqual(view.yOffset, 0);
    Test.assertMessage(view.timer == timer, "a second timer was created");
    view.onEnterSleep();
    return true;
}

// A new opponent once per wrist raise: redraws in low power mode or during a
// battle keep it (picking on every redraw at the start of a battle made the
// pokeball jump around).
(:test)
function testOneOpponentPerWake(logger) {
    // Only the opponent choice matters here: drawing is clipped to a tiny
    // full-color buffer (anti-aliased fonts need one), which saves memory.
    var bmp = new Gfx.BufferedBitmap({:width => 8, :height => 8});
    var dc = bmp.getDc();
    var view = new PokeWatchView();
    view.onLayout(dc);
    view.onShow();
    view.onUpdate(dc);
    Test.assertMessage(view.opponent != null, "no opponent after the first draw");
    var shown = view.opponentIdx;
    for (var i = 0; i < 5; i++) {
        view.onUpdate(dc);   // low power mode, once a minute
    }
    Test.assertEqual(view.opponentIdx, shown);

    view.onExitSleep();
    Test.assertMessage(view.pickOpponent, "waking up does not ask for a new opponent");
    view.onUpdate(dc);
    Test.assertMessage(!view.pickOpponent, "the new opponent was not picked");
    shown = view.opponentIdx;
    for (var i = 0; i < 100 && view.isAnimating; i++) {
        view.onUpdate(dc);   // the whole battle, scene 0 included
        Test.assertEqual(view.opponentIdx, shown);
    }
    view.onEnterSleep();
    view.onUpdate(dc);       // the redraw on going to sleep
    view.onUpdate(dc);
    Test.assertEqual(view.opponentIdx, shown);
    return true;
}
