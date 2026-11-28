// Minimal autoplay agent (AUTOPLAY.md). The host calls frame(n) once per frame,
// before the game reads input; it returns the keys held on that frame (key names
// as in the key scripts: "Z", "X", "UP", "LEFT", "ENTER", "ESC", ... or VK numbers).
//
// Rules: read the game only (never assign into it, never keep references to
// its objects across frames), and never call rand()/srand(): they are the
// game's random stream. Use a generator of your own, like this one.

local seed = 20261128;
local function random(n) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return (seed >> 8) % n;
}

local direction = null, direction_until = 0;

function frame(n) {
    // Title, story mode, difficulty, character: tap Z every 40 frames.
    if (n < 3000) return (n % 40 < 3) ? ["Z"] : null;
    // Then wander: a random direction for a while, Z (shot) tapped, X now and then.
    if (n >= direction_until) {
        local choices = ["LEFT", "RIGHT", "UP", "DOWN", null];
        direction = choices[random(choices.len())];
        direction_until = n + 20 + random(60);
    }
    local keys = [];
    if (direction != null) keys.append(direction);
    if (n % 8 < 4) keys.append("Z");
    if (random(200) == 0) keys.append("X");
    return keys;
}
