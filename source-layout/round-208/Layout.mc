// Layout for round-208 screens.
// fr55. First pass from the 240 formulas scaled down: needs tuning.
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const ROUND = true;
    const TIME_Y = 15;  // Top of the time text (centered horizontally)
    const DATE_Y = 6;  // Top of the date text
    const STEPS_Y = 34;  // Top of the step count text
    const BOX_X = 26;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 164;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 225;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 315;  // Text box bottom arc, end angle
    const ARC_R1 = 100;  // Outer (2px) arc radius
    const ARC_R2 = 98;  // Inner (1px) arc radius
    const OPP_X = 138;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 60;
    const SELF_X = 34;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 128;
    const OPP_HUD_X = 17;  // Opponent name/level/HP block
    const OPP_HUD_Y = 57;
    const SELF_HUD_X = 89;  // Player name/level/HP block
    const SELF_HUD_Y = 124;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 25;
}
