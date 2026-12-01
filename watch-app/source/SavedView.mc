import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// Polished confirmation / sync status screen with bezel status ring & wrapped preview
class SavedView extends WatchUi.View {
    // Visual state: 0 = syncing, 1 = success/saved, 2 = offline/warning, 3 = error
    private var mCategory as String;
    private var mSummary as String;
    private var mTimeStr as String;
    private var mStatus as String;
    private var mState as Number;
    private var mTimer as Timer.Timer or Null;

    function initialize(entry as Dictionary, statusText as String, initialState as Number) {
        View.initialize();
        var catObj = entry["category"];
        mCategory = (catObj instanceof String) ? (catObj as String) : "Thought";
        mSummary = ThoughtStore.summarizeEntry(entry);
        var tsObj = entry["ts"];
        mTimeStr = (tsObj instanceof Number && (tsObj as Number) > 0)
            ? ThoughtStore.formatTime(tsObj as Number)
            : "";
        mStatus = statusText;
        mState = initialState;
        mTimer = null;
    }

    function setSyncResult(ok as Boolean, statusText as String) as Void {
        mStatus = statusText;
        if (ok) {
            mState = 1;
        } else if (statusText.find("Queued") != null || statusText.find("offline") != null) {
            mState = 2;
        } else {
            mState = 3;
        }
        // Reset short close timer once final result arrives so user can read it
        restartTimer(1500);
        WatchUi.requestUpdate();
    }

    function onShow() as Void {
        var duration = (mState == 0) ? 4500 : 1800;
        restartTimer(duration);
    }

    function onHide() as Void {
        stopTimer();
        QuickLogNav.clearActiveSavedView(self);
    }

    private function restartTimer(ms as Number) as Void {
        stopTimer();
        mTimer = new Timer.Timer();
        (mTimer as Timer.Timer).start(method(:onAutoClose), ms, false);
    }

    private function stopTimer() as Void {
        if (mTimer != null) {
            (mTimer as Timer.Timer).stop();
            mTimer = null;
        }
    }

    function onAutoClose() as Void {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    private function getStateColor() as Graphics.ColorType {
        if (mState == 1) {
            return Theme.ACCENT_GREEN;
        } else if (mState == 2) {
            return Theme.ACCENT_AMBER;
        } else if (mState == 3) {
            return Theme.ACCENT_CORAL;
        }
        return Theme.ACCENT_CYAN;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var accent = getStateColor();

        dc.setColor(Theme.BG, Theme.BG);
        dc.clear();

        // Outer bezel ring communicating live status
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawCircle(cx, cy, (w / 2) - 3);
        dc.setPenWidth(1);

        // Top icon badge
        var iconY = (h * 0.21).toNumber();
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, iconY, 19);
        dc.setColor(Theme.BG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        if (mState == 3) {
            // Exclamation mark
            dc.drawLine(cx, iconY - 8, cx, iconY + 2);
            dc.fillCircle(cx, iconY + 8, 2);
        } else {
            // Crisp checkmark
            dc.drawLine(cx - 8, iconY, cx - 2, iconY + 7);
            dc.drawLine(cx - 2, iconY + 7, cx + 10, iconY - 7);
        }
        dc.setPenWidth(1);

        // Heading
        var heading = (mTimeStr.length() > 0) ? ("Saved  " + mTimeStr) : "Sync Status";
        dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            cx,
            (h * 0.38).toNumber(),
            Graphics.FONT_SMALL,
            heading,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Category pill badge
        var catColor = Theme.colorForCategory(mCategory);
        var catLabel = mCategory;
        if (catLabel.length() > 14) {
            catLabel = catLabel.substring(0, 13) + ".";
        }
        var pillW = dc.getTextWidthInPixels(catLabel, Graphics.FONT_XTINY) + 22;
        var pillH = 22;
        var pillY = (h * 0.50).toNumber() - (pillH / 2);
        dc.setColor(catColor, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(cx - (pillW / 2), pillY, pillW, pillH, 11);
        dc.drawText(
            cx,
            (h * 0.50).toNumber(),
            Graphics.FONT_XTINY,
            catLabel,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // 2-line wrapped preview of the captured thought
        var line1 = mSummary;
        var line2 = "";
        if (line1.length() > 20) {
            var splitAt = findWrapIndex(line1, 20);
            line2 = Config.trim(line1.substring(splitAt, line1.length()));
            line1 = Config.trim(line1.substring(0, splitAt));
            if (line2.length() > 20) {
                line2 = line2.substring(0, 18) + "..";
            }
        }

        dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
        if (line2.length() > 0) {
            dc.drawText(
                cx,
                (h * 0.63).toNumber(),
                Graphics.FONT_XTINY,
                line1,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
            dc.drawText(
                cx,
                (h * 0.72).toNumber(),
                Graphics.FONT_XTINY,
                line2,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        } else {
            dc.drawText(
                cx,
                (h * 0.66).toNumber(),
                Graphics.FONT_XTINY,
                line1,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        // Bottom live status pill
        var stW = dc.getTextWidthInPixels(mStatus, Graphics.FONT_XTINY) + 20;
        if (stW > w - 50) {
            stW = w - 50;
        }
        var stH = 24;
        var stY = (h * 0.85).toNumber() - (stH / 2);
        dc.setColor(Theme.SURFACE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - (stW / 2), stY, stW, stH, 12);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(cx - (stW / 2), stY, stW, stH, 12);
        dc.drawText(
            cx,
            (h * 0.85).toNumber(),
            Graphics.FONT_XTINY,
            mStatus,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function findWrapIndex(s as String, maxLen as Number) as Number {
        var idx = maxLen;
        while (idx > 8) {
            if (s.substring(idx - 1, idx).equals(" ")) {
                return idx;
            }
            idx--;
        }
        return maxLen;
    }
}

class SavedViewDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
