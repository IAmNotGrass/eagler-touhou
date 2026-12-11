/* Fast batch version of `capture_image.py match` (the Python one decodes PNGs
 * byte by byte, seconds per 1920x1080 image).
 *
 *   cc -O2 -o work/capture_match tools/capture_match.c $(pkg-config --cflags --libs libpng)
 *   work/capture_match [--sbs OUTDIR] <host dir> LO HI <orig frame-N.cap>...
 *
 * For every original capture N it compares the host's frame-M.png for
 * M = N+LO .. N+HI and prints one line:
 *   N best=M differing=D max=X over4=C others=M:D,...
 * D counts pixels whose RGB differ (alpha ignored), X is the largest channel
 * difference and C the pixels differing by more than 4. "best=none" when no
 * host frame of the window exists. --sbs writes OUTDIR/sbs-N.png for each:
 * original | best host frame | differences (red over the dimmed original), at
 * half size. */
#include <png.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static unsigned char *read_cap(const char *path, unsigned *frame, unsigned *w, unsigned *h) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    unsigned char head[28];
    unsigned char *pixels = NULL;
    if (fread(head, 1, 28, f) == 28 && !memcmp(head, "THCAP001", 8)) {
        unsigned fmt, row;
        memcpy(frame, head + 8, 4); memcpy(w, head + 12, 4); memcpy(h, head + 16, 4);
        memcpy(&fmt, head + 20, 4); memcpy(&row, head + 24, 4);
        if ((fmt == 28 || fmt == 29 || fmt == 87 || fmt == 91) && row == *w * 4) {
            pixels = malloc((size_t)row * *h);
            if (pixels && fread(pixels, 1, (size_t)row * *h, f) != (size_t)row * *h) { free(pixels); pixels = NULL; }
            if (pixels && (fmt == 87 || fmt == 91))
                for (size_t i = 0; i < (size_t)row * *h; i += 4) { unsigned char t = pixels[i]; pixels[i] = pixels[i + 2]; pixels[i + 2] = t; }
        }
    }
    fclose(f);
    return pixels;
}

static unsigned char *read_png(const char *path, unsigned w, unsigned h) {
    png_image image;
    memset(&image, 0, sizeof image);
    image.version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_file(&image, path)) return NULL;
    if (image.width != w || image.height != h) { png_image_free(&image); return NULL; }
    image.format = PNG_FORMAT_RGBA;
    unsigned char *pixels = malloc(PNG_IMAGE_SIZE(image));
    if (!pixels || !png_image_finish_read(&image, NULL, pixels, 0, NULL)) { free(pixels); png_image_free(&image); return NULL; }
    return pixels;
}

static void write_sbs(const char *out_dir, unsigned frame, unsigned w, unsigned h, const unsigned char *a, const unsigned char *b) {
    unsigned hw = w / 2, hh = h / 2, ow = hw * 3;
    unsigned char *out = calloc((size_t)ow * hh, 4);
    if (!out) return;
    for (unsigned y = 0; y < hh; ++y)
        for (unsigned x = 0; x < hw; ++x) {
            const unsigned char *pa = a + ((size_t)(y * 2) * w + x * 2) * 4, *pb = b + ((size_t)(y * 2) * w + x * 2) * 4;
            int differs = 0;
            for (int dy = 0; dy < 2; ++dy)
                for (int dx = 0; dx < 2; ++dx) {
                    const unsigned char *qa = a + ((size_t)(y * 2 + dy) * w + x * 2 + dx) * 4, *qb = b + ((size_t)(y * 2 + dy) * w + x * 2 + dx) * 4;
                    if (memcmp(qa, qb, 3)) differs = 1;
                }
            unsigned char *o = out + ((size_t)y * ow + x) * 4;
            memcpy(o, pa, 3); o[3] = 255;
            memcpy(o + (size_t)hw * 4, pb, 3); o[(size_t)hw * 4 + 3] = 255;
            unsigned char *d = o + (size_t)hw * 8;
            if (differs) { d[0] = 255; d[1] = 0; d[2] = 0; }
            else { d[0] = pa[0] / 3; d[1] = pa[1] / 3; d[2] = pa[2] / 3; }
            d[3] = 255;
        }
    png_image image;
    memset(&image, 0, sizeof image);
    image.version = PNG_IMAGE_VERSION; image.width = ow; image.height = hh; image.format = PNG_FORMAT_RGBA;
    char path[4096];
    snprintf(path, sizeof path, "%s/sbs-%06u.png", out_dir, frame);
    png_image_write_to_file(&image, path, 0, out, 0, NULL);
    free(out);
}

int main(int argc, char **argv) {
    const char *sbs = NULL;
    if (argc > 2 && !strcmp(argv[1], "--sbs")) { sbs = argv[2]; argv += 2; argc -= 2; }
    if (argc < 5) { fprintf(stderr, "usage: %s [--sbs OUTDIR] <host dir> LO HI <orig.cap>...\n", argv[0]); return 2; }
    const char *dir = argv[1];
    int lo = atoi(argv[2]), hi = atoi(argv[3]);
    for (int a = 4; a < argc; ++a) {
        unsigned frame, w, h;
        unsigned char *orig = read_cap(argv[a], &frame, &w, &h);
        if (!orig) { printf("%s unreadable\n", argv[a]); continue; }
        long best = -1, best_frame = 0, best_max = 0, best_over = 0;
        char others[1024] = "";
        unsigned char *best_pixels = NULL;
        for (int k = lo; k <= hi; ++k) {
            if ((long)frame + k < 0) continue;
            char path[4096];
            snprintf(path, sizeof path, "%s/frame-%06ld.png", dir, (long)frame + k);
            unsigned char *host = read_png(path, w, h);
            if (!host) continue;
            long differing = 0, largest = 0, over = 0;
            for (size_t i = 0; i < (size_t)w * h * 4; i += 4) {
                int d = 0;
                for (int c = 0; c < 3; ++c) { int e = abs((int)orig[i + c] - (int)host[i + c]); if (e > d) d = e; }
                if (d) { ++differing; if (d > largest) largest = d; if (d > 4) ++over; }
            }
            if (sbs && (best < 0 || differing < best)) { free(best_pixels); best_pixels = host; } else free(host);
            size_t n = strlen(others);
            snprintf(others + n, sizeof others - n, "%s%ld:%ld", n ? "," : "", (long)frame + k, differing);
            if (best < 0 || differing < best) { best = differing; best_frame = (long)frame + k; best_max = largest; best_over = over; }
        }
        if (best < 0) printf("%u best=none\n", frame);
        else printf("%u best=%ld differing=%ld max=%ld over4=%ld others=%s\n", frame, best_frame, best, best_max, best_over, others);
        fflush(stdout);
        if (sbs && best_pixels) write_sbs(sbs, frame, w, h, orig, best_pixels);
        free(best_pixels);
        free(orig);
    }
    return 0;
}
