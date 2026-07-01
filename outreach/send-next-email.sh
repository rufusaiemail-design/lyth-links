#!/bin/bash
# send-next-email.sh
# Sends the next unsent email from the OpenClaw prospect queue
# Called by cron: 3x per hour, Mon-Fri 9AM-5PM CT
# Sends from lyth@uplinkads.com via gog CLI

QUEUE="/Users/lythelkour/.openclaw/workspace/outreach/send-queue.json"
SENT_LOG="/Users/lythelkour/.openclaw/workspace/outreach/sent-log.json"
EMAIL_BATCH1="/Users/lythelkour/.openclaw/workspace/outreach/openclaw-agent-emails-v2.md"
EMAIL_BATCH2="/Users/lythelkour/.openclaw/workspace/outreach/openclaw-agent-emails-v2.md"
EXEC_LOG="/Users/lythelkour/.openclaw/workspace/data/execution_log.jsonl"
ACCOUNT="lyth@uplinkads.com"

# Initialize sent log if missing
if [ ! -f "$SENT_LOG" ]; then
  echo "[]" > "$SENT_LOG"
fi

# Get list of already-sent emails
SENT_EMAILS=$(python3 -c "
import json
with open('$SENT_LOG') as f:
    sent = json.load(f)
print('\n'.join([s['email'].lower() for s in sent]))
")

# Get next unsent prospect
NEXT=$(python3 -c "
import json, sys

with open('$QUEUE') as f:
    q = json.load(f)

sent_emails = '''$SENT_EMAILS'''.strip().split('\n')
sent_emails = [e.strip() for e in sent_emails if e.strip()]

for p in q['sendable']:
    if p['email'].lower().strip() not in sent_emails:
        print(json.dumps(p))
        sys.exit(0)

print('DONE')
")

if [ "$NEXT" = "DONE" ]; then
  echo "$(date): All prospects sent. Queue complete." >> /Users/lythelkour/.openclaw/workspace/outreach/send-cron.log
  exit 0
fi

NAME=$(echo "$NEXT" | python3 -c "import json,sys; p=json.load(sys.stdin); print(p['name'])")
EMAIL=$(echo "$NEXT" | python3 -c "import json,sys; p=json.load(sys.stdin); print(p['email'])")

echo "$(date): Sending to $NAME <$EMAIL>"

# Extract email body and subject for this prospect from the markdown files
EMAIL_CONTENT=$(python3 << PYEOF
import re, sys

name = """$NAME"""
files = ["$EMAIL_BATCH1", "$EMAIL_BATCH2"]

for filepath in files:
    try:
        with open(filepath) as f:
            content = f.read()
    except:
        continue

    # Split into sections by ## heading
    sections = re.split(r'\n## \d+\.', content)
    for section in sections:
        # Check if this section is for our prospect
        first_line = section.strip().split('\n')[0].strip()
        # Match name loosely
        name_clean = name.lower().replace("'","").replace(".","").replace("(","").replace(")","").strip()
        first_line_clean = first_line.lower().replace("'","").replace(".","").replace("(","").replace(")","").strip()
        if name_clean in first_line_clean or first_line_clean in name_clean:
            # Extract subject
            subj_match = re.search(r'\*\*Subject:\*\*\s*(.+)', section)
            subject = subj_match.group(1).strip() if subj_match else "A private AI operating system — worth a look"
            # Extract body: everything after the --- separator, before the final ---
            body_match = re.search(r'---\s*\n(.*?)\n---', section, re.DOTALL)
            if body_match:
                body = body_match.group(1).strip()
                print(f"SUBJECT:{subject}")
                print(f"BODY:{body}")
                sys.exit(0)

# Fallback
print("SUBJECT:A private AI operating system — worth a look")
print("BODY:I built something that might be relevant to how you operate. Text me if you want to see it: +18324060338\n\n— Lyth")
PYEOF
)

SUBJECT=$(echo "$EMAIL_CONTENT" | grep "^SUBJECT:" | sed 's/^SUBJECT://')
BODY=$(echo "$EMAIL_CONTENT" | grep -A 999 "^BODY:" | sed 's/^BODY://')

if [ -z "$SUBJECT" ]; then
  SUBJECT="A private AI operating system — worth a look"
fi

if [ -z "$BODY" ]; then
  BODY="I built something that might be relevant to how you operate. Text me if you want to see it: +18324060338

— Lyth"
fi

# Send via gog
SEND_RESULT=$(gog gmail send \
  --to "$EMAIL" \
  --subject "$SUBJECT" \
  --body "$BODY" \
  --account "$ACCOUNT" 2>&1)

SEND_EXIT=$?

TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ $SEND_EXIT -eq 0 ]; then
  # Log to sent-log.json
  python3 -c "
import json
with open('$SENT_LOG') as f:
    sent = json.load(f)
sent.append({
    'name': '''$NAME''',
    'email': '''$EMAIL''',
    'sent_at': '$TIMESTAMP',
    'status': 'sent'
})
with open('$SENT_LOG', 'w') as f:
    json.dump(sent, f, indent=2)
"
  # Log to execution_log
  echo "{\"timestamp\":\"$TIMESTAMP\",\"action\":\"openclaw_outreach_email_sent\",\"recipient\":\"$NAME\",\"email\":\"$EMAIL\",\"subject\":\"$SUBJECT\",\"result\":\"success\"}" >> "$EXEC_LOG"
  echo "$(date): SENT to $NAME <$EMAIL>" >> /Users/lythelkour/.openclaw/workspace/outreach/send-cron.log
else
  echo "{\"timestamp\":\"$TIMESTAMP\",\"action\":\"openclaw_outreach_email_failed\",\"recipient\":\"$NAME\",\"email\":\"$EMAIL\",\"error\":\"$SEND_RESULT\",\"result\":\"fail\"}" >> "$EXEC_LOG"
  echo "$(date): FAILED $NAME <$EMAIL> — $SEND_RESULT" >> /Users/lythelkour/.openclaw/workspace/outreach/send-cron.log
fi
