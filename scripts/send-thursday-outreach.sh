#!/bin/bash
# send-thursday-outreach.sh
# Sends Wave 2 Day-7 follow-up emails (13 med spa prospects from May 7 wave).
# Scheduled for: Thursday May 14, 2026
# Send window: Tue-Fri 9:00 AM - 5:30 PM CT

set -euo pipefail
export TZ="America/Chicago"

ACCOUNT="lyth@uplinkads.com"
EXEC_LOG="$HOME/.openclaw/workspace/data/execution_log.jsonl"
DRAFTS_FILE="$HOME/.openclaw/workspace/outreach/day7-wave2-drafts-2026-05-14.json"
GUARD="$HOME/.openclaw/workspace/scripts/outbound-guard.py"

log_entry() {
  echo "{\"timestamp\":\"$(date +%Y-%m-%dT%H:%M:%S%z)\",\"action\":\"$1\",\"client\":\"$2\",\"project\":\"$3\",\"result\":\"$4\",\"status\":\"$5\"}" >> "$EXEC_LOG"
}

# ── Send window check ──────────────────────────────────────────────────────────
DAY=$(date +%u)
HOUR=$(date +%H)
MIN=$(date +%M)
TIME_NUM=$(( 10#$HOUR * 100 + 10#$MIN ))

if [[ "$DAY" -eq 1 ]]; then echo "BLOCKED: Monday" && exit 1; fi
if [[ "$DAY" -gt 5 ]]; then echo "BLOCKED: Weekend" && exit 1; fi
if [[ "$TIME_NUM" -lt 900 || "$TIME_NUM" -gt 1730 ]]; then
  echo "BLOCKED: Outside 9:00 AM - 5:30 PM CT send window" && exit 1
fi

echo "Send window OPEN — $(date '+%A %b %d, %H:%M CT')"
echo ""

# ── Wave 2 Day-7 Follow-Ups ────────────────────────────────────────────────────
echo "=== WAVE 2 DAY-7 FOLLOW-UPS (13 med spa prospects) ==="

D7_SENT=0
D7_FAIL=0

send_email() {
  local label="$1" to="$2" subject="$3" body="$4"
  python3 "$GUARD" --campaign uplink-medspa --channel email --to "$to" --body "$body" --allow-external >/dev/null
  result=$(gog gmail send --account "$ACCOUNT" --to "$to" --subject "$subject" --body "$body" --json 2>&1)
  if echo "$result" | python3 -c "import sys,json; d=json.load(sys.stdin); sys.exit(0 if d.get('id') or d.get('threadId') else 1)" 2>/dev/null; then
    echo "  SENT: $label ($to)"
    D7_SENT=$((D7_SENT + 1))
  else
    echo "  FAIL: $label ($to) | $(echo "$result" | head -c 100)"
    D7_FAIL=$((D7_FAIL + 1))
  fi
  sleep 3
}

send_email "PS Med Spa" \
  "info@psmedspa.com" \
  "Re: Quick question about PS Med Spa's ads" \
  "Hi,\n\nFollowing up on the email I sent last week about paid advertising for PS Med Spa.\n\nWould a 15-minute call make sense to see if there's a fit? Happy to work around your schedule.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "DermaTouch RN" \
  "info@dermatouchrn.com" \
  "Re: Quick question about DermaTouch RN's ads" \
  "Hi,\n\nJust circling back on the note I sent last week about ads and lead flow for DermaTouch RN.\n\nIf it is worth a quick conversation, I am available — a 15-minute call is all it would take to see if there is a fit.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "It's A Secret Med Spa" \
  "info@itsasecretmedspa.com" \
  "Re: Quick question about It's A Secret Med Spa's ads" \
  "Hi,\n\nFollowing up on my email from last week about paid advertising for It's A Secret Med Spa.\n\nWould a 15-minute call make sense? No pressure — just want to see if there's a fit before moving on.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Mint Body Med Spa" \
  "hello@mintbodymedspa.com" \
  "Re: Quick question about Mint Body Med Spa's ads" \
  "Hi,\n\nCircling back on the email I sent last week about a paid ads strategy for Mint Body Med Spa.\n\nIf a 15-minute call sounds useful, happy to find a time that works for you.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Nuveau Surgery" \
  "elee@nuveauplasticsurgery.com" \
  "Re: Quick question about Nuveau Surgery's ads" \
  "Hi,\n\nFollowing up on last week's note about paid advertising for Nuveau Surgery.\n\nWould a quick 15-minute call be worth your time? I can work around your schedule — just let me know.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "HOLOS Med Spa" \
  "maherbrain@yahoo.com" \
  "Re: Quick question about HOLOS Med Spa's ads" \
  "Hi,\n\nJust following up on the email I sent last week about ads and client acquisition for HOLOS Med Spa.\n\nIf a 15-minute call makes sense, I am easy to reach — happy to keep it brief.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "GLO Laser and Med Spa" \
  "gloskin@glolaserandmedspa.com" \
  "Re: Quick question about GLO Laser and Med Spa's ads" \
  "Hi,\n\nCircling back on my note from last week about a paid acquisition strategy for GLO Laser and Med Spa.\n\nWould a 15-minute call be worth it? Happy to keep it focused and short.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Utopia Plastic Surgery and Med Spa" \
  "info@utopiaplasticsurgery.com" \
  "Re: Quick question about Utopia Plastic Surgery and Med Spa's ads" \
  "Hi,\n\nFollowing up on the email I sent last week about paid advertising for Utopia Plastic Surgery and Med Spa.\n\nIf a 15-minute call makes sense to explore the fit, I am available — just reply and we can find a time.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Persona Med Spa" \
  "frontdesk@personamedspa.com" \
  "Re: Quick question about Persona Med Spa's ads" \
  "Hi,\n\nJust a quick follow-up to my email from last week about ads and lead flow for Persona Med Spa.\n\nWould a 15-minute call be useful? No commitment — just a quick conversation to see if it makes sense.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Artavi Med Spa" \
  "info@artavimedspa.com" \
  "Re: Quick question about Artavi Med Spa's ads" \
  "Hi,\n\nCircling back on my recent note about paid advertising for Artavi Med Spa.\n\nWould a 15-minute call make sense? Happy to work around your availability.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Montrose Med Spa" \
  "info@montrosemedspa.com" \
  "Re: Quick question about Montrose Med Spa's ads" \
  "Hi,\n\nFollowing up on the email I sent last week about a paid acquisition strategy for Montrose Med Spa.\n\nIf a 15-minute call sounds worthwhile, I am available — just let me know.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Sousan Med Spa" \
  "info@sousanmedspa.com" \
  "Re: Quick question about Sousan Med Spa's ads" \
  "Hi,\n\nJust circling back on my note from last week about ads and client acquisition for Sousan Med Spa.\n\nWould a 15-minute call be worth your time? Happy to keep it focused.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

send_email "Tru Essence Cosmetic and Medical Spa" \
  "info@truescencemedspa.com" \
  "Re: Quick question about Tru Essence Cosmetic and Medical Spa's ads" \
  "Hi,\n\nFollowing up on the email I sent last week about paid advertising for Tru Essence Cosmetic and Medical Spa.\n\nWould a 15-minute call make sense to see if there is a fit? No pressure — happy to keep it brief.\n\nLyth Elkour\nUplink Ads\nlyth@uplinkads.com"

log_entry "wave2_day7_followups_sent" "Uplink Ads" "med-spa-outreach" \
  "Wave 2 Day-7: $D7_SENT sent, $D7_FAIL failed (13 med spa prospects, May 14 2026)" \
  "$([ $D7_FAIL -eq 0 ] && echo success || echo partial)"

echo ""
echo "=== DONE: Wave 2 Day-7 — $D7_SENT sent, $D7_FAIL failed ==="
echo "Check execution_log.jsonl for proof."
