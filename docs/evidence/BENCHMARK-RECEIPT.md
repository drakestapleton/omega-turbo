# Omega-Turbo — Benchmark, Multi-Silicon & 3-Machine Bit-Exact Mesh Receipt

- **Date:** 2026-11-26 (UTC: 2026-11-27)
- **Repository:** `omega-turbo` (Apache-2.0, pure seeded Omega `om2`)
- **Primary Source:** `src/omega_turbo.om` (single self-contained file for `a64linux` and `x86linux`; Darwin probe overlay `src/os_probe_macos.om` for `a64macos`)
- **Pinned Linux Compiler (`omc`):** Spark `~/canon/omega-mv/seed/out/omc` (`sha256: 28fca13d44054e26f78c33d1753fd5c005d08e9144d95985c90bd75b60885072`)
- **macOS Compiler (`omc-macos`):** `~/.local/bin/omc` (`sha256: 68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c`, `target a64macos` + ad-hoc `codesign -s - -f`)
- **Hardware Isolation Discipline:** DGX Spark pinned strictly to **X925 CPU `5`** (`taskset -c 5`); CPUs `6` and `10` untouched; `/dev/nvidia*` and `/dev/aien-gpu` **NEVER opened** (read-only `/sys` + `stat` discovery only). Raspberry Pi 5 (`hub`) ran a ~1 s non-network CPU-only pass with zero bound ports and temporary binary removed immediately after.

---

## 1. Reproducible Multi-Architecture Compilation (One `.om` -> Three Targets)

| Target | Host Built On | Binary Size | Reproducible (2× Build) | SHA-256 | Evidence Class |
|---|---|---:|---|---|---|
| **`a64linux`** (static ELF64) | DGX Spark (`CPU 5`) | `111,104 B` (`108.5 KiB`) | **BIT-EXACT MATCH** | `fa314247f4be32d8369142cfccdddd31e87f68b57420c678aae41b55092d88d2` | `MEASURED_PHYSICAL_HARDWARE` (DGX Spark X925 + Raspberry Pi 5 A76) |
| **`x86linux`** (static ELF64) | DGX Spark (`CPU 5`, same `src/omega_turbo.om`) | `847,526 B` (`827.7 KiB`) | **BIT-EXACT MATCH** | `e9d5630d2d571e8f2f094e28ea6771650827667a8a64e91eea82008f1b783f64` | `EMULATED (qemu-x86_64)` + `readelf` ELF64 x86-64 verified; **NOT physical x86 silicon** |
| **`a64macos`** (Mach-O arm64) | MacBook Air M2 (`install.sh`) | `133,200 B` (`130.1 KiB`) | Native build + ad-hoc sign | `411dd42ad0ddbf3322ba26ac2f010108ceed6cc5f3bfe213d70b6bc0d2c24467` | `MEASURED_PHYSICAL_HARDWARE` (Apple Silicon M2) |

---

## 2. Live 3-Machine Heterogeneous Bit-Exact Mesh Proof (Physical Hardware + Emulated x86-64)

Every physical machine below executed the identical `300×64` int32 tensor scoring + ReLU + FIPS 180-4 SHA-256 workload (`N = 2000` steps, `38,400,000` MACs), the `10,000`-tick integer CBF Watt-Cap governor (`budget_mw = 65000`), all 5 vendor artifact emitters, and the 16-vector security/validator suite:

