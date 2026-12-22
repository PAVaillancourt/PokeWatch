using Toybox.Graphics as Gfx;

// Game rules with no drawing or device access, so source/tests can check them.
module Rules {

    // Steps as a fraction of the goal, scaled to 0..scale (the goal = scale).
    // Missing data or a zero goal counts as no progress.
    function stepProgress(steps, goal, scale) {
        if (steps == null || goal == null || goal <= 0) {
            return 0;
        }
        return ((steps.toFloat() / goal.toFloat()) * scale).toNumber();
    }

    // The player's level, as in Gen 1: from 4 up to 100, reached with the step goal.
    function level(steps, goal) {
        var lvl = stepProgress(steps, goal, 100);
        if (lvl > 100) {
            return 100;
        }
        if (lvl < 4) {
            return 4;
        }
        return lvl;
    }

    // Opponent tier: 0 under 1/3 of the goal, 1 under 2/3, 2 under twice
    // the goal, 3 (Missingno) at twice the goal and beyond.
    function tier(steps, goal) {
        var progress = stepProgress(steps, goal, 3);
        if (progress >= 6) {
            return 3;
        }
        return progress >= 2 ? 2 : progress;
    }

    // Hour as shown on the clock.
    function displayHour(hour, is24Hour) {
        if (is24Hour) {
            return hour;
        }
        if (hour == 0) {
            return 12;
        }
        return hour > 12 ? hour - 12 : hour;
    }

    // Filled width of a health bar whose fillable part is barWidth pixels.
    // Under emptyBelow the bar is drawn empty.
    function healthWidth(barWidth, health, emptyBelow) {
        if (health < emptyBelow) {
            return -3;
        }
        return barWidth * health + 2;
    }

    // Green above half, yellow above yellowMin, red below.
    function healthColor(health, yellowMin) {
        if (health > 0.5) {
            return Gfx.COLOR_GREEN;
        }
        return health > yellowMin ? Gfx.COLOR_YELLOW : Gfx.COLOR_RED;
    }
}
