// Select a story character and play using only deterministic keyboard inputs.
local profile = "autoplay_profile" in this ? this.autoplay_profile : "marisa";
local choice = profile == "challenge" ? "reimu" : profile == "pause" ? "marisa" : profile;
local pause_plan = profile == "pause" ? [0, 1, 4] : [0];
local next_menu_key = 0;
local last_scene = "";
local last_event = "";
local entered_scene = 0;
local pause_step = 0;
local next_pause = 4000;
local cursor_moves = 0;
local start_requested = false;

local function read(obj, name) {
    if (obj == null) return null;
    try { return obj[name]; } catch (error) { return null; }
}

local function updated_by(pane, name) {
    local callback = read(pane, name);
    return callback != null && read(pane, "func_update") == callback;
}

local function tap(n, key, gap = 26) {
    next_menu_key = n + gap;
    return [key];
}

local function play(n, stage, tutorial) {
    if (tutorial) {
        // Advance down the training corridor while cycling the movement and weapon exercises.
        local phase = (n - entered_scene) % 780;
        local keys = [phase < 720 ? "RIGHT" : "LEFT"];
        if (phase < 130 || (phase >= 520 && phase < 650)) {
            if (phase % 36 < 24) keys.append("UP");
        } else if (phase >= 310 && phase < 450) {
            keys.append("DOWN");
        }
        if ((phase >= 130 && phase < 230) || (phase >= 455 && phase < 520)) keys.append("C");
        if (phase >= 550 && phase < 670) keys.append("Z");
        if (phase % 32 < 17) keys.append("X");
        return keys;
    }
    local objects = read(stage, "obj");
    local player = read(objects, "player"), enemy = read(objects, "enemy");
    local px = read(player, "x"), ex = read(enemy, "x");
    local beat = n % 480;
    local keys = [];
    if (px != null && ex != null && read(enemy, "is_dead") != true) {
        local distance = ex - px;
        if (distance > 130 || (distance > 0 && beat >= 100 && beat < 190)) keys.append("RIGHT");
        else if (distance < -130 || (distance < 0 && beat >= 100 && beat < 190)) keys.append("LEFT");
    } else {
        // Walk through a tutorial or stage transition until a fight starts.
        keys.append(beat < 425 ? "RIGHT" : "LEFT");
    }
    if (beat < 36 || (beat >= 210 && beat < 238)) keys.append("UP");
    if (beat >= 305 && beat < 365) keys.append("C");
    if (beat >= 165 && beat < 175) keys.append("Z");
    if (n % 24 < 4) keys.append("X");
    return keys;
}

function frame(n) {
    local root = ::getroottable();
    local scene = read(root, "scene");
    local label = read(scene, "current_label"), contents = read(scene, "contents");
    // A finished scene's contents can keep state 2 after the game returns to the title
    // (the challenge result does), so the title wins over them.
    if (label == "title") {}
    else if (read(read(contents, "story_select"), "state") == 2) label = "story_select";
    else if (read(read(contents, "stage_result"), "state") == 2) label = "stage_result";
    else if (read(read(contents, "ending"), "state") == 2) label = "ending";
    else if (read(read(contents, "story_event"), "state") == 1) label = "story_event";
    if (label != last_scene) {
        last_scene = label;
        entered_scene = n;
        ::print("AUTOPLAY_SCENE " + n + " " + label + "\n");
    }
    local story = read(contents, "story_event");
    local event = read(story, "event_id");
    if (event != null && event != last_event) {
        last_event = event;
        ::print("AUTOPLAY_EVENT " + n + " " + read(story, "player_char") + " " + event + "\n");
    }
    local stage = read(contents, "battle_stage");
    local pause = read(contents, "pause");
    local pause_state = read(pause, "state");
    local paused = pause_state == 1 || pause_state == 2;
    if (paused) {
        if (pause_step >= pause_plan.len() || n < next_menu_key || !updated_by(pause, "update_main")) return null;
        local target = pause_plan[pause_step], cursor = read(pause, "cursor");
        if (target == 1 && (read(root, "_composition_hold_resourcecache") == null ||
                            read(root, "_composition_unhold_resourcecache") == null)) {
            ::print("AUTOPLAY_BLOCKED " + n + " restart needs resource cache APIs\n");
            ++pause_step;
            target = pause_plan[pause_step];
        }
        if (target != 0 && typeof cursor == "integer" && cursor != target) {
            return tap(n, cursor < target ? "DOWN" : "UP");
        }
        ++pause_step;
        next_pause = n + 1200;
        local action = target == 0 ? "resume" : target == 1 ? "restart" : "return-to-title";
        ::print("AUTOPLAY_PAUSE " + n + " " + action + "\n");
        return tap(n, target == 0 ? "ESC" : "Z", 100);
    }

    if (label == "title" && n >= 1450 && n >= next_menu_key && !start_requested) {
        local title = read(contents, "title");
        if (updated_by(title, "update_demo0") || updated_by(title, "update_demo1") ||
            updated_by(title, "update_menu") || updated_by(title, "update_menu1")) return tap(n, "Z");
    } else if (label == "story_select" && n - entered_scene >= 65 && n >= next_menu_key) {
        local menu = read(contents, "story_select");
        if (updated_by(menu, "update_select_char")) {
            if (profile == "challenge" && read(menu, "is_gouyoku_selectable") != true) {
                if (!start_requested) ::print("AUTOPLAY_BLOCKED " + n + " challenge locked\n");
                start_requested = true;
                return null;
            }
            local index = read(read(menu, "selector"), "index");
            local character = read(read(menu, "charname_tbl"), index);
            if (character == choice) return tap(n, "Z", 85);
            local count = read(read(menu, "selector"), "num_items");
            if (typeof count == "integer" && cursor_moves >= count) {
                if (!start_requested) ::print("AUTOPLAY_BLOCKED " + n + " character unavailable: " + choice + "\n");
                start_requested = true;
                return null;
            }
            if (typeof index == "integer") {
                ++cursor_moves;
                return tap(n, "RIGHT");
            }
        } else if (updated_by(menu, "update_stage_select")) {
            if (profile == "challenge") {
                local selector = read(menu, "sel_stage");
                local index = read(selector, "index"), count = read(selector, "num_items");
                if (typeof index != "integer" || typeof count != "integer") return null;
                if (index != count - 1) return tap(n, "UP");
            }
            // The initial stage slot starts the story from its beginning.
            return tap(n, "Z", 85);
        }
    } else if (label == "story_event" || label == "battle_stage") {
        start_requested = true;
        if (pause_step < pause_plan.len() && n >= next_pause && read(story, "enable_pause") == true) {
            // Retry if a cutscene or existing fade consumed the input.
            next_pause = n + 300;
            return tap(n, "ESC", 100);
        }
        if (read(read(contents, "talk"), "state") == 1) return n % 12 < 2 ? ["Z"] : null;
        return play(n, stage, typeof event == "string" && event.find("tutorial_") == 0);
    } else if (label == "stage_result" || label == "ending") {
        return n % 30 < 2 ? ["Z"] : null;
    }
    return null;
}
