// SPDX-License-Identifier: Apache-2.0
// Exact bit-for-bit reference implementation of omega-turbo 300x64 int32 + SHA-256 workload in Node.js
import crypto from "node:crypto";
import fs from "node:fs";

const TB_ROWS = 300;
const TB_COLS = 64;
const TB_ELEMS = TB_ROWS * TB_COLS;
const TB_DELTA = 3;
const nsteps = Number(process.argv[2] ?? 2000);

const MASK64 = (1n << 64n) - 1n;
const A = 6364136223846793005n;
const C = 1442695040888963407n;

const tb_w = new Int32Array(TB_COLS);
const tb_x = new Int32Array(TB_ELEMS);
const tb_scores = new Int32Array(TB_ROWS);
const sh_buf = Buffer.allocUnsafe(TB_ROWS * 4);

let s = 0x9e3779b97f4a7c15n;
for (let c = 0; c < TB_COLS; c++) {
  s = (s * A + C) & MASK64;
  tb_w[c] = Number((s >> 33n) & 127n) - 63;
}
for (let i = 0; i < TB_ELEMS; i++) {
  s = (s * A + C) & MASK64;
  tb_x[i] = Number((s >> 33n) & 255n) - 127;
}

let dig = "";
const t0 = process.hrtime.bigint();
for (let step = 0; step < nsteps; step++) {
  const base_r = (step * TB_DELTA) % TB_ROWS;
  for (let k = 0; k < TB_DELTA; k++) {
    const r = (base_r + k) % TB_ROWS;
    const row_off = r * TB_COLS;
    const m = 1 + ((step + k * 17) % 13);
    for (let c = 0; c < TB_COLS; c++) {
      let nv = tb_x[row_off + c] + m;
      if (nv > 127) nv -= 255;
      tb_x[row_off + c] = nv;
    }
  }
  for (let r = 0; r < TB_ROWS; r++) {
    const row_off = r * TB_COLS;
    let acc = 0;
    for (let c = 0; c < TB_COLS; c++) {
      acc = (acc + Math.imul(tb_x[row_off + c], tb_w[c])) | 0;
    }
    tb_scores[r] = acc <= 0 ? 0 : (acc >> 8);
  }
  for (let r = 0; r < TB_ROWS; r++) {
    sh_buf.writeInt32LE(tb_scores[r], r * 4);
  }
  dig = crypto.createHash("sha256").update(sh_buf).digest("hex");
}
const t1 = process.hrtime.bigint();

const us = Math.max(1, Number((t1 - t0) / 1000n));
const total_macs = nsteps * TB_ELEMS;
const ms_per_1m = (us / 1000.0) / (total_macs / 1e6);
const mj_per_1m = ms_per_1m * 15.0;
let rss = -1;
try {
  const st = fs.readFileSync("/proc/self/status", "utf8");
  const m = st.match(/VmHWM:\s+(\d+)/);
  if (m) rss = Number(m[1]);
} catch {}
console.log(
  `LANG=NODEJS steps=${nsteps} wall_us=${us} eff_ops_per_sec=${Math.floor((total_macs * 1e6) / us)} active_ms_per_1M=${ms_per_1m.toFixed(2)} proxy_mJ_per_1M=${mj_per_1m.toFixed(2)} rss_kb=${rss} digest=${dig}`
);
