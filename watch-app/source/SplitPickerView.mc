import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Production 3-Way Split Keyboard tailored for 260x260 round 5-button Forerunner 255:
// Any letter A-Z or SPACE in exactly 3 short taps (UP / START / DOWN).
// Bezel arcs align visually with the physical buttons so muscle memory is instant.
class SplitPickerView extends WatchUi.View {
    private const UPPER = [
        "A", "B", "C", "D", "E", "F", "G", "H", "I",
        "J", "K", "L", "M", "N", "O", "P", "Q", "R",
        "S", "T", "U", "V", "W", "X", "Y", "Z", " "
    ];

    private const LOWER = [
        "a", "b", "c", "d", "e", "f", "g", "h", "i",
        "j", "k", "l", "m", "n", "o", "p", "q", "r",
        "s", "t", "u", "v", "w", "x", "y", "z", " "
    ];

    private var mCategory as String;
    private var mHints as Array<String>;
    private var mMode as String;
    private var mText as String;
    private var mLevel as Number;   // 0 = 9-char groups, 1 = 3-char groups, 2 = single char
    private var mOffset as Number;  // starting index inside UPPER/LOWER (0..26)

    function initialize(mode as String, category as String, hints as Array<String>) {
        View.initialize();
        mMode = mode;
        mCategory = category;
        mHints = hints;
        mText = "";
        mLevel = 0;
        mOffset = 0;
    }

    function getCategory() as String {
        return mCategory;
    }

    function getHints() as Array<String> {
        return mHints;
    }

    function getMode() as String {
        return mMode;
    }

    function getText() as String {
        return mText;
    }

    function getLevel() as Number {
        return mLevel;
    }

    function selectBranch(branch as Number) as Void {
        if (mLevel == 0) {
            mOffset = branch * 9;
            mLevel = 1;
            Haptics.tapTick();
        } else if (mLevel == 1) {
            mOffset = mOffset + (branch * 3);
            mLevel = 2;
            Haptics.tapTick();
        } else {
            var idx = mOffset + branch;
            if (idx >= 0 && idx < UPPER.size()) {
                // Sentence-case: capitalize first character of note, clean lowercase after
                var useUpper = (mText.length() == 0);
                var ch = useUpper ? UPPER[idx] : LOWER[idx];
                // Avoid double spaces or leading space
                if (!(ch.equals(" ") && (mText.length() == 0 || endsWithSpace(mText)))) {
                    mText = mText + ch;
                }
                Haptics.confirmSynced();
            }
            mLevel = 0;
            mOffset = 0;
        }
        WatchUi.requestUpdate();
    }

    function resetSelection() as Void {
        mLevel = 0;
        mOffset = 0;
        Haptics.tapTick();
        WatchUi.requestUpdate();
    }

    function backspace() as Void {
        if (mText.length() > 0) {
            mText = mText.substring(0, mText.length() - 1);
            Haptics.tapTick();
            WatchUi.requestUpdate();
        }
    }

    function addSpace() as Void {
        if (mText.length() > 0 && !endsWithSpace(mText)) {
            mText = mText + " ";
            Haptics.tapTick();
            WatchUi.requestUpdate();
        }
    }

    function clearText() as Void {
        mText = "";
        mLevel = 0;
        mOffset = 0;
        WatchUi.requestUpdate();
    }

    private function endsWithSpace(s as String) as Boolean {
        if (s.length() == 0) {
            return false;
        }
        return s.substring(s.length() - 1, s.length()).equals(" ");
    }

    private function formatSymbol(ch as String) as String {
        return ch.equals(" ") ? "_" : ch;
    }

