/* th175rec.dll: in-process recorder for the original th175 under Proton.
 *
 * Only data is patched, never code:
 *   - game.exe's IAT (time, input, window, thread and module-loader imports);
 *   - the imports of every manually mapped .avs plugin, by handing the
 *     game's module mapper (game.exe 0x414020) wrappers from GetProcAddress;
 *   - the plugins' export tables, so every avs_* entry point is observed;
 *   - the heap SquirrelAPI object (lang_squirrel3.1.avs + 0x77df8), through
 *     which plugins register natives, write into script objects and call
 *     script closures.
 *
 * The binary trace format is documented in tools/rectrace.py. */
#include "util.h"

/* ---------------------------------------------------------------- config */

static WCHAR outdir[600];
static int synthetic;         /* input comes from TH175REC_INPUT, not the desktop */
static unsigned stop_frame;   /* terminate after this many frames (0 = never) */

/* ---------------------------------------------------------------- output */

static CRITICAL_SECTION lock;
static HANDLE trace_h = INVALID_HANDLE_VALUE, log_h = INVALID_HANDLE_VALUE;
#define TBUF (4u << 20)
static unsigned char *tbuf;
static unsigned tlen;
static unsigned long long total_bytes;

static HANDLE open_out(const WCHAR *leaf) {
    WCHAR path[700]; unsigned k = 0;
    for (unsigned i = 0; outdir[i]; ++i) path[k++] = outdir[i];
    path[k++] = '\\';
    while (*leaf) path[k++] = *leaf++;
    path[k] = 0;
    return CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
}

static void t_flush(void) {
    DWORD w;
    if (tlen && trace_h != INVALID_HANDLE_VALUE) WriteFile(trace_h, tbuf, tlen, &w, NULL);
    total_bytes += tlen;
    tlen = 0;
}
static void t_raw(const void *p, unsigned n) {
    if (tlen + n > TBUF) t_flush();
    memcpy(tbuf + tlen, p, n); tlen += n;
}
static void t_u8(unsigned v) { unsigned char b = (unsigned char)v; t_raw(&b, 1); }
static void t_u16(unsigned v) { unsigned short b = (unsigned short)v; t_raw(&b, 2); }
static void t_u32(unsigned v) { t_raw(&v, 4); }
static void t_u64(unsigned long long v) { t_raw(&v, 8); }
static void t_str(const char *s, unsigned cap) {
    unsigned n = 0; if (s) while (s[n] && n < cap) ++n;
    t_u16(n); t_raw(s, n);
}

static void logm(const char *f, unsigned a, unsigned b, unsigned c, unsigned d) {
    char line[700];
    unsigned n = fmt(line, sizeof line, f, a, b, c, d);
    DWORD w;
    if (log_h != INVALID_HANDLE_VALUE) WriteFile(log_h, line, n, &w, NULL);
}
static void logs(const char *f, const char *s, unsigned a, unsigned b) {
    char line[700];
    unsigned n = fmt(line, sizeof line, f, s, a, b);
    DWORD w;
    if (log_h != INVALID_HANDLE_VALUE) WriteFile(log_h, line, n, &w, NULL);
}

enum {
    TAG_FRAME = 1, TAG_MODULE, TAG_NATIVE_DEF, TAG_EXPORT, TAG_EXPORT_DEF,
    TAG_NCALL, TAG_NRET, TAG_SET, TAG_CALL, TAG_CALLRET, TAG_WAKE, TAG_WAKERET,
    TAG_TIME, TAG_INPUT, TAG_THREAD, TAG_NOTE, TAG_BLOB
};

/* ---------------------------------------------------------------- modules */

typedef struct { unsigned base, size; char name[40]; } module_t;
static module_t mods[64];
static int nmods;
static unsigned game_base, game_size;

static unsigned module_of(unsigned a) {
    for (int i = 0; i < nmods; ++i) if (a - mods[i].base < mods[i].size) return (unsigned)i;
    return 255;
}

static int add_module(unsigned base, unsigned size, const char *name) {
    if (nmods >= 64) return 255;
    module_t *m = &mods[nmods];
    m->base = base; m->size = size;
    unsigned k = 0; while (name[k] && k < 39) { m->name[k] = name[k]; ++k; } m->name[k] = 0;
    EnterCriticalSection(&lock);
    t_u8(TAG_MODULE); t_u8((unsigned)nmods); t_u32(base); t_u32(size); t_str(name, 39);
    LeaveCriticalSection(&lock);
    logs("module %s base %x size %x\n", name, base, size);
    return nmods++;
}

/* ---------------------------------------------------------------- threads */

static DWORD tids[64];
static int ntids;
static void t_u8(unsigned v);
static void t_u32(unsigned v);
/* Caller holds the lock. New indices are announced in the trace (tag 18). */
static unsigned thread_index(void) {
    DWORD t = GetCurrentThreadId();
    for (int i = 0; i < ntids; ++i) if (tids[i] == t) return (unsigned)i;
    if (ntids < 64) { tids[ntids] = t; t_u8(18); t_u8((unsigned)ntids); t_u32(t); return (unsigned)ntids++; }
    return 255;
}

/* ---------------------------------------------------------------- thunks */

static unsigned char *arena;
static unsigned arena_used;
#define ARENA (512u << 10)

static unsigned char *arena_take(unsigned n) {
    if (arena_used + n > ARENA) return NULL;
    unsigned char *p = arena + arena_used;
    arena_used += (n + 15) & ~15u;
    return p;
}
static void put32(unsigned char *p, unsigned v) { memcpy(p, &v, 4); }

/* ---------------------------------------------------------------- object ids */

#define OBJ_SLOTS (1u << 20)
static unsigned *obj_keys, *obj_ids, obj_next = 1;
/* Ids name object lifetimes, not addresses: HeapFree clears the id, so a
 * reused address gets a fresh one. Caller holds the lock. */
static unsigned obj_id(unsigned ptr) {
    unsigned h = (ptr >> 3) * 2654435761u;
    for (unsigned i = 0; i < OBJ_SLOTS; ++i) {
        unsigned s = (h + i) & (OBJ_SLOTS - 1);
        if (obj_keys[s] == ptr) { if (!obj_ids[s]) obj_ids[s] = obj_next++; return obj_ids[s]; }
        if (!obj_keys[s]) { obj_keys[s] = ptr; obj_ids[s] = obj_next; return obj_next++; }
    }
    return 0;
}
static void obj_forget(unsigned ptr) {
    unsigned h = (ptr >> 3) * 2654435761u;
    for (unsigned i = 0; i < OBJ_SLOTS; ++i) {
        unsigned s = (h + i) & (OBJ_SLOTS - 1);
        if (obj_keys[s] == ptr) { obj_ids[s] = 0; return; }
        if (!obj_keys[s]) return;
    }
}

/* ---------------------------------------------------------------- squirrel */

typedef void *HSQUIRRELVM;
typedef int SQInteger;
typedef int SQRESULT;
typedef unsigned SQBool;
typedef struct { unsigned type; unsigned val; } HSQOBJECT;
typedef SQInteger (*SQFUNCTION)(HSQUIRRELVM);

/* Slot numbers follow upstream squirrel.h declaration order, shifted by one
 * for the object's vtable pointer (verified against 10 known call sites). */
enum {
    S_WAKEUPVM = 17, S_POP = 26, S_GETTOP = 29, S_PUSHFLOAT = 44, S_PUSHINTEGER = 45, S_PUSHBOOL = 46, S_NEWCLOSURE = 38, S_GETTYPE = 50, S_GETSTRING = 58,
    S_GETINTEGER = 59, S_GETFLOAT = 60, S_GETBOOL = 61, S_NEWSLOT = 92, S_SET = 94,
    S_RAWSET = 97, S_ARRAYAPPEND = 101, S_CALL = 114, S_RESUME = 115, S_GETSTACKOBJ = 123
};
#define SQAPI_SLOTS 160
static void **sqapi;
static void *sqapi_orig[SQAPI_SLOTS];
static unsigned sq_base;
static unsigned vm_thread;
static int depth;

