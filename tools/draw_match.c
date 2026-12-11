/* Pair the original's draws of one pass with the host's commands (notes/28).
 *
 *   cc -O2 -o work/draw_match tools/draw_match.c $(pkg-config --cflags --libs libpng)
 *   work/draw_match <recorder run dir> FRAME <host trace prefix> [WINDOW]
 *
 * Reads the recorder's draw-FFFFFF-NNNN.cap (--capture-draws FRAME) and the
 * host's PREFIX-i.png (--trace-frame). The original batches quads, so one draw
 * can stand for several host commands; the pairing walks forward: for draw N it
 * compares the host images from the previous pair to WINDOW (default 60)
 * commands on that have the same size and takes the one with the fewest
 * differing pixels (the earliest on a tie). One line per draw:
 *   N WxH host=i differing=D max=X over4=C
 * D counts pixels whose RGBA differ (alpha counts here: canvases are not
 * opaque), X is the largest channel difference, C the pixels differing by more
 * than 4. "host=none" when no host image of that size is in the window. */
#include <png.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static unsigned char *read_cap(const char *path, unsigned *w, unsigned *h) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    unsigned char head[28], *pixels = NULL;
    if (fread(head, 1, 28, f) == 28 && !memcmp(head, "THCAP001", 8)) {
        unsigned fmt, row;
        memcpy(w, head + 12, 4); memcpy(h, head + 16, 4); memcpy(&fmt, head + 20, 4); memcpy(&row, head + 24, 4);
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

typedef struct { unsigned w, h; unsigned char *pixels; int loaded; } host_image;

static void load_host(host_image *im, const char *prefix, unsigned i) {
    if (im->loaded) return;
    im->loaded = 1;
    char path[4096];
    snprintf(path, sizeof path, "%s-%u.png", prefix, i);
    png_image image;
    memset(&image, 0, sizeof image);
    image.version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_file(&image, path)) return;
    image.format = PNG_FORMAT_RGBA;
    im->pixels = malloc(PNG_IMAGE_SIZE(image));
    if (!im->pixels || !png_image_finish_read(&image, NULL, im->pixels, 0, NULL)) { free(im->pixels); im->pixels = NULL; return; }
    im->w = image.width; im->h = image.height;
}

int main(int argc, char **argv) {
    if (argc < 4) { fprintf(stderr, "usage: %s <recorder run dir> FRAME <host trace prefix> [WINDOW]\n", argv[0]); return 2; }
    const char *dir = argv[1], *prefix = argv[3];
    unsigned frame = (unsigned)atoi(argv[2]), window = argc > 4 ? (unsigned)atoi(argv[4]) : 60, hosts = 0;
    char path[4096];
    for (;;) {   /* count the host images */
        snprintf(path, sizeof path, "%s-%u.png", prefix, hosts);
        FILE *f = fopen(path, "rb");
        if (!f) break;
        fclose(f); ++hosts;
    }
    host_image *host = calloc(hosts + 1, sizeof *host);
    unsigned from = 0;
    for (unsigned n = 0;; ++n) {
        unsigned w, h;
        snprintf(path, sizeof path, "%s/draw-%06u-%04u.cap", dir, frame, n);
        unsigned char *orig = read_cap(path, &w, &h);
        if (!orig) break;
        long best = -1, best_max = 0, best_over = 0;
        unsigned best_i = 0;
        for (unsigned i = from; i < hosts && i < from + window; ++i) {
            load_host(&host[i], prefix, i);
            if (!host[i].pixels || host[i].w != w || host[i].h != h) continue;
            long differing = 0, largest = 0, over = 0;
            const unsigned char *a = orig, *b = host[i].pixels;
            for (size_t k = 0; k < (size_t)w * h * 4; k += 4) {
                int d = 0;
                for (int c = 0; c < 4; ++c) { int e = abs((int)a[k + c] - (int)b[k + c]); if (e > d) d = e; }
                if (d) { ++differing; if (d > largest) largest = d; if (d > 4) ++over; }
            }
            if (best < 0 || differing < best) { best = differing; best_i = i; best_max = largest; best_over = over; }
        }
        if (best < 0) printf("%u %ux%u host=none\n", n, w, h);
        else {
            printf("%u %ux%u host=%u differing=%ld max=%ld over4=%ld\n", n, w, h, best_i, best, best_max, best_over);
            for (unsigned i = from; i < best_i; ++i) { free(host[i].pixels); host[i].pixels = NULL; }
            from = best_i;
        }
        fflush(stdout);
        free(orig);
    }
    return 0;
}
