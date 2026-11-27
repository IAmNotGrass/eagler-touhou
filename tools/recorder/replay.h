/* Replay file format shared by th175rec.exe and th175rec.dll (notes/25-replay-mod.md).
 *
 * "TH175RPL" + u32 format version, then chunks: u32 tag (4 ASCII bytes),
 * u32 payload length, payload. Unknown chunks are skipped. The last chunk is
 * END, whose payload is the CRC-32 of every byte before the END chunk.
 * All integers are little endian; "var" is unsigned LEB128; str = u16 length + bytes.
 *
 *   INFO  u32 recorder version, u32 pins, u32 frames, u32 flags,
 *         u16 year, month, day, hour, minute, second (local time at start)
 *   GAME  u32 n, n * (str name, u64 size, 32-byte SHA-256)       game version
 *   SAVE  u32 n, n * (str name, u32 size or ~0 = absent, 32-byte SHA-256,
 *         u8 embedded, [size bytes])                            starting save
 *   KEYS  u32 n, n * (var start - previous start, var code, var hold)
 *         code = virtual key 0..255, or 0x100 = game window not in front
 *   KRAW  u32 n, n * (var frame delta, var channel, packed ordinal and result)
 *         channels 0..255 GetAsyncKeyState, 256..511 GetKeyState, 512 focus
 *         rotate the u16 result left by one bit; use u8 ((ordinal-1)<<2)|result
 *         for ordinal 1..16 and result 0..3, or 0x80 followed by the two vars
 *   PADS  u32 n, n * (var frame - previous frame, u8 slot | 0x80 if connected,
 *         [16-byte XINPUT_STATE if connected]); a state holds until the next
 *         entry for the same slot; every slot starts disconnected
 *   STRM  str native, u32 calls, u32 runs, runs * (var repeat, u8 type, payload)
 *         type i: zigzag var | f: u32 bits | b: u8 | s: str | n: null |
 *         k: keep the game's own result (not a plain value)
 *   SYNC  u32 interval, u32 n, n * u32 hash of the native results in each
 *         interval of frames
 *   END   u32 CRC-32 */
#pragma once
#include "util.h"

#define REPLAY_MAGIC "TH175RPL"
#define REPLAY_FORMAT 1u
#define RECORDER_VERSION 3u
#define SYNC_INTERVAL 60u

#define TAG(a, b, c, d) ((unsigned)(a) | ((unsigned)(b) << 8) | ((unsigned)(c) << 16) | ((unsigned)(d) << 24))
#define T_INFO TAG('I', 'N', 'F', 'O')
#define T_GAME TAG('G', 'A', 'M', 'E')
#define T_SAVE TAG('S', 'A', 'V', 'E')
#define T_KEYS TAG('K', 'E', 'Y', 'S')
#define T_KRAW TAG('K', 'R', 'A', 'W')
#define T_PADS TAG('P', 'A', 'D', 'S')
#define T_STRM TAG('S', 'T', 'R', 'M')
#define T_SYNC TAG('S', 'Y', 'N', 'C')
#define T_END TAG('E', 'N', 'D', ' ')

/* Determinism settings (notes/21-oracle-recorder.md). A replay plays back with
 * the pins it was recorded with. */
#define PIN_LOADS    0x001u  /* loads run inline, delayload settled, load status canonical */
#define PIN_CLOCK    0x002u  /* _system_get_time = 1000000 + frame * 1000 / 60 */
#define PIN_FPS      0x004u  /* update/render fps = 60 */
#define PIN_RANDOM   0x008u  /* random.avs QueryPerformanceCounter from the frame number */
#define PIN_GLOBALS  0x010u  /* ::is_skipframe false, client/screen size fixed */
#define PIN_CURSOR   0x020u  /* cursor reads return 0 while recording too */
#define PIN_NODINPUT 0x040u  /* DirectInput game controllers are hidden from input.avs */
#define PIN_AUDIO    0x080u  /* synthetic runs without recorded audio results get constants */
#define PIN_DEFAULT  0x0FFu

#define RF_CONVERTED 0x01u   /* made from a full trace by rectrace.py */
#define RF_STEAM     0x02u   /* steam_api.avs was live: Steam Input is not recorded */
#define RF_SCRIPTED  0x04u   /* input came from a script or another replay */
#define RF_PARTIAL   0x08u   /* checkpoint written while the game was still running */

#define SAVE_ABSENT 0xFFFFFFFFu

/* ---------------------------------------------------------------- buffers */


typedef struct { unsigned char *p; unsigned n, cap; } buf_t;