#define SQF(slot, T) ((T)sqapi_orig[slot])
static SQInteger sq_gettop_(HSQUIRRELVM v) { return SQF(S_GETTOP, SQInteger (*)(HSQUIRRELVM))(v); }
static unsigned sq_gettype_(HSQUIRRELVM v, int i) { return SQF(S_GETTYPE, unsigned (*)(HSQUIRRELVM, SQInteger))(v, i); }

/* Encode the value at stack index i. */
static void t_value(HSQUIRRELVM v, int i) {
    unsigned ty = sq_gettype_(v, i) & 0xFFFFFF;
    switch (ty) {
    case 0x1: t_u8(0); return;
    case 0x2: { SQInteger x = 0; SQF(S_GETINTEGER, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQInteger *))(v, i, &x); t_u8(1); t_u32((unsigned)x); return; }
    case 0x4: { unsigned x = 0; SQF(S_GETFLOAT, SQRESULT (*)(HSQUIRRELVM, SQInteger, void *))(v, i, &x); t_u8(2); t_u32(x); return; }
    case 0x8: { SQBool x = 0; SQF(S_GETBOOL, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQBool *))(v, i, &x); t_u8(3); t_u8(x != 0); return; }
    case 0x10: { const char *s = NULL; SQF(S_GETSTRING, SQRESULT (*)(HSQUIRRELVM, SQInteger, const char **))(v, i, &s); t_u8(4); t_str(s, 240); return; }
    default: {
        HSQOBJECT o = { 0, 0 };
        if (SQF(S_GETSTACKOBJ, SQRESULT (*)(HSQUIRRELVM, SQInteger, HSQOBJECT *))(v, i, &o) < 0) { t_u8(6); t_u32(ty); return; }
        t_u8(5); t_u32(ty); t_u32(obj_id(o.val)); return;
    }
    }
}

/* Natives registered by plugins run through a 10-byte thunk:
 *   mov eax, entry ; jmp native_dispatch */
typedef struct { void *orig; unsigned id, flags; int value; } native_entry;
static native_entry *natives;
static unsigned nnatives;
#define MAX_NATIVES 8192
#define NF_SETTLE 1u   /* _composition_get_delayloadstatus: wait for active == 0 */
#define NF_CLOCK 2u    /* _system_get_time: replace with a frame-derived clock */
#define NF_CONST 4u    /* fps counters: replace with a constant */
#define NF_LOADSTAT 8u /* report finished = total once settled */
#define NF_STREAM 16u  /* audio-clock natives: replay recorded results ("S" lines) */
#define NF_SETTLE_AFTER 32u /* _composition_create_resource: wait for the load it queued */
#define NF_LOADCLEAR 64u    /* _composition_clear_delayloadstatus */
/* Loads are inline, but whether a resource is a cache hit (no load counted)
 * depends on when the render thread drops its references. The status the
 * script sees is therefore reported canonically: total = finished = resources
 * requested since the last clear, active = 0. */
static int resource_requests;

/* Natives whose results follow the real audio clock. A replay feeds back the
 * recorded results in call order, as th075 replays do with random values; a
 * synthetic run without recorded values gets the constant below. */
/* Liquid queries are replayed too: liquid's internal state is not bit-stable
 * across runs (first seen after 8,443 frames), and feeding back its query
 * results keeps the rest of the game in step. They have no pinned value. */
static const struct { const char *name; char type; unsigned pinned; int pin; } stream_natives[] = {
    {"_audio_get_position", 'f', 0x00000000u, 1},     /* 0.0 */
    {"_audio_get_freqamount", 'f', 0xC2C80000u, 1},   /* -100.0 */
    {"_audio_get_looptimes", 'i', 0, 1},
    {"_liquid_hitcount", 'i', 0, 0},
    {"_liquid_kill", 'i', 0, 0},
    {"_liquid_hittest", 'i', 0, 0},
    {"_liquid_get_dynamiccount", 'i', 0, 0},
    {"_liquid_get_staticcount", 'i', 0, 0},
};
#define NSTREAMS (sizeof stream_natives / sizeof stream_natives[0])
typedef struct { unsigned *bits; unsigned char *types; unsigned n, cursor, fed, pinned; } value_stream;
static value_stream streams[NSTREAMS];
#define MAX_STREAM_VALUES (1u << 21)
static int in_loadstat;

/* While muted, hooks pass straight through without tracing. */
static int mute;
static int settle_loads;
static unsigned settle_waits, settle_ms;
static unsigned frame;
static unsigned clock_overrides;

/* The native asks composition's resource manager for {total, active,
 * finished}: `mov ecx,[mgr]` at +0x10 and `call [vtbl+0x54]` at +0x2f. We call
 * the same method directly and wait for active == 0, without touching the VM
 * heap, so later object identities are unaffected. */
typedef void (__attribute__((thiscall)) *status_fn)(void *self, unsigned *out);
static void **delayload_mgr;   /* address of composition's resource-manager global */

static void learn_delayload(native_entry *e) {
    const unsigned char *code = (const unsigned char *)e->orig;
    if (code[0x10] != 0x8b || code[0x11] != 0x0d || code[0x2f] != 0xff || code[0x30] != 0x50 || code[0x31] != 0x54) {
        logm("settle: unexpected delayload code, disabled\n", 0, 0, 0, 0);
        return;
    }
    delayload_mgr = *(void ***)(code + 0x12);
}

/* Wait until no delayed load is in flight. Used before the status query and
 * before the counters are cleared, so no completion crosses a reset. */
static void settle_delayload(void) {
    if (!delayload_mgr || !*delayload_mgr) return;
    void *mgr = *delayload_mgr;
    status_fn get = (status_fn)(*(void ***)mgr)[0x54 / 4];
    for (unsigned tries = 0; tries < 20000; ++tries) {
        unsigned st[3] = { 0, 0, 0 };
        get(mgr, st);
        if (st[1] == 0) { if (tries) ++settle_waits; return; }
        Sleep(1); ++settle_ms;
    }
    logm("settle: delayload never reached active 0 at frame %u\n", frame, 0, 0, 0);
}

__attribute__((used)) SQInteger __cdecl native_handler(native_entry *e, HSQUIRRELVM v) {
    if (mute) return ((SQFUNCTION)e->orig)(v);
    if ((e->flags & NF_SETTLE) && settle_loads) settle_delayload();
    EnterCriticalSection(&lock);
    SQInteger top = sq_gettop_(v);
    t_u8(TAG_NCALL); t_u16(e->id); t_u8((unsigned)depth); t_u8((unsigned)top);
    for (int i = 1; i <= top && i <= 32; ++i) t_value(v, i);
    LeaveCriticalSection(&lock);
    ++depth;
    in_loadstat = (e->flags & NF_LOADSTAT) && settle_loads;
    SQInteger r = ((SQFUNCTION)e->orig)(v);
    in_loadstat = 0;
    --depth;
    if ((e->flags & NF_SETTLE_AFTER) && settle_loads) { settle_delayload(); ++resource_requests; }
    if (e->flags & NF_LOADCLEAR) resource_requests = 0;
    if ((e->flags & NF_CLOCK) && settle_loads && r == 1) {
        /* 60 ticks per second, in milliseconds, from an arbitrary epoch. */
        SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
        SQF(S_PUSHINTEGER, void (*)(HSQUIRRELVM, SQInteger))(v, (SQInteger)(1000000u + frame * 50u / 3u));
        ++clock_overrides;
    } else if ((e->flags & NF_STREAM) && r == 1) {
        value_stream *st = &streams[e->value];
        unsigned bits = 0; char type = stream_natives[e->value].type; int have = 1;
        if (st->cursor < st->n) { bits = st->bits[st->cursor]; type = (char)st->types[st->cursor]; ++st->cursor; ++st->fed; }
        else if (synthetic && settle_loads && stream_natives[e->value].pin) { bits = stream_natives[e->value].pinned; ++st->pinned; }
        else have = 0;
        if (have) {
            SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
            if (type == 'f') {
                float f; memcpy(&f, &bits, 4);
                SQF(S_PUSHFLOAT, void (*)(HSQUIRRELVM, float))(v, f);
            } else if (type == 'b') SQF(S_PUSHBOOL, void (*)(HSQUIRRELVM, SQBool))(v, bits != 0);
            else SQF(S_PUSHINTEGER, void (*)(HSQUIRRELVM, SQInteger))(v, (SQInteger)bits);
        }
    } else if ((e->flags & NF_CONST) && settle_loads && r == 1) {
        SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
        SQF(S_PUSHINTEGER, void (*)(HSQUIRRELVM, SQInteger))(v, e->value);
        ++clock_overrides;
    }
    EnterCriticalSection(&lock);
    t_u8(TAG_NRET); t_u16(e->id); t_u32((unsigned)r);
    if (r == 1) t_value(v, -1);
    LeaveCriticalSection(&lock);
    return r;
}

