# `omega-turbo` — One-Command Universal Silicon Accelerator & Power-Bill Crusher

**Pure Seeded Omega (`om2`) | Zero CUDA | Zero ROCm | Zero oneAPI | Zero Python | Zero Docker | `108.5 KiB` Static Binary | `136 KiB` Peak RAM**

---

## Plain-English Executive Summary (Why Nobody Else Can Build This)

Every major AI stack today ships **gigabytes of vendor-locked middleware** (CUDA, ROCm, oneAPI, PyTorch, Docker, V8) and spends most of its electricity **dragging frozen model weights back and forth across DRAM wires** on every inference step.

`omega-turbo` is a **single `108.5 KiB` zero-dependency static binary** compiled from one pure seeded-Omega source file (`src/omega_turbo.om`) that delivers **four breakthroughs in one command**:

1. **Live Zero-Weight-RAM Self-Evolving Compiler (`omega-turbo evolve`):** Instead of streaming frozen model weights from RAM on every step, `omega-turbo` partial-evaluates quantized model weights **directly into native machine-code immediates** (`WEIGHT_RAM_BYTES = 0`, pruning zero weights and strength-reducing unit weights), compiles the specialized kernel live via `omc` in **`0.628 ms`** into an **`8,388 B` native binary**, races 4 live execution engines (Baseline RAM, Zero-Weight-RAM PE JIT, 1% Incremental Delta, and `OMEGA-MEMO` deduplication), **catches & quarantines an injected 1-bit mutant** via FIPS 180-4 SHA-256 equivalence checking, and hot-swaps to the verified lowest-energy winner.
2. **One Source -> All 4 GPU Silicon Vendors + 3 CPU Targets:** Emits and spec-validates real bare-metal binary payloads for **NVIDIA** (`SM121_RAW`), **AMD** (`AMDGPU_HSACO` `gfx942` ELF64 `EM_AMDGPU=224` + 64B `KFD_AQL_PACKET`), **Intel** (`XE3_BATCH` `COMPUTE_WALKER 0x72080026`), and **Qualcomm / Universal GPUs** (`SPIRV_VK` `0x07230203` Vulkan 1.3 Compute) — independently cross-validated against `omega-mv`'s validators and GNU `readelf` — while compiling one `.om` source to **`a64linux`**, **`x86linux`**, and **`a64macos`**.
3. **3-Machine Heterogeneous Physical Silicon Proof (100% Bit-Exact SHA-256):** The compiled binary ran on **DGX Spark** (NVIDIA Grace Cortex-X925), **MacBook Air** (Apple Silicon M2 Mach-O), and **Raspberry Pi 5** (Broadcom Cortex-A76 — exact same `111,104 B` ELF unmodified!), plus emulated **`x86_64`**, producing **100% bit-for-bit identical FIPS 180-4 SHA-256 digests** across all machines and OSes.
4. **Grid-Sync Deterministic Watt-Ceiling Brake (`omega-turbo watt-cap`):** Exact 64-bit integer Control Barrier Function (CBF) governor proving **`0` ceiling violations** across **10,000 simulated power-grid swings** including a sudden 50% solar/utility power cliff and a 70% deep drop, backed by a **22-vector CWE/CVE security refusal suite**.

> **100% Hardware Honesty Guarantee:** Physical CPU + read-only topology discovery was measured on **DGX Spark**, **MacBook Air M2**, and **Raspberry Pi 5**. No physical AMD, Intel, or Qualcomm GPU card is attached to those hosts, so every non-attached vendor payload is explicitly stamped **`EMITTED_AND_VALIDATED_OFFLINE (BLOCKED_HARDWARE: attach target card to qualify silicon)`**, synthetic `--root` topology fixtures are stamped **`SYNTHETIC_ROOT_PROBE (NEVER PHYSICAL_HARDWARE)`**, `x86_64` execution is stamped **`EMULATED (qemu-x86_64)`**, and where a host lacks `hwmon` power rails (`POWER_SENSOR=UNAVAILABLE`), energy ratios are explicitly labeled as **active-time proxies** (never faked watt-meters).

---

## Verified Benchmark Results (DGX Spark Grace Cortex-X925, `CPU 5`, `N = 2000` Steps)

Workload: **`38,400,000` int32 tensor MACs (`300×64` × `2000` steps) + ReLU + `2,000` FIPS 180-4 SHA-256 attestations**. Every implementation below produced the exact same digest: `e843e16f3f4c750e7b0d2b3fb7088cbc1d149185dc0fcfc2b73a13e3db228970`.

