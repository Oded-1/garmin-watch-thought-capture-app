import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Crisp colored dot icon for Menu2 IconMenuItem rows
class MenuBadgeDrawable extends WatchUi.Drawable {
    private var mColor as Graphics.ColorType;
    private var mFilled as Boolean;

    function initialize(color as Graphics.ColorType, filled as Boolean) {
        Drawable.initialize({ :locX => 0, :locY => 0, :width => 22, :height => 22 });
        mColor = color;
        mFilled = filled;
    }

    function draw(dc as Dc) as Void {
        var cx = (self.locX + (self.width / 2)).toNumber();
        var cy = (self.locY + (self.height / 2)).toNumber();
        dc.setColor(mColor, Graphics.COLOR_TRANSPARENT);
        if (mFilled) {
            dc.fillCircle(cx, cy, 6);
        } else {
            dc.setPenWidth(2);
            dc.drawCircle(cx, cy, 6);
            dc.setPenWidth(1);
        }
    }
}

// Manages navigation stack, saving, instant email sync, and live menu updates
module QuickLogNav {
    var sDepth as Number = 0;
    var sSync as SyncManager or Null = null;
    var sActiveSavedView as SavedView or Null = null;
    var sRootMenu as WatchUi.Menu2 or Null = null;

    function getSyncManager() as SyncManager {
        if (sSync == null) {
            sSync = new SyncManager();
        }
        return sSync as SyncManager;
    }

    function pushSubView(view as WatchUi.Views, delegate as WatchUi.InputDelegates) as Void {
        sDepth++;
        WatchUi.pushView(view, delegate, WatchUi.SLIDE_LEFT);
    }

    function popSubView() as Void {
        if (sDepth > 0) {
            sDepth--;
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function popToRoot() as Void {
        while (sDepth > 0) {
            sDepth--;
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        refreshRootMenu();
    }

    function createRootMenu() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => buildRootTitle() });
        populateRootMenu(menu);
        sRootMenu = menu;
        sDepth = 0;
        return menu;
    }

    function buildRootTitle() as String {
        var pending = ThoughtStore.getPendingCount();
        if (pending > 0) {
            return "Thought (" + pending.toString() + ")";
        }
        return "Quick Thought";
    }

    function buildSyncSubtitle() as String {
        var pending = ThoughtStore.getPendingCount();
        if (pending > 0) {
            return (pending == 1) ? "1 waiting" : (pending.toString() + " waiting");
        }
        var lastSync = ThoughtStore.getLastSyncTs();
        if (lastSync > 0) {
            return "Synced " + ThoughtStore.formatTime(lastSync);
        }
        return "Up to date";
    }

    function populateRootMenu(menu as WatchUi.Menu2) as Void {
        var categories = Config.getCategories();
        for (var i = 0; i < categories.size(); i++) {
            var cat = categories[i];
            var icon = new MenuBadgeDrawable(Theme.colorForCategory(cat), true);
            menu.addItem(new WatchUi.IconMenuItem(cat, null, "cat:" + cat, icon, null));
        }

        menu.addItem(new WatchUi.IconMenuItem(
            "Type Note (3-Way)",
            "Fast 3-tap keyboard",
            :free_split,
            new MenuBadgeDrawable(Theme.ACCENT_CYAN, false),
            null
        ));

        var syncSub = buildSyncSubtitle();
        var pending = ThoughtStore.getPendingCount();
        var syncIconColor = (pending > 0) ? Theme.ACCENT_AMBER : Theme.ACCENT_GREEN;

        menu.addItem(new WatchUi.IconMenuItem(
            "Sync Now",
            syncSub,
            :sync_now,
            new MenuBadgeDrawable(syncIconColor, false),
            null
        ));
        menu.addItem(new WatchUi.IconMenuItem(
            "Pending Queue",
            (pending > 0) ? syncSub : "Empty",
            :view_queue,
            new MenuBadgeDrawable(Theme.TEXT_MUTED, false),
            null
        ));
    }

    function rebuildRootMenuItems() as Void {
        if (sRootMenu == null) {
            return;
        }
        var menu = sRootMenu as WatchUi.Menu2;
        while (menu.getItem(0) != null) {
            menu.deleteItem(0);
        }
        menu.setTitle(buildRootTitle());
        populateRootMenu(menu);
        WatchUi.requestUpdate();
    }