__attribute__((naked)) static void native_dispatch(void) {
    __asm__ volatile(
        "pushl 4(%esp)\n\t"
        "pushl %eax\n\t"
        "calll _native_handler\n\t"
        "addl $8, %esp\n\t"
        "retl\n\t");
}

static void hk_newclosure(HSQUIRRELVM v, SQFUNCTION fn, unsigned nfree) {
    void *use = (void *)fn;
    unsigned m = module_of((unsigned)fn);
    if (nnatives < MAX_NATIVES && m != 255) {
        unsigned char *t = arena_take(10);
        if (t) {
            native_entry *e = &natives[nnatives];
            e->orig = (void *)fn; e->id = nnatives; e->flags = 0; e->value = 0;
            t[0] = 0xB8; put32(t + 1, (unsigned)e);
            t[5] = 0xE9; put32(t + 6, (unsigned)native_dispatch - (unsigned)(t + 10));
            use = t;
            const char *name = NULL;
            if ((sq_gettype_(v, -1) & 0xFFFFFF) == 0x10)
                SQF(S_GETSTRING, SQRESULT (*)(HSQUIRRELVM, SQInteger, const char **))(v, -1, &name);
            if (name && str_eq(name, "_composition_get_delayloadstatus")) { e->flags |= NF_SETTLE | NF_LOADSTAT; learn_delayload(e); }
            if (name && str_eq(name, "_composition_clear_delayloadstatus")) e->flags |= NF_SETTLE | NF_LOADCLEAR;
            if (name && str_eq(name, "_composition_create_resource")) e->flags |= NF_SETTLE_AFTER;
            if (name && str_eq(name, "_system_get_time")) e->flags |= NF_CLOCK;
            if (name && (str_eq(name, "_system_get_updatefps") || str_eq(name, "_system_get_renderfps"))) { e->flags |= NF_CONST; e->value = 60; }
            for (unsigned k = 0; name && k < NSTREAMS; ++k)
                if (str_eq(name, stream_natives[k].name)) { e->flags |= NF_STREAM; e->value = (int)k; }
            EnterCriticalSection(&lock);
            t_u8(TAG_NATIVE_DEF); t_u16(nnatives); t_u8(m); t_u32((unsigned)fn - mods[m].base); t_str(name, 80);
            LeaveCriticalSection(&lock);
            ++nnatives;
        }
    }
    SQF(S_NEWCLOSURE, void (*)(HSQUIRRELVM, void *, unsigned))(v, use, nfree);
}

/* The kernel rewrites a few root globals every tick from the environment:
 * ::is_skipframe from wall-clock pacing (logic still runs once per tick) and
 * the client/screen sizes from the real window. Pinning them keeps scripts
 * independent of machine speed, monitor and desktop state. */
static unsigned skipframe_overrides;
static int pin_skipframe;
static const struct { const char *key; unsigned type; int value; } pins[] = {
    {"is_skipframe", 0x8, 0},
    {"_CLIENT_WIDTH", 0x2, 1280}, {"_CLIENT_HEIGHT", 0x2, 720},
    {"_SCREEN_WIDTH", 0x2, 1920}, {"_SCREEN_HEIGHT", 0x2, 1080},
};
static void pin_loadstat(HSQUIRRELVM v) {
    if ((sq_gettype_(v, -2) & 0xFFFFFF) != 0x10 || (sq_gettype_(v, -1) & 0xFFFFFF) != 0x2) return;
    const char *k = NULL; SQInteger x = 0;
    SQF(S_GETSTRING, SQRESULT (*)(HSQUIRRELVM, SQInteger, const char **))(v, -2, &k);
    SQF(S_GETINTEGER, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQInteger *))(v, -1, &x);
    if (!k) return;
    int want;
    if (str_eq(k, "total") || str_eq(k, "finished")) want = resource_requests;
    else if (str_eq(k, "active")) want = 0;
    else return;
    if (x == want) return;
    SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
    SQF(S_PUSHINTEGER, void (*)(HSQUIRRELVM, SQInteger))(v, want);
    ++skipframe_overrides;
}

static void pin_writes(HSQUIRRELVM v, int has_key) {
    if (in_loadstat && has_key) { pin_loadstat(v); return; }
    if (!pin_skipframe || !has_key || depth) return;
    if ((sq_gettype_(v, -2) & 0xFFFFFF) != 0x10) return;
    unsigned ty = sq_gettype_(v, -1) & 0xFFFFFF;
    const char *k = NULL;
    SQF(S_GETSTRING, SQRESULT (*)(HSQUIRRELVM, SQInteger, const char **))(v, -2, &k);
    if (!k || (k[0] != '_' && k[0] != 'i')) return;
    for (unsigned i = 0; i < sizeof pins / sizeof pins[0]; ++i) {
        if (ty != pins[i].type || !str_eq(k, pins[i].key)) continue;
        if (ty == 0x8) {
            SQBool b = 0;
            SQF(S_GETBOOL, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQBool *))(v, -1, &b);
            if ((int)(b != 0) == pins[i].value) return;
            SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
            SQF(S_PUSHBOOL, void (*)(HSQUIRRELVM, SQBool))(v, (SQBool)pins[i].value);
        } else {
            SQInteger x = 0;
            SQF(S_GETINTEGER, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQInteger *))(v, -1, &x);
            if (x == pins[i].value) return;
            SQF(S_POP, void (*)(HSQUIRRELVM, SQInteger))(v, 1);
            SQF(S_PUSHINTEGER, void (*)(HSQUIRRELVM, SQInteger))(v, pins[i].value);
        }
        ++skipframe_overrides;
        return;
    }
}

static void t_write(unsigned kind, HSQUIRRELVM v, SQInteger idx, int has_key) {
    pin_writes(v, has_key);
    if (mute) return;
    EnterCriticalSection(&lock);
    t_u8(TAG_SET); t_u8(kind); t_u8((unsigned)depth);
    t_value(v, idx);
    if (has_key) t_value(v, -2);
    t_value(v, -1);
    LeaveCriticalSection(&lock);
}
static SQRESULT hk_set(HSQUIRRELVM v, SQInteger idx) { t_write(0, v, idx, 1); return SQF(S_SET, SQRESULT (*)(HSQUIRRELVM, SQInteger))(v, idx); }
static SQRESULT hk_rawset(HSQUIRRELVM v, SQInteger idx) { t_write(1, v, idx, 1); return SQF(S_RAWSET, SQRESULT (*)(HSQUIRRELVM, SQInteger))(v, idx); }
static SQRESULT hk_newslot(HSQUIRRELVM v, SQInteger idx, SQBool st) { t_write(2, v, idx, 1); return SQF(S_NEWSLOT, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQBool))(v, idx, st); }
static SQRESULT hk_arrayappend(HSQUIRRELVM v, SQInteger idx) { t_write(3, v, idx, 0); return SQF(S_ARRAYAPPEND, SQRESULT (*)(HSQUIRRELVM, SQInteger))(v, idx); }

