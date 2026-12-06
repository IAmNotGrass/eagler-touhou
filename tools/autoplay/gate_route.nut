// Launcher gate samples (notes/30): title -> STORY MODE -> difficulty -> character ->
// story start, a practice stage or the challenge, then play. Configured by lines the
// generator prepends:
//   gate_char <- "reimu"; gate_difficulty <- 0; gate_mode <- "story"; gate_stage <- 1; gate_seed <- 123;
// Only reads the game (AUTOPLAY.md rules): no writes, no rand(), no wall clock.
local want_char = "gate_char" in this ? this.gate_char : "reimu";
local want_difficulty = "gate_difficulty" in this ? this.gate_difficulty : 0;
local mode = "gate_mode" in this ? this.gate_mode : "story";
local want_stage = "gate_stage" in this ? this.gate_stage : 1;
local seed = "gate_seed" in this ? this.gate_seed : 1;
local next_key = 0, last_scene = "", entered = 0, char_moves = 0, stage_moves = 0, blocked = false;
local rng = seed;
local function rnd(m) { rng = (rng * 1103515245 + 12345) & 0x7fffffff; return (rng >> 8) % m; }
local function read(o, k) { if (o == null) return null; try { return o[k]; } catch (e) { return null; } }
local function updated_by(pane, name) { local f = read(pane, name); return f != null && read(pane, "func_update") == f; }
local function tap(n, key, gap = 26) { next_key = n + gap; return [key]; }
local function block(n, why) { if (!blocked) ::print("GATE_BLOCKED " + n + " " + why + "\n"); blocked = true; return null; }

// story_route.nut's fighting, with a per-sample jitter of the rhythm and extra moves.
local beat_len = 420 + 20 * (seed % 7), attack_mod = 20 + seed % 9;
local function play(n, stage, tutorial) {
    if (tutorial) {
        local phase = (n - entered) % 780;
        local keys = [phase < 720 ? "RIGHT" : "LEFT"];
        if (phase < 130 || (phase >= 520 && phase < 650)) { if (phase % 36 < 24) keys.append("UP"); }
        else if (phase >= 310 && phase < 450) keys.append("DOWN");
        if ((phase >= 130 && phase < 230) || (phase >= 455 && phase < 520)) keys.append("C");
        if (phase >= 550 && phase < 670) keys.append("Z");
        if (phase % 32 < 17) keys.append("X");
        return keys;
    }
    local objects = read(stage, "obj");
    local player = read(objects, "player"), enemy = read(objects, "enemy");
    local px = read(player, "x"), ex = read(enemy, "x");
    local beat = n % beat_len;
    local keys = [];
    if (px != null && ex != null && read(enemy, "is_dead") != true) {
        local distance = ex - px;
        if (distance > 130 || (distance > 0 && beat >= 100 && beat < 190)) keys.append("RIGHT");
        else if (distance < -130 || (distance < 0 && beat >= 100 && beat < 190)) keys.append("LEFT");
    } else keys.append(beat < beat_len - 55 ? "RIGHT" : "LEFT");
    if (beat < 36 || (beat >= 210 && beat < 238)) keys.append("UP");
    if (beat >= 305 && beat < 365) keys.append("C");
    if (beat >= 165 && beat < 175) keys.append("Z");
    if (n % attack_mod < 4) keys.append("X");
    if (n % 97 == 0 && rnd(3) == 0) keys.append("DOWN");
    return keys;
}

function frame(n) {
    local root = ::getroottable();
    local scene = read(root, "scene");
    local label = read(scene, "current_label"), contents = read(scene, "contents");
    if (read(read(contents, "story_select"), "state") == 2) label = "story_select";
    else if (read(read(contents, "stage_result"), "state") == 2) label = "stage_result";
    else if (read(read(contents, "ending"), "state") == 2) label = "ending";
    else if (read(read(contents, "story_event"), "state") == 1) label = "story_event";
    if (label != last_scene) { last_scene = label; entered = n; ::print("GATE_SCENE " + n + " " + label + "\n"); }
    if (blocked) return null;
    local story = read(contents, "story_event");
    local event = read(story, "event_id");
    local stage = read(contents, "battle_stage");
    local pause_state = read(read(contents, "pause"), "state");
    if (pause_state == 1 || pause_state == 2) return n >= next_key ? tap(n, "ESC", 100) : null;

    if (label == "title" && n >= 1450 && n >= next_key) {
        local title = read(contents, "title");
        if (updated_by(title, "update_demo0") || updated_by(title, "update_demo1")) return tap(n, "Z");
        if (updated_by(title, "update_menu")) return tap(n, "Z");   // STORY MODE is the first item
        if (updated_by(title, "update_menu1")) {
            local d = read(title, "difficulty");
            if (typeof d != "integer") return null;
            if (d == want_difficulty) { ::print("GATE_DIFFICULTY " + n + " " + d + "\n"); return tap(n, "Z", 60); }
            return tap(n, d < want_difficulty ? "RIGHT" : "LEFT");
        }
    } else if (label == "story_select" && n - entered >= 65 && n >= next_key) {
        local menu = read(contents, "story_select");
        if (updated_by(menu, "update_select_char")) {
            if (mode == "challenge" && read(menu, "is_gouyoku_selectable") != true) return block(n, "challenge locked");
            local selector = read(menu, "selector");
            local index = read(selector, "index");
            local character = read(read(menu, "charname_tbl"), index);
            if (character == want_char) { ::print("GATE_CHAR " + n + " " + character + "\n"); return tap(n, "Z", 85); }
            local count = read(selector, "num_items");
            if (typeof count == "integer" && char_moves >= count) return block(n, "character unavailable: " + want_char);
            if (typeof index == "integer") { ++char_moves; return tap(n, "RIGHT"); }
        } else if (updated_by(menu, "update_stage_select")) {
            local selector = read(menu, "sel_stage");
            local index = read(selector, "index"), count = read(selector, "num_items");
            if (typeof index != "integer" || typeof count != "integer") return null;
            // Slot 0 starts the story; the last slot is the challenge when it is open;
            // the slots between are the stages to practise.
            local target = mode == "story" ? 0 : mode == "challenge" ? count - 1 : want_stage;
            if (mode == "practice" && (count < 3 || target >= count - 1)) target = count - 2;
            if (mode == "practice" && target < 1) return block(n, "no practice stage open");
            if (index != target && stage_moves < 2 * count) { ++stage_moves; return tap(n, index < target ? "DOWN" : "UP"); }
            ::print("GATE_STAGE " + n + " " + index + " of " + count + "\n");
            return tap(n, "Z", 85);
        }
    } else if (label == "story_event" || label == "battle_stage") {
        if (read(read(contents, "talk"), "state") == 1) return n % 12 < 2 ? ["Z"] : null;
        return play(n, stage, typeof event == "string" && event.find("tutorial_") == 0);
    } else if (label == "stage_result" || label == "ending") {
        return n % 30 < 2 ? ["Z"] : null;
    }
    return null;
}
