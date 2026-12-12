#!/usr/bin/env bash
set -euo pipefail

VL_URL="http://127.0.0.1:9428/select/logsql/query"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d_%H%M%S)"

if ! command -v jq >/dev/null 2>&1; then
  echo "Fejl: 'jq' mangler. Installer med: sudo apt install -y jq"
  exit 1
fi

echo "=== VictoriaLogs IP-dump ==="
echo "1) Gentagne IP'er (alle typer, >10 hits / 24t) [CSV + IP-liste]"
echo "2) Firewall-drops (gentagne IP'er, >10 hits / 24t) [CSV + IP-liste]"
echo "3) Nginx 403/404-scannere (>5 hits / 24t) [CSV + IP-liste]"
echo "4) SSH / Auth-forsøg (alle IP'er / 24t) [CSV + IP-liste]"
echo "5) Almindelig IP-log (alle hændelser med src_ip / seneste 24t) [CSV]"
echo "6) Config/env/WP-scannere (403/404, seneste 24t) [CSV + IP-liste]"
echo "0) Afslut"
echo ""
read -rp "Vælg (0-6): " CHOICE

run_stats_dump() {
  local query="$1"
  local prefix="$2"
  local csv_file="${SCRIPT_DIR}/${prefix}_${STAMP}.csv"
  local txt_file="${SCRIPT_DIR}/${prefix}_${STAMP}.txt"
  local tmp_json
  tmp_json="$(mktemp)"

  local http_code
  http_code="$(curl -sS -w '%{http_code}' -o "$tmp_json" "$VL_URL" --data-urlencode "query=${query}")"
  if [ "$http_code" != "200" ]; then
    echo "VictoriaLogs-fejl (HTTP $http_code):"
    cat "$tmp_json"
    rm -f "$tmp_json"
    exit 1
  fi

  echo "src_ip,hits" > "$csv_file"
  jq -r '[.src_ip, .hits] | @csv' "$tmp_json" >> "$csv_file"
  jq -r '.src_ip' "$tmp_json" > "$txt_file"

  local count
  count="$(wc -l < "$txt_file")"
  rm -f "$tmp_json"

  echo "Færdig! Fandt ${count} IP'er:"
  echo "  CSV:   $csv_file"
  echo "  Liste: $txt_file"
}

run_raw_log_dump() {
  local query="$1"
  local prefix="$2"
  local csv_file="${SCRIPT_DIR}/${prefix}_${STAMP}.csv"

  echo "time,event_type,src_ip,dst_port,http_status,host,message" > "$csv_file"
  curl -sS "$VL_URL" --data-urlencode "query=${query}" \
    | jq -r '[._time, (.event_type // ""), (.src_ip // ""), (.dst_port // ""), (.http_status // ""), (.http_host // .host // ""), (._msg // "")] | @csv' \
    >> "$csv_file"

  local count
  count="$(( $(wc -l < "$csv_file") - 1 ))"
  echo "Færdig! Gemte ${count} loglinjer:"
  echo "  CSV:   $csv_file"
}

case "$CHOICE" in
  1)
    run_stats_dump \
      'src_ip:* _time:24h | stats by (src_ip) count() as hits | filter hits:>10 | sort by (hits desc)' \
      'repeat_ips_all'
    ;;
  2)
    run_stats_dump \
      'event_type:firewall_drop src_ip:* _time:24h | stats by (src_ip) count() as hits | filter hits:>10 | sort by (hits desc)' \
      'repeat_ips_firewall'
    ;;
  3)
    run_stats_dump \
      'event_type:web_proxy http_status:in(403, 404) src_ip:* _time:24h | stats by (src_ip) count() as hits | filter hits:>5 | sort by (hits desc)' \
      'repeat_ips_nginx_scanners'
    ;;
  4)
    run_stats_dump \
      'event_type:auth_or_ssh src_ip:* _time:24h | stats by (src_ip) count() as hits | sort by (hits desc)' \
      'repeat_ips_ssh'
    ;;
  5)
    run_raw_log_dump \
      'src_ip:* _time:24h | sort by (_time desc)' \
      'ip_log_24h'
    ;;
  6)
    run_stats_dump \
      'event_type:web_proxy http_status:in(403, 404) _msg:~`(\.env|env\.js|wp-config|config\.(php|js)|\.git|wp-login|xmlrpc)` _time:24h | stats by (src_ip) count() as hits | sort by (hits desc)' \
      'repeat_ips_config_scanners'
    ;;
  0)
    echo "Afslutter."
    exit 0
    ;;
  *)
    echo "Ugyldigt valg."
    exit 1
    ;;
esac