static SQRESULT hk_call(HSQUIRRELVM v, SQInteger params, SQBool retval, SQBool raise) {
    if (mute) return SQF(S_CALL, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQBool, SQBool))(v, params, retval, raise);
    EnterCriticalSection(&lock);
    t_u8(TAG_CALL); t_u8((unsigned)depth); t_value(v, -(params + 1)); t_u8((unsigned)params);
    for (int i = (int)params; i >= 1 && i <= 32; --i) t_value(v, -i);
    LeaveCriticalSection(&lock);
    SQRESULT r = SQF(S_CALL, SQRESULT (*)(HSQUIRRELVM, SQInteger, SQBool, SQBool))(v, params, retval, raise);
    EnterCriticalSection(&lock);
    t_u8(TAG_CALLRET); t_u32((unsigned)r); t_u8(retval && r >= 0);
    if (retval && r >= 0) t_value(v, -1);
    LeaveCriticalSection(&lock);
    return r;
}

static SQRESULT hk_wakeupvm(HSQUIRRELVM v, SQBool resumedret, SQBool retval, SQBool raise, SQBool throwerr) {
    EnterCriticalSection(&lock);
    t_u8(TAG_WAKE); t_u8(resumedret != 0);
    if (resumedret) t_value(v, -1);
    LeaveCriticalSection(&lock);
    SQRESULT r = SQF(S_WAKEUPVM, SQRESULT (*)(HSQUIRRELVM, SQBool, SQBool, SQBool, SQBool))(v, resumedret, retval, raise, throwerr);
    EnterCriticalSection(&lock);
    t_u8(TAG_WAKERET); t_u32((unsigned)r);
    LeaveCriticalSection(&lock);
    return r;
}

static void install_sqapi_hooks(void) {
    void ***slot = (void ***)(sq_base + 0x77df8);
    void **api = *slot;
    if (!api || (unsigned)api[0] != sq_base + 0x622a4) {
        logm("sqapi: unexpected object %x vtable %x\n", (unsigned)api, api ? (unsigned)api[0] : 0, 0, 0);
        return;
    }
    for (int i = 0; i < SQAPI_SLOTS; ++i) sqapi_orig[i] = api[i];
    sqapi = api;
    api[S_NEWCLOSURE] = (void *)hk_newclosure;
    api[S_SET] = (void *)hk_set;
    api[S_RAWSET] = (void *)hk_rawset;
    api[S_NEWSLOT] = (void *)hk_newslot;
    api[S_ARRAYAPPEND] = (void *)hk_arrayappend;
    api[S_CALL] = (void *)hk_call;
    api[S_WAKEUPVM] = (void *)hk_wakeupvm;
    logm("sqapi: hooked object %x vm %x\n", (unsigned)api, *(unsigned *)(sq_base + 0x77e00), 0, 0);
}

/* ---------------------------------------------------------------- synthetic input */

typedef struct { unsigned frame, vk, hold; } key_event;
#define VK_UNFOCUS 0x100u   /* "<frame> UNFOCUS [n]": another window is in front */
static key_event *keys;
static unsigned nkeys;
#define MAX_KEYS (1u << 18)
/* Recorded XInput controller 0 states: "<frame> PAD <32 hex digits>". */
typedef struct { unsigned frame; unsigned char state[16]; } pad_event;
static pad_event *pads;
static unsigned npads, pad_cursor;
#define MAX_PADS (1u << 18)
static unsigned char held[256];
static unsigned frame;
static HWND main_hwnd;
static HANDLE child_process;

static unsigned key_code(const char *s, unsigned n) {
    static const struct { const char *name; unsigned vk; } names[] = {
        {"UP", 0x26}, {"DOWN", 0x28}, {"LEFT", 0x25}, {"RIGHT", 0x27}, {"ENTER", 0x0D}, {"ESC", 0x1B},
        {"SPACE", 0x20}, {"SHIFT", 0x10}, {"LSHIFT", 0xA0}, {"CTRL", 0x11}, {"TAB", 0x09},
    };
    char k[16]; if (n >= 16) return 0;
    memcpy(k, s, n); k[n] = 0;
    if (n == 1 && ((k[0] >= 'A' && k[0] <= 'Z') || (k[0] >= '0' && k[0] <= '9'))) return (unsigned)k[0];
    if (n == 1 && k[0] >= 'a' && k[0] <= 'z') return (unsigned)(k[0] - 32);
    if ((k[0] == 'F' || k[0] == 'f') && n >= 2 && n <= 3) {
        unsigned x = 0; for (unsigned i = 1; i < n; ++i) x = x * 10 + (unsigned)(k[i] - '0');
        if (x >= 1 && x <= 12) return 0x6F + x;
    }
    if (n > 2 && k[0] == '0' && k[1] == 'x') { unsigned x = 0; for (unsigned i = 2; i < n; ++i) { char c = k[i]; x = x * 16 + (unsigned)(c <= '9' ? c - '0' : (c | 32) - 'a' + 10); } return x & 0xFF; }
    for (unsigned i = 0; i < sizeof names / sizeof names[0]; ++i) if (str_ieq(k, names[i].name)) return names[i].vk;
    return 0;
}

