// Traverse settings, keyboard configuration and the manual.
// The music room route is opt-in until the host supplies its audio analysis APIs.
local destinations = "autoplay_profile" in this && this.autoplay_profile == "musicroom"
    ? [["musicroom", 2]] : [["config", 4], ["manual", 1]];
local destination = 0;
local last_scene = "";
local entered = 0;
local next_key = 0;
local leaving = false;
local editing_keys = false;
local last_cursor = null;
local needs_key_api = ["_input_get_char", "_input_get_devicename"];

local function read(obj, name) {
    if (obj == null) return null;
    try { return obj[name]; } catch (error) { return null; }
}

local function updated_by(scene, name) {
    local callback = read(scene, name);
    return callback != null && read(scene, "func_update") == callback;
}

local function tap(n, key, gap = 25) {
    next_key = n + gap;
    return [key];
}

function frame(n) {
    local root = ::getroottable();
    local scene = read(root, "scene");
    local label = read(scene, "current_label");
    local contents = read(scene, "contents");
    // Menu panels run as overlays. The scene stack's label can be empty.
    foreach (entry in destinations) {
        local panel_state = read(read(contents, entry[0]), "state");
        if (panel_state == 1 || panel_state == 2) {
            label = entry[0];
            break;
        }
    }
    if (label == "" || label == null) {
        local title = read(contents, "title");
        if (read(title, "state") == 1 || read(title, "state") == 2) label = "title";
    }
    if (label != last_scene) {
        last_scene = label;
        entered = n;
        last_cursor = null;
        if (label == "title" && leaving) {
            ++destination;
            leaving = false;
        }
        ::print("AUTOPLAY_SCENE " + n + " " + label + "\n");
    }
    if (destination >= destinations.len() || n < next_key) return null;
    local route = destinations[destination];
    local pane = read(contents, label);
    local elapsed = n - entered;
    if (label == "title" && !leaving) {
        if (route[0] == "musicroom") {
            foreach (api in ["_audio_enable_analyze", "_audio_get_freqamount"]) {
                if (read(root, api) == null) {
                    ::print("AUTOPLAY_BLOCKED " + n + " musicroom needs " + api + "\n");
                    ++destination;
                    return null;
                }
            }
        }
        if (updated_by(pane, "update_demo0") || updated_by(pane, "update_demo1")) {
            if (n >= 1450) return tap(n, "Z");
        } else if (updated_by(pane, "update_menu")) {
            local cursor = read(pane, "menu_cursor");
            if (typeof cursor == "integer") {
                local distance = (route[1] - cursor + 6) % 6;
                return tap(n, distance == 0 ? "Z" : distance <= 3 ? "RIGHT" : "LEFT");
            }
        }
    }
    if (label != route[0] || elapsed < 75) return null;
    if (leaving) return tap(n, "X", 45);

    if (label == "manual") {
        local cursor = read(pane, "cursor");
        if (cursor != last_cursor) {
            ::print("AUTOPLAY_MANUAL_PAGE " + n + " " + cursor + "\n");
            last_cursor = cursor;
        }
        if (elapsed < 245) return tap(n, elapsed < 190 ? "RIGHT" : "LEFT", 48);
    } else if (label == "musicroom") {
        local track = read(pane, "current_play_id");
        if (track != last_cursor) {
            ::print("AUTOPLAY_MUSIC " + n + " " + track + "\n");
            last_cursor = track;
        }
        if (elapsed < 150) return tap(n, "Z", 80);
        if (elapsed < 220) return tap(n, "DOWN", 50);
    } else if (label == "config") {
        if (updated_by(pane, "update_keyassign") || updated_by(pane, "update_keyassign_no_direction")) {
            if (!editing_keys) {
                ::print("AUTOPLAY_COVERED " + n + " key configuration\n");
                editing_keys = true;
            }
            return tap(n, updated_by(pane, "update_keyassign") ? "ESC" : "X", 50);
        }
        if (!updated_by(pane, "update_main")) return null;
        if (!editing_keys && elapsed < 480) {
            local cursor = read(pane, "cursor");
            if (typeof cursor == "integer") {
                if (cursor != 3) return tap(n, cursor < 3 ? "DOWN" : "UP");
                foreach (api in needs_key_api) {
                    if (read(root, api) == null) {
                        ::print("AUTOPLAY_BLOCKED " + n + " key configuration needs " + api + "\n");
                        leaving = true;
                        return tap(n, "X", 45);
                    }
                }
                return tap(n, "Z");
            }
        }
    }
    leaving = true;
    return tap(n, "X", 45);
}
