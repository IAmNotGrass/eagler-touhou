/* Read-only snapshots for the supported liquid.avs layout, at the VM frame boundary. */
static unsigned liquid_from, liquid_base;
static HANDLE liquid_file = INVALID_HANDLE_VALUE;

enum { LIQUID_PARTICLE_LIMIT = 1024, LIQUID_PARTICLE_WORDS = 18 };
enum { LIQUID_STABLE, LIQUID_BUSY, LIQUID_CHANGED, LIQUID_BAD_LIST };
typedef struct {
    unsigned requested, processed, queue_read, queue_write, count, static_count;
    unsigned step[4], paused, lock_depth;
} liquid_state;
typedef struct {
    unsigned frame, status, particles;
    liquid_state state;
} liquid_sample;

static unsigned (*liquid_particles)[LIQUID_PARTICLE_WORDS];

static int liquid_write(const void *data, DWORD size) {
    DWORD written = 0;
    return WriteFile(liquid_file, data, size, &written, NULL) && written == size;
}

static void liquid_start(void) {
    liquid_particles = VirtualAlloc(NULL, LIQUID_PARTICLE_LIMIT * sizeof(*liquid_particles),
                                    MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!liquid_particles) { logm("liquid diagnostics: cannot allocate samples\n", 0, 0, 0, 0); return; }
    liquid_file = open_out(L"liquid-state.bin");
    if (liquid_file == INVALID_HANDLE_VALUE || !liquid_write("THLIQ001", 8)) {
        logm("liquid diagnostics: cannot write sample file\n", 0, 0, 0, 0);
        if (liquid_file != INVALID_HANDLE_VALUE) CloseHandle(liquid_file);
        liquid_file = INVALID_HANDLE_VALUE;
    }
}

static unsigned liquid_word(unsigned offset) {
    return *(const volatile unsigned *)(liquid_base + offset);
}

static liquid_state liquid_stamp(void) {
    liquid_state s;
    s.lock_depth = liquid_word(0xfeaec); /* mutex recursion count */
    s.requested = liquid_word(0xfeab8);
    s.processed = liquid_word(0xfea88);
    s.queue_read = liquid_word(0xfeab0);
    s.queue_write = liquid_word(0xfeabc);
    s.count = liquid_word(0xdea78);
    s.static_count = liquid_word(0xdea58);
    for (unsigned i = 0; i < 4; ++i) s.step[i] = liquid_word(0x1a788 + 4 * i);
    s.paused = *(const volatile unsigned char *)(liquid_base + 0xdea44);
    return s;
}

static void liquid_snapshot(unsigned at) {
    if (!liquid_base || liquid_file == INVALID_HANDLE_VALUE || at < liquid_from) return;
    liquid_sample sample = {at, LIQUID_STABLE, 0, liquid_stamp()};
    unsigned head = liquid_word(0xfea90);
    if (sample.state.lock_depth) sample.status = LIQUID_BUSY;
    else {
        unsigned node = head;
        while (node && sample.particles < LIQUID_PARTICLE_LIMIT) {
            unsigned body[0x58 / 4];
            SIZE_T read = 0;
            if (!ReadProcessMemory(GetCurrentProcess(), (const void *)node, body, sizeof(body), &read) ||
                read != sizeof(body) || body[0] != liquid_base + 0x1824c) {
                sample.status = LIQUID_BAD_LIST;
                break;
            }
            unsigned *p = liquid_particles[sample.particles++];
            p[0] = body[1] & 255;
            memcpy(p + 1, body + 2, 16 * sizeof(unsigned)); /* x/y through type, excluding links */
            p[17] = body[0x48 / 4] & 255;
            node = body[0x54 / 4];
        }
        if (node || sample.particles != sample.state.count) sample.status = LIQUID_BAD_LIST;
        liquid_state after = liquid_stamp();
        if (after.lock_depth || head != liquid_word(0xfea90) || memcmp(&after, &sample.state, sizeof(after)))
            sample.status = LIQUID_CHANGED;
    }
    if (sample.status != LIQUID_STABLE) sample.particles = 0;
    if (!liquid_write(&sample, sizeof(sample)) ||
        (sample.particles && !liquid_write(liquid_particles, sample.particles * sizeof(*liquid_particles)))) {
        logm("liquid diagnostics: failed at frame %u\n", at, 0, 0, 0);
        CloseHandle(liquid_file);
        liquid_file = INVALID_HANDLE_VALUE;
    }
}
