/* Optional read-only log of vspace.avs entity memory (notes/24).
 *
 * The entity constructor (vtable +0x14, 01324650) leaves the current bounds
 * [0x19..0x1c] uninitialized, and the first two collision lookups copy them into
 * the older snapshot that one-way barriers test. This log shows what the
 * reused heap block held: 'A' after each construction, 'L' at each entity's
 * first lookup, 'F' for each entity freed at the start of vspace avs_interactive.
 * Records are 12 little-endian words after the "THVSP001" header:
 *   kind, frame, entity, left, right, top, bottom, x, y, a, b, c
 * with a, b, c = constructor arguments for 'A'; lookup mask, shape and parent
 * for 'L'; shape, parent and 0 for 'F'.
 *
 * TH175REC_VSPACE_QUERY_FROM/_TO add every lookup in that frame window:
 * 'Q' before the call (x, y replaced by the quadtree node's level and code;
 * a, b, c = candidate cache size, the cache's space version and the space
 * version, low words) and 'R' after it (level, code; a, b, c = result,
 * contact count, mask | submask << 16). After 'R' come the entity's candidate
 * cache ('K', [0x7e..0x7f]) and contacts ('C', [0x5e..0x5f]) in order, as
 * records of up to nine entity pointers in words 3..11 (0 pads the last). */
static unsigned vspace_log, vspace_base, vspace_interactive_idx = ~0u;
static unsigned vspace_records, vspace_query_from, vspace_query_to;
static HANDLE vspace_file = INVALID_HANDLE_VALUE;
static unsigned vspace_buf[12 * 4096], vspace_len;
/* Both take three stack arguments (ret 0xc); the constructor never reads its third. */
typedef void *(__attribute__((thiscall)) *vspace_ctor_fn)(void *, unsigned, unsigned, unsigned);
typedef unsigned (__attribute__((thiscall)) *vspace_lookup_fn)(void *, unsigned *, unsigned, unsigned);
static vspace_ctor_fn vspace_ctor_real;
static vspace_lookup_fn vspace_lookup_real;

static void vspace_flush(void) {
    DWORD w;
    if (vspace_len && vspace_file != INVALID_HANDLE_VALUE) WriteFile(vspace_file, vspace_buf, vspace_len * 4, &w, NULL);
    vspace_len = 0;
}

static void vspace_put(unsigned kind, const unsigned *e, unsigned a, unsigned b, unsigned c) {
    if (vspace_file == INVALID_HANDLE_VALUE || !e) return;
    if (vspace_len + 12 > sizeof vspace_buf / 4) vspace_flush();
    unsigned *r = vspace_buf + vspace_len;
    r[0] = kind; r[1] = frame; r[2] = (unsigned)e;
    r[3] = e[0x19]; r[4] = e[0x1a]; r[5] = e[0x1b]; r[6] = e[0x1c];
    r[7] = e[0]; r[8] = e[1]; r[9] = a; r[10] = b; r[11] = c;
    vspace_len += 12;
    ++vspace_records;
}

static void *__attribute__((thiscall)) vspace_ctor_hook(void *self, unsigned a, unsigned b, unsigned c) {
    unsigned *e = vspace_ctor_real(self, a, b, c);
    vspace_put('A', e, a, b, c);
    return e;
}

static void vspace_put_node(unsigned kind, const unsigned *e, unsigned a, unsigned b, unsigned c) {
    if (vspace_file == INVALID_HANDLE_VALUE || !e) return;
    if (vspace_len + 12 > sizeof vspace_buf / 4) vspace_flush();
    const unsigned *q = (const unsigned *)e[0x66];
    unsigned *r = vspace_buf + vspace_len;
    r[0] = kind; r[1] = frame; r[2] = (unsigned)e;
    r[3] = e[0x19]; r[4] = e[0x1a]; r[5] = e[0x1b]; r[6] = e[0x1c];
    r[7] = q ? q[1] : 0xeeeeeeee; r[8] = q ? q[2] : 0xeeeeeeee; r[9] = a; r[10] = b; r[11] = c;
    vspace_len += 12;
    ++vspace_records;
}

static void vspace_put_list(unsigned kind, const unsigned *e, const unsigned *begin, const unsigned *end) {
    if (vspace_file == INVALID_HANDLE_VALUE || !e || !begin) return;
    while (begin < end) {
        if (vspace_len + 12 > sizeof vspace_buf / 4) vspace_flush();
        unsigned *r = vspace_buf + vspace_len;
        r[0] = kind; r[1] = frame; r[2] = (unsigned)e;
        for (int k = 3; k < 12; ++k) r[k] = begin < end ? *begin++ : 0;
        vspace_len += 12;
        ++vspace_records;
    }
}

static unsigned __attribute__((thiscall)) vspace_lookup_hook(void *self, unsigned *e, unsigned mask, unsigned submask) {
    if (e && !(e[0x7b] & 255)) vspace_put('L', e, mask, e[6], e[0x79]);
    int window = e && vspace_query_from && frame >= vspace_query_from && frame <= vspace_query_to;
    if (window) vspace_put_node('Q', e, (e[0x7f] - e[0x7e]) / 4, e[0x82], *(const unsigned *)((const char *)self + 0x3d8));
    unsigned result = vspace_lookup_real(self, e, mask, submask);
    if (window) {
        vspace_put_node('R', e, result, (e[0x5f] - e[0x5e]) / 4, (mask & 0xffff) | submask << 16);
        vspace_put_list('K', e, (const unsigned *)e[0x7e], (const unsigned *)e[0x7f]);
        vspace_put_list('C', e, (const unsigned *)e[0x5e], (const unsigned *)e[0x5f]);
    }
    return result;
}

/* Called before vspace avs_interactive frees the entities destroyed last frame. */
static void vspace_pending(void) {
    unsigned space = *(const unsigned *)(vspace_base + 0x242c0);
    if (!space) return;
    for (unsigned *p = *(unsigned **)(space + 0x3f4), *end = *(unsigned **)(space + 0x3f8); p && p != end; ++p)
        if (*p) vspace_put('F', (const unsigned *)*p, ((const unsigned *)*p)[6], ((const unsigned *)*p)[0x79], 0);
}

static int vspace_install(unsigned base) {
    void **vt = (void **)(base + 0x200a0);
    if ((unsigned)vt[5] != base + 0x4650 || (unsigned)vt[7] != base + 0x4a80) return 0;
    DWORD old;
    if (!VirtualProtect(vt + 5, 3 * sizeof(*vt), PAGE_READWRITE, &old)) return 0;
    vspace_ctor_real = (vspace_ctor_fn)vt[5];
    vspace_lookup_real = (vspace_lookup_fn)vt[7];
    vt[5] = (void *)vspace_ctor_hook;
    vt[7] = (void *)vspace_lookup_hook;
    VirtualProtect(vt + 5, 3 * sizeof(*vt), old, &old);
    vspace_base = base;
    vspace_file = open_out(L"vspace-memory.bin");
    if (vspace_file != INVALID_HANDLE_VALUE) {
        DWORD w;
        WriteFile(vspace_file, "THVSP001", 8, &w, NULL);
    }
    return 1;
}

static void vspace_finish(void) {
    if (vspace_file == INVALID_HANDLE_VALUE) return;
    vspace_flush();
    CloseHandle(vspace_file);
    vspace_file = INVALID_HANDLE_VALUE;
    logm("vspace diagnostics: %u records\n", vspace_records, 0, 0, 0);
}
