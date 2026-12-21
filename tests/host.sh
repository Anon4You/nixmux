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
printf 'TESTVAR=%s\n' "${TESTVAR-unset}" >> "$FAKE_PROOT_LOG"
exit 0
EOF
} > "$tmp/fakebin/proot"
chmod +x "$tmp/fakebin/proot"
cat > "$tmp/fakebin/wget" <<'EOF'
#!/bin/sh
out="" url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -O) out="$2"; shift 2 ;;
    -q|--show-progress) shift ;;
    *) url="$1"; shift ;;
  esac
done
[ -n "$out" ] || exit 1
case "$url" in
  *.sha256)
    [ -n "${FAKE_SHA_FILE:-}" ] || exit 1
    cp "$FAKE_SHA_FILE" "$out"
    ;;
  *) cp "$FAKE_ARCHIVE" "$out" ;;
esac
EOF
chmod +x "$tmp/fakebin/wget"
cat > "$tmp/fakebin/nix" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE_NIX_LOG"
if [ "$1" = build ]; then
  echo "$FAKE_GENERATION_DIR"
fi
EOF
chmod +x "$tmp/fakebin/nix"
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

version="$(sed -n 's/^NIXMUX_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/nixmux")"
test -n "$version"
bash "$ROOT/bin/nixmux" --version | grep -qx "nixmux $version"

if bash "$ROOT/bin/nixmux" install --bootstrap "$archive" --sha256 deadbeef >/dev/null 2>&1; then
  echo "expected checksum failure" >&2
  exit 1
fi
test ! -e "$NIXMUX_BASE/rootfs"

: > "$tmp/empty.sha256"
if env -u NIXMUX_BOOTSTRAP_URL NIXMUX_BASE="$tmp/base-empty-sha" \
  FAKE_ARCHIVE="$archive" FAKE_SHA_FILE="$tmp/empty.sha256" \
  bash "$ROOT/bin/nixmux" install >/dev/null 2>&1; then
  echo "expected empty checksum file failure" >&2
  exit 1
fi
test ! -e "$tmp/base-empty-sha/rootfs"

printf '%s  %s\n' "$hash" nixmux-bootstrap-aarch64.tar.xz > "$tmp/good.sha256"
env -u NIXMUX_BOOTSTRAP_URL NIXMUX_BASE="$tmp/base-default" \
  FAKE_ARCHIVE="$archive" FAKE_SHA_FILE="$tmp/good.sha256" \
  bash "$ROOT/bin/nixmux" install >/dev/null
test -d "$tmp/base-default/rootfs/nix/store"

env -u NIXMUX_BOOTSTRAP_URL NIXMUX_BASE="$tmp/base-custom-no-sha" \
  FAKE_ARCHIVE="$archive" FAKE_SHA_FILE= \
  bash "$ROOT/bin/nixmux" install --bootstrap https://example.invalid/custom.tar.xz \
  >/dev/null 2>"$tmp/custom-warn"
grep -q 'warning:.*no checksum available' "$tmp/custom-warn"
test -d "$tmp/base-custom-no-sha/rootfs/nix/store"

env -u NIXMUX_BOOTSTRAP_URL NIXMUX_BASE="$tmp/base-custom-sha" \
  FAKE_ARCHIVE="$archive" \
  bash "$ROOT/bin/nixmux" install --bootstrap https://example.invalid/custom.tar.xz \
  --sha256 "$hash" >/dev/null
test -d "$tmp/base-custom-sha/rootfs/nix/store"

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
grep -qx -- 'TESTVAR=unset' "$FAKE_PROOT_LOG"
grep -qx -- '/usr/bin/env' "$FAKE_PROOT_LOG"
grep -qx -- 'TESTVAR=1' "$FAKE_PROOT_LOG"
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

# setup-etc must fail on an unmanaged conflict instead of silently continuing.
mkdir -p "$tmp/etc-test/etc" "$tmp/etc-test/new"
printf 'original\n' > "$tmp/etc-test/etc/foo"
ln -s /etc/static/foo "$tmp/etc-test/new/foo"
if bash "$ROOT/modules/environment/etc/setup-etc.sh" \
  "$tmp/etc-test/etc" "$tmp/etc-test/new" "" >/dev/null 2>&1; then
  echo "expected setup-etc conflict failure" >&2
  exit 1
fi
grep -qx -- 'original' "$tmp/etc-test/etc/foo"

# setup-etc must replace a managed static directory with a symlink.
mkdir -p "$tmp/etc-dir/etc/foo" "$tmp/etc-dir/new"
ln -s /etc/static/bar "$tmp/etc-dir/etc/foo/bar"
ln -s /etc/static/foo "$tmp/etc-dir/new/foo"
bash "$ROOT/modules/environment/etc/setup-etc.sh" \
  "$tmp/etc-dir/etc" "$tmp/etc-dir/new" "" >/dev/null
test -L "$tmp/etc-dir/etc/foo"
test "$(readlink "$tmp/etc-dir/etc/foo")" = /etc/static/foo

# setup-etc must not silently replace an unmanaged dangling symlink.
mkdir -p "$tmp/etc-dangling/etc" "$tmp/etc-dangling/new"
ln -s /missing "$tmp/etc-dangling/etc/foo"
ln -s /etc/static/foo "$tmp/etc-dangling/new/foo"
if bash "$ROOT/modules/environment/etc/setup-etc.sh" \
  "$tmp/etc-dangling/etc" "$tmp/etc-dangling/new" "" >/dev/null 2>&1; then
  echo "expected setup-etc dangling symlink conflict failure" >&2
  exit 1
