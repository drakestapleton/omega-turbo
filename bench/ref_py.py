#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
# Exact bit-for-bit reference implementation of omega-turbo 300x64 int32 + SHA-256 workload in Python 3
import hashlib
import re
import struct
import sys
import time

TB_ROWS = 300
TB_COLS = 64
TB_ELEMS = TB_ROWS * TB_COLS
TB_DELTA = 3
nsteps = int(sys.argv[1]) if len(sys.argv) > 1 else 2000

MASK64 = (1 << 64) - 1
A = 6364136223846793005
C = 1442695040888963407

s = 0x9e3779b97f4a7c15
tb_w = [0] * TB_COLS
for c in range(TB_COLS):
    s = (s * A + C) & MASK64
    tb_w[c] = ((s >> 33) & 127) - 63

tb_x = [0] * TB_ELEMS
for i in range(TB_ELEMS):
    s = (s * A + C) & MASK64
    tb_x[i] = ((s >> 33) & 255) - 127

tb_scores = [0] * TB_ROWS
pack_scores = struct.Struct(f"<{TB_ROWS}i").pack

dig = ""
t0 = time.monotonic_ns()
for step in range(nsteps):
    base_r = (step * TB_DELTA) % TB_ROWS
    for k in range(TB_DELTA):
        r = (base_r + k) % TB_ROWS
        row_off = r * TB_COLS
        m = 1 + ((step + k * 17) % 13)
        for c in range(TB_COLS):
            nv = tb_x[row_off + c] + m
            if nv > 127:
                nv -= 255
            tb_x[row_off + c] = nv
    for r in range(TB_ROWS):
        row_off = r * TB_COLS
        acc = 0
        for c in range(TB_COLS):
            acc += tb_x[row_off + c] * tb_w[c]
        tb_scores[r] = 0 if acc <= 0 else (acc >> 8)
    dig = hashlib.sha256(pack_scores(*tb_scores)).hexdigest()
t1 = time.monotonic_ns()

us = max(1, (t1 - t0) // 1000)
total_macs = nsteps * TB_ELEMS
ms_per_1m = (us / 1000.0) / (total_macs / 1e6)
mj_per_1m = ms_per_1m * 15.0
rss = -1
try:
    with open("/proc/self/status", "r") as f:
        m = re.search(r"VmHWM:\s+(\d+)", f.read())
        if m:
            rss = int(m.group(1))
except OSError:
    pass

print(
    f"LANG=PYTHON3 steps={nsteps} wall_us={us} eff_ops_per_sec={(total_macs * 1000000) // us} "
    f"active_ms_per_1M={ms_per_1m:.2f} proxy_mJ_per_1M={mj_per_1m:.2f} rss_kb={rss} digest={dig}"
)
