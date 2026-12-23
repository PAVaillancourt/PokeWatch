/**
 * Pierre Antoine Vaillancourt
 * (c) 2019
 */

using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.System as Sys;
using Toybox.Lang as Lang;
using Toybox.Application as App;
using Toybox.ActivityMonitor;
using Toybox.Timer as Timer;
using Toybox.Math;

// Positions come from the Layout module (source-layout/<screen>/Layout.mc).
// Offsets written inline below are relative to a sprite or a text block and
// do not depend on the screen size.
class PokeWatchView extends Ui.WatchFace {

    // Animation
    var timer = null;
    var isAnimating = false;
    var sceneIdx = 0;
    var yOffset = 0;
    var sceneRepeat1 = 0;
    var sceneRepeat2 = 0;
    var healthRemaining = 1.0;

    // Screen
    var canvasW = 0;
    var canvasH = 0;

    // Pokemon on screen (see Pokedex.mc)
    var opponent = null;
    var opponentIdx = -1;
    var pickOpponent = true;  // a new opponent at the next draw
    var pokemonSelf = null;
    var attackBmp1 = null; // Thunderbolts, or small ember
    var attackBmp2 = null; // Big ember

    // Common resources
    var healthEmpty = null;
    var halfBorderEnemy = null;
    var halfBorderSelf = null;
    var pokeball = null;
    var pokeballOpening = null;
    var boxBall = null;

    // Fonts
    var pokeTime = null;
    var pokeTextMedium = null;
    var pokeTextSmall = null;
    var pokeTextTinyBold = null;
    var pokeTextBox = null;

    // Settings
    var settingsChanged = true;
    var showDate = false;
    var showSteps = false;
    var is24Hour = true;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        canvasW = dc.getWidth();
        canvasH = dc.getHeight();

        pokeTime = Ui.loadResource(Rez.Fonts.pokeTime);
        pokeTextSmall = Ui.loadResource(Rez.Fonts.pokeTextSmall);
        if (Layout.SMALL_FONTS) {
            pokeTextMedium = Ui.loadResource(Rez.Fonts.pokeTextMediumSmall);
            pokeTextBox = Ui.loadResource(Rez.Fonts.pokeTextBoxSmall);
        } else {
            pokeTextMedium = Ui.loadResource(Rez.Fonts.pokeTextMedium);
            pokeTextBox = pokeTextSmall;
        }
        pokeTextTinyBold = Ui.loadResource(Rez.Fonts.pokeTextTinyBold);

