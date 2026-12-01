import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

(:background)
class SyncManager {
    private var mCallback as Method(ok as Boolean, message as String) as Void or Null;
    private var mSentIds as Array<String>;
    private var mInFlight as Boolean;
    private var mPendingRetry as Boolean;

    function initialize() {
        mCallback = null;
        mSentIds = [] as Array<String>;
        mInFlight = false;
        mPendingRetry = false;
    }

    function isSyncing() as Boolean {
        return mInFlight;
    }

    function syncPending(
        callback as Method(ok as Boolean, message as String) as Void or Null
    ) as Void {
        if (mInFlight) {
            // Remember that another thought arrived while a sync was running
            mPendingRetry = true;
            if (callback != null) {
                mCallback = callback;
            }
            return;
        }

        var queue = ThoughtStore.getQueue();
        if (queue.size() == 0) {
            notify(callback, true, "All synced");
            return;
        }

        var settings = System.getDeviceSettings();
        if (!settings.phoneConnected) {
            notify(callback, false, "Queued offline");
            return;
        }

        var url = Config.getWebhookUrl();
        if (url.length() == 0 || url.find("YOUR-WORKER") != null) {
            notify(callback, false, "Set Webhook URL");
            return;
        }

        mCallback = callback;
        mSentIds = [] as Array<String>;
        for (var i = 0; i < queue.size(); i++) {
            var idObj = queue[i]["id"];
            if (idObj instanceof String) {
                mSentIds.add(idObj as String);
            }
        }

        var clock = System.getClockTime();
        var payload = {
            "thoughts" => queue,
            "device" => "Garmin Forerunner 255",
            "tzOffsetSec" => clock.timeZoneOffset
        } as Dictionary;

        var headers = {
            "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
        } as Dictionary;

        var apiKey = Config.getApiKey();
        if (apiKey.length() > 0) {
            headers["X-API-Key"] = apiKey;
        }

        var options = {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => headers,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };

        mInFlight = true;
        mPendingRetry = false;
        Communications.makeWebRequest(
            url,
            payload,
            options,
            method(:onSyncResponse)
        );
    }

    function onSyncResponse(
        responseCode as Number,
        data as Dictionary or String or Null
    ) as Void {
        mInFlight = false;
        var cb = mCallback;
        mCallback = null;

        if (responseCode >= 200 && responseCode < 300) {
            var accepted = mSentIds;
            if (data instanceof Dictionary) {
                var dict = data as Dictionary;
                var idsObj = dict["acceptedIds"];
                if (idsObj instanceof Array) {
                    var parsed = [] as Array<String>;
                    var rawArr = idsObj as Array;
                    for (var i = 0; i < rawArr.size(); i++) {
                        if (rawArr[i] instanceof String) {
                            parsed.add(rawArr[i] as String);
                        }
                    }
                    if (parsed.size() > 0) {
                        accepted = parsed;
                    }
                }
            }
            var count = accepted.size();
            ThoughtStore.removeByIds(accepted);
            ThoughtStore.setLastSyncNow();
            mSentIds = [] as Array<String>;

            // If another thought was logged mid-flight, immediately sync it too
            if (mPendingRetry && ThoughtStore.getPendingCount() > 0) {
                mPendingRetry = false;
                syncPending(cb);
                return;
            }

            var msg = (count > 1) ? ("Emailed " + count.toString() + " notes") : "Emailed!";
            notify(cb, true, msg);
        } else {
            mSentIds = [] as Array<String>;
            mPendingRetry = false;
            notify(cb, false, formatError(responseCode));
        }
    }

    private function formatError(code as Number) as String {
        if (code == -104) {
            return "No phone link";
        } else if (code == -2 || code == -300) {
            return "Connection timeout";
        } else if (code == -400 || code == -402) {
            return "Network error";
        } else if (code == -1001) {
            return "SSL error";
        } else if (code == 401 || code == 403) {
            return "Check API key";
        } else if (code == 404) {
            return "Check Worker URL";
        } else if (code >= 500) {
            return "Server busy";
        }
        return "Retry later (" + code.toString() + ")";
    }

    private function notify(
        cb as Method(ok as Boolean, message as String) as Void or Null,
        ok as Boolean,
        message as String
    ) as Void {
        if (cb != null) {
            cb.invoke(ok, message);
        }
    }
}
