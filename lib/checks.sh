#!/usr/bin/env bash
# shellcheck shell=bash
# Validation helpers shared by the model-link modes.

ML_ERRORS=0

ml_fail() {
  printf 'error: %s\n' "$*" >&2
  ML_ERRORS=$((ML_ERRORS + 1))
}

ml_warn() {
  printf 'warn: %s\n' "$*" >&2
}

ml_source_problem() {
  local name="$1" dir="$2"
  if [ -z "$dir" ]; then
    printf '%s has no source configured\n' "$name"
    return 0
  fi
  if [ ! -d "$dir" ]; then
    printf '%s source is not a directory: %s\n' "$name" "$dir"
    return 0
  fi
  return 1
}

ml_link_state() {
  local link="$1" target="$2"
  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" = "$target" ]; then
      printf 'ok\n'
    else
      printf 'stale\n'
    fi
    return 0
  fi
  if [ -e "$link" ]; then
    printf 'conflict\n'
    return 0
  fi
  printf 'missing\n'
}

ml_check_link() {
  local name="$1" link="$2" target="$3" state
  state="$(ml_link_state "$link" "$target")"
  case "$state" in
    ok)
      return 0
      ;;
    missing)
      ml_fail "$name is not linked yet: $link"
      ;;
    stale)
      ml_fail "$name points at the wrong target: $link"
      ;;
    conflict)
      ml_fail "$name path exists and is not a symlink: $link"
      ;;
  esac
  return 1
}
