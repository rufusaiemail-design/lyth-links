#!/bin/bash
# send-tuesday-outreach.sh
# Sends all May 12 outreach batches.
#   1. Wave 3 cold emails (3 new med spa prospects) — via Gmail draft IDs
#   2. Day 14 final follow-ups (15 prospects) — via direct gog gmail send
#   3. DBF Wave 3 iMessages (10 SVJ owners)
#
# Run on: Tuesday May 12, 2026 only (send window Tue-Fri 9:00 AM - 5:30 PM CT)

set -euo pipefail
export TZ="America/Chicago"

ACCOUNT="lyth@uplinkads.com"
EXEC_LOG="$HOME/.openclaw/workspace/data/execution_log.jsonl"
DBF_FILE="$HOME/.openclaw/workspace/dbf/wave3-batch-ready.json"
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

# ── Wave 3 Cold Emails ─────────────────────────────────────────────────────────
echo "=== WAVE 3 COLD EMAILS (3 prospects) ==="

declare -A WAVE3_DRAFTS=(
  ["Artavi Med Spa (tarina@artavimedspa.com)"]="r-6767039228378733165"
  ["GLO Laser and Med Spa (eugeniali2010@gmail.com)"]="r69142056874457232"
  ["LIP Med Spa (hanklegere@aol.com)"]="r-1849742371747270974"
)

WAVE3_SENT=0
WAVE3_FAIL=0

for label in "${!WAVE3_DRAFTS[@]}"; do
  draft_id="${WAVE3_DRAFTS[$label]}"
  result=$(gog gmail drafts send --account "$ACCOUNT" "$draft_id" --json 2>&1)
  if echo "$result" | python3 -c "import sys,json; d=json.load(sys.stdin); sys.exit(0 if d.get('id') else 1)" 2>/dev/null; then
    echo "  SENT: $label"
    WAVE3_SENT=$((WAVE3_SENT + 1))
  else
    echo "  FAIL: $label | $result" | head -c 120
    echo ""
    WAVE3_FAIL=$((WAVE3_FAIL + 1))
  fi
  sleep 2
done

log_entry "wave3_cold_emails_sent" "Uplink Ads" "med-spa-outreach" \
  "Wave 3: $WAVE3_SENT sent, $WAVE3_FAIL failed (Artavi, GLO Laser, LIP Med Spa)" \
  "$([ $WAVE3_FAIL -eq 0 ] && echo success || echo partial)"

echo ""

# ── Day 14 Final Follow-Ups ────────────────────────────────────────────────────
# Uses direct gog gmail send (draft IDs were stale — rebuilt as direct sends)
echo "=== DAY 14 FINAL FOLLOW-UPS (15 prospects) ==="

D14_SENT=0
D14_FAIL=0

send_d14() {
  local label="$1" to="$2" subject="$3" body="$4"
  python3 "$GUARD" --campaign uplink-medspa --channel email --to "$to" --body "$body" --allow-external >/dev/null
  result=$(gog gmail send --account "$ACCOUNT" --to "$to" --subject "$subject" --body "$body" --json 2>&1)
  if echo "$result" | python3 -c "import sys,json; d=json.load(sys.stdin); sys.exit(0 if d.get('id') or d.get('threadId') else 1)" 2>/dev/null; then
    echo "  SENT: $label"
    D14_SENT=$((D14_SENT + 1))
  else
    echo "  FAIL: $label | $(echo $result | head -c 100)"
    D14_FAIL=$((D14_FAIL + 1))
  fi
  sleep 3
}

