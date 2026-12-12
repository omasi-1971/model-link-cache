#!/usr/bin/env bash
# shellcheck shell=bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LINK_BIN="$ROOT_DIR/bin/model-link"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

mkdir -p "$WORK_DIR/models/present" "$WORK_DIR/cache"

cat > "$WORK_DIR/strict.toml" <<EOF
cache_root = "$WORK_DIR/cache"

[models.present]
source = "$WORK_DIR/models/present"
required = true

[models.absent]
source = "$WORK_DIR/models/absent"
required = true
EOF

cat > "$WORK_DIR/relaxed.toml" <<EOF
cache_root = "$WORK_DIR/cache"

[models.present]
source = "$WORK_DIR/models/present"
required = true

[models.absent]
source = "$WORK_DIR/models/absent"
required = false
EOF

"$LINK_BIN" --config "$WORK_DIR/strict.toml" >/dev/null 2>&1
strict_status=$?
"$LINK_BIN" --config "$WORK_DIR/relaxed.toml" >/dev/null 2>&1
relaxed_status=$?

if [ "$strict_status" -ne 1 ]; then
  printf 'fail: required source should exit 1, got %s\n' "$strict_status" >&2
  exit 1
fi

if [ "$relaxed_status" -ne 0 ]; then
  printf 'fail: optional source should exit 0, got %s\n' "$relaxed_status" >&2
  exit 1
fi

printf 'required flag behaves as documented\n'
