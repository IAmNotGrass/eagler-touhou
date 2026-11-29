// The trainer supplies [start, virtual key, hold] spans before loading this agent.
local actions = practice_actions;
local target = practice_character;
local cursor = 0;
local held = {};
local last_event = "";
local last_stage = -1;
local last_clear = -1;
local last_life = null;
local last_continues = 0;
local observer_only = "practice_measure_only" in this && this.practice_measure_only;
local controller = !observer_only && ("practice_control" in this) ? this.practice_control : null;
local control_from = "practice_control_from" in this ? this.practice_control_from : 0;
local observer = "practice_risk_observation" in this ? this.practice_risk_observation : null;

local function read(object, key) {
    if (object == null) return null;
    try { return object[key]; } catch (error) { return null; }
}

local function number(value, fallback = -1) {
    return typeof value == "integer" || typeof value == "float" ? value.tointeger() : fallback;
}

function frame(n) {
    local root = ::getroottable();
    local contents = read(read(root, "scene"), "contents");
    local story = read(contents, "story_event");
    local character = read(story, "player_char");
    local event = read(story, "event_id");
    local battle = read(contents, "battle_stage");
    local objects = read(battle, "obj");
    local player = read(objects, "player"), enemy = read(objects, "enemy");
    if (read(story, "state") == 1 && character == target && typeof event == "string") {
        local session = read(read(root, "lib"), "session_data");
        local stage = number(read(session, "stage_number"));
        local continues = number(read(session, "continue_count"), last_continues);
        if (continues > last_continues) {
            ::print("AUTOPLAY_CONTINUES " + n + " " + continues + "\n");
            last_continues = continues;
        }
        local hp = read(player, "life");
        if (read(story, "scene_id") == 1 && (typeof hp == "integer" || typeof hp == "float")) {
            if (last_life != null && last_life > 0 && hp < last_life) {
                ::print("AUTOPLAY_HIT " + n + " " + (last_life - (hp > 0 ? hp : 0)).tointeger() + "\n");
                if (hp <= 0) ::print("AUTOPLAY_KNOCKDOWN " + n + "\n");
            }
            last_life = hp;
        } else {
            last_life = null;
        }
        local clear = number(read(enemy, "clear_count"), 0);
        if (n % 60 == 0 || event != last_event || stage != last_stage || clear != last_clear) {
            // Only scalar observations escape the agent.
            ::print("AUTOPLAY_OBSERVATION " + n + " " + event + " " + stage + " " +
                clear + " " + number(read(enemy, "life")) + " " + number(hp) + " " +
                number(read(enemy, "life_max")) + "\n");
            last_event = event;
            last_stage = stage;
            last_clear = clear;
        }
    } else {
        last_life = null;
    }

    if (observer != null && n >= control_from) observer(n, story, player, enemy);
    if (controller != null && n >= control_from)
        return controller(n, contents, story, battle, player, enemy);

    // Only the agent's own key state persists across frames.
    while (cursor < actions.len() && actions[cursor][0] <= n) {
        local span = actions[cursor++];
        if (span[0] + span[2] > n) held.rawset(span[1], span[0] + span[2]);
    }
    local keys = [];
    foreach (key, end in held) {
        if (n < end) keys.append(key);
    }
    return keys;
}