| Engine | Wall Time | Peak RAM (`VmHWM`) | Active `ms` / 1M MACs | 15W Proxy `mJ` / 1M MACs* | Speedup vs Python 3 | Speedup vs Node.js | Speedup vs C (`-O3`) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Python 3.12** (`bench/ref_py.py`) | `3,678.4 ms` | `14,752 KiB` | `95.79 ms` | `1,436.87 mJ` | `1.0×` | — | — |
| **Node.js v24** (`bench/ref_node.mjs`) | `42.68 ms` | `57,936 KiB` | `1.11 ms` | `16.67 mJ` | `86.2×` | `1.0×` | — |
| **Omega Full** (Stage 1, RAM weights) | `44.66 ms` | **`136 KiB`** | `1.16 ms` | `17.44 mJ` | **`82.4×`** | `0.96×` (**`426×` less RAM**) | `0.20×` (**`9.9×` less RAM**) |
| **Omega Zero-Weight-RAM PE JIT** (`0 B` weight RAM, `0.628 ms` live compile) | **`32.23 ms`** | **`~136 KiB`** | **`0.84 ms`** | **`12.59 mJ`** | **`114.1×`** | **`1.32×` faster** | `0.28×` |
| **C (`gcc -O3`)** (`bench/ref_c.c`) | `8.90 ms` | `1,352 KiB` | `0.23 ms` | `3.48 mJ` | `413.4×` | `4.80×` | `1.00×` |
| **Omega 1% Delta Engine** (Stage 2) | **`0.681 ms`** | **`136 KiB`** | **`0.018 ms`** | **`0.26 mJ`** | **`5,401×`** | **`62.7×`** | **`13.07×` faster** |
| **Omega `OMEGA-MEMO`** (Stage 3, `99.2%` hits) | **`0.387 ms`** | **`136 KiB`** | **`0.010 ms`** | **`0.15 mJ`** | **`9,505×`** | **`110.3×`** | **`22.99×` faster** |

*\*`ENERGY_MODEL=ACTIVE_TIME_PROXY_15W_NO_WALL_METER` (`active_cpu_s × 15 W` proxy because Spark exposes thermal sensors `53.0 °C` but no hwmon power rail).*

### 3-Machine Physical Silicon Bit-Exact Mesh (`power-bench 2000` + `watt-cap 65000` + `verify`)

| Physical Machine | Chip / OS | `verify` | Full / 1% Delta / Memo | `power-bench` SHA-256 | `watt-cap` SHA-256 |
|---|---|---|---|---|---|
| **DGX Spark** (`CPU 5`) | NVIDIA Grace Cortex-X925 / Linux aarch64 | `16/16 PASS` | `44.66` / `0.681` / `0.387 ms` | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) |
| **MacBook Air** | Apple Silicon M2 / macOS arm64 Mach-O | `16/16 PASS` | `66.57` / `0.967` / `0.569 ms` | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) |
| **Raspberry Pi 5 (`hub`)** | Broadcom Cortex-A76 / Linux aarch64 (same ELF!) | `16/16 PASS` | `152.35` / `2.133` / `1.311 ms` | `e843e16f...228970` | `b48bc41d...574c3d` (`0` viols) |

---

## Quick Start (One-Command Install & Run)

### 1. Zero-Sudo Build & Install (`~/.local/bin/omega-turbo`)

```sh
sh ./install.sh
```

Or specify a pinned seeded `omc` compiler explicitly:

```sh
OMC=/path/to/seed/out/omc PREFIX="$HOME/.local" sh ./install.sh
```

### 2. Run Any Command

```sh
omega-turbo                         # Default: auto-discover silicon, sensors, routes & validate all 4 vendors + AQL
omega-turbo auto --root /path/fix   # Synthetic topology fixture probe (explicitly labeled SYNTHETIC_ROOT_PROBE)
omega-turbo evolve 2000             # Live Zero-Weight-RAM self-evolving compiler race (A/B/C/D + Mutant E quarantine)
omega-turbo power-bench 2000        # 3-stage efficiency benchmark (Full / 1% Delta / OMEGA-MEMO)
omega-turbo watt-cap 65000          # Deterministic integer CBF Watt-Brake across 10,000 grid swings (65 W cap)
omega-turbo verify                  # 16-vector positive, negative & CWE security self-check
omega-turbo emit spirv > vadd.spv   # Emit raw spec-valid payload (sm121 | hsaco | aql | xe3 | spirv | pe)
```

### 3. Cross-Compile From One Source (`a64linux` & `x86linux`)

```sh
# Linux AArch64 static ELF (111 KiB)
omc < src/omega_turbo.om > bin/omega-turbo && chmod +x bin/omega-turbo

# Linux x86-64 static ELF (847 KiB) — exact same .om source!
{ printf 'target x86linux\n'; cat src/omega_turbo.om; } | omc > bin/omega-turbo-x86_64 && chmod +x bin/omega-turbo-x86_64
```

### 4. Reproduce the Full Benchmark & Security Harness

```sh
CPU=5 STEPS=2000 ./bench/bench_turbo.sh
```

---

## Receipts & Verification Artifacts

- **[docs/evidence/BENCHMARK-RECEIPT.md](docs/evidence/BENCHMARK-RECEIPT.md)** — Full 3-machine mesh proof, live `evolve` Zero-Weight-RAM JIT race, head-to-head vs C/Node/Python, independent `omega-mv` validator & `readelf` cross-checks, and honest hardware caveats.
- **[docs/evidence/CWE-CVE-SECURITY-RECEIPT.md](docs/evidence/CWE-CVE-SECURITY-RECEIPT.md)** — 22-vector MITRE CWE/CVE defensive refusal matrix (CWE-22, CWE-190, CWE-195, CWE-20, CWE-125, CWE-345, CWE-400) plus 3 real bugs caught and fixed during physical-hardware QA.
- **[docs/evidence/SHA256SUMS.txt](docs/evidence/SHA256SUMS.txt)** — Verified SHA-256 checksums of all tracked source, benchmark, installer, and raw hardware evidence files (`shasum -a 256 -c docs/evidence/SHA256SUMS.txt`).
- Raw machine logs: `docs/evidence/spark-bench-raw.txt`, `docs/evidence/macbook-m2-raw.txt`, `docs/evidence/pi5-hub-raw.txt`.

## License

Apache License 2.0 — see [LICENSE](LICENSE).
