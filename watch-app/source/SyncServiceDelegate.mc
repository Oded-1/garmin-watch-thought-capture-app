import Toybox.Background;
import Toybox.Lang;
import Toybox.System;

(:background)
class SyncServiceDelegate extends System.ServiceDelegate {
    private var mSync as SyncManager;

    function initialize() {
        ServiceDelegate.initialize();
        mSync = new SyncManager();
    }

    function onTemporalEvent() as Void {
        if (ThoughtStore.getPendingCount() == 0) {
            Background.exit(null);
            return;
        }
        var settings = System.getDeviceSettings();
        if (!settings.phoneConnected) {
            Background.exit(null);
            return;
        }
        mSync.syncPending(method(:onBackgroundSyncDone));
    }

    function onBackgroundSyncDone(ok as Boolean, message as String) as Void {
        Background.exit({ "ok" => ok, "msg" => message });
    }
}
