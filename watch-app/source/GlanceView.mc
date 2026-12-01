import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class GlanceView extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Theme.BG, Theme.BG);
        dc.clear();

        var h = dc.getHeight();
        var pending = ThoughtStore.getPendingCount();
        var lastSync = ThoughtStore.getLastSyncTs();

        // Crisp mini lightbulb emblem on the left
        var iconX = 11;
        var iconY = (h * 0.44).toNumber();
        var bulbColor = (pending > 0) ? Theme.ACCENT_AMBER : Theme.ACCENT_CYAN;
        dc.setColor(bulbColor, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(iconX, iconY - 3, 7);
        dc.fillRectangle(iconX - 3, iconY + 3, 7, 4);
        dc.setColor(Theme.TEXT_MUTED, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(iconX - 2, iconY + 8, 5, 2);

        // Title
        dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            26,
            (h * 0.27).toNumber(),
            Graphics.FONT_GLANCE,
            "QUICK THOUGHT",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Subtitle with live status
        if (pending > 0) {
            dc.setColor(Theme.ACCENT_AMBER, Graphics.COLOR_TRANSPARENT);
            var label = (pending == 1) ? "1 note pending sync" : (pending.toString() + " notes pending sync");
            dc.drawText(
                26,
                (h * 0.72).toNumber(),
                Graphics.FONT_XTINY,
                label,
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        } else if (lastSync > 0) {
            dc.setColor(Theme.ACCENT_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                26,
                (h * 0.72).toNumber(),
                Graphics.FONT_XTINY,
                "Synced " + ThoughtStore.formatTime(lastSync) + "  |  START",
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        } else {
            dc.setColor(Theme.TEXT_MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                26,
                (h * 0.72).toNumber(),
                Graphics.FONT_XTINY,
                "Press START to log",
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }
    }
}
