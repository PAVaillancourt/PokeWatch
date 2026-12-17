// Layout for round-280 screens.
// fenix 6X/7X/8 51mm, Enduro, Descent Mk2... First pass from the 260 formulas scaled up: needs tuning.
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const SMALL_FONTS = false;  // Smaller name and text box fonts
    const ROUND = true;
    const TIME_Y = 21;  // Top of the time text (centered horizontally)
    const DATE_Y = 9;  // Top of the date text
    const STEPS_Y = 46;  // Top of the step count text
    const BOX_X = 35;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 221;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 224;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 316;  // Text box bottom arc, end angle
    const ARC_R1 = 136;  // Outer (2px) arc radius
    const ARC_R2 = 134;  // Inner (1px) arc radius
    const OPP_X = 186;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 81;
    const SELF_X = 46;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 172;
    const OPP_HUD_X = 27;  // Opponent name/level/HP block
    const OPP_HUD_Y = 75;
    const SELF_HUD_X = 130;  // Player name/level/HP block
    const SELF_HUD_Y = 160;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 25;
}
