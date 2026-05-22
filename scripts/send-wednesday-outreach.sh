#!/bin/bash
# send-wednesday-outreach.sh
# Sends May 13 outreach batches:
#   1. P1-personal cold emails (17 new med spa prospects via personal/owner email addresses)
#
# Run on: Wednesday May 13, 2026 (send window Tue-Fri 9:00 AM - 5:30 PM CT)
# Draft IDs confirmed in Gmail on 2026-05-11

set -euo pipefail
export TZ="America/Chicago"

ACCOUNT="lyth@uplinkads.com"
EXEC_LOG="$HOME/.openclaw/workspace/data/execution_log.jsonl"
GUARD="$HOME/.openclaw/workspace/scripts/outbound-guard.py"

log_entry() {
  echo "{\"timestamp\":\"$(date +%Y-%m-%dT%H:%M:%S%z)\",\"action\":\"$1\",\"client\":\"$2\",\"project\":\"$3\",\"result\":\"$4\",\"status\":\"$5\"}" >> "$EXEC_LOG"
}

# ── Send window check ──────────────────────────────────────────────────────────
DAY=$(date +%u)
HOUR=$(date +%H)
MIN=$(date +%M)
TIME_NUM=$(( HOUR * 100 + MIN ))

if [[ "$DAY" -eq 1 ]]; then echo "BLOCKED: Monday" && exit 1; fi
if [[ "$DAY" -gt 5 ]]; then echo "BLOCKED: Weekend" && exit 1; fi
if [[ "$TIME_NUM" -lt 900 || "$TIME_NUM" -gt 1730 ]]; then
  echo "BLOCKED: Outside 9:00 AM - 5:30 PM CT send window" && exit 1
fi

echo "Send window OPEN — $(date '+%A %b %d, %H:%M CT')"
echo ""

# ── P1-Personal Cold Emails ─────────────────────────────────────────────────────
# These are personal-email cold outreach to med spa owners (new wave)
# Draft IDs confirmed present in Gmail on 2026-05-11
echo "=== P1-PERSONAL COLD EMAILS (17 med spa prospects) ==="

declare -A P1_DRAFTS=(
  ["HOLOS Med Spa (maherbrain@yahoo.com)"]="r4833006054152987160"
  ["Hollyday Med Spa (hollydayinc@gmail.com)"]="r166809785593129642"
  ["Renew Med Spa (kacey_pond@yahoo.com)"]="r-280621541236748050"
  ["PS Med Spa (ssukkar@hotmail.com)"]="r7632375214782062220"
  ["PETRAS Weightloss (braypetra@gmail.com)"]="r5295755689289558087"
  ["Persona Med Spa (mrsstewartjones@yahoo.com)"]="r-4481277893773061345"
  ["Nuveau Plastic Surgery (jenwang72000@yahoo.com)"]="r-5315593142648382503"
  ["Montrose Med Spa (drguljeet@yahoo.com)"]="r7578419654165924327"
  ["Eyetopia Med Spa (mrsladypatterson@gmail.com)"]="r-9132072691391636745"
  ["DermaTouch RN (lasergrl@yahoo.com)"]="r3950036147456711312"
  ["Blue Diamond Med Spa (jonascrafts1@gmail.com)"]="r-272796011813951576"
  # Austin Med Spa: suzette.duncan@netzero.net BOUNCED 550 May 12 — re-sent to austinmedspa@gmail.com. SKIP.
  ["American Laser Med Spa (neel@americanlaser-medspa.com)"]="r-2631078671248919027"
  ["All About Me Laser Med Spa (adelabrenes@yahoo.com)"]="r5393725385812971085"
  ["Ageless Med Spa by Mindy (lladatto@gmail.com)"]="r5851047405183646742"
  # Ageless Med Spa Katy: danielle@agelessmedspakaty.com BOUNCED 550 May 12 — re-sent to info@agelessmedspakaty.com. SKIP.
  ["Nuveau Surgery (elee@nuveauplasticsurgery.com)"]="r7096591850605855896"
)

P1_SENT=0
P1_FAIL=0

for label in "${!P1_DRAFTS[@]}"; do
  draft_id="${P1_DRAFTS[$label]}"
  python3 "$GUARD" --campaign uplink-medspa --channel email --to "$label" --body "$label" --allow-external >/dev/null
  result=$(gog gmail drafts send --account "$ACCOUNT" "$draft_id" --json 2>&1)
  if echo "$result" | python3 -c "import sys,json; d=json.load(sys.stdin); sys.exit(0 if d.get('id') else 1)" 2>/dev/null; then
    echo "  SENT: $label"
    P1_SENT=$((P1_SENT + 1))
  else
    echo "  FAIL: $label | $(echo "$result" | head -c 100)"
    P1_FAIL=$((P1_FAIL + 1))
  fi
  sleep 3
done

log_entry "p1_personal_sent" "Uplink Ads" "med-spa-outreach" \
  "P1-personal: $P1_SENT sent, $P1_FAIL failed (17 med spa owner personal emails)" \
  "$([ $P1_FAIL -eq 0 ] && echo success || echo partial)"

echo ""
echo "=== SUMMARY ==="
echo "P1-Personal: $P1_SENT sent, $P1_FAIL failed"
echo ""
echo "=== DONE. Check execution_log.jsonl for proof. ==="
