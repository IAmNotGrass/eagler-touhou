// The trainer supplies [start, virtual key, hold] spans before loading this agent.
local actions = practice_actions;
local target = practice_character;
local cursor = 0;
local held = {};
local last_event = "";
local last_stage = -1;
local last_clear = -1;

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
    if (read(story, "state") == 1 && character == target && typeof event == "string") {
        local lib = read(root, "lib");
        local stage = number(read(read(lib, "session_data"), "stage_number"));
        local objects = read(read(contents, "battle_stage"), "obj");
        local enemy = read(objects, "enemy");
        local player = read(objects, "player");
        local clear = number(read(enemy, "clear_count"), 0);
        if (n % 60 == 0 || event != last_event || stage != last_stage || clear != last_clear) {
            // Only scalar observations escape the agent.
            ::print("AUTOPLAY_OBSERVATION " + n + " " + event + " " + stage + " " +
                clear + " " + number(read(enemy, "life")) + " " +
                number(read(player, "life")) + "\n");
            last_event = event;
            last_stage = stage;
            last_clear = clear;
        }
    }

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
