// Layout for round-240 screens.
// vivoactive 3, fenix 5/6S, FR245/645/745/935/945... Reference layout (values unchanged from v1.5).
// Selected at build time by monkey.jungle. All values in pixels.

module Layout {
    const SMALL_FONTS = false;  // Smaller name and text box fonts
    const ROUND = true;
    const TIME_Y = 18;  // Top of the time text (centered horizontally)
    const DATE_Y = 8;  // Top of the date text
    const STEPS_Y = 40;  // Top of the step count text
    const BOX_X = 30;  // Left edge of the left text box ball (right ball is mirrored)
    const BOX_Y = 190;  // Top of the text box balls; text lines are at BOX_Y + TEXT_DY1/TEXT_DY2
    const BOX_Y2 = 0;  // Rectangular screens only
    const ARC_START = 225;  // Text box bottom arc, start angle (degrees)
    const ARC_END = 315;  // Text box bottom arc, end angle
    const ARC_R1 = 116;  // Outer (2px) arc radius
    const ARC_R2 = 114;  // Inner (1px) arc radius
    const OPP_X = 160;  // Opponent sprite anchor; each pokemon adds its own dx/dy (data/pokedex.xml)
    const OPP_Y = 70;
    const SELF_X = 40;  // Player sprite anchor; each pokemon adds its own dx/dy
    const SELF_Y = 148;
    const OPP_HUD_X = 17;  // Opponent name/level/HP block
    const OPP_HUD_Y = 65;
    const SELF_HUD_X = 105;  // Player name/level/HP block
    const SELF_HUD_Y = 140;
    const TEXT_DY1 = 12;
    const TEXT_DY2 = 25;
}