| Machine / Silicon | OS & Arch | Binary | `verify` | `power-bench 2000` Full / 1% Delta / Memo | `power-bench` SHA-256 | `watt-cap 65000` Trace SHA-256 | Peak RSS (`VmHWM`) | Evidence Class |
|---|---|---|---|---|---|---|---|---|
| **DGX Spark** (NVIDIA Grace Cortex-X925, `CPU 5`) | Linux `7.0.0-1019-nvidia` aarch64 | `111,104 B` ELF (`fa314247...`) | `16/16 PASS` | `44.66 ms` / `0.681 ms` (`65.6×`) / `0.387 ms` (`115.4×`) | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) | **`136 KiB`** | `MEASURED_ON_THIS_HOST` |
| **MacBook Air** (Apple Silicon M2) | macOS `Darwin 25.6.0` arm64 | `133,200 B` Mach-O (`411dd42a...`) | `16/16 PASS` | `66.57 ms` / `0.967 ms` (`68.8×`) / `0.569 ms` (`117.0×`) | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) | N/A (no `/proc`) | `MEASURED_ON_THIS_HOST` |
| **Raspberry Pi 5 (`hub`)** (Broadcom Cortex-A76) | Linux `7.0.0-1023-raspi` aarch64 | **Exact same `111,104 B` ELF** (`fa314247...`) | `16/16 PASS` | `152.35 ms` / `2.133 ms` (`71.4×`) / `1.311 ms` (`116.2×`) | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) | **`136 KiB`** | `MEASURED_ON_THIS_HOST` |
| **`x86linux` Cross-Build** (`qemu-x86_64`) | Linux x86-64 static ELF | `847,526 B` ELF (`e9d5630d...`) | `16/16 PASS` | Bit-exact Stage 1 == Stage 2 | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) | N/A | `EMULATED (qemu-x86_64)` |

- **Authoritative `power-bench 2000` FIPS 180-4 SHA-256 (all 3 physical chips + C + Node + Python + emulated x86_64):**
  `e843e16f3f4c750e7b0d2b3fb7088cbc1d149185dc0fcfc2b73a13e3db228970`
- **Authoritative `watt-cap 65000` 10,000-Tick CBF Trace SHA-256 (all 3 physical chips + emulated x86_64):**
  `b48bc41d4cdf971cbd3bc507c1480465b83f4dafb02cc05b4461c5c282574c3d` (`CEILING_VIOLATIONS=0`, `MAX_DRAW_MW=65000`, `MIN_EFF_CAP_MW=19500`, `CLAMPS_APPLIED=6338`, `WORK_UNITS=5653530`)

Raw transcripts are preserved verbatim in:
- `docs/evidence/spark-bench-raw.txt`
- `docs/evidence/macbook-m2-raw.txt`
- `docs/evidence/pi5-hub-raw.txt`

---

## 3. Breakthrough #1: Live Zero-Weight-RAM Self-Evolving Compiler Race (`omega-turbo evolve 2000`)

Measured live on **DGX Spark X925 CPU `5`** (`taskset -c 5 ./bin/omega-turbo evolve 2000 --omc ~/canon/omega-mv/seed/out/omc`):

- **Partial Evaluator Output:** `7,371 B` generated pure-Omega `.om` source (`weights_pruned_zero=1`, `strength_reduced=1`, `baked_immediates=62`, **`WEIGHT_RAM_BYTES=0`** — zero weight array in `.bss`/`.data`)
- **Live Native Compilation Latency (`fork` + `execprog` -> `omc`):** **`0.628 ms` (`628 µs`)** -> **`8,388 B` native AArch64 static ELF**

| Candidate | Execution Strategy | Weight RAM | Live Compile | Wall Time (`µs`) | Speedup vs RAM Baseline | SHA-256 Equivalence | Decision |
|---|---|---:|---:|---:|---:|---|---|
| **A** | Baseline Generic RAM-Weight Loop | `256 B` | AOT | `44,758 µs` | `1.00×` | `BIT_EXACT` (`e843e16f...`) | Reference |
| **B** | **Zero-Weight-RAM PE JIT (weights baked into native machine code)** | **`0 B`** | **`628 µs`** | **`32,231 µs`** | **`1.38×`** (cold full compute!) | **`BIT_EXACT`** (`e843e16f...`) | **HOT-SWAP WINNER (COLD)** |
| **C** | **1% Incremental Delta Engine (`3/300` dirty rows/step)** | `256 B` | AOT | **`683 µs`** | **`65.53×`** | **`BIT_EXACT`** (`e843e16f...`) | **HOT-SWAP WINNER (STREAMING)** |
| **D** | **`OMEGA-MEMO` Content-Addressed Dedup (`1,984/2,000` hits)** | `256 B` | AOT | **`384 µs`** | **`116.55×`** | **`BIT_EXACT`** (`e843e16f...`) | **HOT-SWAP WINNER (DEDUP)** |
| **E (Neg)** | **Injected 1-Bit Weight Mutant (`W[0] + 1` baked into JIT)** | `0 B` | Live | `32,186 µs` | — | **MISMATCH** (`25623fee...`) | **QUARANTINED & REJECTED** |

