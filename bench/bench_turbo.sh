#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# bench/bench_turbo.sh: Full reproducible multi-arch, 4-vendor, Zero-Weight-RAM evolve,
# CWE security refusal, and head-to-head Omega vs C/Node/Python benchmark on Spark CPU 5.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OMC="${OMC:-$HOME/canon/omega-mv/seed/out/omc}"
CPU="${CPU:-5}"
STEPS="${STEPS:-2000}"
RUN_PIN="taskset -c ${CPU}"

if ! command -v taskset >/dev/null 2>&1; then
  RUN_PIN=""
fi

mkdir -p "$ROOT_DIR/bin" "$ROOT_DIR/docs/evidence"

echo "========================================================================"
echo "OMEGA-TURBO FULL BENCHMARK & VERIFICATION HARNESS"
echo "Host: $(uname -a)"
echo "Pinned CPU: ${CPU} | Steps N=${STEPS}"
echo "Compiler: ${OMC}"
echo "Compiler SHA-256: $(sha256sum "$OMC" | awk '{print $1}')"
echo "========================================================================"

echo ""
echo "=== [1] REPRODUCIBLE MULTI-ARCH BUILD (a64linux + x86linux FROM ONE .om) ==="
$RUN_PIN "$OMC" < "$ROOT_DIR/src/omega_turbo.om" > "$ROOT_DIR/bin/omega-turbo.tmp1"
$RUN_PIN "$OMC" < "$ROOT_DIR/src/omega_turbo.om" > "$ROOT_DIR/bin/omega-turbo.tmp2"
cmp -s "$ROOT_DIR/bin/omega-turbo.tmp1" "$ROOT_DIR/bin/omega-turbo.tmp2"
chmod +x "$ROOT_DIR/bin/omega-turbo.tmp1"
mv -f "$ROOT_DIR/bin/omega-turbo.tmp1" "$ROOT_DIR/bin/omega-turbo"
rm -f "$ROOT_DIR/bin/omega-turbo.tmp2"

{ printf 'target x86linux\n'; cat "$ROOT_DIR/src/omega_turbo.om"; } | $RUN_PIN "$OMC" > "$ROOT_DIR/bin/omega-turbo-x86_64.tmp1"
{ printf 'target x86linux\n'; cat "$ROOT_DIR/src/omega_turbo.om"; } | $RUN_PIN "$OMC" > "$ROOT_DIR/bin/omega-turbo-x86_64.tmp2"
cmp -s "$ROOT_DIR/bin/omega-turbo-x86_64.tmp1" "$ROOT_DIR/bin/omega-turbo-x86_64.tmp2"
chmod +x "$ROOT_DIR/bin/omega-turbo-x86_64.tmp1"
mv -f "$ROOT_DIR/bin/omega-turbo-x86_64.tmp1" "$ROOT_DIR/bin/omega-turbo-x86_64"
rm -f "$ROOT_DIR/bin/omega-turbo-x86_64.tmp2"

echo "REPRODUCIBLE_BUILD_A64LINUX=BIT_EXACT_MATCH bytes=$(stat -c%s "$ROOT_DIR/bin/omega-turbo") sha256=$(sha256sum "$ROOT_DIR/bin/omega-turbo" | awk '{print $1}')"
echo "REPRODUCIBLE_BUILD_X86LINUX=BIT_EXACT_MATCH bytes=$(stat -c%s "$ROOT_DIR/bin/omega-turbo-x86_64") sha256=$(sha256sum "$ROOT_DIR/bin/omega-turbo-x86_64" | awk '{print $1}')"
file "$ROOT_DIR/bin/omega-turbo" "$ROOT_DIR/bin/omega-turbo-x86_64"
readelf -h "$ROOT_DIR/bin/omega-turbo-x86_64" | grep -E "Class:|Data:|Type:|Machine:|Entry point"

echo ""
echo "=== [2] LIVE HOST DISCOVERY (READ-ONLY /sys + stat; NO GPU OPENED) ==="
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" auto

echo ""
echo "=== [3] SYNTHETIC --root FIXTURES (AMD MI300X, Intel Xe3, Qualcomm Adreno) ==="
TMPFIX="$(mktemp -d /tmp/ot-fix-XXXXXX)"
trap 'rm -rf "$TMPFIX"' EXIT

