/* SPDX-License-Identifier: Apache-2.0 */
/* Exact bit-for-bit reference implementation of omega-turbo 300x64 int32 + SHA-256 workload in C */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define TB_ROWS 300
#define TB_COLS 64
#define TB_ELEMS (TB_ROWS * TB_COLS)
#define TB_DELTA 3

static const uint32_t SHA_K[64] = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u, 0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u, 0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu, 0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u, 0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u, 0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u, 0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u, 0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u, 0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u
};

static inline uint32_t ror32(uint32_t x, uint32_t n) { return (x >> n) | (x << (32u - n)); }

static void sha256_1200(const uint8_t *buf, uint8_t dig[32]) {
    uint32_t h[8] = {
        0x6a09e667u, 0xbb67ae85u, 0x3c6ef372u, 0xa54ff53au,
        0x510e527fu, 0x9b05688cu, 0x1f83d9abu, 0x5be0cd19u
    };
    uint8_t pad[64];
    memset(pad, 0, sizeof(pad));
    memcpy(pad, buf + 1152, 48);
    pad[48] = 0x80;
    pad[62] = 0x25; /* 1200 * 8 = 9600 = 0x2580 */
    pad[63] = 0x80;

    for (int blk = 0; blk < 19; blk++) {
        const uint8_t *p = (blk < 18) ? (buf + blk * 64) : pad;
        uint32_t w[64];
        for (int i = 0; i < 16; i++) {
            w[i] = ((uint32_t)p[i*4] << 24) | ((uint32_t)p[i*4+1] << 16) |
                   ((uint32_t)p[i*4+2] << 8) | (uint32_t)p[i*4+3];
        }
        for (int i = 16; i < 64; i++) {
            uint32_t s0 = ror32(w[i-15], 7) ^ ror32(w[i-15], 18) ^ (w[i-15] >> 3);
            uint32_t s1 = ror32(w[i-2], 17) ^ ror32(w[i-2], 19) ^ (w[i-2] >> 10);
            w[i] = w[i-16] + s0 + w[i-7] + s1;
        }
        uint32_t a = h[0], b = h[1], c = h[2], d = h[3];
        uint32_t e = h[4], f = h[5], g = h[6], hh = h[7];
        for (int i = 0; i < 64; i++) {
            uint32_t S1 = ror32(e, 6) ^ ror32(e, 11) ^ ror32(e, 25);
            uint32_t ch = (e & f) ^ ((~e) & g);
            uint32_t t1 = hh + S1 + ch + SHA_K[i] + w[i];
            uint32_t S0 = ror32(a, 2) ^ ror32(a, 13) ^ ror32(a, 22);
            uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
            uint32_t t2 = S0 + maj;
            hh = g; g = f; f = e; e = d + t1;
            d = c; c = b; b = a; a = t1 + t2;
        }
        h[0] += a; h[1] += b; h[2] += c; h[3] += d;
        h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
    }
    for (int i = 0; i < 8; i++) {
        dig[i*4 + 0] = (uint8_t)(h[i] >> 24);
        dig[i*4 + 1] = (uint8_t)(h[i] >> 16);
        dig[i*4 + 2] = (uint8_t)(h[i] >> 8);
        dig[i*4 + 3] = (uint8_t)(h[i]);
    }
}

static long read_vmhwm_kb(void) {
    FILE *fp = fopen("/proc/self/status", "r");
    if (!fp) return -1;
    char line[256];
    long val = -1;
    while (fgets(line, sizeof(line), fp)) {
        if (strncmp(line, "VmHWM:", 6) == 0) {
            val = strtol(line + 6, NULL, 10);
            break;
        }
    }
    fclose(fp);
    return val;
}

int main(int argc, char **argv) {
    uint64_t nsteps = (argc > 1) ? strtoull(argv[1], NULL, 10) : 2000;
    static int32_t tb_x[TB_ELEMS];
    static int32_t tb_w[TB_COLS];
    static int32_t tb_scores[TB_ROWS];
    static uint8_t sh_buf[TB_ROWS * 4];
    uint8_t dig[32];

    uint64_t s = 0x9e3779b97f4a7c15ULL;
    for (int c = 0; c < TB_COLS; c++) {
        s = s * 6364136223846793005ULL + 1442695040888963407ULL;
        tb_w[c] = (int32_t)((int64_t)((s >> 33) & 127ULL) - 63);
    }
    for (int i = 0; i < TB_ELEMS; i++) {
        s = s * 6364136223846793005ULL + 1442695040888963407ULL;
        tb_x[i] = (int32_t)((int64_t)((s >> 33) & 255ULL) - 127);
    }

    struct timespec ts0, ts1;
    clock_gettime(CLOCK_MONOTONIC, &ts0);
    for (uint64_t step = 0; step < nsteps; step++) {
        uint64_t base_r = (step * TB_DELTA) % TB_ROWS;
        for (uint64_t k = 0; k < TB_DELTA; k++) {
            uint64_t r = (base_r + k) % TB_ROWS;
            uint64_t row_off = r * TB_COLS;
            int32_t m = (int32_t)(1 + ((step + k * 17) % 13));
            for (uint64_t c = 0; c < TB_COLS; c++) {
                int32_t nv = tb_x[row_off + c] + m;
                if (nv > 127) nv -= 255;
                tb_x[row_off + c] = nv;
            }
        }
        for (int r = 0; r < TB_ROWS; r++) {
            const int32_t *row = &tb_x[r * TB_COLS];
            int32_t acc = 0;
            for (int c = 0; c < TB_COLS; c++) {
                acc += row[c] * tb_w[c];
            }
            tb_scores[r] = (acc <= 0) ? 0 : (acc >> 8);
        }
        for (int r = 0; r < TB_ROWS; r++) {
            uint32_t v = (uint32_t)tb_scores[r];
            sh_buf[r*4 + 0] = (uint8_t)(v & 0xffu);
            sh_buf[r*4 + 1] = (uint8_t)((v >> 8) & 0xffu);
            sh_buf[r*4 + 2] = (uint8_t)((v >> 16) & 0xffu);
            sh_buf[r*4 + 3] = (uint8_t)((v >> 24) & 0xffu);
        }
        sha256_1200(sh_buf, dig);
    }
    clock_gettime(CLOCK_MONOTONIC, &ts1);

    uint64_t ns = (uint64_t)(ts1.tv_sec - ts0.tv_sec) * 1000000000ULL + (uint64_t)(ts1.tv_nsec - ts0.tv_nsec);
    uint64_t us = ns / 1000ULL;
    if (us == 0) us = 1;
    uint64_t total_macs = nsteps * TB_ELEMS;
    double ms_per_1m = ((double)us / 1000.0) / ((double)total_macs / 1e6);
    double mj_per_1m = ms_per_1m * 15.0; /* 15W active-time proxy */
    long rss = read_vmhwm_kb();

    printf("LANG=C_GCC_O3 steps=%llu wall_us=%llu eff_ops_per_sec=%llu active_ms_per_1M=%.2f proxy_mJ_per_1M=%.2f rss_kb=%ld digest=",
           (unsigned long long)nsteps, (unsigned long long)us,
           (unsigned long long)((total_macs * 1000000ULL) / us),
           ms_per_1m, mj_per_1m, rss);
    for (int i = 0; i < 32; i++) printf("%02x", dig[i]);
    printf("\n");
    return 0;
}
