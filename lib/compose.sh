# shellcheck shell=bash
# Merge helpers for ordered ssh config fragments.

fragment_records() {
  local config="$1"
  python3 - "$config" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    doc = json.load(handle)

defaults = doc.get("defaults", {})
hosts = doc.get("hosts", [])
if not isinstance(hosts, list):
    raise SystemExit("hosts must be a list")

for host in hosts:
    if not isinstance(host, dict) or "name" not in host:
        raise SystemExit("every host needs a name")
    order = host.get("order", 100)
    name = host["name"]
    print("%s\t%s\t__header__\t-" % (order, name))
    merged = dict(defaults)
    merged.update({k: v for k, v in host.items() if k not in ("name", "order")})
    for key in sorted(merged):
        print("%s\t%s\t%s\t%s" % (order, name, key, merged[key]))
PY
}

duplicate_hosts() {
  local config="$1"
  fragment_records "$config" | cut -f2 | sort | uniq -d
}

render_key() {
  local key="$1"
  local value="$2"
  case "$key" in
    hostname) printf '  HostName %s\n' "$value" ;;
    user) printf '  User %s\n' "$value" ;;
    port) printf '  Port %s\n' "$value" ;;
    identity_file) printf '  IdentityFile %s\n' "$value" ;;
    proxy_jump) printf '  ProxyJump %s\n' "$value" ;;
    server_alive_interval) printf '  ServerAliveInterval %s\n' "$value" ;;
    *) printf '  # ignored key: %s\n' "$key" ;;
  esac
}

compose_config() {
  local config="$1"
  local last_host=""
  local duplicates
  duplicates=$(duplicate_hosts "$config")
  if [ -n "$duplicates" ]; then
    printf 'duplicate host names: %s\n' "$duplicates" >&2
    return 2
  fi

  local records
  records=$(fragment_records "$config") || return 2

  printf '%s\n' "$records" | sort -t "$(printf '\t')" -k1,1n -k2,2 -s |
    while IFS=$'\t' read -r order name key value; do
      if [ "$key" = "__header__" ]; then
        if [ -n "$last_host" ]; then
          printf '\n'
        fi
        printf 'Host %s\n' "$name"
        last_host="$name"
        continue
      fi
      render_key "$key" "$value"
    done
}
