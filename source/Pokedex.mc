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
            // Tier 1
            Rez.Drawables.ivysaur, Rez.JsonData.ivysaur,
            Rez.Drawables.wartortle, Rez.JsonData.wartortle,
            // Tier 2
            Rez.Drawables.charizard, Rez.JsonData.charizard,
            Rez.Drawables.blastoise, Rez.JsonData.blastoise,
            // Tier 3
            Rez.Drawables.missingno, Rez.JsonData.missingno
        ];
    }

    // First opponent of each tier, plus the total count.
    function tierStart() {
        return [0, 3, 5, 7, 8];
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

    function loadOpponent(idx) {
        var ids = opponents() as Lang.Array;
        var mon = new Mon();
        var data = Ui.loadResource(ids[2 * idx + 1]) as Lang.Array;
        mon.name = data[0];
        mon.level = data[1];
        mon.x = Layout.OPP_X + data[2];
        mon.y = Layout.OPP_Y + data[3];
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