static int buf_reserve(buf_t *b, unsigned add) {
    if (b->n + add <= b->cap) return 1;
    unsigned cap = b->cap ? b->cap : 65536;
    while (cap < b->n + add) cap *= 2;
    unsigned char *q = VirtualAlloc(NULL, cap, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!q) return 0;
    if (b->p) { memcpy(q, b->p, b->n); VirtualFree(b->p, 0, MEM_RELEASE); }
    b->p = q; b->cap = cap;
    return 1;
}
static void buf_free(buf_t *b) { if (b->p) VirtualFree(b->p, 0, MEM_RELEASE); b->p = NULL; b->n = b->cap = 0; }
static void b_raw(buf_t *b, const void *p, unsigned n) { if (buf_reserve(b, n)) { memcpy(b->p + b->n, p, n); b->n += n; } }
static void b_u8(buf_t *b, unsigned v) { unsigned char x = (unsigned char)v; b_raw(b, &x, 1); }
static void b_u16(buf_t *b, unsigned v) { unsigned short x = (unsigned short)v; b_raw(b, &x, 2); }
static void b_u32(buf_t *b, unsigned v) { b_raw(b, &v, 4); }
static void b_var(buf_t *b, unsigned v) {
    while (v >= 0x80) { b_u8(b, (v & 0x7F) | 0x80); v >>= 7; }
    b_u8(b, v);
}
static void b_str(buf_t *b, const char *s, unsigned n) { b_u16(b, n); b_raw(b, s, n); }
static unsigned b_chunk(buf_t *b, unsigned tag) { b_u32(b, tag); b_u32(b, 0); return b->n; }
static void b_chunk_end(buf_t *b, unsigned start) {
    if (start >= 4 && start <= b->n) { unsigned len = b->n - start; memcpy(b->p + start - 4, &len, 4); }
}

typedef struct { const unsigned char *p; unsigned n, at; int bad; } rd_t;
static const unsigned char *r_take(rd_t *r, unsigned n) {
    if (r->bad || n > r->n - r->at) { r->bad = 1; return NULL; }
    const unsigned char *q = r->p + r->at; r->at += n; return q;
}
static unsigned r_u8(rd_t *r) { const unsigned char *q = r_take(r, 1); return q ? q[0] : 0; }
static unsigned r_u16(rd_t *r) { const unsigned char *q = r_take(r, 2); return q ? (unsigned)(q[0] | q[1] << 8) : 0; }
static unsigned r_u32(rd_t *r) { const unsigned char *q = r_take(r, 4); unsigned v = 0; if (q) memcpy(&v, q, 4); return v; }
static unsigned r_var(rd_t *r) {
    unsigned v = 0;
    for (unsigned shift = 0; shift < 35; shift += 7) {
        unsigned c = r_u8(r);
        v |= (c & 0x7F) << shift;
        if (!(c & 0x80)) return v;
    }
    r->bad = 1; return 0;
}

/* ---------------------------------------------------------------- CRC-32 */

static unsigned crc_table[256];
static unsigned crc32(const void *data, unsigned n) {
    if (!crc_table[1])
        for (unsigned i = 0; i < 256; ++i) {
            unsigned c = i;
            for (int k = 0; k < 8; ++k) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
            crc_table[i] = c;
        }
    unsigned c = 0xFFFFFFFFu;
    const unsigned char *p = data;
    while (n--) c = crc_table[(c ^ *p++) & 0xFF] ^ (c >> 8);
    return c ^ 0xFFFFFFFFu;
}

/* ---------------------------------------------------------------- SHA-256 */