- **Apple Silicon M2 Zero-Weight-RAM PE JIT Cross-Check (`omega-turbo emit pe` -> `omc target a64macos` -> `codesign` -> run):**
  - Compiled in `26.24 ms` to a `51,152 B` arm64 Mach-O (`WEIGHT_RAM_BYTES=0`), ran in **`57,915 µs`** (beating baseline MacBook Full `66,573 µs` by **`1.15×`**) and emitted **BIT-EXACT** `e843e16f3f4c750e7b0d2b3fb7088cbc1d149185dc0fcfc2b73a13e3db228970`.

---

## 4. Head-to-Head Speed, Memory & Active-Energy-Ratio Benchmark (Spark X925 CPU `5`)

Workload: **`N = 2000` steps × `300×64` int32 scoring + ReLU + FIPS 180-4 SHA-256 = `38,400,000` MACs + `2,000` SHA-256 hashes**.
All implementations produced the **exact same SHA-256 digest** `e843e16f3f4c750e7b0d2b3fb7088cbc1d149185dc0fcfc2b73a13e3db228970`.

> **Power Measurement Honesty Note:** Live DGX Spark exposes 3 hwmon thermal sensors (`max_temp=53.0 °C`), but exposes **no** `hwmon power*_input` or `/sys/class/powercap` RAPL rail (`POWER_SENSOR=UNAVAILABLE`, never faked). The `Proxy mJ / 1M MACs` column below is strictly labeled **`ACTIVE_TIME_PROXY_15W_NO_WALL_METER`** (`active_cpu_seconds × 15 W` single-core reference proxy), proportional to measured active CPU time.

| Implementation | Binary / Runtime | Wall Time (`µs`) | Effective MACs/s | Peak RSS (`VmHWM`) | Active `ms` / 1M MACs | 15W Proxy `mJ` / 1M MACs | vs Python 3 | vs Node.js | vs C (`-O3`) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **Python 3.12** (`bench/ref_py.py`) | Interpreted + `hashlib` | `3,678,383 µs` | `10.44 M/s` | `14,752 KiB` | `95.79 ms` | `1,436.87 mJ` | `1.00×` | — | — |
| **Node.js v24** (`bench/ref_node.mjs`) | V8 JIT + `node:crypto` | `42,676 µs` | `899.8 M/s` | `57,936 KiB` | `1.11 ms` | `16.67 mJ` | `86.2×` | `1.00×` | — |
| **Omega Full** (Stage 1, RAM weights) | `111,104 B` static ELF | `44,661 µs` | `859.8 M/s` | **`136 KiB`** | `1.16 ms` | `17.44 mJ` | **`82.4×`** | `0.96×` (**`426×` less RAM**) | `0.20×` (**`9.9×` less RAM**) |
| **Omega Zero-Weight-RAM PE JIT** (Cand. B) | **`8,388 B` live JIT ELF** (`0 B` weight RAM) | **`32,231 µs`** | **`1.19 B/s`** | **`~136 KiB`** | **`0.84 ms`** | **`12.59 mJ`** | **`114.1×`** | **`1.32×` faster** | `0.28×` |
| **C (`gcc -O3`)** (`bench/ref_c.c`) | `70,960 B` dyn ELF + glibc | `8,898 µs` | `4.32 B/s` | `1,352 KiB` | `0.23 ms` | `3.48 mJ` | `413.4×` | `4.80×` | `1.00×` |
| **Omega 1% Delta Engine** (Stage 2) | `111,104 B` static ELF | **`681 µs`** | **`56.39 B/s`** | **`136 KiB`** | **`0.018 ms`** | **`0.26 mJ`** | **`5,401×`** | **`62.7×`** | **`13.07×` faster** |
| **Omega `OMEGA-MEMO`** (Stage 3, `99.2%` hits) | `111,104 B` static ELF | **`387 µs`** | **`99.22 B/s`** | **`136 KiB`** | **`0.010 ms`** | **`0.15 mJ`** | **`9,505×`** | **`110.3×`** | **`22.99×` faster** |

