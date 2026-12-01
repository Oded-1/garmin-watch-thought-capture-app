import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;

(:background)
module Config {
    const DEFAULT_CATEGORIES = "To-do,Respond,Idea,Personal,Health,School,Project,Shopping,Random";
    const DEFAULT_HINTS = "call,text,email,buy,check,look up,ask,fix,read,watch,write,plan,remember,Mom,Dad,friend,doctor,app";

    function getWebhookUrl() as String {
        var val = Properties.getValue("webhookUrl");
        if (val instanceof String) {
            return trim(val as String);
        }
        return "";
    }

    function getApiKey() as String {
        var val = Properties.getValue("apiKey");
        if (val instanceof String) {
            return trim(val as String);
        }
        return "";
    }

    function isAutoSyncEnabled() as Boolean {
        var val = Properties.getValue("autoSync");
        if (val instanceof Boolean) {
            return val as Boolean;
        }
        return true;
    }

    function getCategories() as Array<String> {
        var raw = Properties.getValue("categories");
        var str = (raw instanceof String && (raw as String).length() > 0)
            ? (raw as String)
            : DEFAULT_CATEGORIES;
        var parsed = splitCsv(str);
        if (parsed.size() == 0) {
            return splitCsv(DEFAULT_CATEGORIES);
        }
        return parsed;
    }

    function getHints() as Array<String> {
        var raw = Properties.getValue("hints");
        var str = (raw instanceof String && (raw as String).length() > 0)
            ? (raw as String)
            : DEFAULT_HINTS;
        var parsed = splitCsv(str);
        if (parsed.size() == 0) {
            return splitCsv(DEFAULT_HINTS);
        }
        return parsed;
    }

    function splitCsv(input as String) as Array<String> {
        var result = [] as Array<String>;
        var remaining = input;
        while (remaining.length() > 0) {
            var idx = remaining.find(",");
            if (idx == null) {
                var last = trim(remaining);
                if (last.length() > 0) {
                    result.add(last);
                }
                break;
            } else {
                var part = trim(remaining.substring(0, idx));
                if (part.length() > 0) {
                    result.add(part);
                }
                remaining = remaining.substring(idx + 1, remaining.length());
            }
        }
        return result;
    }

    function trim(s as String) as String {
        var len = s.length();
        if (len == 0) {
            return s;
        }
        var start = 0;
        var end = len;
        while (start < end && isWhitespace(s.substring(start, start + 1))) {
            start++;
        }
        while (end > start && isWhitespace(s.substring(end - 1, end))) {
            end--;
        }
        if (start >= end) {
            return "";
        }
        return s.substring(start, end);
    }

    function isWhitespace(ch as String) as Boolean {
        return ch.equals(" ") || ch.equals("\t") || ch.equals("\n") || ch.equals("\r");
    }
}