# Med Spas
send_d14 "Ageless Med Spa (Katy)" \
  "info@agelessmedspakaty.com" \
  "Re: Quick question about Ageless Med Spa's ads" \
  "Hi,\n\nClosing the loop on a couple of emails I sent over the past few weeks about paid ads for Ageless Med Spa.\n\nIf the timing is off or it is not the right fit, no problem — I will not reach out again.\n\nIf there is ever interest down the road, happy to reconnect. You can always reach me at lyth@uplinkads.com.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Austin Med Spa" \
  "austinmedspa@gmail.com" \
  "Re: Quick question about Austin Med Spa's ads" \
  "Hi,\n\nJust closing the loop here. I sent a couple of notes about paid acquisition strategy for Austin Med Spa and did not want to keep pinging without checking in one last time.\n\nIf now is not the right moment, no worries at all. Door is open if things change.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "LIP Med Spa" \
  "hello@lipmedspa.com" \
  "Re: Quick question about LIP Med Spa's ads" \
  "Hi,\n\nLast note from me on the paid ads conversation for LIP Med Spa. Sent a couple of emails over the past two weeks — not trying to be a nuisance.\n\nIf timing is off, totally understood. Feel free to reach out when it makes sense.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Renew Med Spa" \
  "renewmedspa.gt@gmail.com" \
  "Re: Quick question about Renew Med Spa's ads" \
  "Hi,\n\nClosing the loop here. I reached out a couple of times about ads and lead flow for Renew Med Spa.\n\nIf it is not a fit right now, no problem — I will stop following up. If things shift, happy to reconnect anytime.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "THAT Med Spa" \
  "hello@thatmedspaatx.com" \
  "Re: Quick question about THAT Med Spa's ads" \
  "Hi,\n\nLast check-in from my end about paid advertising for THAT Med Spa. Two weeks, a couple of emails — I know inboxes get busy.\n\nIf the timing is off or it is not relevant, no hard feelings. Will leave it here.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "American Laser Med Spa" \
  "support@americanlaser-medspa.com" \
  "Re: Quick question about American Laser Med Spa's ads" \
  "Hi,\n\nJust closing the loop on my outreach about paid ads for American Laser Med Spa.\n\nNo pressure either way. If there is ever a point where growing your lead volume is a priority, I am easy to reach.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Nouveau Visage" \
  "info@nouveauvisage.org" \
  "Re: Quick question about Nouveau Visage Anti-Aging Center and Med Spa's ads" \
  "Hi,\n\nLast note from me. I sent a few emails over the past couple of weeks about a paid ads strategy for Nouveau Visage.\n\nIf it is not the right time, completely fine. The offer stands whenever it makes sense.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Ageless Med Spa by Mindy" \
  "info@agelessbymindy.com" \
  "Re: Quick question about Ageless Med Spa by Mindy's ads" \
  "Hi Mindy,\n\nClosing the loop here. Sent a couple of notes about advertising for Ageless by Mindy over the past two weeks.\n\nIf it is not the right fit right now, no worries. Happy to pick up the conversation whenever works.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Graceful Wellness and Med Spa" \
  "support@gracefulwellnessandmedspa.com" \
  "Re: Quick question about Graceful Wellness and Med Spa's ads" \
  "Hi,\n\nJust a final note on my end. Reached out a couple of times about lead flow and paid ads for Graceful Wellness Med Spa.\n\nIf the timing is not right, totally understood. Feel free to reach out whenever it is.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Hollyday Med Spa" \
  "hollydayinc@gmail.com" \
  "Re: Quick question about Hollyday Med Spa + Aesthetics's ads" \
  "Hi,\n\nClosing the loop on my outreach about paid advertising for Hollyday Med Spa.\n\nIf now is not the right time, no problem. Will leave it here — happy to reconnect down the road.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "All About Me Laser Med Spa" \
  "info@allaboutmelasermedspa.com" \
  "Re: Quick question about All About Me Laser Med Spa's ads" \
  "Hi,\n\nLast note from me about paid ads for All About Me Laser Med Spa. Sent a couple of emails over the past two weeks.\n\nIf it is not a fit, no hard feelings — I will not follow up after this. If things change, you know where to find me.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

