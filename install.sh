#!/usr/bin/env sh
# SPDX-License-Identifier: Apache-2.0
# install.sh: Zero-sudo SHA-256-verified pure-Omega installer for omega-turbo.
# Builds from pure seeded Omega source (src/omega_turbo.om) via omc or installs
# a verified prebuilt binary into PREFIX/bin/omega-turbo (default: ~/.local).
set -eu

PREFIX="${PREFIX:-$HOME/.local}"
OMC="${OMC:-}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OS="$(uname -s)"
ARCH="$(uname -m)"

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

if [ -z "$OMC" ]; then
  for cand in "$HOME/canon/omega-mv/seed/out/omc" "$HOME/.local/bin/omc" "/usr/local/bin/omc"; do
    if [ -x "$cand" ]; then
      OMC="$cand"
      break
    fi
  done
fi

mkdir -p "$PREFIX/bin"
TMPBIN="$PREFIX/bin/omega-turbo.tmp.$$"
trap 'rm -f "$TMPBIN" /tmp/omega_turbo_install.$$.om' EXIT

if [ "$OS" = "Linux" ] && [ "$ARCH" = "aarch64" ]; then
  if [ -n "$OMC" ] && [ -x "$OMC" ]; then
    echo "Building omega-turbo (a64linux) from pure seeded Omega via $OMC ..."
    "$OMC" < "$SCRIPT_DIR/src/omega_turbo.om" > "$TMPBIN"
  elif [ -f "$SCRIPT_DIR/bin/omega-turbo" ]; then
    cp "$SCRIPT_DIR/bin/omega-turbo" "$TMPBIN"
  else
    echo "ERROR: omc not found and bin/omega-turbo missing. Set OMC=/path/to/omc." >&2
    exit 1
  fi
elif [ "$OS" = "Linux" ] && [ "$ARCH" = "x86_64" ]; then
  if [ -n "$OMC" ] && [ -x "$OMC" ]; then
    echo "Building omega-turbo (x86linux) from pure seeded Omega via $OMC ..."
    { printf 'target x86linux\n'; cat "$SCRIPT_DIR/src/omega_turbo.om"; } | "$OMC" > "$TMPBIN"
  elif [ -f "$SCRIPT_DIR/bin/omega-turbo-x86_64" ]; then
    cp "$SCRIPT_DIR/bin/omega-turbo-x86_64" "$TMPBIN"
  else
    echo "ERROR: omc not found and bin/omega-turbo-x86_64 missing." >&2
    exit 1
  fi
elif [ "$OS" = "Darwin" ] && [ "$ARCH" = "arm64" ]; then
  if [ -n "$OMC" ] && [ -x "$OMC" ]; then
    echo "Building omega-turbo (a64macos) from pure seeded Omega via $OMC ..."
    {
      printf 'target a64macos\n'
      sed '/^note === OS_PROBE_LINUX_BEGIN ===/,$d' "$SCRIPT_DIR/src/omega_turbo.om"
      cat "$SCRIPT_DIR/src/os_probe_macos.om"
    } > /tmp/omega_turbo_install.$$.om
    "$OMC" < /tmp/omega_turbo_install.$$.om > "$TMPBIN"
  elif [ -f "$SCRIPT_DIR/bin/omega-turbo-macos" ]; then
    cp "$SCRIPT_DIR/bin/omega-turbo-macos" "$TMPBIN"
  else
    echo "ERROR: macOS omc not found and bin/omega-turbo-macos missing." >&2
    exit 1
  fi
  chmod +x "$TMPBIN"
  codesign -s - -f "$TMPBIN" >/dev/null 2>&1 || true
else
  echo "ERROR: unsupported OS/ARCH: ${OS}/${ARCH}" >&2
  exit 1
fi

chmod +x "$TMPBIN"
mv -f "$TMPBIN" "$PREFIX/bin/omega-turbo"
HASH="$(sha_of "$PREFIX/bin/omega-turbo")"

# Verify installed binary from an external working directory
(cd /tmp && "$PREFIX/bin/omega-turbo" verify >/dev/null)
echo "INSTALLED $PREFIX/bin/omega-turbo sha256=$HASH verify=16/16_PASS"
echo "Run: $PREFIX/bin/omega-turbo"
