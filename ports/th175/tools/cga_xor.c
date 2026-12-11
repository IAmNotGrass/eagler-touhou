/* th175 AVS package XOR transform, independently reconstructed from game code.
 * No game binary or key material is embedded here. */
#include <stdint.h>
#include <stddef.h>

static int32_t step(int32_t s) {
    int64_t next = (int64_t)(s % 44488) * 48271 - (int64_t)(s / 44488) * 3399;
    if (next <= 0) next += 2147483647;
    return (int32_t)next;
}

void cga_xor(uint8_t *data, size_t length, uint32_t seed, uint32_t position) {
    /* PackageReader rounds reads up to four bytes before calling the callback.
     * XOR the final partial word too, then discard the padded bytes. */
    for (size_t i = 0; i < length; i += 4) {
        int32_t s = (int32_t)(seed + position / 4 + (uint32_t)(i / 4));
        uint32_t key = 0;
        for (unsigned j = 0; j < 4; ++j) {
            s = step(s);
            key = (key << 8) | ((uint32_t)s & 255);
        }
        for (unsigned j = 0; j < 4 && i + j < length; ++j)
            data[i + j] ^= (uint8_t)(key >> (j * 8));
    }
}