    function refreshRootMenu() as Void {
        if (sRootMenu == null) {
            return;
        }
        var menu = sRootMenu as WatchUi.Menu2;
        menu.setTitle(buildRootTitle());

        var syncSub = buildSyncSubtitle();
        var pending = ThoughtStore.getPendingCount();

        var syncIdx = menu.findItemById(:sync_now);
        if (syncIdx >= 0) {
            var syncItem = menu.getItem(syncIdx);
            if (syncItem != null) {
                syncItem.setSubLabel(syncSub);
            }
        }
        var qIdx = menu.findItemById(:view_queue);
        if (qIdx >= 0) {
            var qItem = menu.getItem(qIdx);
            if (qItem != null) {
                qItem.setSubLabel((pending > 0) ? syncSub : "Empty");
            }
        }
        WatchUi.requestUpdate();
    }

    function saveAndFinish(
        mode as String,
        category as String,
        hints as Array<String>,
        text as String
    ) as Void {
        var entry = ThoughtStore.addThought(mode, category, hints, text);
        Haptics.confirmSaved();

        while (sDepth > 0) {
            sDepth--;
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        refreshRootMenu();

        var willSync = Config.isAutoSyncEnabled() && System.getDeviceSettings().phoneConnected;
        var initialStatus = willSync ? "Sending email..." : "Queued offline";
        var initialState = willSync ? 0 : 2;

        var savedView = new SavedView(entry, initialStatus, initialState);
        sActiveSavedView = savedView;
        WatchUi.pushView(savedView, new SavedViewDelegate(), WatchUi.SLIDE_IMMEDIATE);

        if (willSync) {
            getSyncManager().syncPending(new Lang.Method(QuickLogNav, :onPostSaveSync));
        }
    }

    function clearActiveSavedView(view as SavedView) as Void {
        if (sActiveSavedView == view) {
            sActiveSavedView = null;
        }
    }

    function onPostSaveSync(ok as Boolean, message as String) as Void {
        if (ok) {
            Haptics.confirmSynced();
        }
        if (sActiveSavedView != null) {
            (sActiveSavedView as SavedView).setSyncResult(ok, message);
        }
        refreshRootMenu();
    }

    function onSilentSyncDone(ok as Boolean, message as String) as Void {
        refreshRootMenu();
    }

    function openHintMenu(category as String, existingHints as Array<String>) as Void {
        var title = (existingHints.size() > 0) ? ("+ Hint (" + category + ")") : category;
        var menu = new WatchUi.Menu2({ :title => title });

        if (existingHints.size() == 0) {
            menu.addItem(new WatchUi.IconMenuItem(
                "Skip & Save",
                "Category + time only",
                :skip_save,
                new MenuBadgeDrawable(Theme.ACCENT_GREEN, true),
                null
            ));
        } else {
            menu.addItem(new WatchUi.IconMenuItem(
                "Save Now",
                joinHints(existingHints),
                :skip_save,
                new MenuBadgeDrawable(Theme.ACCENT_GREEN, true),
                null
            ));
        }

        menu.addItem(new WatchUi.IconMenuItem(
            "Spell Word (3-Way)",
            "3-tap letter picker",
            :spell_word,
            new MenuBadgeDrawable(Theme.ACCENT_CYAN, false),
            null
        ));

        var hints = Config.getHints();
        for (var i = 0; i < hints.size(); i++) {
            var word = hints[i];
            if (!containsString(existingHints, word)) {
                menu.addItem(new WatchUi.MenuItem(word, null, "hint:" + word, null));
            }
        }

        pushSubView(menu, new HintMenuDelegate(category, existingHints));
    }

    function openHintConfirmMenu(category as String, hints as Array<String>) as Void {
        var joined = joinHints(hints);
        var menu = new WatchUi.Menu2({ :title => category });
        menu.addItem(new WatchUi.IconMenuItem(
            "Save Now",
            joined,
            :save_now,
            new MenuBadgeDrawable(Theme.ACCENT_GREEN, true),
            null
        ));
        menu.addItem(new WatchUi.IconMenuItem(
            "+ Spell Word",
            "Append via 3-Way",
            :add_spell,
            new MenuBadgeDrawable(Theme.ACCENT_CYAN, false),
            null
        ));
        menu.addItem(new WatchUi.IconMenuItem(
            "+ Add Another Hint",
            "Pick second word",
            :add_hint,
            new MenuBadgeDrawable(Theme.ACCENT_AMBER, false),
            null
        ));
        pushSubView(menu, new HintConfirmDelegate(category, hints));
    }

    function openQueueMenu() as Void {
        var queue = ThoughtStore.getQueue();
        var menu = new WatchUi.Menu2({ :title => "Pending (" + queue.size().toString() + ")" });

        if (queue.size() > 0) {
            menu.addItem(new WatchUi.IconMenuItem(
                "Sync All Now",
                "Email " + queue.size().toString() + " pending",
                :queue_sync,
                new MenuBadgeDrawable(Theme.ACCENT_GREEN, true),
                null
            ));
        } else {
            menu.addItem(new WatchUi.MenuItem("No pending notes", buildSyncSubtitle(), :queue_noop, null));
        }

        for (var i = queue.size() - 1; i >= 0; i--) {
            var entry = queue[i];
            var idObj = entry["id"];
            var idStr = (idObj instanceof String) ? (idObj as String) : "";
            var catObj = entry["category"];
            var cat = (catObj instanceof String) ? (catObj as String) : "Note";
            var tsObj = entry["ts"];
            var timeStr = (tsObj instanceof Number) ? ThoughtStore.formatTime(tsObj as Number) : "";
            var sub = timeStr + "  " + ThoughtStore.summarizeEntry(entry);
            menu.addItem(new WatchUi.IconMenuItem(
                cat,
                sub,
                "qitem:" + idStr,
                new MenuBadgeDrawable(Theme.colorForCategory(cat), true),
                null
            ));
        }

        if (queue.size() > 0) {
            menu.addItem(new WatchUi.IconMenuItem(
                "Clear All Pending",
                "Delete unsynced notes",
                :queue_clear,
                new MenuBadgeDrawable(Theme.ACCENT_CORAL, false),
                null
            ));
        }

        pushSubView(menu, new QueueMenuDelegate());
    }

    function openQueueItemActions(noteId as String, title as String, sub as String) as Void {
        var menu = new WatchUi.Menu2({ :title => title });
        menu.addItem(new WatchUi.MenuItem("Preview", sub, :noop, null));
        menu.addItem(new WatchUi.IconMenuItem(
            "Delete This Note",
            "Remove from queue",
            :delete_one,
            new MenuBadgeDrawable(Theme.ACCENT_CORAL, true),
            null
        ));
        pushSubView(menu, new QueueItemDelegate(noteId));
    }

    function containsString(arr as Array<String>, target as String) as Boolean {
        for (var i = 0; i < arr.size(); i++) {
            if (arr[i].equals(target)) {
                return true;
            }
        }
        return false;
    }

    function joinHints(hints as Array<String>) as String {
        if (hints.size() == 0) {
            return "";
        }
        var out = hints[0];
        for (var i = 1; i < hints.size(); i++) {
            out = out + " " + hints[i];
        }
        return out;
    }
}

class CategoryMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id instanceof String) {
            var strId = id as String;
            if (strId.find("cat:") == 0) {
                var cat = strId.substring(4, strId.length());
                QuickLogNav.openHintMenu(cat, [] as Array<String>);
            }
        } else if (id == :free_split) {
            var picker = new SplitPickerView("split", "Free Note", [] as Array<String>);
            QuickLogNav.pushSubView(picker, new SplitPickerDelegate(picker));
        } else if (id == :sync_now) {
            var pending = ThoughtStore.getPendingCount();
            var dummy = {
                "category" => "Cloud Sync",
                "hints" => [] as Array<String>,
                "text" => (pending > 0) ? ("Syncing " + pending.toString() + " note(s)...") : "Nothing pending",
                "ts" => 0
            } as Dictionary;
            var toast = new SavedView(dummy, (pending > 0) ? "Connecting..." : "All synced", (pending > 0) ? 0 : 1);
            QuickLogNav.sActiveSavedView = toast;
            WatchUi.pushView(toast, new SavedViewDelegate(), WatchUi.SLIDE_IMMEDIATE);
            if (pending > 0) {
                QuickLogNav.getSyncManager().syncPending(new Lang.Method(QuickLogNav, :onPostSaveSync));
            }
        } else if (id == :view_queue) {
            QuickLogNav.openQueueMenu();
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class HintMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var mCategory as String;
    private var mExistingHints as Array<String>;

    function initialize(category as String, existingHints as Array<String>) {
        Menu2InputDelegate.initialize();
        mCategory = category;
        mExistingHints = existingHints;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :skip_save) {
            QuickLogNav.saveAndFinish("quick", mCategory, mExistingHints, "");
        } else if (id == :spell_word) {
            var picker = new SplitPickerView("quick", mCategory, mExistingHints);
            QuickLogNav.pushSubView(picker, new SplitPickerDelegate(picker));
        } else if (id instanceof String) {
            var strId = id as String;
            if (strId.find("hint:") == 0) {
                var hintWord = strId.substring(5, strId.length());
                var nextHints = [] as Array<String>;
                for (var i = 0; i < mExistingHints.size(); i++) {
                    nextHints.add(mExistingHints[i]);
                }
                nextHints.add(hintWord);
                QuickLogNav.openHintConfirmMenu(mCategory, nextHints);
            }
        }
    }

    function onBack() as Void {
        QuickLogNav.popSubView();
    }
}

