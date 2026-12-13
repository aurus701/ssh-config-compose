#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BUILD="$ROOT_DIR/bin/ssh-config-build"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

fragment="$TMP_DIR/one.json"
cat > "$fragment" <<'JSON'
{"defaults": {"user": "shared"}, "hosts": [{"name": "solo", "order": 1}]}
JSON

out=$("$BUILD" -c "$fragment")
printf '%s\n' "$out" | grep -q '^Host solo$'
printf '%s\n' "$out" | grep -q '^  User shared$'
printf 'edge cases passed\n'
