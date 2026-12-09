#!/usr/bin/env bash
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
  printf 'not ok - %s\n' "$1" >&2
  exit 1
}

pass() {
  printf 'ok - %s\n' "$1"
}

bash -n "$ROOT_DIR/bin/trace-tail"
for file in "$ROOT_DIR"/lib/*.sh; do
  bash -n "$file"
done
bash -n "$ROOT_DIR/tests/run.sh"
pass "shell syntax"

python3 -m json.tool "$ROOT_DIR/config/trace-tail.json" >/dev/null
pass "config json"

cat > "$TMP_DIR/sample.jsonl" <<'EOF'
{"ts":"2026-02-14T09:12:03Z","level":"info","event":"plan","message":"loaded 3 tools","tokens":184}

{"ts":"2026-02-14T09:12:04Z","level":"warn","event":"tool","message":"retrying","attempt":2}
EOF

pretty=$("$ROOT_DIR/bin/trace-tail" --file "$TMP_DIR/sample.jsonl")
printf '%s\n' "$pretty" | grep -q '"tokens": 184' || fail "pretty output keeps scalar values"
printf '%s\n' "$pretty" | grep -q '"attempt": 2' || fail "pretty output keeps numeric values"
pass "pretty mode"

compact=$("$ROOT_DIR/bin/trace-tail" --compact --file "$TMP_DIR/sample.jsonl")
lines=$(printf '%s\n' "$compact" | wc -l | tr -d ' ')
[ "$lines" = "2" ] || fail "compact mode skips blank lines"
pass "compact mode"

summary=$("$ROOT_DIR/bin/trace-tail" --summary --file "$TMP_DIR/sample.jsonl")
printf '%s\n' "$summary" | grep -q 'level=info' || fail "summary mode projects level"
printf '%s\n' "$summary" | grep -q 'event=tool' || fail "summary mode projects event"
pass "summary mode"

cat > "$TMP_DIR/custom.json" <<'EOF'
{
  "summary_keys": "event level",
  "max_line_chars": 2048
}
EOF
custom=$("$ROOT_DIR/bin/trace-tail" --summary --config "$TMP_DIR/custom.json" --file "$TMP_DIR/sample.jsonl")
printf '%s\n' "$custom" | grep -q '^event=plan level=info$' || fail "config controls summary order"
pass "config override"

cat > "$TMP_DIR/unknown.json" <<'EOF'
{
  "summary_keys": "ts missing event",
  "max_line_chars": 2048
}
EOF
unknown=$("$ROOT_DIR/bin/trace-tail" --summary --config "$TMP_DIR/unknown.json" --file "$TMP_DIR/sample.jsonl")
printf '%s\n' "$unknown" | grep -q '^ts=2026-02-14T09:12:03Z event=plan$' || fail "unknown keys are skipped"
pass "unknown keys"

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S error "$ROOT_DIR/bin/trace-tail" "$ROOT_DIR"/lib/*.sh "$ROOT_DIR/tests/run.sh"
  pass "shellcheck"
else
  pass "shellcheck skipped"
fi

printf 'all tests passed\n'
