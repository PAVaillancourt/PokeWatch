using Toybox.WatchUi as Ui;
using Toybox.Math;
using Toybox.Lang;

// A pokemon on screen. Only the opponent and the player's pokemon exist at once.
class Mon {
    var bitmap;
    var name;
    var level;   // Number
    var attack;  // Pokedex.ATK_*, player only
    var x;
    var y;
    var ballX;   // opponent only: where its pokeball is drawn
    var ballY;

    function initialize() {
    }
}

// Pokemon tables. Names and offsets live in data/pokedex.xml and are only
// loaded for the pokemon being shown (opponent levels are in the table), so adding one costs a few bytes
// of code, not a bitmap's worth of memory.
//
// To add a pokemon: add its bitmap to data/drawables.xml, its entry to
// data/pokedex.xml, and a row to one of the lists below.
module Pokedex {
    const ATK_THUNDER = 0;
    const ATK_BUBBLE = 1;
    const ATK_EMBER = 2;
    const ATK_PSYWAVE = 3;

    // Opponents as [bitmap, data, level] rows, by increasing level. A player
    // at level L meets one of the CHOICES opponents nearest L, at or below it;
    // more popular pokemon sit higher within what their evolutions allow
    // (tools/check.py checks the levels). Missingno, last, only shows up at
    // twice the step goal.
    function opponents() {
        return [
            Rez.Drawables.paras,      Rez.JsonData.paras,      3,
            Rez.Drawables.weedle,     Rez.JsonData.weedle,     4,
            Rez.Drawables.seel,       Rez.JsonData.seel,       4,
            Rez.Drawables.nidoranF,   Rez.JsonData.nidoranF,   5,
            Rez.Drawables.ekans,      Rez.JsonData.ekans,      5,
            Rez.Drawables.caterpie,   Rez.JsonData.caterpie,   6,
            Rez.Drawables.venonat,    Rez.JsonData.venonat,    6,
            Rez.Drawables.oddish,     Rez.JsonData.oddish,     7,
            Rez.Drawables.doduo,      Rez.JsonData.doduo,      8,
            Rez.Drawables.shellder,   Rez.JsonData.shellder,   8,
            Rez.Drawables.metapod,    Rez.JsonData.metapod,    9,
            Rez.Drawables.spearow,    Rez.JsonData.spearow,    9,
            Rez.Drawables.kakuna,     Rez.JsonData.kakuna,     9,
            Rez.Drawables.sandshrew,  Rez.JsonData.sandshrew,  11,
            Rez.Drawables.krabby,     Rez.JsonData.krabby,     11,
            Rez.Drawables.abra,       Rez.JsonData.abra,       12,
            Rez.Drawables.meowth,     Rez.JsonData.meowth,     12,
            Rez.Drawables.exeggcute,  Rez.JsonData.exeggcute,  13,
            Rez.Drawables.nidoranM,   Rez.JsonData.nidoranM,   14,
            Rez.Drawables.omanyte,    Rez.JsonData.omanyte,    14,
            Rez.Drawables.charmander, Rez.JsonData.charmander, 15,
            Rez.Drawables.squirtle,   Rez.JsonData.squirtle,   15,
            Rez.Drawables.bulbasaur,  Rez.JsonData.bulbasaur,  15,
            Rez.Drawables.tentacool,  Rez.JsonData.tentacool,  15,
            Rez.Drawables.kabuto,     Rez.JsonData.kabuto,     15,
            Rez.Drawables.bellsprout, Rez.JsonData.bellsprout, 16,
            Rez.Drawables.pidgey,     Rez.JsonData.pidgey,     17,
            Rez.Drawables.rattata,    Rez.JsonData.rattata,    17,
            Rez.Drawables.poliwag,    Rez.JsonData.poliwag,    18,
            Rez.Drawables.drowzee,    Rez.JsonData.drowzee,    18,
            Rez.Drawables.magikarp,   Rez.JsonData.magikarp,   19,
            Rez.Drawables.voltorb,    Rez.JsonData.voltorb,    19,
            Rez.Drawables.zubat,      Rez.JsonData.zubat,      21,
            Rez.Drawables.goldeen,    Rez.JsonData.goldeen,    22,
            Rez.Drawables.diglett,    Rez.JsonData.diglett,    23,
            Rez.Drawables.horsea,     Rez.JsonData.horsea,     23,
            Rez.Drawables.geodude,    Rez.JsonData.geodude,    24,
            Rez.Drawables.gastly,     Rez.JsonData.gastly,     24,
            Rez.Drawables.machop,     Rez.JsonData.machop,     24,
            Rez.Drawables.grimer,     Rez.JsonData.grimer,     24,
            Rez.Drawables.magnemite,  Rez.JsonData.magnemite,  25,
            Rez.Drawables.staryu,     Rez.JsonData.staryu,     26,
            Rez.Drawables.nidorina,   Rez.JsonData.nidorina,   26,
            Rez.Drawables.cubone,     Rez.JsonData.cubone,     27,
            Rez.Drawables.mankey,     Rez.JsonData.mankey,     27,
            Rez.Drawables.dratini,    Rez.JsonData.dratini,    29,
            Rez.Drawables.clefairy,   Rez.JsonData.clefairy,   30,
            Rez.Drawables.ivysaur,    Rez.JsonData.ivysaur,    30,
            Rez.Drawables.rhyhorn,    Rez.JsonData.rhyhorn,    31,
            Rez.Drawables.nidorino,   Rez.JsonData.nidorino,   31,
            Rez.Drawables.psyduck,    Rez.JsonData.psyduck,    32,
            Rez.Drawables.wartortle,  Rez.JsonData.wartortle,  32,
            Rez.Drawables.clefable,   Rez.JsonData.clefable,   33,
            Rez.Drawables.fearow,     Rez.JsonData.fearow,     33,
            Rez.Drawables.pikachu,    Rez.JsonData.pikachu,    34,
            Rez.Drawables.eevee,      Rez.JsonData.eevee,      34,
            Rez.Drawables.vulpix,     Rez.JsonData.vulpix,     34,
            Rez.Drawables.jigglypuff, Rez.JsonData.jigglypuff, 34,
            Rez.Drawables.haunter,    Rez.JsonData.haunter,    34,
            Rez.Drawables.koffing,    Rez.JsonData.koffing,    34,
            Rez.Drawables.growlithe,  Rez.JsonData.growlithe,  34,
            Rez.Drawables.kadabra,    Rez.JsonData.kadabra,    34,
            Rez.Drawables.machoke,    Rez.JsonData.machoke,    34,
            Rez.Drawables.poliwhirl,  Rez.JsonData.poliwhirl,  34,
            Rez.Drawables.graveler,   Rez.JsonData.graveler,   34,
            Rez.Drawables.gloom,      Rez.JsonData.gloom,      34,
            Rez.Drawables.weepinbell, Rez.JsonData.weepinbell, 34,
            Rez.Drawables.charmeleon, Rez.JsonData.charmeleon, 35,
            Rez.Drawables.pidgeotto,  Rez.JsonData.pidgeotto,  35,
            Rez.Drawables.slowpoke,   Rez.JsonData.slowpoke,   36,
            Rez.Drawables.victreebel, Rez.JsonData.victreebel, 36,
            Rez.Drawables.ponyta,     Rez.JsonData.ponyta,     37,
            Rez.Drawables.vileplume,  Rez.JsonData.vileplume,  38,
            Rez.Drawables.parasect,   Rez.JsonData.parasect,   39,
            Rez.Drawables.beedrill,   Rez.JsonData.beedrill,   43,
            Rez.Drawables.golem,      Rez.JsonData.golem,      43,
            Rez.Drawables.sandslash,  Rez.JsonData.sandslash,  44,
            Rez.Drawables.electrode,  Rez.JsonData.electrode,  45,
            Rez.Drawables.poliwrath,  Rez.JsonData.poliwrath,  47,
            Rez.Drawables.wigglytuff, Rez.JsonData.wigglytuff, 48,
            Rez.Drawables.raticate,   Rez.JsonData.raticate,   49,
            Rez.Drawables.farfetchd,  Rez.JsonData.farfetchd,  50,
            Rez.Drawables.persian,    Rez.JsonData.persian,    50,
            Rez.Drawables.kingler,    Rez.JsonData.kingler,    51,
            Rez.Drawables.nidoqueen,  Rez.JsonData.nidoqueen,  52,
            Rez.Drawables.dodrio,     Rez.JsonData.dodrio,     52,
            Rez.Drawables.dragonair,  Rez.JsonData.dragonair,  54,
            Rez.Drawables.hitmonchan, Rez.JsonData.hitmonchan, 54,
            Rez.Drawables.hitmonlee,  Rez.JsonData.hitmonlee,  55,
            Rez.Drawables.venomoth,   Rez.JsonData.venomoth,   55,
            Rez.Drawables.tangela,    Rez.JsonData.tangela,    56,
            Rez.Drawables.muk,        Rez.JsonData.muk,        56,
            Rez.Drawables.lickitung,  Rez.JsonData.lickitung,  57,
            Rez.Drawables.dewgong,    Rez.JsonData.dewgong,    58,
            Rez.Drawables.golduck,    Rez.JsonData.golduck,    58,
            Rez.Drawables.arbok,      Rez.JsonData.arbok,      59,
            Rez.Drawables.hypno,      Rez.JsonData.hypno,      59,
            Rez.Drawables.omastar,    Rez.JsonData.omastar,    60,
            Rez.Drawables.cloyster,   Rez.JsonData.cloyster,   61,
            Rez.Drawables.tentacruel, Rez.JsonData.tentacruel, 61,
            Rez.Drawables.primeape,   Rez.JsonData.primeape,   62,
            Rez.Drawables.seadra,     Rez.JsonData.seadra,     62,
            Rez.Drawables.pinsir,     Rez.JsonData.pinsir,     63,
            Rez.Drawables.butterfree, Rez.JsonData.butterfree, 63,
            Rez.Drawables.weezing,    Rez.JsonData.weezing,    64,
            Rez.Drawables.starmie,    Rez.JsonData.starmie,    65,
            Rez.Drawables.kabutops,   Rez.JsonData.kabutops,   65,
            Rez.Drawables.electabuzz, Rez.JsonData.electabuzz, 66,
            Rez.Drawables.machamp,    Rez.JsonData.machamp,    67,
            Rez.Drawables.exeggutor,  Rez.JsonData.exeggutor,  68,
            Rez.Drawables.dugtrio,    Rez.JsonData.dugtrio,    68,
            Rez.Drawables.magmar,     Rez.JsonData.magmar,     69,
            Rez.Drawables.golbat,     Rez.JsonData.golbat,     69,
            Rez.Drawables.nidoking,   Rez.JsonData.nidoking,   70,
            Rez.Drawables.porygon,    Rez.JsonData.porygon,    71,
            Rez.Drawables.mrMime,     Rez.JsonData.mrMime,     71,
            Rez.Drawables.jolteon,    Rez.JsonData.jolteon,    72,
            Rez.Drawables.rapidash,   Rez.JsonData.rapidash,   72,
            Rez.Drawables.kangaskhan, Rez.JsonData.kangaskhan, 73,
            Rez.Drawables.flareon,    Rez.JsonData.flareon,    74,
            Rez.Drawables.ninetales,  Rez.JsonData.ninetales,  74,
            Rez.Drawables.marowak,    Rez.JsonData.marowak,    75,
            Rez.Drawables.magneton,   Rez.JsonData.magneton,   75,
            Rez.Drawables.slowbro,    Rez.JsonData.slowbro,    76,
            Rez.Drawables.scyther,    Rez.JsonData.scyther,    77,
            Rez.Drawables.tauros,     Rez.JsonData.tauros,     77,
            Rez.Drawables.aerodactyl, Rez.JsonData.aerodactyl, 78,
            Rez.Drawables.seaking,    Rez.JsonData.seaking,    78,
            Rez.Drawables.rhydon,     Rez.JsonData.rhydon,     79,
            Rez.Drawables.chansey,    Rez.JsonData.chansey,    80,
            Rez.Drawables.jynx,       Rez.JsonData.jynx,       80,
            Rez.Drawables.arcanine,   Rez.JsonData.arcanine,   81,
            Rez.Drawables.pidgeot,    Rez.JsonData.pidgeot,    81,
            Rez.Drawables.onix,       Rez.JsonData.onix,       82,
            Rez.Drawables.vaporeon,   Rez.JsonData.vaporeon,   82,
            Rez.Drawables.lapras,     Rez.JsonData.lapras,     83,
            Rez.Drawables.raichu,     Rez.JsonData.raichu,     84,
            Rez.Drawables.venusaur,   Rez.JsonData.venusaur,   84,
            Rez.Drawables.alakazam,   Rez.JsonData.alakazam,   85,
            Rez.Drawables.blastoise,  Rez.JsonData.blastoise,  85,
            Rez.Drawables.gengar,     Rez.JsonData.gengar,     86,
            Rez.Drawables.ditto,      Rez.JsonData.ditto,      87,
            Rez.Drawables.gyarados,   Rez.JsonData.gyarados,   87,
            Rez.Drawables.snorlax,    Rez.JsonData.snorlax,    88,
            Rez.Drawables.dragonite,  Rez.JsonData.dragonite,  88,
            Rez.Drawables.charizard,  Rez.JsonData.charizard,  89,
            Rez.Drawables.moltres,    Rez.JsonData.moltres,    91,
            Rez.Drawables.articuno,   Rez.JsonData.articuno,   92,
            Rez.Drawables.zapdos,     Rez.JsonData.zapdos,     93,
            Rez.Drawables.mew,        Rez.JsonData.mew,        96,
            Rez.Drawables.mewtwo,     Rez.JsonData.mewtwo,     98,
            // Only at twice the step goal
            Rez.Drawables.missingno,  Rez.JsonData.missingno,  99
        ];
    }

