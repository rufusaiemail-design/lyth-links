#!/usr/bin/env python3
"""
bounce-scanner.py — Daily bounce scanner for Uplink Ads outreach campaigns.

Strategy:
  - gog search returns thread-root messages, not individual replies.
  - Actual mailer-daemon bounces have their own standalone thread IDs and
    appear in INBOX (not SENT) with labels CATEGORY_UPDATES or INBOX.
  - We search in:inbox and filter by FROM field after fetching each message.

Usage:
  python3 scripts/bounce-scanner.py [--dry-run] [--days 3]
"""

import subprocess, json, re, sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

WORKSPACE = Path(__file__).parent.parent
SENT_LOG  = WORKSPACE / "outreach" / "sent-log.json"
LOG_DIR   = WORKSPACE / "logs"
EXEC_LOG  = WORKSPACE / "data" / "execution_log.jsonl"

DRY_RUN = "--dry-run" in sys.argv
DAYS    = int(sys.argv[sys.argv.index("--days") + 1]) if "--days" in sys.argv else 1

LOG_DIR.mkdir(parents=True, exist_ok=True)
TODAY = datetime.now(timezone.utc).strftime("%Y-%m-%d")

print(f"[bounce-scanner] Starting | dry_run={DRY_RUN} | days={DAYS}")

def run(cmd):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    return r.stdout.strip(), r.stderr.strip()


# ── 1. Fetch inbox messages (bounces land here, not in SENT) ────────────────
# Get a broad inbox list, then filter by FROM mailer-daemon after fetching

out, _ = run('gog gmail search "in:inbox" -a lyth@uplinkads.com --plain --limit 100')

lines = [l for l in out.splitlines() if l and not l.startswith("ID") and not l.startswith("#")]
print(f"[bounce-scanner] Inbox messages to check: {len(lines)}")

bounce_events = []

for line in lines:
    parts = line.split("\t")
    if len(parts) < 4:
        continue
    msg_id   = parts[0].strip()
    msg_date = parts[1].strip()[:10] if len(parts) > 1 else TODAY
    from_col = parts[2].strip() if len(parts) > 2 else ""

    # Quick pre-filter: skip if FROM doesn't look like mailer-daemon/postmaster
    if not any(x in from_col.lower() for x in ["mailer-daemon", "postmaster", "mail delivery"]):
        continue

    # Fetch full message body
    body_out, _ = run(f'gog gmail get {msg_id} -a lyth@uplinkads.com --plain 2>&1')

    # Confirm it's actually a bounce
    bounce_keywords = ["address not found", "does not exist", "delivery status notification",
                       "undelivered", "failed to deliver", "no such user", "mailbox unavailable",
                       "group you tried to contact", "couldn't be found"]
    if not any(kw in body_out.lower() for kw in bounce_keywords):
        continue

    # Extract the failed email address
    EXCLUDE_ADDRS = {"lyth@uplinkads.com", "mailer-daemon@googlemail.com",
                     "mailer-daemon@google.com", "postmaster@google.com"}
    ADDR_PATTERNS = [
        r"wasn't delivered to\s+([^\s]+@[^\s\.][^\s]+)",
        r"tried to reach\s+([^\s]+@[^\s\.][^\s]+)",
        r"reach does not exist.*?to\s+([^\s]+@[^\s]+)",
        r"message to\s+([^\s]+@[^\s\.][^\s]+)\s+failed",
        r"for\s+<([a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,})>",
        r"To:\s+([a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,})",
        r"<([a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,})>",
    ]
    failed_email = None
    for pattern in ADDR_PATTERNS:
        m = re.search(pattern, body_out, re.IGNORECASE | re.DOTALL)
        if m:
            candidate = m.group(1).strip().strip("<>.,;")
            # Exclude the account itself
            if candidate.lower() != "lyth@uplinkads.com":
                failed_email = candidate.lower()
                break

    # Classify reason
    body_lower = body_out.lower()
    if "does not exist" in body_lower or "no such user" in body_lower or "address not found" in body_lower:
        reason = "Address does not exist"
    elif "group" in body_lower and "permission" in body_lower:
        reason = "Google Group — no post permission"
    elif "mailbox full" in body_lower or "over quota" in body_lower:
        reason = "Mailbox full / over quota"
    elif "spam" in body_lower or "policy violation" in body_lower:
        reason = "Rejected — spam/policy"
    elif "rate limit" in body_lower or "too many" in body_lower:
        reason = "Rate limited"
    else:
        reason = "Delivery failure (unknown reason)"

    if failed_email:
        bounce_events.append({
            "msg_id": msg_id,
            "failed_email": failed_email,
            "reason": reason,
            "date": TODAY,
        })
        print(f"  [bounce] {failed_email} — {reason}")
    else:
        # Still a bounce but couldn't parse address — log the msg_id
        print(f"  [bounce-no-addr] msg {msg_id} confirmed bounce but email not extracted | from: {from_col}")
        bounce_events.append({
            "msg_id": msg_id,
            "failed_email": None,
            "reason": reason,
            "date": TODAY,
            "parse_error": True,
        })

print(f"[bounce-scanner] Parsed {len(bounce_events)} bounce events "
      f"({sum(1 for e in bounce_events if e.get('failed_email'))} with email address)")


# ── 2. Update sent-log.json ──────────────────────────────────────────────────

updated_records = []

