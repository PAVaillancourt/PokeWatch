// Layout for round-218 screens.
// fenix 5S, vivoactive 4S, FR255S... First tuning pass: smaller fonts, text box raised.
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const SMALL_FONTS = true;  // Smaller name and text box fonts
    const ROUND = true;
    const TIME_Y = 16;  // Top of the time text (centered horizontally)
    const DATE_Y = 6;  // Top of the date text
    const STEPS_Y = 38;  // Top of the step count text
    const BOX_X = 19;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 166;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 220;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 320;  // Text box bottom arc, end angle
    const ARC_R1 = 105;  // Outer (2px) arc radius
    const ARC_R2 = 103;  // Inner (1px) arc radius
    const OPP_X = 148;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 52;
    const SELF_X = 30;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 126;
    const OPP_HUD_X = 18;  // Opponent name/level/HP block
    const OPP_HUD_Y = 52;
    const SELF_HUD_X = 89;  // Player name/level/HP block
    const SELF_HUD_Y = 116;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 23;
}