# Fixture A: AMD MI300X (gfx942, 0x1002:0x74a1, /dev/kfd, hwmon power 325W)
mkdir -p "$TMPFIX/amd/sys/bus/pci/devices/0000:c1:00.0" "$TMPFIX/amd/dev" "$TMPFIX/amd/sys/class/hwmon/hwmon0" "$TMPFIX/amd/proc"
printf '0x038000\n' > "$TMPFIX/amd/sys/bus/pci/devices/0000:c1:00.0/class"
printf '0x1002\n'   > "$TMPFIX/amd/sys/bus/pci/devices/0000:c1:00.0/vendor"
printf '0x74a1\n'   > "$TMPFIX/amd/sys/bus/pci/devices/0000:c1:00.0/device"
: > "$TMPFIX/amd/dev/kfd"
printf '62000\n'     > "$TMPFIX/amd/sys/class/hwmon/hwmon0/temp1_input"
printf '325000000\n' > "$TMPFIX/amd/sys/class/hwmon/hwmon0/power1_input"
printf 'vendor_id : AuthenticAMD\nflags : lm avx2 avx512f\n' > "$TMPFIX/amd/proc/cpuinfo"
echo "--- SYNTHETIC_ROOT_PROBE: AMD MI300X ---"
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" auto --root "$TMPFIX/amd" | grep -E "PROBE_MODE|HONESTY_NOTICE|HOST_CPU|PCI_AMD|DEV /dev/kfd|THERMAL_SENSORS|POWER_SENSOR|ACTIVE_ROUTE|AMDGPU_HSACO|KFD_AQL"

# Fixture B: Intel Xe3 Panther Lake (0x8086:0xb080, /dev/dri/renderD128)
mkdir -p "$TMPFIX/intel/sys/bus/pci/devices/0000:00:02.0" "$TMPFIX/intel/dev/dri" "$TMPFIX/intel/sys/class/hwmon/hwmon0" "$TMPFIX/intel/proc"
printf '0x030000\n' > "$TMPFIX/intel/sys/bus/pci/devices/0000:00:02.0/class"
printf '0x8086\n'   > "$TMPFIX/intel/sys/bus/pci/devices/0000:00:02.0/vendor"
printf '0xb080\n'   > "$TMPFIX/intel/sys/bus/pci/devices/0000:00:02.0/device"
: > "$TMPFIX/intel/dev/dri/renderD128"
printf '48500\n'    > "$TMPFIX/intel/sys/class/hwmon/hwmon0/temp1_input"
printf '28000000\n' > "$TMPFIX/intel/sys/class/hwmon/hwmon0/power1_average"
printf 'vendor_id : GenuineIntel\nflags : lm avx2\n' > "$TMPFIX/intel/proc/cpuinfo"
echo "--- SYNTHETIC_ROOT_PROBE: INTEL XE3 PANTHER LAKE ---"
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" auto --root "$TMPFIX/intel" | grep -E "PROBE_MODE|HONESTY_NOTICE|HOST_CPU|PCI_INTEL|DEV /dev/dri|THERMAL_SENSORS|POWER_SENSOR|ACTIVE_ROUTE|XE3_BATCH"

# Fixture C: Qualcomm Snapdragon / Adreno (0x17cb:0x0100, /dev/kgsl-3d0)
mkdir -p "$TMPFIX/qcom/sys/bus/pci/devices/0000:01:00.0" "$TMPFIX/qcom/dev" "$TMPFIX/qcom/sys/class/hwmon/hwmon0" "$TMPFIX/qcom/proc"
printf '0x030200\n' > "$TMPFIX/qcom/sys/bus/pci/devices/0000:01:00.0/class"
printf '0x17cb\n'   > "$TMPFIX/qcom/sys/bus/pci/devices/0000:01:00.0/vendor"
printf '0x0100\n'   > "$TMPFIX/qcom/sys/bus/pci/devices/0000:01:00.0/device"
: > "$TMPFIX/qcom/dev/kgsl-3d0"
printf '41000\n'   > "$TMPFIX/qcom/sys/class/hwmon/hwmon0/temp1_input"
printf '8500000\n' > "$TMPFIX/qcom/sys/class/hwmon/hwmon0/power1_input"
printf 'CPU implementer : 0x51\nHardware : Qualcomm Oryon\n' > "$TMPFIX/qcom/proc/cpuinfo"
echo "--- SYNTHETIC_ROOT_PROBE: QUALCOMM SNAPDRAGON/ADRENO ---"
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" auto --root "$TMPFIX/qcom" | grep -E "PROBE_MODE|HONESTY_NOTICE|HOST_CPU|PCI_QUALCOMM|DEV /dev/kgsl|THERMAL_SENSORS|POWER_SENSOR|ACTIVE_ROUTE|SPIRV_VK"

