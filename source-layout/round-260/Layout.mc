// Layout for round-260 screens.
// vivoactive 4, fenix 6/7/8 47mm, FR255/955... Values unchanged from v1.5.
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const SMALL_FONTS = false;  // Smaller name and text box fonts
    const ROUND = true;
    const TIME_Y = 19;  // Top of the time text (centered horizontally)
    const DATE_Y = 8;  // Top of the date text
    const STEPS_Y = 43;  // Top of the step count text
    const BOX_X = 32;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 205;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 224;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 316;  // Text box bottom arc, end angle
    const ARC_R1 = 126;  // Outer (2px) arc radius
    const ARC_R2 = 124;  // Inner (1px) arc radius
    const OPP_X = 173;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 75;
    const SELF_X = 43;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 160;
    const OPP_HUD_X = 27;  // Opponent name/level/HP block
    const OPP_HUD_Y = 70;
    const SELF_HUD_X = 120;  // Player name/level/HP block
    const SELF_HUD_Y = 150;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 25;
}
