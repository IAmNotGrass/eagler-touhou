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
 *
 * TH175REC_CAPTURE_DRAWS=F captures one whole pass draw by draw: at the first
 * Present at or after frame F the next pass is armed, and after each Draw or
 * DrawIndexed of the immediate context (vtable 13 and 12) the render target
 * bound at that moment (OMGetRenderTargets, 89) is written to
 * draw-FFFFFF-NNNN.cap (NNNN = the draw's index in the pass); at the pass's own
 * Present the back buffer goes to draw-FFFFFF-final.cap. recorder.log lists
 * each draw: index, target size and format, vertex or index count. The host's
 * `--trace-frame` gives the same per-command pictures (notes/28).
 * Next to each picture, draw-FFFFFF-NNNN.geo holds what the draw read:
 *   "THGEO001", then u32 kind (0 Draw, 1 DrawIndexed), count, start, base
 *   vertex, vertex stride, vertex offset, index format (DXGI), index offset,
 *   sampler 0 filter, address U, address V, then the viewport (6 floats), then
 *   sections {u32 tag, u32 bytes, data}: 'IDX ' the indices drawn, 'VTX ' u32
 *   first vertex then the vertices from the smallest to the largest one used,
 *   'VSC0' and 'PSC0' constant buffer 0 of the vertex and pixel shader,
 *   'SMP1' sampler 1 (D3D11_SAMPLER_DESC as 13 u32) when one is bound.
 * The pixel shader's textures 0 and 1 go to draw-FFFFFF-NNNN-t0.cap / -t1.cap.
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

static void capture_write_named(const WCHAR *leaf, unsigned f, const capture_tex_desc *desc, const capture_mapped *m) {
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
static void capture_write(unsigned f, const capture_tex_desc *desc, const capture_mapped *m) {
    WCHAR leaf[24] = {'f', 'r', 'a', 'm', 'e', '-'};
    for (int i = 11, v = (int)f; i >= 6; --i, v /= 10) leaf[i] = (WCHAR)('0' + v % 10);
    leaf[12] = '.'; leaf[13] = 'c'; leaf[14] = 'a'; leaf[15] = 'p'; leaf[16] = 0;
    capture_write_named(leaf, f, desc, m);
}
/* draw-FFFFFF-NNNN.cap, or draw-FFFFFF-final.cap for index ~0. */
static void capture_draw_leaf(WCHAR *leaf, unsigned f, unsigned index) {
    const char *head = "draw-";
    int k = 0;
    while (head[k]) { leaf[k] = (WCHAR)head[k]; ++k; }
    for (int i = k + 5, v = (int)f; i >= k; --i, v /= 10) leaf[i] = (WCHAR)('0' + v % 10);
    k += 6; leaf[k++] = '-';
    if (index == ~0u) { const char *t = "final"; while (*t) leaf[k++] = (WCHAR)*t++; }
    else { for (int i = k + 3, v = (int)index; i >= k; --i, v /= 10) leaf[i] = (WCHAR)('0' + v % 10); k += 4; }
    leaf[k++] = '.'; leaf[k++] = 'c'; leaf[k++] = 'a'; leaf[k++] = 'p'; leaf[k] = 0;
}

/* Copy a 2D texture (resolving a multisampled one) to staging and write it.
 * `leaf` NULL: frame-FFFFFF.cap. Returns 1 if written. */
static int capture_texture(void *tex, const WCHAR *leaf, unsigned f, capture_tex_desc *out_desc) {
    void *dev = NULL, *ctx = NULL, *resolved = NULL, *staging = NULL;
    capture_tex_desc desc;
    int written = 0;
    COM(tex, 10, void (WINAPI *)(void *, capture_tex_desc *))(tex, &desc);
    if (out_desc) *out_desc = desc;
    COM(tex, 3, void (WINAPI *)(void *, void **))(tex, &dev);
    if (!dev) goto done;
    COM(dev, 40, void (WINAPI *)(void *, void **))(dev, &ctx);
    if (!ctx) goto done;
    void *source = tex;
    if (desc.SampleCount > 1) {
        /* A multisampled target is resolved into a plain texture first. */
        capture_tex_desc plain = desc;
        plain.SampleCount = 1; plain.SampleQuality = 0; plain.Usage = 0; plain.BindFlags = 0; plain.CPUAccessFlags = 0; plain.MiscFlags = 0;
        if (COM(dev, 5, long (WINAPI *)(void *, const capture_tex_desc *, const void *, void **))(dev, &plain, NULL, &resolved) < 0) goto done;
        COM(ctx, 57, void (WINAPI *)(void *, void *, UINT, void *, UINT, UINT))(ctx, resolved, 0, tex, 0, desc.Format);
        source = resolved;
    }
    capture_tex_desc stage = desc;
    stage.MipLevels = 1; stage.ArraySize = 1; stage.SampleCount = 1; stage.SampleQuality = 0;
    stage.Usage = 3; /* D3D11_USAGE_STAGING */ stage.BindFlags = 0; stage.CPUAccessFlags = 0x20000; /* READ */ stage.MiscFlags = 0;
    if (COM(dev, 5, long (WINAPI *)(void *, const capture_tex_desc *, const void *, void **))(dev, &stage, NULL, &staging) < 0) goto done;
    COM(ctx, 47, void (WINAPI *)(void *, void *, void *))(ctx, staging, source);
    capture_mapped m;
    if (COM(ctx, 14, long (WINAPI *)(void *, void *, UINT, UINT, UINT, capture_mapped *))(ctx, staging, 0, 1 /* READ */, 0, &m) < 0) goto done;
    if (leaf) capture_write_named(leaf, f, &desc, &m); else capture_write(f, &desc, &m);
    COM(ctx, 15, void (WINAPI *)(void *, void *, UINT))(ctx, staging, 0);
    written = 1;
done:
    COM_RELEASE(staging); COM_RELEASE(resolved); COM_RELEASE(ctx); COM_RELEASE(dev);
    return written;
}

static void capture_back_buffer(void *chain, unsigned f) {
    void *tex = NULL;
    capture_tex_desc desc;
    if (COM(chain, 9, long (WINAPI *)(void *, UINT, const capture_guid *, void **))(chain, 0, &IID_Texture2D, &tex) < 0 || !tex
        || !capture_texture(tex, NULL, f, &desc)) {
        ++capture_failed;
        logm("capture: frame %u failed\n", f, 0, 0, 0);
    } else if (capture_written == 1) logm("capture: back buffer %ux%u format %u samples %u\n", desc.Width, desc.Height, desc.Format, desc.SampleCount);
    COM_RELEASE(tex);
}

/* ---- one pass, draw by draw (TH175REC_CAPTURE_DRAWS) */
typedef struct { UINT ByteWidth, Usage, BindFlags, CPUAccessFlags, MiscFlags, StructureByteStride; } capture_buf_desc;
typedef struct { void *buf, *staging; capture_mapped m; UINT size; } capture_buf_copy;
/* Copy a buffer to a staging buffer and map it (m.pData NULL on failure). */
static void capture_buffer(void *dev, void *ctx, void *buf, capture_buf_copy *c) {
    capture_buf_desc d;
    c->buf = buf; c->staging = NULL; c->m.pData = NULL; c->size = 0;
    if (!buf) return;
    COM(buf, 10, void (WINAPI *)(void *, capture_buf_desc *))(buf, &d);
    c->size = d.ByteWidth;
    d.Usage = 3; d.BindFlags = 0; d.CPUAccessFlags = 0x20000; d.MiscFlags = 0; d.StructureByteStride = 0;
    if (COM(dev, 3, long (WINAPI *)(void *, const capture_buf_desc *, const void *, void **))(dev, &d, NULL, &c->staging) < 0) { c->staging = NULL; return; }
    COM(ctx, 47, void (WINAPI *)(void *, void *, void *))(ctx, c->staging, buf);
    if (COM(ctx, 14, long (WINAPI *)(void *, void *, UINT, UINT, UINT, capture_mapped *))(ctx, c->staging, 0, 1, 0, &c->m) < 0) c->m.pData = NULL;
}
static void capture_buffer_done(void *ctx, capture_buf_copy *c) {
    if (c->m.pData) COM(ctx, 15, void (WINAPI *)(void *, void *, UINT))(ctx, c->staging, 0);
    COM_RELEASE(c->staging); COM_RELEASE(c->buf);
}
static void geo_section(HANDLE h, const char *tag, const void *data, UINT bytes, const UINT *prefix) {
    DWORD w; UINT head[2];
    memcpy(head, tag, 4); head[1] = bytes + (prefix ? 4 : 0);
    WriteFile(h, head, 8, &w, NULL);
    if (prefix) WriteFile(h, prefix, 4, &w, NULL);
    if (bytes) WriteFile(h, data, bytes, &w, NULL);
}
static void capture_geometry(void *ctx, unsigned f, unsigned index, int indexed, UINT count, UINT start, int base) {
    void *dev = NULL, *vb = NULL, *ib = NULL, *vsc = NULL, *psc = NULL, *sampler = NULL;
    UINT stride = 0, voff = 0, ifmt = 0, ioff = 0, nvp = 1;
    float vp[6] = {0};
    UINT sdesc[13] = {0};   /* D3D11_SAMPLER_DESC: Filter, AddressU, AddressV, ... */
    COM(ctx, 3, void (WINAPI *)(void *, void **))(ctx, &dev);
    if (!dev) return;
    COM(ctx, 79, void (WINAPI *)(void *, UINT, UINT, void **, UINT *, UINT *))(ctx, 0, 1, &vb, &stride, &voff);
    COM(ctx, 80, void (WINAPI *)(void *, void **, UINT *, UINT *))(ctx, &ib, &ifmt, &ioff);
    COM(ctx, 72, void (WINAPI *)(void *, UINT, UINT, void **))(ctx, 0, 1, &vsc);
    COM(ctx, 77, void (WINAPI *)(void *, UINT, UINT, void **))(ctx, 0, 1, &psc);
    void *samplers[2] = {NULL, NULL};
    UINT sdesc1[13] = {0};
    COM(ctx, 75, void (WINAPI *)(void *, UINT, UINT, void **))(ctx, 0, 2, samplers);
    sampler = samplers[0];
    COM(ctx, 95, void (WINAPI *)(void *, UINT *, float *))(ctx, &nvp, vp);
    if (sampler) COM(sampler, 7, void (WINAPI *)(void *, UINT *))(sampler, sdesc);
    if (samplers[1]) COM(samplers[1], 7, void (WINAPI *)(void *, UINT *))(samplers[1], sdesc1);
    COM_RELEASE(sampler); COM_RELEASE(samplers[1]);
    capture_buf_copy cv, ci, cvs, cps;
    capture_buffer(dev, ctx, vb, &cv);
    capture_buffer(dev, ctx, indexed ? ib : NULL, &ci);
    if (!indexed) COM_RELEASE(ib);
    capture_buffer(dev, ctx, vsc, &cvs);
    capture_buffer(dev, ctx, psc, &cps);
    WCHAR leaf[40];
    capture_draw_leaf(leaf, f, index);
    for (int k = 0; leaf[k]; ++k) if (leaf[k] == '.') { leaf[k + 1] = 'g'; leaf[k + 2] = 'e'; leaf[k + 3] = 'o'; }
    HANDLE h = open_out(leaf);
    if (h != INVALID_HANDLE_VALUE) {
        UINT head[14] = {0, 0, (UINT)indexed, count, start, (UINT)base, stride, voff, ifmt, ioff, sdesc[0], sdesc[1], sdesc[2], 0};
        DWORD w;
        memcpy(head, "THGEO001", 8);
        WriteFile(h, head, 13 * 4, &w, NULL);
        WriteFile(h, vp, sizeof vp, &w, NULL);
        UINT vmin = start, vmax = start + count - 1;
        if (indexed) {
            UINT isize = ifmt == 57 ? 2 : 4;
            const unsigned char *idx = ci.m.pData ? (const unsigned char *)ci.m.pData + ioff + start * isize : NULL;
            if (idx && ioff + (start + count) * isize <= ci.size) {
                vmin = ~0u; vmax = 0;
                for (UINT k = 0; k < count; ++k) {
                    UINT v = isize == 2 ? ((const unsigned short *)idx)[k] : ((const UINT *)idx)[k];
                    if (v < vmin) vmin = v;
                    if (v > vmax) vmax = v;
                }
                geo_section(h, "IDX ", idx, count * isize, NULL);
                vmin += (UINT)base; vmax += (UINT)base;
            } else geo_section(h, "IDX ", NULL, 0, NULL);
        }
        if (cv.m.pData && stride && voff + (vmax + 1) * stride <= cv.size)
            geo_section(h, "VTX ", (const unsigned char *)cv.m.pData + voff + vmin * stride, (vmax - vmin + 1) * stride, &vmin);
        if (cvs.m.pData) geo_section(h, "VSC0", cvs.m.pData, cvs.size, NULL);
        if (cps.m.pData) geo_section(h, "PSC0", cps.m.pData, cps.size, NULL);
        if (sdesc1[0] || sdesc1[1]) geo_section(h, "SMP1", sdesc1, sizeof sdesc1, NULL);
        CloseHandle(h);
    }
    /* The pixel shader's first two textures, as they are when the draw reads them. */
    void *views[2] = {NULL, NULL};
    COM(ctx, 73, void (WINAPI *)(void *, UINT, UINT, void **))(ctx, 0, 2, views);
    for (int k = 0; k < 2; ++k) {
        void *res = NULL;
        if (views[k]) COM(views[k], 7, void (WINAPI *)(void *, void **))(views[k], &res);
        if (res) {
            WCHAR tleaf[48];
            int n = 0;
            capture_draw_leaf(tleaf, f, index);
            while (tleaf[n] && tleaf[n] != '.') ++n;
            tleaf[n++] = '-'; tleaf[n++] = 't'; tleaf[n++] = (WCHAR)('0' + k);
            tleaf[n++] = '.'; tleaf[n++] = 'c'; tleaf[n++] = 'a'; tleaf[n++] = 'p'; tleaf[n] = 0;
            capture_texture(res, tleaf, f, NULL);
        }
        COM_RELEASE(res); COM_RELEASE(views[k]);
    }
    capture_buffer_done(ctx, &cv); capture_buffer_done(ctx, &ci); capture_buffer_done(ctx, &cvs); capture_buffer_done(ctx, &cps);
    COM_RELEASE(dev);
}
static unsigned draw_capture_frame, draw_pass_frame, draw_index, draw_state;   /* state: 0 waiting, 1 armed, 2 done */
typedef void (WINAPI *draw_fn)(void *, UINT, UINT);
typedef void (WINAPI *draw_indexed_fn)(void *, UINT, UINT, int);
static draw_fn draw_real;
static draw_indexed_fn draw_indexed_real;
static void draw_capture_after(void *ctx, int indexed, UINT count, UINT start, int base) {
    capture_geometry(ctx, draw_pass_frame, draw_index, indexed, count, start, base);
    void *rtv = NULL, *tex = NULL;
    COM(ctx, 89, void (WINAPI *)(void *, UINT, void **, void **))(ctx, 1, &rtv, NULL);
    if (rtv) COM(rtv, 7, void (WINAPI *)(void *, void **))(rtv, &tex);
    capture_tex_desc desc = {0};
    WCHAR leaf[40];
    capture_draw_leaf(leaf, draw_pass_frame, draw_index);
    int ok = tex && capture_texture(tex, leaf, draw_pass_frame, &desc);
    logm("draw %u: target %ux%u format %u", draw_index, desc.Width, desc.Height, desc.Format);
    logm(" count %u\n", count, 0, 0, 0);
    if (!ok) ++capture_failed;
    ++draw_index;
    COM_RELEASE(tex); COM_RELEASE(rtv);
}
static void WINAPI draw_hook(void *ctx, UINT count, UINT start) {
    draw_real(ctx, count, start);
    if (draw_state == 1) draw_capture_after(ctx, 0, count, start, 0);
}
static void WINAPI draw_indexed_hook(void *ctx, UINT count, UINT start, int base) {
    draw_indexed_real(ctx, count, start, base);
    if (draw_state == 1) draw_capture_after(ctx, 1, count, start, base);
}

static long WINAPI capture_present_hook(void *chain, UINT sync, UINT flags) {
    if (draw_state == 1) {
        WCHAR leaf[40]; void *tex = NULL; capture_tex_desc desc;
        capture_draw_leaf(leaf, draw_pass_frame, ~0u);
        if (COM(chain, 9, long (WINAPI *)(void *, UINT, const capture_guid *, void **))(chain, 0, &IID_Texture2D, &tex) >= 0 && tex)
            capture_texture(tex, leaf, draw_pass_frame, &desc);
        COM_RELEASE(tex);
        logm("draws: frame %u pass captured, %u draws\n", draw_pass_frame, draw_index, 0, 0);
        draw_state = 2;
    } else if (draw_state == 0 && draw_capture_frame && frame >= draw_capture_frame) {
        draw_state = 1; draw_index = 0; draw_pass_frame = frame;
    }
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
    if (r >= 0 && draw_capture_frame && context && *context) {
        void **vt = *(void ***)*context;
        if (vt[13] != (void *)draw_hook) {
            DWORD old;
            draw_real = (draw_fn)vt[13]; draw_indexed_real = (draw_indexed_fn)vt[12];
            VirtualProtect(&vt[12], 8, PAGE_READWRITE, &old);
            vt[12] = (void *)draw_indexed_hook; vt[13] = (void *)draw_hook;
            VirtualProtect(&vt[12], 8, old, &old);
        }
        logm("capture: draws of the pass after frame %u\n", draw_capture_frame, 0, 0, 0);
    }
    return r;
}