> **Honest Caveat on C (`gcc -O3`) vs Omega Full / PE JIT:** On brute-force cold full-pass recomputation (where every step recomputes all 300 unchanged rows from scratch), `gcc -O3` auto-vectorizes the inner int32 dot product into AArch64 NEON SIMD (`8.90 ms`), beating scalar seeded-Omega Full (`44.66 ms`) and scalar Zero-Weight-RAM PE JIT (`32.23 ms`). Where `omega-turbo` wins decisively is: (1) **`9.9×–426×` lower peak RAM** (`136 KiB` static ELF, zero glibc/V8/Python), (2) **Zero-Weight-RAM live machine-code specialization** (`0.63 ms` compile, `1.38×` faster than baseline Omega, beating Node.js V8 JIT), and (3) **incremental 1% Delta (`13.1×` faster than C `-O3`) & content-addressed `OMEGA-MEMO` (`23.0×` faster than C `-O3`)** with bit-exact SHA-256 verification.

---

## 5. 4-Vendor Bare-Metal Binary Emission & Independent Validator Cross-Checks

All 5 emitted bare-metal payloads were validated BOTH internally (`omega-turbo auto` / `verify`) AND independently against `~/canon/omega-mv/gpu/` pure-Omega validators and GNU `readelf`:

| # | Vendor | Artifact Format | Size | SHA-256 (Bit-Identical Across All 3 Physical Chips) | Independent External Cross-Check | Hardware Status |
|---|---|---|---:|---|---|---|
| 1 | **NVIDIA** | `SM121_RAW` (4× 16B Blackwell insns + `EXIT 0x94d`) | `64 B` | `2c69a31b601d6ca8fc57548c66eacff0ced4a68b5e6666e1f565bf48bb38cdd9` | `gpu/targets.om load SM121_RAW` -> **`LOAD ACCEPT bytes=64`** | `PCI_DETECTED_ON_HOST` on Spark (`0x10de:0x2e12` + `/dev/aien-gpu`); **GPU not opened during `auto`** (`EMITTED_AND_VALIDATED_OFFLINE`) |
| 2 | **AMD** | `AMDGPU_HSACO` (`gfx942` ELF64 `EM_AMDGPU=224`, `OSABI=64`, ABI v5, `PT_NOTE` `AMDGPU` MsgPack) | `600 B` | `e758238639b96d9a6225df822b522fda796ced8608fdb5b0c31cac5a8224c2f3` | `gpu/targets.om load AMDGPU_HSACO ... gfx942` -> **`LOAD ACCEPT mach=0x4c abi=3 kernels=1`** + `readelf -h -l` verified | **`EMITTED_AND_VALIDATED_OFFLINE (BLOCKED_HARDWARE: attach AMD card)`** |
| 3 | **AMD** | `KFD_AQL_PACKET` (64B HSA `hsa_kernel_dispatch_packet_t`, `header=0x1402`, 1D grid 1024/wg 64) | `64 B` | `dd8f2a97cbe0904613329fe8f62cfa16411980d7ee0787efcd4519d68477b723` | Matches `gpu/amd/kfd/aql.om` layout & HSA spec + built-in positive/negative validator | **`EMITTED_AND_VALIDATED_OFFLINE (BLOCKED_HARDWARE: attach AMD card)`** |
| 4 | **Intel** | `XE3_BATCH` (`PIPELINE_SELECT`, `SBA`, `SCM`, `CFE`, `COMPUTE_WALKER 0x72080026`, `PIPE_CONTROL`, `MI_BATCH_BUFFER_END`) | `320 B` | `047d5d89c314165bfe210bf30cf5ad20110f3cafcdf30bfe3c3b47a325147409` | `gpu/intel/xe/batch.om check` -> **`XE3_BATCH_OM=PASS`** | **`EMITTED_AND_VALIDATED_OFFLINE (BLOCKED_HARDWARE: attach Intel Xe card)`** |
| 5 | **Qualcomm / Universal** | `SPIRV_VK` (`0x07230203`, Vulkan 1.3 `GLCompute`, entry `vadd`, 193 words, 50 insns) | `772 B` | `966bb21c137328bb5ec80004903a0c5b3779900919278787ecdd9122f5038ccd` | `gpu/targets.om load SPIRV_VK ... vadd` -> **`LOAD ACCEPT`** AND `gpu/spirv/val.om --target-env vulkan1.1` -> **`SPIRV_VAL_OM=PASS`** | **`EMITTED_AND_VALIDATED_OFFLINE (BLOCKED_HARDWARE: attach Qualcomm/Vulkan GPU)`** |

