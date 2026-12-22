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

// Pokemon tables. Names, levels and offsets live in data/pokedex.xml and are
// only loaded for the pokemon being shown, so adding one costs a few bytes
// of code, not a bitmap's worth of memory.
//
// To add a pokemon: add its bitmap to data/drawables.xml, its entry to
// data/pokedex.xml, and its two resource ids to one of the lists below.
module Pokedex {
    const ATK_THUNDER = 0;
    const ATK_BUBBLE = 1;
    const ATK_EMBER = 2;
    const ATK_PSYWAVE = 3;

    // Opponents as [bitmap, data] pairs, grouped by tier (see TIER_START).
    function opponents() {
        return [
            // Tier 0
            Rez.Drawables.charmander, Rez.JsonData.charmander,
            Rez.Drawables.bulbasaur, Rez.JsonData.bulbasaur,
            Rez.Drawables.squirtle, Rez.JsonData.squirtle,
            Rez.Drawables.caterpie, Rez.JsonData.caterpie,
            Rez.Drawables.weedle, Rez.JsonData.weedle,
            Rez.Drawables.pidgey, Rez.JsonData.pidgey,
            Rez.Drawables.nidoranF, Rez.JsonData.nidoranF,
            Rez.Drawables.nidoranM, Rez.JsonData.nidoranM,
            Rez.Drawables.oddish, Rez.JsonData.oddish,
            Rez.Drawables.poliwag, Rez.JsonData.poliwag,
            Rez.Drawables.abra, Rez.JsonData.abra,
            Rez.Drawables.machop, Rez.JsonData.machop,
            Rez.Drawables.bellsprout, Rez.JsonData.bellsprout,
            Rez.Drawables.geodude, Rez.JsonData.geodude,
            Rez.Drawables.farfetchd, Rez.JsonData.farfetchd,
            Rez.Drawables.gastly, Rez.JsonData.gastly,
            Rez.Drawables.onix, Rez.JsonData.onix,
            Rez.Drawables.lickitung, Rez.JsonData.lickitung,
            Rez.Drawables.ditto, Rez.JsonData.ditto,
            Rez.Drawables.porygon, Rez.JsonData.porygon,
            Rez.Drawables.dratini, Rez.JsonData.dratini,
            // Tier 1
            Rez.Drawables.ivysaur, Rez.JsonData.ivysaur,
            Rez.Drawables.wartortle, Rez.JsonData.wartortle,
            Rez.Drawables.charmeleon, Rez.JsonData.charmeleon,
            Rez.Drawables.metapod, Rez.JsonData.metapod,
            Rez.Drawables.kakuna, Rez.JsonData.kakuna,
            Rez.Drawables.pidgeotto, Rez.JsonData.pidgeotto,
            Rez.Drawables.rattata, Rez.JsonData.rattata,
            Rez.Drawables.raticate, Rez.JsonData.raticate,
            Rez.Drawables.spearow, Rez.JsonData.spearow,
            Rez.Drawables.fearow, Rez.JsonData.fearow,
            Rez.Drawables.ekans, Rez.JsonData.ekans,
            Rez.Drawables.arbok, Rez.JsonData.arbok,
            Rez.Drawables.pikachu, Rez.JsonData.pikachu,
            Rez.Drawables.sandshrew, Rez.JsonData.sandshrew,
            Rez.Drawables.nidorina, Rez.JsonData.nidorina,
            Rez.Drawables.nidorino, Rez.JsonData.nidorino,
            Rez.Drawables.clefairy, Rez.JsonData.clefairy,
            Rez.Drawables.vulpix, Rez.JsonData.vulpix,
            Rez.Drawables.jigglypuff, Rez.JsonData.jigglypuff,
            Rez.Drawables.wigglytuff, Rez.JsonData.wigglytuff,
            Rez.Drawables.zubat, Rez.JsonData.zubat,
            Rez.Drawables.gloom, Rez.JsonData.gloom,
            Rez.Drawables.paras, Rez.JsonData.paras,
            Rez.Drawables.parasect, Rez.JsonData.parasect,
            Rez.Drawables.venonat, Rez.JsonData.venonat,
            Rez.Drawables.diglett, Rez.JsonData.diglett,
            Rez.Drawables.dugtrio, Rez.JsonData.dugtrio,
            Rez.Drawables.meowth, Rez.JsonData.meowth,
            Rez.Drawables.persian, Rez.JsonData.persian,
            Rez.Drawables.psyduck, Rez.JsonData.psyduck,
            Rez.Drawables.mankey, Rez.JsonData.mankey,
            Rez.Drawables.growlithe, Rez.JsonData.growlithe,
            Rez.Drawables.poliwhirl, Rez.JsonData.poliwhirl,
            Rez.Drawables.kadabra, Rez.JsonData.kadabra,
            Rez.Drawables.machoke, Rez.JsonData.machoke,
            Rez.Drawables.weepinbell, Rez.JsonData.weepinbell,
            Rez.Drawables.tentacool, Rez.JsonData.tentacool,
            Rez.Drawables.graveler, Rez.JsonData.graveler,
            Rez.Drawables.ponyta, Rez.JsonData.ponyta,
            Rez.Drawables.slowpoke, Rez.JsonData.slowpoke,
            Rez.Drawables.magnemite, Rez.JsonData.magnemite,
            Rez.Drawables.doduo, Rez.JsonData.doduo,
            Rez.Drawables.seel, Rez.JsonData.seel,
            Rez.Drawables.grimer, Rez.JsonData.grimer,
            Rez.Drawables.shellder, Rez.JsonData.shellder,
            Rez.Drawables.haunter, Rez.JsonData.haunter,
            Rez.Drawables.drowzee, Rez.JsonData.drowzee,
            Rez.Drawables.krabby, Rez.JsonData.krabby,
            Rez.Drawables.voltorb, Rez.JsonData.voltorb,
            Rez.Drawables.exeggcute, Rez.JsonData.exeggcute,
            Rez.Drawables.cubone, Rez.JsonData.cubone,
            Rez.Drawables.marowak, Rez.JsonData.marowak,
            Rez.Drawables.hitmonlee, Rez.JsonData.hitmonlee,
            Rez.Drawables.hitmonchan, Rez.JsonData.hitmonchan,
            Rez.Drawables.koffing, Rez.JsonData.koffing,
            Rez.Drawables.rhyhorn, Rez.JsonData.rhyhorn,
            Rez.Drawables.chansey, Rez.JsonData.chansey,
            Rez.Drawables.tangela, Rez.JsonData.tangela,
            Rez.Drawables.kangaskhan, Rez.JsonData.kangaskhan,
            Rez.Drawables.horsea, Rez.JsonData.horsea,
            Rez.Drawables.seadra, Rez.JsonData.seadra,
            Rez.Drawables.goldeen, Rez.JsonData.goldeen,
            Rez.Drawables.staryu, Rez.JsonData.staryu,
            Rez.Drawables.mrMime, Rez.JsonData.mrMime,
            Rez.Drawables.jynx, Rez.JsonData.jynx,
            Rez.Drawables.electabuzz, Rez.JsonData.electabuzz,
            Rez.Drawables.magmar, Rez.JsonData.magmar,
            Rez.Drawables.tauros, Rez.JsonData.tauros,
            Rez.Drawables.magikarp, Rez.JsonData.magikarp,
            Rez.Drawables.eevee, Rez.JsonData.eevee,
            Rez.Drawables.omanyte, Rez.JsonData.omanyte,
            Rez.Drawables.kabuto, Rez.JsonData.kabuto,
            Rez.Drawables.dragonair, Rez.JsonData.dragonair,
            // Tier 2
            Rez.Drawables.charizard, Rez.JsonData.charizard,
            Rez.Drawables.blastoise, Rez.JsonData.blastoise,
            Rez.Drawables.venusaur, Rez.JsonData.venusaur,
            Rez.Drawables.butterfree, Rez.JsonData.butterfree,
            Rez.Drawables.beedrill, Rez.JsonData.beedrill,
            Rez.Drawables.pidgeot, Rez.JsonData.pidgeot,
            Rez.Drawables.raichu, Rez.JsonData.raichu,
            Rez.Drawables.sandslash, Rez.JsonData.sandslash,
            Rez.Drawables.nidoqueen, Rez.JsonData.nidoqueen,
            Rez.Drawables.nidoking, Rez.JsonData.nidoking,
            Rez.Drawables.clefable, Rez.JsonData.clefable,
            Rez.Drawables.ninetales, Rez.JsonData.ninetales,
            Rez.Drawables.golbat, Rez.JsonData.golbat,
            Rez.Drawables.vileplume, Rez.JsonData.vileplume,
            Rez.Drawables.venomoth, Rez.JsonData.venomoth,
            Rez.Drawables.golduck, Rez.JsonData.golduck,
            Rez.Drawables.primeape, Rez.JsonData.primeape,
            Rez.Drawables.arcanine, Rez.JsonData.arcanine,
            Rez.Drawables.poliwrath, Rez.JsonData.poliwrath,
            Rez.Drawables.alakazam, Rez.JsonData.alakazam,
            Rez.Drawables.machamp, Rez.JsonData.machamp,
            Rez.Drawables.victreebel, Rez.JsonData.victreebel,
            Rez.Drawables.tentacruel, Rez.JsonData.tentacruel,
            Rez.Drawables.golem, Rez.JsonData.golem,
            Rez.Drawables.rapidash, Rez.JsonData.rapidash,
            Rez.Drawables.slowbro, Rez.JsonData.slowbro,
            Rez.Drawables.magneton, Rez.JsonData.magneton,
            Rez.Drawables.dodrio, Rez.JsonData.dodrio,
            Rez.Drawables.dewgong, Rez.JsonData.dewgong,
            Rez.Drawables.muk, Rez.JsonData.muk,
            Rez.Drawables.cloyster, Rez.JsonData.cloyster,
            Rez.Drawables.gengar, Rez.JsonData.gengar,
            Rez.Drawables.hypno, Rez.JsonData.hypno,
            Rez.Drawables.kingler, Rez.JsonData.kingler,
            Rez.Drawables.electrode, Rez.JsonData.electrode,
            Rez.Drawables.exeggutor, Rez.JsonData.exeggutor,
            Rez.Drawables.weezing, Rez.JsonData.weezing,
            Rez.Drawables.rhydon, Rez.JsonData.rhydon,
            Rez.Drawables.seaking, Rez.JsonData.seaking,
            Rez.Drawables.starmie, Rez.JsonData.starmie,
            Rez.Drawables.scyther, Rez.JsonData.scyther,
            Rez.Drawables.pinsir, Rez.JsonData.pinsir,
            Rez.Drawables.gyarados, Rez.JsonData.gyarados,
            Rez.Drawables.lapras, Rez.JsonData.lapras,
            Rez.Drawables.vaporeon, Rez.JsonData.vaporeon,
            Rez.Drawables.jolteon, Rez.JsonData.jolteon,
            Rez.Drawables.flareon, Rez.JsonData.flareon,
            Rez.Drawables.omastar, Rez.JsonData.omastar,
            Rez.Drawables.kabutops, Rez.JsonData.kabutops,
            Rez.Drawables.aerodactyl, Rez.JsonData.aerodactyl,
            Rez.Drawables.snorlax, Rez.JsonData.snorlax,
            Rez.Drawables.articuno, Rez.JsonData.articuno,
            Rez.Drawables.zapdos, Rez.JsonData.zapdos,
            Rez.Drawables.moltres, Rez.JsonData.moltres,
            Rez.Drawables.dragonite, Rez.JsonData.dragonite,
            Rez.Drawables.mewtwo, Rez.JsonData.mewtwo,
            Rez.Drawables.mew, Rez.JsonData.mew,
            // Tier 3
            Rez.Drawables.missingno, Rez.JsonData.missingno
        ];
    }

