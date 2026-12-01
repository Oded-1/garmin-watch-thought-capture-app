import Toybox.Graphics;
import Toybox.Lang;

// High-contrast 64-color MIP palette tuned for Garmin Forerunner 255
(:glance)
module Theme {
    const BG = Graphics.COLOR_BLACK;
    const SURFACE = 0x1A1A1A;
    const SURFACE_ACTIVE = 0x002B40;
    const BORDER_SUBTLE = 0x555555;
    const TEXT_PRIMARY = Graphics.COLOR_WHITE;
    const TEXT_MUTED = Graphics.COLOR_LT_GRAY;

    const ACCENT_CYAN = 0x00AAFF;
    const ACCENT_GREEN = 0x00DD55;
    const ACCENT_AMBER = 0xFFAA00;
    const ACCENT_CORAL = 0xFF5555;
    const ACCENT_PURPLE = 0xAA55FF;

    function colorForCategory(category as String) as Graphics.ColorType {
        if (category.equals("To-do")) {
            return ACCENT_CYAN;
        } else if (category.equals("Respond")) {
            return 0xFF55AA;
        } else if (category.equals("Idea")) {
            return ACCENT_PURPLE;
        } else if (category.equals("Health")) {
            return ACCENT_GREEN;
        } else if (category.equals("Personal")) {
            return 0x00CCCC;
        } else if (category.equals("School")) {
            return 0x5588FF;
        } else if (category.equals("Project")) {
            return ACCENT_AMBER;
        } else if (category.equals("Shopping")) {
            return 0xFF8800;
        } else if (category.equals("Free Note")) {
            return ACCENT_CYAN;
        }
        return Graphics.COLOR_LT_GRAY;
    }
}