/* "S <native> <f|i|b> <value>": f is 8 hex digits of float bits, i and b decimal. */
static void parse_stream_line(char *p, char *end) {
    char *name = p; while (p < end && *p != ' ') ++p;
    unsigned nlen = (unsigned)(p - name);
    while (p < end && *p == ' ') ++p;
    char type = p < end ? *p++ : 0;
    while (p < end && *p == ' ') ++p;
    int neg = p < end && *p == '-'; if (neg) ++p;
    unsigned x = 0;
    for (; p < end && *p != '\r' && *p != ' '; ++p) {
        char c = *p;
        x = type == 'f' ? x * 16 + (unsigned)(c <= '9' ? c - '0' : (c | 32) - 'a' + 10) : x * 10 + (unsigned)(c - '0');
    }
    if (neg) x = 0u - x;
    for (unsigned k = 0; k < NSTREAMS; ++k) {
        if (str_len(stream_natives[k].name) != nlen || memcmp(stream_natives[k].name, name, nlen)) continue;
        value_stream *st = &streams[k];
        if (!st->bits) {
            st->bits = VirtualAlloc(NULL, MAX_STREAM_VALUES * 4, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
            st->types = VirtualAlloc(NULL, MAX_STREAM_VALUES, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
        }
        if (st->bits && st->types && st->n < MAX_STREAM_VALUES) { st->types[st->n] = (unsigned char)type; st->bits[st->n++] = x; }
        return;
    }
}

static void load_input_script(void) {
    WCHAR path[600];
    DWORD n = GetEnvironmentVariableW(L"TH175REC_INPUT", path, 600);
    if (!n || n >= 600) return;
    HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) { logm("input: cannot open script\n", 0, 0, 0, 0); return; }
    DWORD size = GetFileSize(h, NULL), got = 0;
    char *buf = VirtualAlloc(NULL, size + 1, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    ReadFile(h, buf, size, &got, NULL); CloseHandle(h);
    buf[got] = 0;
    synthetic = 1;
    keys = VirtualAlloc(NULL, MAX_KEYS * sizeof(key_event), MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    pads = VirtualAlloc(NULL, MAX_PADS * sizeof(pad_event), MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    for (char *p = buf; *p;) {
        char *line = p; while (*p && *p != '\n') ++p;
        char *end = p; if (*p) ++p;
        while (line < end && (*line == ' ' || *line == '\t')) ++line;
        if (line >= end || *line == '#') continue;
        if (line[0] == 'S' && line + 1 < end && line[1] == ' ') { parse_stream_line(line + 2, end); continue; }
        unsigned fields[3] = { 0, 0, 2 }; unsigned nf = 0;
        char *toks[3] = { 0, 0, 0 }; unsigned lens[3] = { 0, 0, 0 };
        while (line < end && nf < 3) {
            while (line < end && (*line == ' ' || *line == '\t' || *line == '\r')) ++line;
            char *tok = line; while (line < end && *line != ' ' && *line != '\t' && *line != '\r') ++line;
            if (tok == line) break;
            toks[nf] = tok; lens[nf] = (unsigned)(line - tok);
            if (nf == 1) fields[1] = key_code(tok, lens[1]);
            else { unsigned x = 0; for (char *c = tok; c < line; ++c) x = x * 10 + (unsigned)(*c - '0'); fields[nf] = x; }
            ++nf;
        }
        if (nf == 3 && lens[1] == 3 && str_ieq_n(toks[1], "PAD", 3) && lens[2] == 32 && npads < MAX_PADS) {
            pads[npads].frame = fields[0];
            for (unsigned i = 0; i < 16; ++i) {
                unsigned b = 0;
                for (unsigned j = 0; j < 2; ++j) { char c = toks[2][i * 2 + j]; b = b * 16 + (unsigned)(c <= '9' ? c - '0' : (c | 32) - 'a' + 10); }
                pads[npads].state[i] = (unsigned char)b;
            }
            ++npads;
            continue;
        }
        if (nf >= 2 && lens[1] == 7 && str_ieq_n(toks[1], "UNFOCUS", 7)) fields[1] = VK_UNFOCUS;
        if (nf >= 2 && fields[1] && nkeys < MAX_KEYS) { keys[nkeys].frame = fields[0]; keys[nkeys].vk = fields[1]; keys[nkeys].hold = fields[2]; ++nkeys; }
    }
    logm("input: %u scripted key events, %u pad states\n", nkeys, npads, 0, 0);
    for (unsigned k = 0; k < NSTREAMS; ++k) if (streams[k].n) logs("input: %s %u recorded results\n", stream_natives[k].name, streams[k].n, 0);
}

static const unsigned char *pad_now;
static int unfocused;
static void update_held(void) {
    memset(held, 0, sizeof held);
    unfocused = 0;
    for (unsigned i = 0; i < nkeys; ++i)
        if (frame >= keys[i].frame && frame < keys[i].frame + keys[i].hold) {
            if (keys[i].vk == VK_UNFOCUS) unfocused = 1;
            else held[keys[i].vk & 0xFF] = 1;
        }
    /* Pad states are sorted by frame; a frame without a state means disconnected. */
    pad_now = NULL;
    while (pad_cursor < npads && pads[pad_cursor].frame < frame) ++pad_cursor;
    if (pad_cursor < npads && pads[pad_cursor].frame == frame) pad_now = pads[pad_cursor].state;
}

/* ---------------------------------------------------------------- synchronous loads */

/* composition queues resource loads on the kernel thread pool (game.exe,
 * vtable 0x46ce64, Submit at +0x10, thiscall(cb, item)) and only afterwards
 * bumps its total/active counters, so completions race the counters and the
 * script sees loads finish at timing-dependent frames. When its pool pointer
 * is null the same loaders run inline. We run exactly those two loaders inline
 * from Submit: every load is complete when the creating native returns. */
static void *real_submit;
static unsigned comp_mod = 255;
static unsigned sync_loads;
typedef void (WINAPI *load_fn)(void *item);

static int is_composition_loader(void *cb) {
    if (comp_mod == 255) return 0;
    unsigned base = mods[comp_mod].base, a = (unsigned)cb;
    if (a != base + 0xe0d0 && a != base + 0xf3f0) return 0;
    const unsigned char *c = (const unsigned char *)cb;
    unsigned target = a + 5 + *(const unsigned *)(c + 1);
    return c[0] == 0xE9 && (target == base + 0xda40 || target == base + 0xf230);
}

static unsigned pool_submits[64];
static int __attribute__((thiscall)) hk_submit(void *self, void *cb, void *item) {
    unsigned m = module_of((unsigned)cb);
    if (m < 64) ++pool_submits[m];
    if (settle_loads && is_composition_loader(cb)) { ((load_fn)cb)(item); ++sync_loads; return 0; }
    return ((int (__attribute__((thiscall)) *)(void *, void *, void *))real_submit)(self, cb, item);
}

static void hook_thread_pool(void) {
    void **slot = (void **)(game_base + 0x6ce64 + 0x10);
    if ((unsigned)*slot != game_base + 0x170e0) { logm("pool: unexpected Submit %x, loads stay async\n", (unsigned)*slot, 0, 0, 0); return; }
    DWORD old;
    VirtualProtect(slot, 4, PAGE_READWRITE, &old);
    real_submit = *slot;
    *slot = (void *)hk_submit;
    VirtualProtect(slot, 4, old, &old);
}

/* ---------------------------------------------------------------- frames, exports */

static void finish(void);

static void frame_tick(void) {
    if (!vm_thread) vm_thread = GetCurrentThreadId();
    ++frame;
    EnterCriticalSection(&lock);
    t_u8(TAG_FRAME); t_u32(frame);
    if (frame % 600 == 0) { t_flush(); FlushFileBuffers(trace_h); }
    LeaveCriticalSection(&lock);
    if (synthetic) update_held();
    if (stop_frame && frame >= stop_frame) {
        logm("stop at frame %u\n", frame, 0, 0, 0);
        finish();
        if (child_process) TerminateProcess(child_process, 0);
        TerminateProcess(GetCurrentProcess(), 0);
    }
}

typedef struct { void *orig; unsigned idx; unsigned is_frame; } export_hook;
static export_hook exports[256];
static unsigned nexports;

__attribute__((used)) void __cdecl export_pre(export_hook *e) {
    if (e->is_frame) frame_tick();
    EnterCriticalSection(&lock);
    t_u8(TAG_EXPORT); t_u16(e->idx);
    LeaveCriticalSection(&lock);
}

static void *sq_init_orig;
static long WINAPI sq_init_wrap(void *kernel) {
    long r = ((long (WINAPI *)(void *))sq_init_orig)(kernel);
    logm("lang_squirrel init returned %x\n", (unsigned)r, 0, 0, 0);
    install_sqapi_hooks();
    return r;
}

/* steam_api.avs only drives Steam Input and registers no script natives.
 * Replacing its entry points keeps runs independent of the Steam client. */
static int no_steam;
static long WINAPI steam_stub_init(void *kernel) { return 0; }
static long WINAPI steam_stub0(void) { return 0; }

static void hook_exports(int m) {
    unsigned base = mods[m].base;
    unsigned pe = *(unsigned *)(base + 0x3c);
    unsigned erva = *(unsigned *)(base + pe + 24 + 96);
    if (!erva) return;
    unsigned n = *(unsigned *)(base + erva + 24);
    unsigned *funcs = (unsigned *)(base + *(unsigned *)(base + erva + 28));
    unsigned *names = (unsigned *)(base + *(unsigned *)(base + erva + 32));
    unsigned short *ords = (unsigned short *)(base + *(unsigned *)(base + erva + 36));
    int is_sq = str_eq(mods[m].name, "lang_squirrel3.1.avs");
    for (unsigned i = 0; i < n && nexports < 256; ++i) {
        const char *name = (const char *)(base + names[i]);
        if (memcmp(name, "avs_", 4)) continue;
        unsigned *slot = &funcs[ords[i]];
        void *orig = (void *)(base + *slot);
        void *target;
        if (no_steam && str_eq(mods[m].name, "steam_api.avs")) {
            target = str_eq(name, "avs_initialize_instance") ? (void *)steam_stub_init : (void *)steam_stub0;
            logs("steam_api.avs %s stubbed\n", name, 0, 0);
        } else if (is_sq && str_eq(name, "avs_initialize_instance")) {
            sq_init_orig = orig; target = (void *)sq_init_wrap;
        } else {
            export_hook *e = &exports[nexports];
            e->orig = orig; e->idx = nexports;
            e->is_frame = is_sq && str_eq(name, "avs_pre_interactive");
            unsigned char *t = arena_take(20);
            if (!t) return;
            /* pushad; push e; call export_pre; add esp,4; popad; jmp [e->orig] */
            t[0] = 0x60; t[1] = 0x68; put32(t + 2, (unsigned)e);
            t[6] = 0xE8; put32(t + 7, (unsigned)export_pre - (unsigned)(t + 11));
            t[11] = 0x83; t[12] = 0xC4; t[13] = 0x04; t[14] = 0x61;
            t[15] = 0xFF; t[16] = 0x25; put32(t + 17, (unsigned)&e->orig);
            target = t;
            EnterCriticalSection(&lock);
            t_u8(TAG_EXPORT_DEF); t_u16(nexports); t_u8((unsigned)m); t_str(name, 40);
            LeaveCriticalSection(&lock);
            ++nexports;
        }
        DWORD old;
        VirtualProtect(slot, 4, PAGE_READWRITE, &old);
        *slot = (unsigned)target - base;
        VirtualProtect(slot, 4, old, &old);
    }
}

/* ---------------------------------------------------------------- import wrappers */

enum {
    F_QPC, F_QPF, F_GTC, F_GTC64, F_SYSFT, F_SYSFTP, F_LOCALTIME, F_SYSTIME, F_TGT,
    F_GAKS, F_GKS, F_GFW, F_GCP, F_GCI, F_XIGS, F_CREATETHREAD, F_HEAPFREE, F_EXIT, F_TERMINATE, F_MODGPA, F_COUNT
};
static void *real[F_COUNT];

static unsigned caller_mod(void *ra) { return module_of((unsigned)ra); }

static void t_time(unsigned f, void *ra, unsigned long long v) {
    EnterCriticalSection(&lock);
    unsigned th = thread_index();
    t_u8(TAG_TIME); t_u8(f); t_u8(th); t_u8(caller_mod(ra)); t_u64(v);
    LeaveCriticalSection(&lock);
}
static void t_input(unsigned f, void *ra, unsigned arg, unsigned res) {
    EnterCriticalSection(&lock);
    unsigned th = thread_index();
    t_u8(TAG_INPUT); t_u8(f); t_u8(th); t_u8(caller_mod(ra)); t_u32(arg); t_u32(res);
    LeaveCriticalSection(&lock);
}

static unsigned random_mod = 255;
static BOOL WINAPI hk_QPC(LARGE_INTEGER *p) {
    BOOL r = ((BOOL (WINAPI *)(LARGE_INTEGER *))real[F_QPC])(p);
    /* random.avs reads QPC only to seed generators created without a seed. */
    if (settle_loads && random_mod != 255 && caller_mod(__builtin_return_address(0)) == random_mod)
        p->QuadPart = 0x12345678ll + (long long)frame * 1000;
    t_time(F_QPC, __builtin_return_address(0), (unsigned long long)p->QuadPart);
    return r;
}
static BOOL WINAPI hk_QPF(LARGE_INTEGER *p) {
    BOOL r = ((BOOL (WINAPI *)(LARGE_INTEGER *))real[F_QPF])(p);
    t_time(F_QPF, __builtin_return_address(0), (unsigned long long)p->QuadPart);
    return r;
}
static DWORD WINAPI hk_GTC(void) {
    DWORD r = ((DWORD (WINAPI *)(void))real[F_GTC])();
    t_time(F_GTC, __builtin_return_address(0), r);
    return r;
}
static ULONGLONG WINAPI hk_GTC64(void) {
    ULONGLONG r = ((ULONGLONG (WINAPI *)(void))real[F_GTC64])();
    t_time(F_GTC64, __builtin_return_address(0), r);
    return r;
}
static void WINAPI hk_SYSFT(FILETIME *p) {
    ((void (WINAPI *)(FILETIME *))real[F_SYSFT])(p);
    t_time(F_SYSFT, __builtin_return_address(0), ((unsigned long long)p->dwHighDateTime << 32) | p->dwLowDateTime);
}
static void WINAPI hk_SYSFTP(FILETIME *p) {
    ((void (WINAPI *)(FILETIME *))real[F_SYSFTP])(p);
    t_time(F_SYSFTP, __builtin_return_address(0), ((unsigned long long)p->dwHighDateTime << 32) | p->dwLowDateTime);
}
static unsigned long long pack_st(const SYSTEMTIME *s) {
    return ((unsigned long long)s->wYear << 48) | ((unsigned long long)s->wMonth << 44) | ((unsigned long long)s->wDay << 38) |
           ((unsigned long long)s->wHour << 32) | ((unsigned long long)s->wMinute << 24) | ((unsigned long long)s->wSecond << 16) | s->wMilliseconds;
}
static void WINAPI hk_LOCALTIME(SYSTEMTIME *p) { ((void (WINAPI *)(SYSTEMTIME *))real[F_LOCALTIME])(p); t_time(F_LOCALTIME, __builtin_return_address(0), pack_st(p)); }
static void WINAPI hk_SYSTIME(SYSTEMTIME *p) { ((void (WINAPI *)(SYSTEMTIME *))real[F_SYSTIME])(p); t_time(F_SYSTIME, __builtin_return_address(0), pack_st(p)); }
static DWORD WINAPI hk_TGT(void) {
    DWORD r = ((DWORD (WINAPI *)(void))real[F_TGT])();
    t_time(F_TGT, __builtin_return_address(0), r);
    return r;
}

static short WINAPI hk_GAKS(int vk) {
    short r = synthetic ? (short)(held[vk & 0xFF] ? 0x8000 : 0) : ((short (WINAPI *)(int))real[F_GAKS])(vk);
    t_input(F_GAKS, __builtin_return_address(0), (unsigned)vk, (unsigned short)r);
    return r;
}
static short WINAPI hk_GKS(int vk) {
    short r = synthetic ? (short)(held[vk & 0xFF] ? 0x8000 : 0) : ((short (WINAPI *)(int))real[F_GKS])(vk);
    t_input(F_GKS, __builtin_return_address(0), (unsigned)vk, (unsigned short)r);
    return r;
}
static HWND WINAPI hk_GFW(void) {
    HWND r = ((HWND (WINAPI *)(void))real[F_GFW])();
    if (synthetic && main_hwnd) r = unfocused ? NULL : main_hwnd;
    t_input(F_GFW, __builtin_return_address(0), 0, r == main_hwnd);
    return r;
}
static BOOL WINAPI hk_GCP(POINT *p) {
    BOOL r = ((BOOL (WINAPI *)(POINT *))real[F_GCP])(p);
    if (synthetic) { p->x = 0; p->y = 0; r = 1; }
    t_input(F_GCP, __builtin_return_address(0), (unsigned)p->x, (unsigned)p->y);
    return r;
}
static BOOL WINAPI hk_GCI(CURSORINFO *p) {
    BOOL r = ((BOOL (WINAPI *)(CURSORINFO *))real[F_GCI])(p);
    if (synthetic) { p->flags = 0; p->hCursor = NULL; p->ptScreenPos.x = 0; p->ptScreenPos.y = 0; r = 1; }
    t_input(F_GCI, __builtin_return_address(0), p->flags, (unsigned)p->ptScreenPos.x);
    return r;
}
static DWORD WINAPI hk_XIGS(DWORD idx, void *state) {
    DWORD r;
    if (!synthetic) r = ((DWORD (WINAPI *)(DWORD, void *))real[F_XIGS])(idx, state);
    else if (idx == 0 && pad_now) { memcpy(state, pad_now, 16); r = 0; }
    else r = 1167u;   /* ERROR_DEVICE_NOT_CONNECTED */
    t_input(F_XIGS, __builtin_return_address(0), idx, r);
    if (r == 0) {
        EnterCriticalSection(&lock);
        t_u8(TAG_BLOB); t_u8(F_XIGS); t_u16(16); t_raw(state, 16);
        LeaveCriticalSection(&lock);
    }
    return r;
}
static HANDLE WINAPI hk_CreateThread(void *sa, SIZE_T st, LPTHREAD_START_ROUTINE fn, void *arg, DWORD fl, DWORD *tid) {
    DWORD id = 0;
    HANDLE h = ((HANDLE (WINAPI *)(void *, SIZE_T, LPTHREAD_START_ROUTINE, void *, DWORD, DWORD *))real[F_CREATETHREAD])(sa, st, fn, arg, fl, &id);
    if (tid) *tid = id;
    unsigned m = module_of((unsigned)fn);
    EnterCriticalSection(&lock);
    t_u8(TAG_THREAD); t_u32(id); t_u8(m); t_u32(m == 255 ? (unsigned)fn : (unsigned)fn - mods[m].base); t_u8(caller_mod(__builtin_return_address(0)));
    LeaveCriticalSection(&lock);
    logm("thread %u start mod %u fn %x\n", id, m, (unsigned)fn, 0);
    return h;
}

static BOOL WINAPI hk_HeapFree(HANDLE heap, DWORD flags, void *p) {
    if (p && obj_keys) { EnterCriticalSection(&lock); obj_forget((unsigned)p); LeaveCriticalSection(&lock); }
    return ((BOOL (WINAPI *)(HANDLE, DWORD, void *))real[F_HEAPFREE])(heap, flags, p);
}

/* Closing the window ends the game without DLL_PROCESS_DETACH reaching us,
 * so flush on every exit path the game and its plugins import. */
static void finish(void);
static void WINAPI hk_ExitProcess(UINT code) {
    logm("ExitProcess %u at frame %u\n", code, frame, 0, 0);
    finish();
    ((void (WINAPI *)(UINT))real[F_EXIT])(code);
}
static BOOL WINAPI hk_TerminateProcess(HANDLE h, UINT code) {
    if (h == (HANDLE)(LONG)-1) { logm("TerminateProcess(self) %u at frame %u\n", code, frame, 0, 0); finish(); }
    return ((BOOL (WINAPI *)(HANDLE, UINT))real[F_TERMINATE])(h, code);
}

/* Work submitted to the Windows thread pool (STL std::async / parallel
 * algorithms), counted per calling module. */
static void *real_submit_tpw;
static unsigned tpw_submits[64];
static void WINAPI hk_SubmitThreadpoolWork(void *work) {
    unsigned m = caller_mod(__builtin_return_address(0));
    if (m < 64) ++tpw_submits[m];
    ((void (WINAPI *)(void *))real_submit_tpw)(work);
}

/* Plugins' own GetProcAddress (CRT/STL lazy binding). */
static FARPROC WINAPI hk_ModGPA(HMODULE h, LPCSTR name) {
    FARPROC r = ((FARPROC (WINAPI *)(HMODULE, LPCSTR))real[F_MODGPA])(h, name);
    if (r && ((unsigned)name >> 16) != 0 && str_eq(name, "SubmitThreadpoolWork")) {
        if (!real_submit_tpw) real_submit_tpw = (void *)r;
        return (FARPROC)hk_SubmitThreadpoolWork;
    }
    return r;
}

static const struct { const char *dll, *name; unsigned f; void *hook; } wrapped[] = {
    {"kernel32.dll", "GetProcAddress", F_MODGPA, (void *)hk_ModGPA},
    {"kernel32.dll", "ExitProcess", F_EXIT, (void *)hk_ExitProcess},
    {"kernel32.dll", "TerminateProcess", F_TERMINATE, (void *)hk_TerminateProcess},
    {"kernel32.dll", "HeapFree", F_HEAPFREE, (void *)hk_HeapFree},
    {"kernel32.dll", "QueryPerformanceCounter", F_QPC, (void *)hk_QPC},
    {"kernel32.dll", "QueryPerformanceFrequency", F_QPF, (void *)hk_QPF},
    {"kernel32.dll", "GetTickCount", F_GTC, (void *)hk_GTC},
    {"kernel32.dll", "GetTickCount64", F_GTC64, (void *)hk_GTC64},
    {"kernel32.dll", "GetSystemTimeAsFileTime", F_SYSFT, (void *)hk_SYSFT},
    {"kernel32.dll", "GetSystemTimePreciseAsFileTime", F_SYSFTP, (void *)hk_SYSFTP},
    {"kernel32.dll", "GetLocalTime", F_LOCALTIME, (void *)hk_LOCALTIME},
    {"kernel32.dll", "GetSystemTime", F_SYSTIME, (void *)hk_SYSTIME},
    {"kernel32.dll", "CreateThread", F_CREATETHREAD, (void *)hk_CreateThread},
    {"winmm.dll", "timeGetTime", F_TGT, (void *)hk_TGT},
    {"user32.dll", "GetAsyncKeyState", F_GAKS, (void *)hk_GAKS},
    {"user32.dll", "GetKeyState", F_GKS, (void *)hk_GKS},
    {"user32.dll", "GetForegroundWindow", F_GFW, (void *)hk_GFW},
    {"user32.dll", "GetCursorPos", F_GCP, (void *)hk_GCP},
    {"user32.dll", "GetCursorInfo", F_GCI, (void *)hk_GCI},
    {"xinput1_3.dll", (const char *)2, F_XIGS, (void *)hk_XIGS},
};
#define NWRAPPED (sizeof wrapped / sizeof wrapped[0])

/* ---------------------------------------------------------------- mapper hooks */

static FARPROC (WINAPI *real_GPA)(HMODULE, LPCSTR);
static HMODULE (WINAPI *real_LLA)(LPCSTR);
static LPVOID (WINAPI *real_VA)(void *, SIZE_T, DWORD, DWORD);
static HWND (WINAPI *real_CWEA)(DWORD, LPCSTR, LPCSTR, DWORD, int, int, int, int, HWND, void *, HINSTANCE, void *);
static BOOL (WINAPI *real_CPA)(LPCSTR, char *, void *, void *, BOOL, DWORD, void *, LPCSTR, void *, PROCESS_INFORMATION *);

static struct { HMODULE h; char name[40]; } dlls[64];
static int ndlls;
static unsigned map_base, map_size, map_seen;

static int in_mapper(void *ra) { unsigned a = (unsigned)ra - game_base; return a >= 0x14020 && a < 0x14640; }

static const char *basename_of(const char *p) {
    const char *b = p;
    for (; *p; ++p) if (*p == '\\' || *p == '/') b = p + 1;
    return b;
}

static HMODULE WINAPI hk_LLA(LPCSTR name) {
    HMODULE h = real_LLA(name);
    if (in_mapper(__builtin_return_address(0)) && h) {
        int i; for (i = 0; i < ndlls && dlls[i].h != h; ++i) {}
        if (i == ndlls && ndlls < 64) {
            const char *b = basename_of(name); unsigned k = 0;
            while (b[k] && k < 39) { dlls[i].name[k] = b[k]; ++k; }
            dlls[i].name[k] = 0; dlls[i].h = h; ++ndlls;
        }
    }
    return h;
}

static LPVOID WINAPI hk_VA(void *addr, SIZE_T size, DWORD type, DWORD prot) {
    LPVOID r = real_VA(addr, size, type, prot);
    if (r && in_mapper(__builtin_return_address(0)) && type == MEM_RESERVE) { map_base = (unsigned)r; map_size = size; }
    return r;
}

static void on_module_mapped(void) {
    unsigned base = map_base;
    unsigned pe = *(unsigned *)(base + 0x3c);
    unsigned erva = *(unsigned *)(base + pe + 24 + 96);
    const char *name = erva ? (const char *)(base + *(unsigned *)(base + erva + 12)) : "?";
    int m = add_module(base, map_size, name);
    if (m == 255) return;
    if (str_eq(name, "lang_squirrel3.1.avs")) sq_base = base;
    if (str_eq(name, "random.avs")) random_mod = (unsigned)m;
    if (str_eq(name, "composition.avs")) comp_mod = (unsigned)m;
    hook_exports(m);
}

static FARPROC WINAPI hk_GPA(HMODULE h, LPCSTR name) {
    FARPROC r = real_GPA(h, name);
    if (!in_mapper(__builtin_return_address(0)) || !r) return r;
    if (map_base && map_base != map_seen) { map_seen = map_base; on_module_mapped(); }
    const char *dll = "?";
    for (int i = 0; i < ndlls; ++i) if (dlls[i].h == h) { dll = dlls[i].name; break; }
    int ordinal = ((unsigned)name >> 16) == 0;
    for (unsigned i = 0; i < NWRAPPED; ++i) {
        if (!str_ieq(dll, wrapped[i].dll)) continue;
        int match = ordinal ? ((unsigned)wrapped[i].name >> 16) == 0 && (unsigned)wrapped[i].name == (unsigned)name
                            : ((unsigned)wrapped[i].name >> 16) != 0 && str_eq(wrapped[i].name, name);
        if (!match) continue;
        if (!real[wrapped[i].f]) real[wrapped[i].f] = r;
        return (FARPROC)wrapped[i].hook;
    }
    return r;
}

static HWND WINAPI hk_CWEA(DWORD ex, LPCSTR cls, LPCSTR title, DWORD style, int x, int y, int w, int hgt, HWND parent, void *menu, HINSTANCE inst, void *param) {
    HWND r = real_CWEA(ex, cls, title, style, x, y, w, hgt, parent, menu, inst, param);
    if (!parent && !main_hwnd) { main_hwnd = r; logm("main window %x\n", (unsigned)r, 0, 0, 0); }
    return r;
}

static BOOL WINAPI hk_CPA(LPCSTR app, char *cmd, void *pa, void *ta, BOOL inh, DWORD fl, void *env, LPCSTR dir, void *si, PROCESS_INFORMATION *pi) {
    BOOL r = real_CPA(app, cmd, pa, ta, inh, fl, env, dir, si, pi);
    if (r && pi) { child_process = pi->hProcess; logs("child process %s pid %u\n", cmd ? cmd : "?", pi->dwProcessId, 0); }
    return r;
}

static int patch_iat(unsigned base, const char *dll, const char *fn, void *hook, void **orig) {
    unsigned pe = *(unsigned *)(base + 0x3c);
    unsigned irva = *(unsigned *)(base + pe + 24 + 104);
    for (unsigned *d = (unsigned *)(base + irva); d[3]; d += 5) {
        if (!str_ieq((const char *)(base + d[3]), dll)) continue;
        unsigned *names = (unsigned *)(base + (d[0] ? d[0] : d[4]));
        unsigned *iat = (unsigned *)(base + d[4]);
        for (unsigned i = 0; names[i]; ++i) {
            if (names[i] & 0x80000000u) continue;
            if (!str_eq((const char *)(base + names[i] + 2), fn)) continue;
            DWORD old;
            VirtualProtect(&iat[i], 4, PAGE_READWRITE, &old);
            if (orig && !*orig) *orig = (void *)iat[i];
            iat[i] = (unsigned)hook;
            VirtualProtect(&iat[i], 4, old, &old);
            return 1;
        }
    }
    return 0;
}

/* ---------------------------------------------------------------- lifecycle */

static int finished;
static void finish_impl(int take_lock) {
    if (finished) return;
    finished = 1;
    /* At process exit another thread may have died holding the lock. */
    if (take_lock) EnterCriticalSection(&lock);
    t_flush();
    if (trace_h != INVALID_HANDLE_VALUE) { FlushFileBuffers(trace_h); CloseHandle(trace_h); trace_h = INVALID_HANDLE_VALUE; }
    if (take_lock) LeaveCriticalSection(&lock);
    logm("finish: frames %u natives %u exports %u trace bytes %u\n", frame, nnatives, nexports, (unsigned)total_bytes);
    logm("finish: objects %u arena %u sqapi %x\n", obj_next - 1, arena_used, (unsigned)sqapi, 0);
    for (unsigned k = 0; k < NSTREAMS; ++k)
        if (streams[k].fed || streams[k].pinned) logs("finish: %s fed %u recorded, pinned %u\n", stream_natives[k].name, streams[k].fed, streams[k].pinned);
    logm("finish: %u resource loads run inline\n", sync_loads, 0, 0, 0);
    for (int i = 0; i < nmods && i < 64; ++i) {
        if (pool_submits[i]) logs("finish: kernel pool tasks from %s: %u\n", mods[i].name, pool_submits[i], 0);
        if (tpw_submits[i]) logs("finish: SubmitThreadpoolWork from %s: %u\n", mods[i].name, tpw_submits[i], 0);
    }
    logm("finish: settled delayload %u times, waited %u ms, pinned globals %u, clock %u\n", settle_waits, settle_ms, skipframe_overrides, clock_overrides);
    if (log_h != INVALID_HANDLE_VALUE) { FlushFileBuffers(log_h); }
}
static void finish(void) { finish_impl(1); }

static void init(void) {
    InitializeCriticalSection(&lock);
    DWORD n = GetEnvironmentVariableW(L"TH175REC_DIR", outdir, 590);
    if (!n || n >= 590) return;
    log_h = open_out(L"recorder.log");
    trace_h = open_out(L"trace.bin");
    char num[32];
    no_steam = GetEnvironmentVariableA("TH175REC_NOSTEAM", num, 32) && num[0] == '1';
    settle_loads = !(GetEnvironmentVariableA("TH175REC_SETTLE", num, 32) && num[0] == '0');
    pin_skipframe = settle_loads;
    if (GetEnvironmentVariableA("TH175REC_FRAMES", num, 32)) { unsigned x = 0; for (char *c = num; *c >= '0' && *c <= '9'; ++c) x = x * 10 + (unsigned)(*c - '0'); stop_frame = x; }

    tbuf = VirtualAlloc(NULL, TBUF, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    arena = VirtualAlloc(NULL, ARENA, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    natives = VirtualAlloc(NULL, MAX_NATIVES * sizeof(native_entry), MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    obj_keys = VirtualAlloc(NULL, OBJ_SLOTS * 4, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    obj_ids = VirtualAlloc(NULL, OBJ_SLOTS * 4, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!tbuf || !arena || !natives || !obj_keys || !obj_ids) { logm("init: allocation failed\n", 0, 0, 0, 0); return; }

    t_raw("TH175REC", 8); t_u32(1);
    thread_index();
    game_base = (unsigned)GetModuleHandleW(NULL);
    unsigned pe = *(unsigned *)(game_base + 0x3c);
    game_size = *(unsigned *)(game_base + pe + 24 + 56);
    add_module(game_base, game_size, "game.exe");
    load_input_script();

    HMODULE k32 = GetModuleHandleA("kernel32.dll"), u32 = GetModuleHandleA("user32.dll"), wmm = GetModuleHandleA("winmm.dll");
    for (unsigned i = 0; i < NWRAPPED; ++i) {
        if (((unsigned)wrapped[i].name >> 16) == 0) continue;
        HMODULE h = str_ieq(wrapped[i].dll, "kernel32.dll") ? k32 : str_ieq(wrapped[i].dll, "user32.dll") ? u32 : str_ieq(wrapped[i].dll, "winmm.dll") ? wmm : NULL;
        if (h && !real[wrapped[i].f]) real[wrapped[i].f] = GetProcAddress(h, wrapped[i].name);
    }
    int ok = 1;
    ok &= patch_iat(game_base, "KERNEL32.dll", "GetProcAddress", (void *)hk_GPA, (void **)&real_GPA);
    ok &= patch_iat(game_base, "KERNEL32.dll", "LoadLibraryA", (void *)hk_LLA, (void **)&real_LLA);
    ok &= patch_iat(game_base, "KERNEL32.dll", "VirtualAlloc", (void *)hk_VA, (void **)&real_VA);
    ok &= patch_iat(game_base, "USER32.dll", "CreateWindowExA", (void *)hk_CWEA, (void **)&real_CWEA);
    ok &= patch_iat(game_base, "KERNEL32.dll", "CreateProcessA", (void *)hk_CPA, (void **)&real_CPA);
    for (unsigned i = 0; i < NWRAPPED; ++i) {
        /* game.exe's own GetProcAddress slot belongs to the mapper hook. */
        if (((unsigned)wrapped[i].name >> 16) == 0 || wrapped[i].f == F_MODGPA) continue;
        const char *dll = str_ieq(wrapped[i].dll, "kernel32.dll") ? "KERNEL32.dll" : str_ieq(wrapped[i].dll, "user32.dll") ? "USER32.dll" : "WINMM.dll";
        if (patch_iat(game_base, dll, wrapped[i].name, wrapped[i].hook, NULL)) logs("game.exe import %s wrapped\n", wrapped[i].name, 0, 0);
    }
    if (settle_loads) hook_thread_pool();
    logm("init: game base %x size %x mapper hooks %u synthetic %u\n", game_base, game_size, (unsigned)ok, (unsigned)synthetic);
    logm("init: stop frame %u settle loads %u no steam %u\n", stop_frame, (unsigned)settle_loads, (unsigned)no_steam, 0);
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, void *reserved) {
    if (reason == DLL_PROCESS_ATTACH) { DisableThreadLibraryCalls(h); init(); }
    else if (reason == DLL_PROCESS_DETACH) finish_impl(reserved == NULL);
    return 1;
}