    const ROW = 3;      // entries per opponents() row
    const CHOICES = 6;  // opponents to pick from at any level

    // Player pokemon as [bitmap, data] pairs, in YourPokemon setting order.
    function players() {
        return [
            Rez.Drawables.pikachuBack, Rez.JsonData.pikachuBack,
            Rez.Drawables.squirtleBack, Rez.JsonData.squirtleBack,
            Rez.Drawables.flareonBack, Rez.JsonData.flareonBack,
            Rez.Drawables.mewBack, Rez.JsonData.mewBack,
            Rez.Drawables.mewtwoBack, Rez.JsonData.mewtwoBack
        ];
    }

    function attackName(attack) {
        return ["Thunder", "Bubble", "Ember", "Psywave"][attack];
    }

    // Random opponent for a player at the given level; returns its index.
    function randomOpponent(playerLevel) {
        var ids = opponents() as Lang.Array;
        var count = ids.size() / ROW - 1;   // all but Missingno
        var atOrBelow = 0;
        while (atOrBelow < count && (ids[ROW * atOrBelow + 2] as Lang.Number) <= playerLevel) {
            atOrBelow++;
        }
        return Rules.firstChoice(atOrBelow, count, CHOICES) + Math.rand() % CHOICES;
    }

    function missingnoIndex() {
        return opponents().size() / ROW - 1;
    }