        boxBall = Ui.loadResource(Rez.Drawables.boxBall);
        healthEmpty = Ui.loadResource(Rez.Drawables.healthEmpty);
        halfBorderEnemy = Ui.loadResource(Rez.Drawables.halfBorderEnemy);
        halfBorderSelf = Ui.loadResource(Rez.Drawables.halfBorderSelf);
        pokeball = Ui.loadResource(Rez.Drawables.pokeball);
        pokeballOpening = Ui.loadResource(Rez.Drawables.pokeballOpening);
    }

    function onShow() {
        is24Hour = Sys.getDeviceSettings().is24Hour;
    }

    function onUpdate(dc) {
        if (settingsChanged) {
            applySettings();
        }

        // Clear canvas
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_WHITE);
        dc.clear();
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);

        // Draw "constant" components
        drawTime(dc);
        if (showDate) {
            drawDate(dc);
        }
        if (showSteps) {
            drawSteps(dc);
        }
        drawSelf(dc);
        drawInfoBox(dc);

        // A new opponent once per wrist raise. Picking on every redraw at the
        // start of a battle made the pokeball jump around in low power mode
        // (once a minute) and on brief wake-ups.
        if (pickOpponent || opponent == null) {
            selectOpponent();
            pickOpponent = false;
        }

        // No animation in low power mode
        if (!isAnimating) {
            drawPokeBall(dc);
            return;
        }

        /**
        Since the system updates the screen every second, to keep some scenes
        longer, we have to use sceneRepeat variables.
        */
        switch (sceneIdx) {
            case 0:
                // Waiting screen
                drawPokeBall(dc);
                sceneRepeat2 = 2;
                break;
            case 1:
                // A wild pokemon appears!
                drawOpponent(dc);
                drawOpeningPokeBall(dc);
                writeLines(dc, "Wild " + opponent.name, "appeared!");
                if (sceneRepeat2 > 0) {
                    sceneRepeat2--;
                    sceneIdx--;
                }
                sceneRepeat1 = 2;
                break;
            case 2:
                // Opponent visible
                drawOpponent(dc);
                if (sceneRepeat1 > 0) {
                    sceneRepeat1--;
                    sceneIdx--;
                }
                sceneRepeat2 = 3;
                break;
            case 3:
                // Pokemon uses its attack!
                drawOpponent(dc);
                writeAttack(dc);
                if (sceneRepeat2 > 0) {
                    sceneRepeat2--;
                    sceneIdx--;
                }
                break;
            case 4:
                // Frame 1/3 of attack
                drawOpponent(dc);
                drawAttack(1, dc);
                writeAttack(dc);
                break;
            case 5:
                // Frame 2/3 of attack
                if (pokemonSelf.attack == Pokedex.ATK_THUNDER) {
                    // Thunderbolts visible, black background
                    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_BLACK);
                    dc.clear();
                    drawTime(dc);
                    drawSelf(dc);
                    drawInfoBox(dc);
                }
                drawOpponent(dc);
                writeAttack(dc);
                drawAttack(2, dc);
                break;
            case 6:
                // Frame 3/3 of attack
                drawOpponent(dc);
                writeAttack(dc);
                drawAttack(3, dc);
                break;
            case 7:
                // Opponent loses health
                drawOpponent(dc);
                if (healthRemaining > 0.1) {
                    sceneIdx--;
                    healthRemaining -= 0.20;
                }
                break;
            case 8:
                // Opponent faints (slides down)
                if (yOffset < 100) {
                    drawOpponent(dc);
                    yOffset += 20;
                    // Hide what slid below the ground, then redraw only what that
                    // erased: anti-aliased text drawn twice turns bold.
                    var maskY = opponent.y + opponent.bitmap.getHeight() + 10;
                    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_WHITE);
                    dc.fillRectangle(opponent.x, maskY, 70, 80);
                    dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
                    dc.setClip(opponent.x, maskY, 70, 80);
                    drawSelf(dc);
                    drawInfoBox(dc);
                    dc.clearClip();
                    sceneIdx--;
                }
                sceneRepeat2 = 3;
                sceneRepeat1 = 3;
                break;
            case 9:
                // Opponent fainted!
                yOffset = 0;
                healthRemaining = 1.0;
                if (sceneRepeat2 > 0) {
                    sceneRepeat2--;
                    sceneIdx--;
                    writeLines(dc, "Enemy " + opponent.name, "fainted!");
                }
                break;
            case 10:
                // Victory!
                if (sceneRepeat1 > 0) {
                    sceneRepeat1--;
                    sceneIdx--;
                    writeLines(dc, "Victory!", null);
                    break;
                }
                // Animation done: no need to wake up twice a second anymore
                isAnimating = false;
                stopTimer();
                break;
            default:
                sceneIdx = -1;
                break;
        }

        sceneIdx++;
    }

    function onHide() {
        stopAnimation();
    }

    function timerCallback() {
        Ui.requestUpdate();
    }

    // The user has just looked at their watch. Timers and animations may be started here.
    function onExitSleep() {
        try {
            resetAnimation();
            isAnimating = true;
            pickOpponent = true;
            if (timer == null) {
                timer = new Timer.Timer();
            }
            timer.start(method(:timerCallback), 500, true);
        } catch (ex) {
            onEnterSleep();
        }
    }

    function onEnterSleep() {
        stopAnimation();
    }

    // Sets a "settings changed" flag for the next screen update
    function onSettingsChanged() {
        settingsChanged = true;
    }

    function stopTimer() {
        if (timer != null) {
            timer.stop();
        }
    }

    function resetAnimation() {
        sceneIdx = 0;
        healthRemaining = 1.0;
        yOffset = 0;
    }

    function stopAnimation() {
        stopTimer();
        resetAnimation();
        isAnimating = false;
        Ui.requestUpdate();
    }

    function applySettings() {
        var props = App.Properties;

        // Free the current pokemon before loading the next one, so both are
        // never in memory at the same time.
        pokemonSelf = null;
        attackBmp1 = null;
        attackBmp2 = null;
        pokemonSelf = Pokedex.loadPlayer(props.getValue("YourPokemon"));

        var customName = props.getValue("CustomName");
        if (customName != null && !customName.equals("")) {
            pokemonSelf.name = customName;
        }

        // Only the selected pokemon's attack is loaded
        if (pokemonSelf.attack == Pokedex.ATK_THUNDER) {
            attackBmp1 = Ui.loadResource(Rez.Drawables.thunderbolts);
        } else if (pokemonSelf.attack == Pokedex.ATK_EMBER) {
            attackBmp1 = Ui.loadResource(Rez.Drawables.emberSmall);
            attackBmp2 = Ui.loadResource(Rez.Drawables.emberBig);
        }

        showDate = props.getValue("ShowDate") == true;
        showSteps = props.getValue("ShowSteps") == true;
        settingsChanged = false;
    }

    // Picks an opponent first based on % of step goal, then randomly
    function selectOpponent() {
        var info = ActivityMonitor.getInfo();
        var idx = Rules.missingno(info.steps, info.stepGoal)
            ? Pokedex.missingnoIndex()
            : Pokedex.randomOpponent(Rules.level(info.steps, info.stepGoal));
        if (idx != opponentIdx) {
            opponent = null; // Free the old bitmap first
            opponent = Pokedex.loadOpponent(idx);
            opponentIdx = idx;
        }
    }

    function drawTime(dc) {
        var clockTime = Sys.getClockTime();
        var hour = Rules.displayHour(clockTime.hour, is24Hour);
        var timeString = Lang.format("$1$:$2$", [hour, clockTime.min.format("%02d")]);
        dc.drawText(canvasW / 2, Layout.TIME_Y, pokeTime, timeString, Gfx.TEXT_JUSTIFY_CENTER);
    }

    function drawDate(dc) {
        var date = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateString = Lang.format("$1$ $2$", [date.month, date.day]);
        dc.drawText(canvasW / 2, Layout.DATE_Y, pokeTextSmall, dateString, Gfx.TEXT_JUSTIFY_CENTER);
    }

    function drawSteps(dc) {
        var steps = ActivityMonitor.getInfo().steps;
        if (steps == null) {
            steps = 0;
        }
        dc.drawText(canvasW / 2, Layout.STEPS_Y, pokeTextSmall, steps.toString(), Gfx.TEXT_JUSTIFY_CENTER);
    }

    // Writes one or two lines of text in the text box
    function writeLines(dc, line1, line2) {
        dc.drawText(canvasW / 2, Layout.BOX_Y + Layout.TEXT_DY1, pokeTextBox, line1, Gfx.TEXT_JUSTIFY_CENTER);
        if (line2 != null) {
            dc.drawText(canvasW / 2, Layout.BOX_Y + Layout.TEXT_DY2, pokeTextBox, line2, Gfx.TEXT_JUSTIFY_CENTER);
        }
    }

    function writeAttack(dc) {
        writeLines(dc, pokemonSelf.name + " used", Pokedex.attackName(pokemonSelf.attack) + "!");
    }

    // Last ink rows of the pokeball bitmaps (checked by tools/check.py)
    const BALL_INK_BOTTOM = 20;
    const OPENING_INK_BOTTOM = 31;

    // Keeps a pokeball's ink 1 px above the player's name, which it would
    // otherwise touch under small opponents on most screens.
    function ballTop(y, inkBottom) {
        var max = Layout.SELF_HUD_Y - 2 - inkBottom;
        return y < max ? y : max;
    }

    function drawPokeBall(dc) {
        dc.drawBitmap(opponent.ballX, ballTop(opponent.ballY + 35, BALL_INK_BOTTOM), pokeball);
    }

    function drawOpeningPokeBall(dc) {
        dc.drawBitmap(opponent.ballX + 10, ballTop(opponent.ballY + 35, OPENING_INK_BOTTOM), pokeballOpening);
    }

    function drawAttack(frame, dc) {
        switch (pokemonSelf.attack) {
            case Pokedex.ATK_THUNDER:
                drawThunderBolts(dc);
                break;
            case Pokedex.ATK_PSYWAVE:
                drawPsywave(frame, dc);
                break;
            case Pokedex.ATK_EMBER:
                drawEmbers(frame, dc);
                break;
            case Pokedex.ATK_BUBBLE:
                drawBubbles(frame, dc);
                break;
            default:
                break;
        }
    }

    function drawThunderBolts(dc) {
        var bmpW = opponent.bitmap.getWidth();
        var centerX = opponent.x + bmpW / 2;
        var centerY = opponent.y + opponent.bitmap.getHeight() / 2;
        dc.setColor(Gfx.COLOR_YELLOW, Gfx.COLOR_WHITE);
        dc.fillCircle(centerX, centerY, bmpW / 3.5);
        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
        dc.drawBitmap(centerX - attackBmp1.getWidth() / 2, centerY - attackBmp1.getHeight() / 2, attackBmp1);
    }

    // Draws a double-colored, double-layered ellipse
    function drawPsyEllipse(x, y, radX, radY, dc) {
        // Outer ellipse
        dc.setColor(Gfx.COLOR_PURPLE, Gfx.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawEllipse(x, y, radX, radY);

        // Inner (white) ellipse
        dc.setPenWidth(2);
        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
        dc.drawEllipse(x, y, radX, radY);

        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
    }

    function drawPsywave(frame, dc) {
        var x = pokemonSelf.x + pokemonSelf.bitmap.getWidth();
        var y = pokemonSelf.y;

        // Frames 2 and 3 add the far ellipses to the near ones
        if (frame >= 2) {
            drawPsyEllipse(x + 50, y - 40, 13, 22, dc);
            drawPsyEllipse(x + 65, y - 28, 13, 22, dc);
            drawPsyEllipse(x + 22, y - 20, 10, 22, dc);
            drawPsyEllipse(x + 37, y - 8, 10, 22, dc);
        }
        drawPsyEllipse(x - 10, y, 7, 13, dc);
        drawPsyEllipse(x + 5, y + 12, 7, 13, dc);
    }

    function drawEmbers(frame, dc) {
        var ember = frame == 2 ? attackBmp2 : attackBmp1;
        var x = opponent.x;
        var y = opponent.y + opponent.bitmap.getHeight() - ember.getHeight();
        dc.drawBitmap(x, y, ember);
        dc.drawBitmap(x + 25, y, ember);
    }

    function drawBubbles(frame, dc) {
        var x = pokemonSelf.x + pokemonSelf.bitmap.getWidth();
        var y = pokemonSelf.y;
        var small = 5;
        var big = 11;
        var bx;
        var by;

        // Frames 2 and 3 add the far bubbles to the near ones
        if (frame >= 2) {
            bx = x + big * 8 - 15;
            by = y - big * 4;

            // Small bubbles
            dc.setPenWidth(2);
            drawSmallBubble(bx - 5, by - big - small - 3, small, dc);
            drawSmallBubble(bx + big + small + 5, by + big + 2, small, dc);
            drawSmallBubble(bx - 3, by + big + small + 1, small, dc);

            // Big bubbles
            dc.setPenWidth(3);
            dc.drawArc(bx + 3, by - big, big, Gfx.ARC_CLOCKWISE, 105, 0);
            dc.drawArc(bx, by, big, Gfx.ARC_CLOCKWISE, 0, 88);
            dc.drawCircle(bx + big, by - 4, big);
        }

        bx = x + big * 4 - 1;
        by = y - 10;

        // Small bubbles
        dc.setPenWidth(2);
        drawSmallBubble(bx - small, by - big - small - 3, small, dc);
        drawSmallBubble(bx + small + 1, by - big - small + 1, small, dc);
        drawSmallBubble(bx - small, by + big + small + 3, small, dc);
        drawSmallBubble(bx + big + small + 2, by + small, small, dc);

        // Big bubbles
        dc.setPenWidth(3);
        dc.drawCircle(bx - big * 2 - 8, by, big);
        dc.drawCircle(bx, by, big);
    }

    // Draws a single small bubble with an interior arc for 3d effect
    function drawSmallBubble(x, y, radius, dc) {
        dc.drawCircle(x, y, radius);
        dc.drawArc(x, y, radius - 1, Gfx.ARC_CLOCKWISE, 0, 270);
    }

    function drawOpponent(dc) {
        var x = Layout.OPP_HUD_X;
        var y = Layout.OPP_HUD_Y;

        drawHealth(dc, x + 29, y + 34, healthRemaining, 0.1, 0.21);
        dc.drawText(x, y, pokeTextMedium, opponent.name.toUpper(), Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + 28, y + 15, pokeTextSmall, ":L" + opponent.level, Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + 3, y + 30, pokeTextTinyBold, "HP:", Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawBitmap(x - 12, y + 15, halfBorderEnemy);
        dc.drawBitmap(x + 27, y + 32, healthEmpty);
        // Sprite last: on small screens it can overlap the border's tip
        dc.drawBitmap(opponent.x, opponent.y + yOffset, opponent.bitmap);
    }

    // Draws the player's pokemon and its info block. Like in Gen 1, the
    // level goes from 4 to 100; it reaches 100 with the step goal.
    function drawSelf(dc) {
        var x = Layout.SELF_HUD_X;
        var y = Layout.SELF_HUD_Y;
        var info = ActivityMonitor.getInfo();
        var level = Rules.level(info.steps, info.stepGoal);

        dc.drawText(x, y, pokeTextMedium, pokemonSelf.name.toUpper(), Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + 50, y + 15, pokeTextSmall, ":L" + level, Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawText(x, y + 30, pokeTextTinyBold, "HP:", Gfx.TEXT_JUSTIFY_LEFT);
        dc.drawBitmap(x + 25, y + 32, healthEmpty);
        // Our health is the battery level
        var battery = Sys.getSystemStats().battery;
        drawHealth(dc, x + 27, y + 34, battery == null ? 0 : battery / 100, 0.01, 0.20);
        dc.drawBitmap(x - 10, y + 20, halfBorderSelf);
        dc.drawBitmap(pokemonSelf.x, pokemonSelf.y, pokemonSelf.bitmap);
    }

    // Fills a health bar (empty under emptyBelow). Green above 50%, yellow above yellowMin, red below.
    function drawHealth(dc, x, y, health, emptyBelow, yellowMin) {
        var width = Rules.healthWidth(healthEmpty.getWidth() - 6, health, emptyBelow);
        dc.setColor(Rules.healthColor(health, yellowMin), Gfx.COLOR_WHITE);
        dc.fillRectangle(x, y, Math.round(width), 2);

        dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_TRANSPARENT);
    }

    // Text box at the bottom. Round screens: a line between two balls,
    // closed by a double arc. Rectangular screens: a double frame with a
    // ball in each corner. Double lines are thick inside, thin outside.
    function drawInfoBox(dc) {
        var ballW = boxBall.getWidth();
        var ballH = boxBall.getHeight();
        var leftX = Layout.BOX_X;
        var rightX = canvasW - Layout.BOX_X - ballW;
        var y = Layout.BOX_Y;

        if (Layout.ROUND) {
            dc.setPenWidth(2);
            dc.drawLine(leftX + ballW, y + ballH / 2 + 1, rightX, y + ballH / 2 + 1);
            dc.drawArc(canvasW / 2, canvasH / 2, Layout.ARC_R1, Gfx.ARC_COUNTER_CLOCKWISE, Layout.ARC_START, Layout.ARC_END);
            dc.setPenWidth(1);
            dc.drawLine(leftX + ballW - 1, y + ballH / 2 - 2, rightX + 1, y + ballH / 2 - 2);
            dc.drawArc(canvasW / 2, canvasH / 2, Layout.ARC_R2, Gfx.ARC_COUNTER_CLOCKWISE, Layout.ARC_START, Layout.ARC_END);
        } else {
            var bottomY = Layout.BOX_Y2;
            var midH = ballH / 2;
            var midW = ballW / 2;

            dc.setPenWidth(2);
            dc.drawLine(leftX + ballW, y + midH + 1, rightX, y + midH + 1);                     // top
            dc.drawLine(leftX + ballW, bottomY + midH - 1, rightX, bottomY + midH - 1);         // bottom
            dc.drawLine(leftX + midW + 1, y + ballH, leftX + midW + 1, bottomY);                // left
            dc.drawLine(rightX + midW - 1, y + ballH, rightX + midW - 1, bottomY);              // right

            dc.setPenWidth(1);
            dc.drawLine(leftX + ballW - 1, y + midH - 2, rightX + 1, y + midH - 2);
            dc.drawLine(leftX + ballW - 1, bottomY + midH + 2, rightX + 1, bottomY + midH + 2);
            dc.drawLine(leftX + midW - 2, y + ballH - 1, leftX + midW - 2, bottomY + 1);
            dc.drawLine(rightX + midW + 2, y + ballH - 1, rightX + midW + 2, bottomY + 1);

            dc.drawBitmap(leftX, bottomY, boxBall);
            dc.drawBitmap(rightX, bottomY, boxBall);
        }

        dc.drawBitmap(leftX, y, boxBall);
        dc.drawBitmap(rightX, y, boxBall);
    }
}
