#!/usr/bin/env bash
# shellcheck shell=bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LINK_BIN="$ROOT_DIR/bin/model-link"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  printf 'ok   %s\n' "$1"
}

no() {
  FAIL=$((FAIL + 1))
  printf 'fail %s\n' "$1"
}

assert_eq() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    ok "$label"
  else
    no "$label (expected [$expected], got [$actual])"
  fi
}

assert_link() {
  local label="$1" path="$2" target="$3"
  if [ -L "$path" ] && [ "$(readlink "$path")" = "$target" ]; then
    ok "$label"
  else
    no "$label"
  fi
}

mkdir -p "$WORK_DIR/models/alpha" "$WORK_DIR/models/beta" "$WORK_DIR/cache"

cat > "$WORK_DIR/full.toml" <<EOF
cache_root = "$WORK_DIR/cache"

[models.alpha]
source = "$WORK_DIR/models/alpha"
required = true

[models.beta]
source = "$WORK_DIR/models/beta"
required = false

[models.gamma]
source = "$WORK_DIR/models/gamma"
required = true
EOF

cat > "$WORK_DIR/ok.toml" <<EOF
cache_root = "$WORK_DIR/cache"

[models.alpha]
source = "$WORK_DIR/models/alpha"
required = true

[models.beta]
source = "$WORK_DIR/models/beta"
required = false
EOF

"$LINK_BIN" --config "$WORK_DIR/full.toml" >"$WORK_DIR/link.log" 2>&1
assert_eq "link reports the missing required source" "1" "$?"

assert_link "alpha is linked" "$WORK_DIR/cache/alpha" "$WORK_DIR/models/alpha"
assert_link "beta is linked" "$WORK_DIR/cache/beta" "$WORK_DIR/models/beta"

if [ -e "$WORK_DIR/cache/gamma" ]; then
  no "gamma is skipped"
else
  ok "gamma is skipped"
fi

listed="$("$LINK_BIN" --config "$WORK_DIR/ok.toml" --list)"
case "$listed" in
  *alpha*) ok "list prints alpha" ;;
  *) no "list prints alpha" ;;
esac

"$LINK_BIN" --config "$WORK_DIR/ok.toml" --check >/dev/null 2>&1
assert_eq "check passes on a healthy cache" "0" "$?"

rm "$WORK_DIR/cache/alpha"
"$LINK_BIN" --config "$WORK_DIR/ok.toml" --check >/dev/null 2>&1
assert_eq "check fails when a link is missing" "1" "$?"

rm -rf "$WORK_DIR/cache/beta"
mkdir "$WORK_DIR/cache/beta"
"$LINK_BIN" --config "$WORK_DIR/ok.toml" >/dev/null 2>&1
assert_eq "link fails on a path conflict" "1" "$?"

"$LINK_BIN" --bogus >/dev/null 2>&1
assert_eq "unknown flag exits 64" "64" "$?"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
