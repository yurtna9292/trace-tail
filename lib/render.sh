# shellcheck shell=bash
# Terminal rendering helpers for trace-tail.

trace_render_error() {
  printf 'trace-tail: %s\n' "$1" >&2
}

trace_render_pretty() {
  local line=$1
  jsonl_pretty <<< "$line"
}

trace_render_compact() {
  local line=$1
  printf '%s\n' "$line"
}

trace_render_summary() {
  local line=$1 keys=$2
  jsonl_summary "$line" "$keys"
}
