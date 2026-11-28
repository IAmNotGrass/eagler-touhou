/* Optional frame-exact screenshots of the original (TH175REC_CAPTURE).
 *
 * graphics_dx11.avs creates its device and swap chain with
 * D3D11CreateDeviceAndSwapChain. The wrapper patches the swap chain's Present
 * (vtable slot 8); when the recorder's frame number is in the requested set,
 * the back buffer is copied to a staging texture before it is presented and
 * written to frame-NNNNNN.cap in the run folder:
 *   "THCAP001", frame, width, height, DXGI format, row bytes, then the rows
 *   top to bottom as the texture stores them (4 bytes per pixel).
 * TH175REC_CAPTURE is a comma list of frames or ranges "a-b" or "a-b/step".
 * The game does not present every recorder frame (it skips drawing when it
 * falls behind), so each requested frame is captured at the first Present at
 * or after it; the file name is the frame actually presented.
 * Everything here only reads; a failed capture is logged and skipped. */
typedef struct { DWORD a; WORD b, c; BYTE d[8]; } capture_guid;
typedef struct {
    UINT Width, Height, MipLevels, ArraySize, Format, SampleCount, SampleQuality, Usage, BindFlags, CPUAccessFlags, MiscFlags;
} capture_tex_desc;
typedef struct { void *pData; UINT RowPitch, DepthPitch; } capture_mapped;
typedef long (WINAPI *capture_present_fn)(void *, UINT, UINT);

enum { CAPTURE_RANGES = 32 };
static struct { unsigned from, to, step; } capture_ranges[CAPTURE_RANGES];
static unsigned capture_count, capture_written, capture_failed, capture_last;
static capture_present_fn capture_present_real;
static const capture_guid IID_Texture2D = {0x6f15aaf2, 0xd208, 0x4e89, {0x9a, 0xb4, 0x48, 0x95, 0x35, 0xd3, 0x4f, 0x9c}};

#define COM(obj, slot, type) ((type)((*(void ***)(obj))[slot]))
#define COM_RELEASE(obj) do { if (obj) COM(obj, 2, unsigned long (WINAPI *)(void *))(obj); } while (0)

static void capture_parse(const char *s) {
    while (*s && capture_count < CAPTURE_RANGES) {
        unsigned a = 0, b, step = 1;
        while (*s >= '0' && *s <= '9') a = a * 10 + (unsigned)(*s++ - '0');
        b = a;
        if (*s == '-') { ++s; b = 0; while (*s >= '0' && *s <= '9') b = b * 10 + (unsigned)(*s++ - '0'); }
        if (*s == '/') { ++s; step = 0; while (*s >= '0' && *s <= '9') step = step * 10 + (unsigned)(*s++ - '0'); }
        if (a && b >= a && step) {
            capture_ranges[capture_count].from = a; capture_ranges[capture_count].to = b;
            capture_ranges[capture_count].step = step; ++capture_count;
        }
        while (*s && *s != ',') ++s;
        if (*s == ',') ++s;
    }
}

/* The smallest requested frame greater than `after`, or 0 when none is left. */
static unsigned capture_next_after(unsigned after) {
    unsigned best = 0;
    for (unsigned i = 0; i < capture_count; ++i) {
        unsigned from = capture_ranges[i].from, to = capture_ranges[i].to, step = capture_ranges[i].step, f;
        if (after < from) f = from;
        else { f = from + ((after - from) / step + 1) * step; if (f > to || f < from) continue; }
        if (!best || f < best) best = f;
    }
    return best;
}
static unsigned capture_pending = ~0u;   /* next requested frame; ~0 until first computed */
static int capture_wanted(unsigned f) {
    if (capture_pending == ~0u) capture_pending = capture_next_after(0);
    if (!capture_pending || f < capture_pending) return 0;
    capture_pending = capture_next_after(f);
    return 1;
}

static void capture_write(unsigned f, const capture_tex_desc *desc, const capture_mapped *m) {
    WCHAR leaf[24] = {'f', 'r', 'a', 'm', 'e', '-'};
    for (int i = 11, v = (int)f; i >= 6; --i, v /= 10) leaf[i] = (WCHAR)('0' + v % 10);
    leaf[12] = '.'; leaf[13] = 'c'; leaf[14] = 'a'; leaf[15] = 'p'; leaf[16] = 0;
    HANDLE h = open_out(leaf);
    if (h == INVALID_HANDLE_VALUE) { ++capture_failed; return; }
    unsigned head[7] = {0, 0, f, desc->Width, desc->Height, desc->Format, desc->Width * 4};
    memcpy(head, "THCAP001", 8);
    DWORD w;
    int ok = WriteFile(h, head, sizeof head, &w, NULL) && w == sizeof head;
    for (UINT y = 0; ok && y < desc->Height; ++y)
        ok = WriteFile(h, (const BYTE *)m->pData + (SIZE_T)y * m->RowPitch, desc->Width * 4, &w, NULL) && w == desc->Width * 4;
    CloseHandle(h);
    if (ok) ++capture_written; else ++capture_failed;
}

