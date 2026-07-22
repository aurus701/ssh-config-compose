#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BUILD="$ROOT_DIR/bin/ssh-config-build"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

test_sample_fragments_render() {
  local out="$TMP_DIR/config.out"
  "$BUILD" -c "$ROOT_DIR/config/fragments.json" -o "$out" > /dev/null
  grep -q '^Host bastion$' "$out" || fail "missing bastion host"
  grep -q '^  Port 2200$' "$out" || fail "missing bastion port"
  grep -q '^  IdentityFile ~/.ssh/id_ed25519$' "$out" || fail "missing default identity"
}

test_order_field_is_respected() {
  local out="$TMP_DIR/order.out"
  "$BUILD" -c "$ROOT_DIR/config/fragments.json" -o "$out" > /dev/null
  local first
  first=$(grep -m1 '^Host ' "$out" | awk '{print $2}')
  [ "$first" = "bastion" ] || fail "expected bastion first, got $first"
}

test_missing_config_exits_two() {
  local status=0
  "$BUILD" -c "$TMP_DIR/nope.json" > /dev/null 2>&1 || status=$?
  [ "$status" -eq 2 ] || fail "expected exit 2, got $status"
}

test_check_mode_prints_ok() {
  local out
  out=$("$BUILD" -c "$ROOT_DIR/config/fragments.json" --check)
  [ "$out" = "fragments ok" ] || fail "unexpected check output: $out"
}

test_duplicate_hosts_are_rejected() {
  local dup="$TMP_DIR/dup.json"
  cat > "$dup" <<'JSON'
{"hosts": [{"name": "web", "order": 1}, {"name": "web", "order": 2}]}
JSON
  local status=0
  "$BUILD" -c "$dup" > /dev/null 2>&1 || status=$?
  [ "$status" -eq 2 ] || fail "expected duplicate exit 2, got $status"
}

test_unknown_keys_are_commented() {
  local odd="$TMP_DIR/odd.json"
  cat > "$odd" <<'JSON'
{"hosts": [{"name": "edge", "order": 5, "weird_option": "on"}]}
JSON
  local out
  out=$("$BUILD" -c "$odd")
  printf '%s\n' "$out" | grep -q '# ignored key: weird_option' || fail "unknown key not flagged"
}

test_sample_fragments_render
test_order_field_is_respected
test_missing_config_exits_two
test_check_mode_prints_ok
test_duplicate_hosts_are_rejected
test_unknown_keys_are_commented

printf 'all tests passed\n'