fi
test "$(readlink "$tmp/etc-dangling/etc/foo")" = /missing

# setup-etc and make-etc must keep spaces in target names.
mkdir -p "$tmp/etc-space/etc" "$tmp/etc-space/new"
ln -s '/etc/static/my app' "$tmp/etc-space/new/my app"
bash "$ROOT/modules/environment/etc/setup-etc.sh" \
  "$tmp/etc-space/etc" "$tmp/etc-space/new" "" >/dev/null
test -L "$tmp/etc-space/etc/my app"
test "$(readlink "$tmp/etc-space/etc/my app")" = '/etc/static/my app'

mkdir -p "$tmp/fake-stdenv" "$tmp/source dir"
: > "$tmp/fake-stdenv/setup"
printf 'content\n' > "$tmp/source dir/file"
stdenv="$tmp/fake-stdenv" out="$tmp/make-etc-out" \
  sources="$tmp/source dir/file" targets=$'my app/config' \
  bash "$ROOT/modules/environment/etc/make-etc.sh"
test -L "$tmp/make-etc-out/etc/my app/config"
test "$(readlink "$tmp/make-etc-out/etc/my app/config")" = "$tmp/source dir/file"

# Guest CLI: switch must evaluate once and pass build flags only to build.
prefix="${PREFIX:-/data/data/com.termux/files/usr}"
sed -e "s|@bash@|$prefix|g" \
    -e "s|@coreutils@|$prefix|g" \
    -e "s|@nix@|$prefix|g" \
    -e "s|@version@|$version|g" \
    -e "s|PROFILE_DIRECTORY=\"/nix/var/nix/profiles/nixmux\"|PROFILE_DIRECTORY=\"$tmp/profile/nixmux\"|" \
  "$ROOT/nixmux-cli/nixmux.sh" > "$tmp/guest-cli.sh"
mkdir -p "$tmp/generation" "$tmp/profile/nixmux-1-link" "$tmp/profile/nixmux-3-link"
printf '#!%s\necho switched > "%s"\n' "$BASH" "$tmp/switch.log" > "$tmp/generation/activate"
chmod +x "$tmp/generation/activate"
for n in 1 3; do
  printf '#!%s\necho %s > "%s"\n' "$BASH" "$n" "$tmp/rollback.log" \
    > "$tmp/profile/nixmux-$n-link/activate"
  chmod +x "$tmp/profile/nixmux-$n-link/activate"
done
ln -s nixmux-3-link "$tmp/profile/nixmux"

if bash "$tmp/guest-cli.sh" -f >/dev/null 2>"$tmp/cli-err"; then
  echo "expected missing option value failure" >&2
  exit 1
fi
grep -q -- 'needs a value' "$tmp/cli-err"
if grep -q 'unbound variable' "$tmp/cli-err"; then
  echo "expected clean option error, got unbound variable" >&2
  exit 1
fi

FAKE_NIX_LOG="$tmp/nix.log" FAKE_GENERATION_DIR="$tmp/generation" \
  bash "$tmp/guest-cli.sh" switch --cores 4 >/dev/null
test "$(wc -l < "$tmp/nix.log")" -eq 1
grep -q -- '--print-out-paths' "$tmp/nix.log"
grep -q -- '--cores 4' "$tmp/nix.log"
grep -qx -- 'switched' "$tmp/switch.log"

# Guest CLI: dry-run must not execute activation.
FAKE_NIX_LOG="$tmp/nix-dry.log" FAKE_GENERATION_DIR="$tmp/generation" \
  bash "$tmp/guest-cli.sh" switch --dry-run >/dev/null
grep -q -- '--dry-run' "$tmp/nix-dry.log"
grep -qx -- 'switched' "$tmp/switch.log"  # unchanged

# Host CLI: --bind must be SRC:DST and -- passes command flags through.
if bash "$ROOT/bin/nixmux" run --bind /tmp >/dev/null 2>&1; then
  echo "expected bad bind failure" >&2
  exit 1
fi
bash "$ROOT/bin/nixmux" run -- uname -m >/dev/null
grep -qx -- 'uname' "$FAKE_PROOT_LOG"
grep -qx -- '-m' "$FAKE_PROOT_LOG"


# Guest CLI: rollback with a gap must pick the highest existing older generation.
bash "$tmp/guest-cli.sh" rollback >/dev/null
grep -qx -- '1' "$tmp/rollback.log"

# Reinstall must leave no backup directory behind.
touch "$NIXMUX_BASE/rootfs/old-marker"
bash "$ROOT/bin/nixmux" install --reinstall --bootstrap "$archive" --sha256 "$hash" >/dev/null
test -d "$NIXMUX_BASE/rootfs/nix/store"
test ! -e "$NIXMUX_BASE/rootfs/old-marker"
test -z "$(find "$NIXMUX_BASE" -maxdepth 1 -name '.rootfs-backup.*' -print -quit)"

mkdir -p "$NIXMUX_BASE/.rootfs-backup.stale"
touch "$NIXMUX_BASE/.rootfs-backup.stale/old-marker"
bash "$ROOT/bin/nixmux" remove --force >/dev/null
test ! -e "$NIXMUX_BASE/rootfs"
test ! -e "$NIXMUX_BASE/.rootfs-backup.stale"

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