static void capture_back_buffer(void *chain, unsigned f) {
    void *tex = NULL, *dev = NULL, *ctx = NULL, *resolved = NULL, *staging = NULL;
    capture_tex_desc desc;
    if (COM(chain, 9, long (WINAPI *)(void *, UINT, const capture_guid *, void **))(chain, 0, &IID_Texture2D, &tex) < 0 || !tex) goto fail;
    COM(tex, 10, void (WINAPI *)(void *, capture_tex_desc *))(tex, &desc);
    COM(tex, 3, void (WINAPI *)(void *, void **))(tex, &dev);
    if (!dev) goto fail;
    COM(dev, 40, void (WINAPI *)(void *, void **))(dev, &ctx);
    if (!ctx) goto fail;
    void *source = tex;
    if (desc.SampleCount > 1) {
        /* A multisampled back buffer is resolved into a plain texture first. */
        capture_tex_desc plain = desc;
        plain.SampleCount = 1; plain.SampleQuality = 0; plain.Usage = 0; plain.BindFlags = 0; plain.CPUAccessFlags = 0; plain.MiscFlags = 0;
        if (COM(dev, 5, long (WINAPI *)(void *, const capture_tex_desc *, const void *, void **))(dev, &plain, NULL, &resolved) < 0) goto fail;
        COM(ctx, 57, void (WINAPI *)(void *, void *, UINT, void *, UINT, UINT))(ctx, resolved, 0, tex, 0, desc.Format);
        source = resolved;
    }
    capture_tex_desc stage = desc;
    stage.MipLevels = 1; stage.ArraySize = 1; stage.SampleCount = 1; stage.SampleQuality = 0;
    stage.Usage = 3; /* D3D11_USAGE_STAGING */ stage.BindFlags = 0; stage.CPUAccessFlags = 0x20000; /* READ */ stage.MiscFlags = 0;
    if (COM(dev, 5, long (WINAPI *)(void *, const capture_tex_desc *, const void *, void **))(dev, &stage, NULL, &staging) < 0) goto fail;
    COM(ctx, 47, void (WINAPI *)(void *, void *, void *))(ctx, staging, source);
    capture_mapped m;
    if (COM(ctx, 14, long (WINAPI *)(void *, void *, UINT, UINT, UINT, capture_mapped *))(ctx, staging, 0, 1 /* READ */, 0, &m) < 0) goto fail;
    capture_write(f, &desc, &m);
    COM(ctx, 15, void (WINAPI *)(void *, void *, UINT))(ctx, staging, 0);
    if (capture_written == 1) logm("capture: back buffer %ux%u format %u samples %u\n", desc.Width, desc.Height, desc.Format, desc.SampleCount);
    goto done;
fail:
    ++capture_failed;
    logm("capture: frame %u failed\n", f, 0, 0, 0);
done:
    COM_RELEASE(staging); COM_RELEASE(resolved); COM_RELEASE(ctx); COM_RELEASE(dev); COM_RELEASE(tex);
}

static long WINAPI capture_present_hook(void *chain, UINT sync, UINT flags) {
    /* One capture per frame: the first Present of a wanted frame. */
    if (capture_last != frame && capture_wanted(frame)) {
        capture_last = frame;
        capture_back_buffer(chain, frame);
    }
    return capture_present_real(chain, sync, flags);
}

static long WINAPI hk_D3D11CreateDeviceAndSwapChain(void *adapter, int driver, HMODULE soft, UINT flags, const int *levels, UINT nlevels,
                                                    UINT sdk, const void *chain_desc, void **chain, void **device, int *level, void **context) {
    long r = ((long (WINAPI *)(void *, int, HMODULE, UINT, const int *, UINT, UINT, const void *, void **, void **, int *, void **))
              real[F_D3D11CDS])(adapter, driver, soft, flags, levels, nlevels, sdk, chain_desc, chain, device, level, context);
    if (r >= 0 && chain && *chain) {
        void **vt = *(void ***)*chain;
        if (vt[8] != (void *)capture_present_hook) {
            DWORD old;
            if (!capture_present_real) capture_present_real = (capture_present_fn)vt[8];
            VirtualProtect(&vt[8], 4, PAGE_READWRITE, &old);
            vt[8] = (void *)capture_present_hook;
            VirtualProtect(&vt[8], 4, old, &old);
        }
        logm("capture: swap chain hooked, %u frame ranges\n", capture_count, 0, 0, 0);
    }
    return r;
}