typedef struct { unsigned h[8]; unsigned char blk[64]; unsigned nblk, lo, hi; } sha256_t;
static const unsigned sha_k[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
};
#define ROR32(x, n) (((x) >> (n)) | ((x) << (32 - (n))))
static void sha256_block(sha256_t *s, const unsigned char *p) {
    unsigned w[64];
    for (int i = 0; i < 16; ++i) w[i] = (unsigned)p[i * 4] << 24 | (unsigned)p[i * 4 + 1] << 16 | (unsigned)p[i * 4 + 2] << 8 | p[i * 4 + 3];
    for (int i = 16; i < 64; ++i) {
        unsigned s0 = ROR32(w[i - 15], 7) ^ ROR32(w[i - 15], 18) ^ (w[i - 15] >> 3);
        unsigned s1 = ROR32(w[i - 2], 17) ^ ROR32(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    unsigned a = s->h[0], b = s->h[1], c = s->h[2], d = s->h[3], e = s->h[4], f = s->h[5], g = s->h[6], h = s->h[7];
    for (int i = 0; i < 64; ++i) {
        unsigned t1 = h + (ROR32(e, 6) ^ ROR32(e, 11) ^ ROR32(e, 25)) + ((e & f) ^ (~e & g)) + sha_k[i] + w[i];
        unsigned t2 = (ROR32(a, 2) ^ ROR32(a, 13) ^ ROR32(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
        h = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    s->h[0] += a; s->h[1] += b; s->h[2] += c; s->h[3] += d; s->h[4] += e; s->h[5] += f; s->h[6] += g; s->h[7] += h;
}
static void sha256_init(sha256_t *s) {
    static const unsigned iv[8] = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 };
    memcpy(s->h, iv, sizeof iv); s->nblk = s->lo = s->hi = 0;
}
static void sha256_update(sha256_t *s, const void *data, unsigned n) {
    const unsigned char *p = data;
    unsigned lo = s->lo + n; if (lo < s->lo) ++s->hi; s->lo = lo;
    if (s->nblk) {
        while (n && s->nblk < 64) { s->blk[s->nblk++] = *p++; --n; }
        if (s->nblk < 64) return;
        sha256_block(s, s->blk); s->nblk = 0;
    }
    for (; n >= 64; n -= 64, p += 64) sha256_block(s, p);
    while (n--) s->blk[s->nblk++] = *p++;
}
static void sha256_final(sha256_t *s, unsigned char out[32]) {
    unsigned hi = s->hi << 3 | s->lo >> 29, lo = s->lo << 3;
    unsigned char pad = 0x80, zero = 0, len[8];
    sha256_update(s, &pad, 1);
    while (s->nblk != 56) sha256_update(s, &zero, 1);
    for (int i = 0; i < 4; ++i) { len[i] = (unsigned char)(hi >> (24 - 8 * i)); len[4 + i] = (unsigned char)(lo >> (24 - 8 * i)); }
    sha256_update(s, len, 8);
    for (int i = 0; i < 8; ++i) for (int k = 0; k < 4; ++k) out[i * 4 + k] = (unsigned char)(s->h[i] >> (24 - 8 * k));
}
static void sha256(const void *data, unsigned n, unsigned char out[32]) { sha256_t s; sha256_init(&s); sha256_update(&s, data, n); sha256_final(&s, out); }

static void hex_encode(char *out, const unsigned char *p, unsigned n) {
    static const char d[] = "0123456789abcdef";
    for (unsigned i = 0; i < n; ++i) { out[i * 2] = d[p[i] >> 4]; out[i * 2 + 1] = d[p[i] & 15]; }
    out[n * 2] = 0;
}
static int hex_digit(char c) { return c >= '0' && c <= '9' ? c - '0' : (c | 32) >= 'a' && (c | 32) <= 'f' ? (c | 32) - 'a' + 10 : -1; }

/* ---------------------------------------------------------------- whole files */

/* Read a whole file into a fresh buffer. Returns 1 on success, 0 if absent,
 * -1 on error. */
static int read_file(const WCHAR *path, buf_t *out) {
    HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return 0;
    DWORD hi = 0, size = GetFileSize(h, &hi), got = 0;
    out->n = 0;
    if (hi || size > (1u << 30) || !buf_reserve(out, size + 1)) { CloseHandle(h); return -1; }
    int ok = !size || (ReadFile(h, out->p, size, &got, NULL) && got == size);
    CloseHandle(h);
    out->n = ok ? size : 0;
    return ok ? 1 : -1;
}

static int write_file(const WCHAR *path, const void *p, unsigned n) {
    HANDLE h = CreateFileW(path, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return 0;
    DWORD w = 0;
    int ok = !n || (WriteFile(h, p, n, &w, NULL) && w == n);
    FlushFileBuffers(h);
    CloseHandle(h);
    return ok;
}

static void wcopy(WCHAR *dst, unsigned cap, const WCHAR *a, const WCHAR *b) {
    unsigned k = 0;
    for (; a && *a && k + 1 < cap; ++a) dst[k++] = *a;
    for (; b && *b && k + 1 < cap; ++b) dst[k++] = *b;
    dst[k] = 0;
}
static void wcopy_ascii(WCHAR *dst, unsigned cap, const WCHAR *a, const char *b) {
    unsigned k = 0;
    for (; a && *a && k + 1 < cap; ++a) dst[k++] = *a;
    for (; b && *b && k + 1 < cap; ++b) dst[k++] = (WCHAR)(unsigned char)*b;
    dst[k] = 0;
}

/* ---------------------------------------------------------------- chunks */

/* Check magic, version and the END checksum. Returns NULL if the file is
 * sound, else a reason for the player. */
static const char *replay_check(const unsigned char *p, unsigned n) {
    if (n < 12 || memcmp(p, REPLAY_MAGIC, 8)) return "not a th175 replay file";
    unsigned ver; memcpy(&ver, p + 8, 4);
    if (ver != REPLAY_FORMAT) return "unsupported replay format version";
    rd_t r = { p, n, 12, 0 };
    while (r.at < n) {
        unsigned start = r.at, tag = r_u32(&r), len = r_u32(&r);
        if (r.bad || len > n - r.at) return "truncated replay file";
        if (tag == T_END) {
            unsigned c;
            if (len != 4) return "bad END chunk";
            memcpy(&c, p + r.at, 4);
            if (c != crc32(p, start)) return "replay file is damaged (checksum mismatch)";
            return r.at + 4 == n ? NULL : "unexpected data after the END chunk";
        }
        r.at += len;
    }
    return "replay file is incomplete (no END chunk)";
}

/* Step through the chunks of a checked file (start with at = 12). */
static int replay_chunk(rd_t *file, unsigned *tag, rd_t *payload) {
    if (file->at + 8 > file->n) return 0;
    *tag = r_u32(file);
    unsigned len = r_u32(file);
    if (file->bad || len > file->n - file->at) return 0;
    payload->p = file->p + file->at; payload->n = len; payload->at = 0; payload->bad = 0;
    file->at += len;
    return *tag != T_END;
}
