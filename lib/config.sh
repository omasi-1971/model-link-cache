#!/usr/bin/env bash
# shellcheck shell=bash
# Minimal TOML reader for the subset used by config/model-link.toml.

declare -A ML_SOURCE=()
declare -A ML_REQUIRED=()
ML_CACHE_ROOT=""
ML_CONFIG_PATH=""

ml_expand_path() {
  local raw="$1"
  case "$raw" in
    "~")
      printf '%s\n' "$HOME"
      ;;
    "~/"*)
      printf '%s/%s\n' "$HOME" "${raw#\~/}"
      ;;
    *)
      printf '%s\n' "$raw"
      ;;
  esac
}

ml_trim() {
  local text="$1"
  text="${text#"${text%%[![:space:]]*}"}"
  text="${text%"${text##*[![:space:]]}"}"
  printf '%s\n' "$text"
}

ml_unquote() {
  local text="$1"
  case "$text" in
    \"*\")
      text="${text#\"}"
      text="${text%\"}"
      ;;
    \'*\')
      text="${text#\'}"
      text="${text%\'}"
      ;;
  esac
  printf '%s\n' "$text"
}

ml_load_config() {
  local path="$1"
  if [ ! -f "$path" ]; then
    printf 'config not found: %s\n' "$path" >&2
    return 1
  fi

  ML_CONFIG_PATH="$path"
  ML_CACHE_ROOT=""
  ML_SOURCE=()
  ML_REQUIRED=()

  local line section key value
  section=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(ml_trim "$line")"
    if [ -z "$line" ]; then
      continue
    fi
    case "$line" in
      \[*\])
        section="${line#\[}"
        section="${section%\]}"
        section="$(ml_trim "$section")"
        if [ "$section" != "models" ]; then
          ML_SOURCE["$section"]=""
          ML_REQUIRED["$section"]="false"
        fi
        continue
        ;;
    esac
    key="$(ml_trim "${line%%=*}")"
    value="$(ml_trim "${line#*=}")"
    value="$(ml_unquote "$value")"
    if [ -z "$section" ]; then
      case "$key" in
        cache_root) ML_CACHE_ROOT="$(ml_expand_path "$value")" ;;
      esac
    else
      case "$key" in
        source) ML_SOURCE["$section"]="$(ml_expand_path "$value")" ;;
        required) ML_REQUIRED["$section"]="$value" ;;
      esac
    fi
  done < "$path"

  if [ -z "$ML_CACHE_ROOT" ]; then
    printf 'config is missing cache_root\n' >&2
    return 1
  fi
  return 0
}

ml_model_names() {
  local name
  for name in "${!ML_SOURCE[@]}"; do
    printf '%s\n' "$name"
  done | LC_ALL=C sort
}