if SENT_LOG.exists():
    with open(SENT_LOG) as f:
        sent_data = json.load(f)

    bounce_map = {
        e["failed_email"]: e
        for e in bounce_events
        if e.get("failed_email")
    }

    for record in sent_data:
        email = record.get("email", "").lower()
        if email in bounce_map and record.get("status") != "bounced":
            ev = bounce_map[email]
            record["status"] = "bounced"
            record["bounce_reason"] = ev["reason"]
            record["bounce_confirmed"] = ev["date"]
            record["needs_replacement_email"] = True
            updated_records.append(record)
            print(f"  [update] {record.get('name')} ({email}) → bounced")

    if not DRY_RUN and updated_records:
        with open(SENT_LOG, "w") as f:
            json.dump(sent_data, f, indent=2)
        print(f"[bounce-scanner] Updated {len(updated_records)} records in sent-log.json")
    elif DRY_RUN:
        print(f"[bounce-scanner] DRY RUN — would update {len(updated_records)} records")
else:
    print(f"[bounce-scanner] sent-log.json not found — skipping")
    sent_data = []


# ── 3. Write daily summary ───────────────────────────────────────────────────

needs_replacement = [
    {"name": r.get("name"), "email": r.get("email"), "bounce_reason": r.get("bounce_reason")}
    for r in updated_records
]

summary = {
    "scan_date": TODAY,
    "dry_run": DRY_RUN,
    "days_scanned": DAYS,
    "bounce_events_found": len(bounce_events),
    "sent_log_records_updated": len(updated_records),
    "needs_replacement_email": needs_replacement,
    "bounce_detail": [e for e in bounce_events if not e.get("parse_error")],
}

summary_path = LOG_DIR / f"bounce-scan-{TODAY}.json"
if not DRY_RUN:
    with open(summary_path, "w") as f:
        json.dump(summary, f, indent=2)
    exec_entry = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "action": "bounce_scan",
        "client": "all",
        "detail": f"Bounce scan: {len(bounce_events)} bounces found, {len(updated_records)} records updated.",
        "result": "success",
        "files_updated": [str(SENT_LOG), str(summary_path)],
    }
    with open(EXEC_LOG, "a") as f:
        f.write(json.dumps(exec_entry) + "\n")

print(f"\n[bounce-scanner] Done.")
print(f"  Bounce events found:  {len(bounce_events)}")
print(f"  Records updated:      {len(updated_records)}")
print(f"  Need new email:       {len(needs_replacement)}")
if not DRY_RUN and not needs_replacement:
    print("  No new bounces since last run.")
for r in needs_replacement:
    print(f"    ✗ {r['name']} — {r['email']} — {r['bounce_reason']}")


# ── 4. Update Google Sheets (if client sheets.json configured) ──────────────

def sheets_update_bounce(client_key, bounced_records):
    """
    For each bounced record, find the matching row in the client's
    Sheets outreach tracker and update the status column.
    Only runs if clients/<key>/sheets.json has a valid sheet_id.
    """
    import subprocess as sp

    cfg_path = WORKSPACE / "clients" / client_key / "sheets.json"
    if not cfg_path.exists():
        return

    with open(cfg_path) as f:
        sheets_cfg = json.load(f)

    sheet_id = sheets_cfg.get("sheets", {}).get("prospect_tracker") or \
               sheets_cfg.get("sheets", {}).get("a_list_outreach")
    account  = sheets_cfg.get("account", "lyth@uplinkads.com")
    tab      = sheets_cfg.get("outreach_tab", "Outreach Sent")

    if not sheet_id:
        return

    # Read email column (col D = index 4, 1-based) to find matching rows
    result = sp.run(
        f'gog sheets get "{sheet_id}" "{tab}!A:J" -a {account} --plain',
        shell=True, capture_output=True, text=True
    )
    rows = [line.split("\t") for line in result.stdout.strip().splitlines()]

    email_set = {r.get("email","").lower() for r in bounced_records}
    updates = []

    for i, row in enumerate(rows[1:], start=2):  # skip header, rows are 1-indexed
        if len(row) < 4:
            continue
        # Business name is col B (index 1); check if any bounced email matches
        # The sheet stores business names not emails, so we match on name
        biz_name = row[1].strip().lower() if len(row) > 1 else ""
        for rec in bounced_records:
            rec_name = rec.get("name","").lower()
            if rec_name and (rec_name in biz_name or biz_name in rec_name):
                # Update Notes column (col J = index 10)
                note = f"BOUNCED {TODAY}: {rec.get('bounce_reason','')}"
                sp.run(
                    f'gog sheets update "{sheet_id}" "{tab}!J{i}" "{note}" -a {account}',
                    shell=True, capture_output=True, text=True
                )
                updates.append({"row": i, "name": rec.get("name"), "note": note})
                print(f"  [sheets] Updated row {i}: {rec.get('name')} → {note}")
                break

    if updates:
        # Log to execution log
        exec_entry = {
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "action": "sheets_bounce_update",
            "client": client_key,
            "detail": f"Updated {len(updates)} bounce rows in Sheets tab '{tab}'",
            "result": "success",
            "sheet_id": sheet_id,
            "tab": tab,
            "rows_updated": len(updates),
        }
        with open(EXEC_LOG, "a") as f:
            f.write(json.dumps(exec_entry) + "\n")

    return updates

# Run Sheets update for each client that has configured sheets
if not DRY_RUN and updated_records:
    for client_dir in (WORKSPACE / "clients").iterdir():
        if (client_dir / "sheets.json").exists():
            sheets_update_bounce(client_dir.name, updated_records)