---

## 6. Synthetic `--root` Multi-Vendor Topology Probes (`SYNTHETIC_ROOT_PROBE` — NEVER Physical Hardware)

Verified via `bench/bench_turbo.sh` section `[3]` on Spark CPU `5`:
- **Synthetic AMD MI300X fixture** (`0x1002:0x74a1`, `/dev/kfd`, `temp=62.0 °C`, `power=325.00 W`): routed to `AMD -> Zero-ROCm Direct-KFD AMDGPU_HSACO + AQL`, stamped `SYNTHETIC_ROOT_PROBE (BLOCKED_HARDWARE: not physical silicon)`.
- **Synthetic Intel Xe3 Panther Lake fixture** (`0x8086:0xb080`, `/dev/dri/renderD128`, `x86_64`, `temp=48.5 °C`, `power=28.00 W`): routed to `Intel -> Zero-oneAPI Direct-Xe CCS XE3_BATCH`, stamped `SYNTHETIC_ROOT_PROBE`.
- **Synthetic Qualcomm Snapdragon / Adreno fixture** (`0x17cb:0x0100`, `/dev/kgsl-3d0`, `Qualcomm Oryon`, `temp=41.0 °C`, `power=8.50 W`): routed to `Qualcomm -> Zero-Driver-Bloat SPIRV_VK Vulkan 1.3 + NEON SDOT`, stamped `SYNTHETIC_ROOT_PROBE`.

---

## 7. Installer Verification (External CWD, Zero-Sudo)

- **DGX Spark (`a64linux`):** `PREFIX=/tmp/ot-inst-... OMC=~/canon/omega-mv/seed/out/omc sh ./install.sh` -> built `5dab636c...` / `fa314247...`, verified `16/16_PASS` from `/tmp` CWD, and ran `watt-cap 50000` (`CEILING_VIOLATIONS=0`, `TRACE_SHA256=e4d738800f1cc785197311478e87b2067189cc353a6830556816497edbc7ca6e`).
- **MacBook Air M2 (`a64macos`):** `PREFIX=/tmp/ot-inst-mac-... OMC=~/.local/bin/omc sh ./install.sh` -> built & ad-hoc signed `411dd42a...`, verified `16/16_PASS` from `/tmp` CWD.