# Garage Condos
send_d14 "Garages of America" \
  "mscott@garagesofamerica.com" \
  "Re: Idea to accelerate lead flow for Garages of America" \
  "Hi Jack,\n\nLast one from me. I sent a couple of notes about a paid acquisition strategy for Garages of America — wanted to close the loop rather than let it drift.\n\nIf the timing is not right, no problem. Happy to reconnect whenever it makes sense.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Motor Vault" \
  "info@motor-vault.com" \
  "Re: Idea to accelerate lead flow for Motor Vault" \
  "Hi,\n\nClosing the loop on my outreach about paid ads and lead flow for Motor Vault.\n\nIf it is not a fit right now, completely fine. The offer is open whenever the timing works.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Luxe Dream Garage" \
  "info@luxedreamgarage.com" \
  "Re: Idea to accelerate lead flow for Luxe Dream Garage" \
  "Hi,\n\nLast note from me on the paid advertising conversation for Luxe Dream Garage.\n\nNot trying to be persistent for persistence's sake — just did not want to leave it hanging. Happy to reconnect anytime.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

send_d14 "Bespoke Motor Union" \
  "bestlife@bespokemotorunion.com" \
  "Re: Idea to accelerate lead flow for Bespoke Motor Union" \
  "Hi Cliff,\n\nClosing the loop here. Sent a couple of notes about a paid acquisition strategy for Bespoke Motor Union over the past two weeks.\n\nIf the timing is off, no problem at all. Will leave it here — door is open whenever it makes sense.\n\nLyth Elkour\nUplink Ads\nuplinkads.com"

log_entry "day14_followups_sent" "Uplink Ads" "med-spa-outreach" \
  "Day 14: $D14_SENT sent, $D14_FAIL failed" \
  "$([ $D14_FAIL -eq 0 ] && echo success || echo partial)"

echo ""

# ── DBF Wave 3 iMessages ───────────────────────────────────────────────────────
echo "=== DBF WAVE 3 iMESSAGES (10 SVJ owners) ==="

python3 - "$DBF_FILE" "$EXEC_LOG" << 'EOF'
import json, subprocess, time, sys
from datetime import datetime

file, log_file = sys.argv[1], sys.argv[2]

with open(file) as f:
    data = json.load(f)

sent = []
failed = []

for contact in data["contacts"]:
    name = contact["first_name"]
    phone = contact["phone"]
    message = contact["message"]

    # Skip if already sent
    if contact.get("sent_date"):
        print(f"  SKIP (already sent): {name} {phone}")
        continue

    guard = subprocess.run(
        [
            "python3",
            "/Users/lythelkour/.openclaw/workspace/scripts/outbound-guard.py",
            "--campaign",
            "dbf",
            "--channel",
            "imessage",
            "--to",
            phone,
            "--body",
            message,
            "--allow-external",
        ],
        capture_output=True, text=True, timeout=10
    )
    if guard.returncode != 0:
        print(f"  BLOCKED: {name} ({phone}): {guard.stderr.strip()[:120]}")
        failed.append(name)
        continue

    result = subprocess.run(
        ["imsg", "send", "--to", phone, "--message", message],
        capture_output=True, text=True, timeout=30
    )

    if result.returncode == 0:
        print(f"  SENT: {name} ({phone})")
        sent.append(name)
        contact["sent_date"] = datetime.now().date().isoformat()
    else:
        err = result.stderr.strip()[:80]
        print(f"  FAIL: {name} ({phone}): {err}")
        failed.append(name)

    time.sleep(3)

data["status"] = "sent" if not failed else "partial"
data["sent_date"] = datetime.now().date().isoformat()
with open(file, "w") as f:
    json.dump(data, f, indent=2)

entry = {
    "timestamp": datetime.now().astimezone().isoformat(),
    "action": "dbf_wave3_imessages_sent",
    "client": "Digital Barn Finds",
    "project": "dbf-wave3-outreach",
    "result": f"{len(sent)}/{len(data['contacts'])} DBF Wave 3 iMessages sent. Failed: {failed}",
    "status": "success" if not failed else "partial"
}
with open(log_file, "a") as f:
    f.write(json.dumps(entry) + "\n")

print(f"\nDBF Wave 3: {len(sent)} sent, {len(failed)} failed")
EOF

echo ""
echo "=== DONE. Check execution_log.jsonl for proof. ==="