class HintConfirmDelegate extends WatchUi.Menu2InputDelegate {
    private var mCategory as String;
    private var mHints as Array<String>;

    function initialize(category as String, hints as Array<String>) {
        Menu2InputDelegate.initialize();
        mCategory = category;
        mHints = hints;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :save_now) {
            QuickLogNav.saveAndFinish("quick", mCategory, mHints, "");
        } else if (id == :add_spell) {
            var picker = new SplitPickerView("quick", mCategory, mHints);
            QuickLogNav.pushSubView(picker, new SplitPickerDelegate(picker));
        } else if (id == :add_hint) {
            QuickLogNav.openHintMenu(mCategory, mHints);
        }
    }

    function onBack() as Void {
        QuickLogNav.popSubView();
    }
}

class QueueMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :queue_sync) {
            QuickLogNav.popToRoot();
            var dummy = {
                "category" => "Cloud Sync",
                "hints" => [] as Array<String>,
                "text" => "Sending pending thoughts...",
                "ts" => 0
            } as Dictionary;
            var toast = new SavedView(dummy, "Sending email...", 0);
            QuickLogNav.sActiveSavedView = toast;
            WatchUi.pushView(toast, new SavedViewDelegate(), WatchUi.SLIDE_IMMEDIATE);
            QuickLogNav.getSyncManager().syncPending(new Lang.Method(QuickLogNav, :onPostSaveSync));
        } else if (id == :queue_clear) {
            var dialog = new WatchUi.Confirmation("Clear all pending?");
            WatchUi.pushView(dialog, new ClearConfirmDelegate(), WatchUi.SLIDE_IMMEDIATE);
        } else if (id instanceof String) {
            var strId = id as String;
            if (strId.find("qitem:") == 0) {
                var noteId = strId.substring(6, strId.length());
                var subObj = item.getSubLabel();
                var sub = (subObj instanceof String) ? (subObj as String) : "";
                QuickLogNav.openQueueItemActions(noteId, item.getLabel(), sub);
            }
        }
    }

    function onBack() as Void {
        QuickLogNav.popSubView();
    }
}

class QueueItemDelegate extends WatchUi.Menu2InputDelegate {
    private var mNoteId as String;

    function initialize(noteId as String) {
        Menu2InputDelegate.initialize();
        mNoteId = noteId;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == :delete_one) {
            ThoughtStore.removeById(mNoteId);
            Haptics.tapTick();
            QuickLogNav.popToRoot();
        }
    }

    function onBack() as Void {
        QuickLogNav.popSubView();
    }
}

class ClearConfirmDelegate extends WatchUi.ConfirmationDelegate {
    function initialize() {
        ConfirmationDelegate.initialize();
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            ThoughtStore.clearAll();
            Haptics.tapTick();
            QuickLogNav.popToRoot();
        }
        return true;
    }
}
