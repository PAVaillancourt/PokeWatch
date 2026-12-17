// Layout for round-208 screens.
// fr55. First tuning pass: smaller fonts, text box raised.
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const SMALL_FONTS = true;  // Smaller name and text box fonts
    const ROUND = true;
    const TIME_Y = 15;  // Top of the time text (centered horizontally)
    const DATE_Y = 5;  // Top of the date text
    const STEPS_Y = 37;  // Top of the step count text
    const BOX_X = 18;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 158;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 220;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 320;  // Text box bottom arc, end angle
    const ARC_R1 = 100;  // Outer (2px) arc radius
    const ARC_R2 = 98;  // Inner (1px) arc radius
    const OPP_X = 135;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 44;
    const SELF_X = 22;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 116;
    const OPP_HUD_X = 18;  // Opponent name/level/HP block
    const OPP_HUD_Y = 50;
    const SELF_HUD_X = 80;  // Player name/level/HP block
    const SELF_HUD_Y = 108;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 23;
}