echo ""
echo "=== [4] LIVE ZERO-WEIGHT-RAM SELF-EVOLVING COMPILER RACE (evolve ${STEPS}) ==="
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" evolve "$STEPS" --omc "$OMC"

echo ""
echo "=== [5] 3-STAGE OMEGA POWER-BENCH (${STEPS} STEPS) ==="
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" power-bench "$STEPS"

echo ""
echo "=== [6] HEAD-TO-HEAD BENCHMARK: OMEGA vs C (gcc -O3) vs NODE.JS vs PYTHON 3 ==="
$RUN_PIN gcc -O3 -o "$TMPFIX/ref_c" "$ROOT_DIR/bench/ref_c.c"
echo "C_GCC_O3_BIN_BYTES=$(stat -c%s "$TMPFIX/ref_c")"
$RUN_PIN "$TMPFIX/ref_c" "$STEPS"
$RUN_PIN node "$ROOT_DIR/bench/ref_node.mjs" "$STEPS"
$RUN_PIN python3 "$ROOT_DIR/bench/ref_py.py" "$STEPS"

echo ""
echo "=== [7] WATT-CAP CBF GOVERNOR (10,000 GRID SWINGS) ==="
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" watt-cap 65000

echo ""
echo "=== [8] 16-VECTOR BUILT-IN VERIFY + LIVE CLI CWE REFUSAL BATTERY ==="
$RUN_PIN "$ROOT_DIR/bin/omega-turbo" verify
for case_line in \
  "CWE22_TRAV1|auto|--root|../../etc/shadow" \
  "CWE22_TRAV2|auto|--root|/tmp/../etc" \
  "CWE190_ZERO|watt-cap|0" \
  "CWE190_OVF|watt-cap|999999999999" \
  "CWE190_NEG|watt-cap|-500" \
  "CWE400_DOS|power-bench|99999999"; do
  IFS='|' read -r tag a1 a2 a3 <<< "$case_line"
  set +e
  if [ -n "${a3:-}" ]; then
    out="$($RUN_PIN "$ROOT_DIR/bin/omega-turbo" "$a1" "$a2" "$a3" 2>&1)"
    rc=$?
  else
    out="$($RUN_PIN "$ROOT_DIR/bin/omega-turbo" "$a1" "$a2" 2>&1)"
    rc=$?
  fi
  set -e
  if [ "$rc" -ne 2 ]; then
    echo "FAIL ${tag}: expected exit 2, got ${rc}"
    exit 1
  fi
  echo "CLI_REFUSE_PASS ${tag} exit=${rc} msg=${out}"
done

if command -v qemu-x86_64 >/dev/null 2>&1; then
  echo ""
  echo "=== [9] X86_64 CROSS-ARCH BINARY CHECK (EMULATED via qemu-x86_64) ==="
  $RUN_PIN qemu-x86_64 "$ROOT_DIR/bin/omega-turbo-x86_64" verify | tail -n 2
  $RUN_PIN qemu-x86_64 "$ROOT_DIR/bin/omega-turbo-x86_64" watt-cap 65000 | grep -E "RESULT|TRACE_SHA256"
  $RUN_PIN qemu-x86_64 "$ROOT_DIR/bin/omega-turbo-x86_64" power-bench "$STEPS" | grep -E "digest=|PARITY_CHECK"
fi

echo ""
echo "BENCH_TURBO_ALL_PASS=YES"