    // First opponent of each tier, plus the total count.
    function tierStart() {
        return [0, 21, 94, 151, 152];
    }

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

    // Random opponent of the given tier (0-3); returns its index.
    function randomOpponent(tier) {
        var starts = tierStart() as Lang.Array<Lang.Number>;
        var first = starts[tier];
        return first + Math.rand() % (starts[tier + 1] - first);
    }

    const BALL_DX_MAX = 20;
    const BALL_DY_MAX = 10;

    function clamp(v, lo, hi) {
        return v < lo ? lo : (v > hi ? hi : v);
    }

    function loadOpponent(idx) {
        var ids = opponents() as Lang.Array;
        var mon = new Mon();
        var data = Ui.loadResource(ids[2 * idx + 1]) as Lang.Array;
        mon.name = data[0];
        mon.level = data[1];
        mon.x = Layout.OPP_X + data[2];
        mon.y = Layout.OPP_Y + data[3];
        // The pokeball follows the sprite's offset, but only within the range
        // the original opponents use, so it never lands on the player's HUD
        // under a small sprite or in the middle of a big one.
        mon.ballX = Layout.OPP_X + clamp(data[2], 0, BALL_DX_MAX);
        mon.ballY = Layout.OPP_Y + clamp(data[3], 0, BALL_DY_MAX);
        mon.bitmap = Ui.loadResource(ids[2 * idx]);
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