    private function getBandLabel(branch as Number) as String {
        if (mLevel == 0) {
            if (branch == 0) {
                return "ABC   DEF   GHI";
            } else if (branch == 1) {
                return "JKL   MNO   PQR";
            } else {
                return "STU   VWX   YZ_";
            }
        } else if (mLevel == 1) {
            var base = mOffset + (branch * 3);
            return formatSymbol(UPPER[base]) + "    "
                + formatSymbol(UPPER[base + 1]) + "    "
                + formatSymbol(UPPER[base + 2]);
        } else {
            var ch = UPPER[mOffset + branch];
            return ch.equals(" ") ? "SPACE" : ch;
        }
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var r = (w / 2) - 3;

        dc.setColor(Theme.BG, Theme.BG);
        dc.clear();

        // Bezel arcs aligned millimeter-for-millimeter with FR255 physical buttons:
        // UP = 9 o'clock (180 deg), START = 2 o'clock (30 deg), DOWN = 8 o'clock (210 deg), BACK = 4 o'clock (330 deg)
        dc.setPenWidth(4);
        dc.setColor(Theme.ACCENT_AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 168, 192);
        dc.setColor(Theme.ACCENT_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 18, 42);
        dc.setColor(Theme.ACCENT_AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 198, 222);
        dc.setColor((mText.length() > 0) ? Theme.ACCENT_CYAN : Theme.BORDER_SUBTLE, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_COUNTER_CLOCKWISE, 320, 340);
        dc.setPenWidth(1);

        // 3-step tap progress dots at top (Tap 1 / Tap 2 / Tap 3)
        var dotY = (h * 0.07).toNumber();
        var dotXs = [cx - 14, cx, cx + 14];
        for (var d = 0; d < 3; d++) {
            if (d <= mLevel) {
                dc.setColor(Theme.ACCENT_CYAN, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(dotXs[d], dotY, 3);
            } else {
                dc.setColor(Theme.BORDER_SUBTLE, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(dotXs[d], dotY, 3);
            }
        }

        // Category + existing hint header
        var header = mCategory;
        if (mHints.size() > 0) {
            header = header + ": " + QuickLogNav.joinHints(mHints);
        }
        if (header.length() > 19) {
            header = header.substring(0, 17) + "..";
        }
        dc.setColor(Theme.colorForCategory(mCategory), Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            cx,
            (h * 0.14).toNumber(),
            Graphics.FONT_XTINY,
            header,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Clean framed text input preview box
        var boxW = (w * 0.74).toNumber();
        var boxH = 26;
        var boxY = (h * 0.25).toNumber() - (boxH / 2);
        dc.setColor(Theme.SURFACE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - (boxW / 2), boxY, boxW, boxH, 7);
        dc.setColor((mText.length() > 0) ? Theme.ACCENT_CYAN : Theme.BORDER_SUBTLE, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(cx - (boxW / 2), boxY, boxW, boxH, 7);

        var shown = mText;
        if (shown.length() == 0) {
            dc.setColor(Theme.TEXT_MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                cx,
                (h * 0.25).toNumber(),
                Graphics.FONT_XTINY,
                "Tap UP / OK / DN",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        } else {
            if (shown.length() > 16) {
                shown = ".." + shown.substring(shown.length() - 14, shown.length());
            }
            dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                cx,
                (h * 0.25).toNumber(),
                Graphics.FONT_SMALL,
                shown + "|",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        // Three curved-fit horizontal cards mapped to UP / START / DOWN
        var bandYs = [
            (h * 0.41).toNumber(),
            (h * 0.57).toNumber(),
            (h * 0.73).toNumber()
        ];
        var bandWs = [
            (w * 0.80).toNumber(),
            (w * 0.84).toNumber(),
            (w * 0.80).toNumber()
        ];
        var bandH = 34;

        var font = (mLevel == 0) ? Graphics.FONT_XTINY
            : ((mLevel == 1) ? Graphics.FONT_SMALL : Graphics.FONT_MEDIUM);

        var borderColors = [Theme.ACCENT_AMBER, Theme.ACCENT_GREEN, Theme.ACCENT_AMBER];
        var fillColor = (mLevel == 2) ? Theme.SURFACE_ACTIVE : Theme.SURFACE;

        for (var i = 0; i < 3; i++) {
            var yCenter = bandYs[i];
            var bandW = bandWs[i];
            var bandX = cx - (bandW / 2);
            var yTop = yCenter - (bandH / 2);

            dc.setColor(fillColor, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(bandX, yTop, bandW, bandH, 10);

            dc.setColor(borderColors[i], Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(bandX, yTop, bandW, bandH, 10);

            // Subtle directional side dot matching physical button position
            if (i == 1) {
                dc.fillCircle(bandX + bandW - 9, yCenter, 3);
            } else {
                dc.fillCircle(bandX + 9, yCenter, 3);
            }

            dc.setColor(Theme.TEXT_PRIMARY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                cx,
                yCenter,
                font,
                getBandLabel(i),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        // Bottom footer prompt
        var footer = "BACK: Exit";
        var footerColor = Theme.TEXT_MUTED;
        if (mLevel > 0) {
            footer = "BACK: Cancel letter";
            footerColor = Theme.ACCENT_AMBER;
        } else if (mText.length() > 0) {
            footer = "BACK: Save / Edit";
            footerColor = Theme.ACCENT_CYAN;
        }
        dc.setColor(footerColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            cx,
            (h * 0.89).toNumber(),
            Graphics.FONT_XTINY,
            footer,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}

class SplitPickerDelegate extends WatchUi.InputDelegate {
    private var mView as SplitPickerView;

    function initialize(view as SplitPickerView) {
        InputDelegate.initialize();
        mView = view;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            mView.selectBranch(0);
            return true;
        } else if (key == WatchUi.KEY_ENTER) {
            mView.selectBranch(1);
            return true;
        } else if (key == WatchUi.KEY_DOWN) {
            mView.selectBranch(2);
            return true;
        } else if (key == WatchUi.KEY_ESC) {
            if (mView.getLevel() > 0) {
                mView.resetSelection();
                return true;
            }
            if (mView.getText().length() > 0) {
                openActionMenu();
                return true;
            }
            QuickLogNav.popSubView();
            return true;
        }
        return false;
    }

    private function openActionMenu() as Void {
        var menu = new WatchUi.Menu2({ :title => "Finish Note" });
        menu.addItem(new WatchUi.MenuItem("Save Thought", Config.trim(mView.getText()), :save, null));
        menu.addItem(new WatchUi.MenuItem("Backspace", "Delete last letter", :backspace, null));
        menu.addItem(new WatchUi.MenuItem("Add Space", "Start next word", :space, null));
        menu.addItem(new WatchUi.MenuItem("Clear Text", "Start over", :clear, null));
        menu.addItem(new WatchUi.MenuItem("Discard & Exit", "Cancel note", :discard, null));
        QuickLogNav.pushSubView(menu, new SplitActionMenuDelegate(mView));
    }
}

class SplitActionMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var mView as SplitPickerView;

    function initialize(view as SplitPickerView) {
        Menu2InputDelegate.initialize();
        mView = view;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :save) {
            QuickLogNav.saveAndFinish(
                mView.getMode(),
                mView.getCategory(),
                mView.getHints(),
                Config.trim(mView.getText())
            );
        } else if (id == :backspace) {
            mView.backspace();
            QuickLogNav.popSubView();
        } else if (id == :space) {
            mView.addSpace();
            QuickLogNav.popSubView();
        } else if (id == :clear) {
            mView.clearText();
            QuickLogNav.popSubView();
        } else if (id == :discard) {
            QuickLogNav.popToRoot();
        }
    }

    function onBack() as Void {
        QuickLogNav.popSubView();
    }
}
