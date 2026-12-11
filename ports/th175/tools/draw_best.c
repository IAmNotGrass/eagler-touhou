/* Pair each of the original's draws of one pass with the closest host command image (notes/28).
 *
 *   cc -O2 -o work/draw_best tools/draw_best.c $(pkg-config --cflags --libs libpng)
 *   work/draw_best <recorder run dir> FRAME <host trace prefix>
 *
 * Like work/draw_match, but searches every host command image of the same size
 * instead of walking forward from the last pair, which goes astray when a pass
 * draws into several same-sized canvases or the original batches quads in an
 * order the host does not keep. Each host image is first compared on every 16th
 * pixel; the ones within two of the best are compared in full, and the one with
 * the fewest differing pixels (RGB only: canvases carry alpha the final image
 * does not show) is reported, the earliest on a tie. One line per draw:
 *   N WxH host=i differing=D max=X
 * The pairing says which host command produced the closest picture, not which
 * one corresponds: check the TRACE lines (shader, size, transform) before
 * reading a difference into it. */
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
            size_t size = (size_t)row * *h;
            pixels = malloc(size);
            if (pixels && fread(pixels, 1, size, f) != size) { free(pixels); pixels = NULL; }
            if (pixels && (fmt == 87 || fmt == 91))
                for (size_t i = 0; i < size; i += 4) { unsigned char t = pixels[i]; pixels[i] = pixels[i + 2]; pixels[i + 2] = t; }
        }
    }
    fclose(f);
    return pixels;
}

static unsigned char *read_png(const char *path, unsigned *w, unsigned *h) {
    png_image image;
    memset(&image, 0, sizeof image);
    image.version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_file(&image, path)) return NULL;
    image.format = PNG_FORMAT_RGBA;
    unsigned char *pixels = malloc(PNG_IMAGE_SIZE(image));
    if (!pixels || !png_image_finish_read(&image, NULL, pixels, 0, NULL)) { free(pixels); return NULL; }
    *w = image.width; *h = image.height;
    return pixels;
}

static long differing(const unsigned char *a, const unsigned char *b, size_t pixels, size_t step, long *max) {
    long count = 0;
    for (size_t k = 0; k < pixels; k += step) {
        const unsigned char *p = a + k * 4, *q = b + k * 4;
        int m = 0;
        for (int j = 0; j < 3; j++) { int d = abs(p[j] - q[j]); if (d > m) m = d; }
        if (m) { count++; if (max && m > *max) *max = m; }
    }
    return count;
}

int main(int argc, char **argv) {
    if (argc != 4) { fprintf(stderr, "usage: draw_best RUN FRAME PREFIX\n"); return 2; }
    char path[4096];
    int hosts = 0, capacity = 256;
    unsigned char **image = malloc(capacity * sizeof *image);
    unsigned *width = malloc(capacity * sizeof *width), *height = malloc(capacity * sizeof *height);
    for (;; hosts++) {
        if (hosts == capacity) {
            capacity *= 2;
            image = realloc(image, capacity * sizeof *image);
            width = realloc(width, capacity * sizeof *width); height = realloc(height, capacity * sizeof *height);
        }
        snprintf(path, sizeof path, "%s-%d.png", argv[3], hosts);
        if (!(image[hosts] = read_png(path, &width[hosts], &height[hosts]))) break;
    }
    if (!hosts) { fprintf(stderr, "no host images %s-0.png...\n", argv[3]); return 1; }
    long *coarse = malloc(hosts * sizeof *coarse);
    for (int draw = 0;; draw++) {
        snprintf(path, sizeof path, "%s/draw-%06d-%04d.cap", argv[1], atoi(argv[2]), draw);
        unsigned w, h;
        unsigned char *original = read_cap(path, &w, &h);
        if (!original) break;
        size_t pixels = (size_t)w * h;
        long best = -1;
        for (int i = 0; i < hosts; i++) {
            coarse[i] = -1;
            if (width[i] != w || height[i] != h) continue;
            coarse[i] = differing(original, image[i], pixels, 16, NULL);
            if (best < 0 || coarse[i] < best) best = coarse[i];
        }
        long fewest = -1, max = 0, pick = -1;
        for (int i = 0; i < hosts; i++) {
            if (coarse[i] < 0 || coarse[i] > best + 2) continue;
            long m = 0, d = differing(original, image[i], pixels, 1, &m);
            if (fewest < 0 || d < fewest) { fewest = d; max = m; pick = i; }
        }
        if (pick < 0) printf("%d %ux%u host=none\n", draw, w, h);
        else printf("%d %ux%u host=%ld differing=%ld max=%ld\n", draw, w, h, pick, fewest, max);
        free(original);
    }
    return 0;
}
