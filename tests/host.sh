#!/data/data/com.termux/files/usr/bin/bash
# Small regression check for bin/nixmux using a fake proot.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'chmod -R u+w "$tmp" 2>/dev/null || true; rm -rf "$tmp"' EXIT

mkdir -p "$tmp/src"/{nix/store,usr/lib/nixmux,usr/lib,dev/shm,home,root,tmp,.l2s,etc}
mkdir -p "$tmp/fakebin" "$tmp/hosttmp/.X11-unix"
cat > "$tmp/fakebin/uname" <<'EOF'
#!/bin/sh
echo "${FAKE_UNAME_M:-aarch64}"
EOF
chmod +x "$tmp/fakebin/uname"
{
  printf '#!%s\n' "$BASH"
  cat <<'EOF'
printf '%s\n' "$@" > "$FAKE_PROOT_LOG"
printf 'LD_PRELOAD=%s\n' "${LD_PRELOAD-unset}" >> "$FAKE_PROOT_LOG"
exit 0
EOF
} > "$tmp/fakebin/proot"
chmod +x "$tmp/fakebin/proot"
printf 'btime 0\n' > "$tmp/src/usr/lib/nixmux/fakeProcStat"
printf '0.0 0.0\n' > "$tmp/src/usr/lib/nixmux/fakeProcUptime"

archive="$tmp/bootstrap.tar.xz"
tar -C "$tmp/src" -cJf "$archive" .
hash="$(sha256sum "$archive" | awk '{print $1}')"

export NIXMUX_BASE="$tmp/base"
export FAKE_PROOT_LOG="$tmp/proot.log"
export HOME="$tmp/hosthome"
export PATH="$tmp/fakebin:$PATH"
mkdir -p "$HOME"

bash "$ROOT/bin/nixmux" --version | grep -qx 'nixmux 0.1.2'

if bash "$ROOT/bin/nixmux" install --bootstrap "$archive" --sha256 deadbeef >/dev/null 2>&1; then
  echo "expected checksum failure" >&2
  exit 1
fi
test ! -e "$NIXMUX_BASE/rootfs"

bash "$ROOT/bin/nixmux" install --bootstrap "$archive" --sha256 "$hash" >/dev/null
test -d "$NIXMUX_BASE/rootfs/nix/store"

LD_PRELOAD= bash "$ROOT/bin/nixmux" login --shared-home \
  -b /foo:/bar -e TESTVAR=1 >/dev/null
grep -qx -- '-r' "$FAKE_PROOT_LOG"
grep -qx -- '/bin/sh' "$FAKE_PROOT_LOG"
grep -qx -- '/usr/lib/login-inner' "$FAKE_PROOT_LOG"
grep -q -- "/home" "$FAKE_PROOT_LOG"
if [ ! -r /proc/stat ]; then
  grep -q -- '/usr/lib/nixmux/fakeProcStat:/proc/stat' "$FAKE_PROOT_LOG"
fi
grep -qx -- 'LD_PRELOAD=unset' "$FAKE_PROOT_LOG"
if [ -d /sdcard ]; then
  grep -qx -- '/sdcard:/sdcard' "$FAKE_PROOT_LOG"
fi
test -L "$HOME/.nix-profile"
test "$(readlink "$HOME/.nix-profile")" = /nix/var/nix/profiles/per-user/nixmux/profile

TMPDIR="$tmp/hosttmp" bash "$ROOT/bin/nixmux" login --shared-tmp --shared-x11 >/dev/null
grep -qx -- "$tmp/hosttmp:/tmp" "$FAKE_PROOT_LOG"

bash "$ROOT/bin/nixmux" run uname -m >/dev/null
grep -qx -- 'uname' "$FAKE_PROOT_LOG"
grep -qx -- '-m' "$FAKE_PROOT_LOG"

bash "$ROOT/bin/nixmux" switch >/dev/null
grep -qx -- 'nixmux' "$FAKE_PROOT_LOG"
grep -qx -- 'switch' "$FAKE_PROOT_LOG"

bash "$ROOT/bin/nixmux" remove --force >/dev/null
test ! -e "$NIXMUX_BASE/rootfs"

export NIXMUX_BASE="$tmp/base-x86_64"
FAKE_UNAME_M=x86_64 bash "$ROOT/bin/nixmux" install --bootstrap "$archive" --sha256 "$hash" >/dev/null
test -d "$NIXMUX_BASE/rootfs/nix/store"

export NIXMUX_BASE="$tmp/base-armv7"
if FAKE_UNAME_M=armv7l bash "$ROOT/bin/nixmux" install --bootstrap "$archive" --sha256 "$hash" >/dev/null 2>&1; then
  echo "expected unsupported architecture failure" >&2
  exit 1
fi
test ! -e "$NIXMUX_BASE"

echo "host-cli tests passed"
