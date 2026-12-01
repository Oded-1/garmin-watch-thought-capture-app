import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

(:glance :background)
module ThoughtStore {
    const KEY_QUEUE = "thought_queue";
    const KEY_SEQ = "thought_seq";
    const KEY_LAST_SYNC = "last_sync_ts";
    const KEY_LAST_SAVED = "last_saved_ts";
    const MAX_QUEUE_SIZE = 50;

    function getQueue() as Array<Dictionary> {
        var stored = Storage.getValue(KEY_QUEUE);
        if (stored instanceof Array) {
            return stored as Array<Dictionary>;
        }
        return [] as Array<Dictionary>;
    }

    function getPendingCount() as Number {
        return getQueue().size();
    }

    function getLastSyncTs() as Number {
        var v = Storage.getValue(KEY_LAST_SYNC);
        return (v instanceof Number) ? (v as Number) : 0;
    }

    function setLastSyncNow() as Void {
        Storage.setValue(KEY_LAST_SYNC, Time.now().value());
    }

    function getLastSavedTs() as Number {
        var v = Storage.getValue(KEY_LAST_SAVED);
        return (v instanceof Number) ? (v as Number) : 0;
    }

    function addThought(
        mode as String,
        category as String,
        hints as Array<String>,
        text as String
    ) as Dictionary {
        var queue = getQueue();
        var seqVal = Storage.getValue(KEY_SEQ);
        var seq = (seqVal instanceof Number) ? (seqVal as Number) + 1 : 1;
        Storage.setValue(KEY_SEQ, seq);

        var nowSec = Time.now().value();
        Storage.setValue(KEY_LAST_SAVED, nowSec);

        var item = {
            "id" => "t_" + nowSec.toString() + "_" + seq.toString(),
            "ts" => nowSec,
            "mode" => mode,
            "category" => category,
            "hints" => hints,
            "text" => text
        } as Dictionary;

        queue.add(item);

        // Keep queue bounded so watch storage never overflows
        while (queue.size() > MAX_QUEUE_SIZE) {
            queue = queue.slice(1, null) as Array<Dictionary>;
        }

        Storage.setValue(KEY_QUEUE, queue);
        return item;
    }

    function removeById(id as String) as Void {
        removeByIds([id] as Array<String>);
    }

    function removeByIds(acceptedIds as Array<String>) as Void {
        if (acceptedIds.size() == 0) {
            return;
        }
        var queue = getQueue();
        var remaining = [] as Array<Dictionary>;
        for (var i = 0; i < queue.size(); i++) {
            var entry = queue[i];
            var idObj = entry["id"];
            var matched = false;
            if (idObj instanceof String) {
                var idStr = idObj as String;
                for (var j = 0; j < acceptedIds.size(); j++) {
                    if (idStr.equals(acceptedIds[j])) {
                        matched = true;
                        break;
                    }
                }
            }
            if (!matched) {
                remaining.add(entry);
            }
        }
        Storage.setValue(KEY_QUEUE, remaining);
    }

    function clearAll() as Void {
        Storage.setValue(KEY_QUEUE, [] as Array<Dictionary>);
    }

    function formatTime(epochSec as Number) as String {
        if (epochSec <= 0) {
            return "";
        }
        var info = Gregorian.info(new Time.Moment(epochSec), Time.FORMAT_SHORT);
        return info.hour.format("%02d") + ":" + info.min.format("%02d");
    }

    function summarizeEntry(entry as Dictionary) as String {
        var parts = [] as Array<String>;
        var hintsObj = entry["hints"];
        if (hintsObj instanceof Array) {
            var hintsArr = hintsObj as Array;
            for (var i = 0; i < hintsArr.size(); i++) {
                if (hintsArr[i] instanceof String && (hintsArr[i] as String).length() > 0) {
                    parts.add(hintsArr[i] as String);
                }
            }
        }
        var textObj = entry["text"];
        if (textObj instanceof String && (textObj as String).length() > 0) {
            parts.add(textObj as String);
        }
        if (parts.size() == 0) {
            return "(category + time)";
        }
        var out = parts[0];
        for (var k = 1; k < parts.size(); k++) {
            out = out + " " + parts[k];
        }
        return out;
    }
}