    const BALL_DX_MAX = 20;
    const BALL_DY_MAX = 10;

    function clamp(v, lo, hi) {
        return v < lo ? lo : (v > hi ? hi : v);
    }

    function loadOpponent(idx) {
        var ids = opponents() as Lang.Array;
        var mon = new Mon();
        var data = Ui.loadResource(ids[ROW * idx + 1]) as Lang.Array;
        mon.name = data[0];
        mon.level = ids[ROW * idx + 2];
        mon.x = Layout.OPP_X + data[1];
        mon.y = Layout.OPP_Y + data[2];
        // The pokeball follows the sprite's offset, but only within the range
        // the original opponents use, so it never lands on the player's HUD
        // under a small sprite or in the middle of a big one.
        mon.ballX = Layout.OPP_X + clamp(data[1], 0, BALL_DX_MAX);
        mon.ballY = Layout.OPP_Y + clamp(data[2], 0, BALL_DY_MAX);
        mon.bitmap = Ui.loadResource(ids[ROW * idx]);
        return mon;
    }

    // Loads the player pokemon; falls back to Pikachu for an unknown index.
    function loadPlayer(idx) {
        var ids = players() as Lang.Array;
        if (idx == null || idx < 0 || 2 * idx >= ids.size()) {
            idx = 0;
        }
        var mon = new Mon();
        var data = Ui.loadResource(ids[2 * idx + 1]) as Lang.Array;
        mon.name = data[0];
        mon.attack = data[1];
        mon.x = Layout.SELF_X + data[2];
        mon.y = Layout.SELF_Y + data[3];
        mon.level = 4;
        mon.bitmap = Ui.loadResource(ids[2 * idx]);
        return mon;
    }
}
