import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class ThoughtCaptureApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        return [new GlanceView()];
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        // Schedule automatic 15-minute background retry for offline thoughts
        if (System has :ServiceDelegate) {
            Background.registerForTemporalEvent(new Time.Duration(15 * 60));
        }

        // Silently sync any queued thoughts on open when connected
        if (ThoughtStore.getPendingCount() > 0 && System.getDeviceSettings().phoneConnected) {
            QuickLogNav.getSyncManager().syncPending(new Lang.Method(QuickLogNav, :onSilentSyncDone));
        }

        return [QuickLogNav.createRootMenu(), new CategoryMenuDelegate()];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new SyncServiceDelegate()];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        QuickLogNav.refreshRootMenu();
    }

    function onSettingsChanged() as Void {
        QuickLogNav.rebuildRootMenuItems();
    }
}
