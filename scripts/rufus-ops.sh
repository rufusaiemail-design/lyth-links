#!/bin/bash
# rufus-ops.sh — Rufus operational infrastructure
# Usage:
#   rufus-ops.sh health          — Full system health check
#   rufus-ops.sh can-send        — Check if outbound is allowed right now
#   rufus-ops.sh can-send email  — Check specific channel
#   rufus-ops.sh deploy <slug>   — Deploy a project from registry
#   rufus-ops.sh log <json>      — Append to execution log
#   rufus-ops.sh today           — Show today's execution log entries
#   rufus-ops.sh failed          — Show failed actions in last 24h

set -euo pipefail

WORKSPACE="$HOME/.openclaw/workspace"
DATA_DIR="$WORKSPACE/data"
EXEC_LOG="$DATA_DIR/execution_log.jsonl"
PROJECT_REG="$DATA_DIR/project_registry.json"
CLIENT_REG="$DATA_DIR/client_registry.json"
LEAD_REG="$DATA_DIR/lead_registry.json"
POST_REG="$DATA_DIR/post_registry.json"
ENV_FILE="$WORKSPACE/.env"
TZ="America/Chicago"

export TZ

now_ct() { date +"%Y-%m-%dT%H:%M:%S%z"; }
now_hour() { date +"%H%M"; }
now_dow() { date +"%u"; } # 1=Mon, 7=Sun

# ─── can_send_now ───────────────────────────────────────────────
# Returns 0 (true) if outbound is allowed, 1 if blocked.
# Prints reason to stdout.
can_send_now() {
  local channel="${1:-any}"
  local override="${2:-false}"
  local hour dow

  if [ "$override" = "true" ]; then
    echo "ALLOWED: override=true"
    return 0
  fi

  hour=$(now_hour)
  dow=$(now_dow)

  # Hard day enforcement: ONLY Tue-Fri (2-5) for any outbound.
  # Mon=1, Tue=2, Wed=3, Thu=4, Fri=5, Sat=6, Sun=7
  case "$channel" in
    meta_post|ig_post|fb_post|internal_reminder|crm_note)
      : # social/internal allowed any day
      ;;
    *)
      # Email, SMS, DM — Tue-Fri only, hard block
      if [ "$dow" -eq 1 ]; then
        echo "BLOCKED: Monday — outreach not allowed. Queue for Tuesday."
        return 1
      fi
      if [ "$dow" -ge 6 ]; then
        echo "BLOCKED: Weekend ($dow) — outreach not allowed. Queue for Tuesday."
        return 1
      fi
      ;;
  esac

  # Weekday time window: 0900-1730 CT
  if [ "$hour" -lt 900 ]; then
    echo "BLOCKED: Before send window (current: $(date +%H:%M) CT, window opens 9:00 AM). Queue for 9 AM CT."
    return 1
  fi

  if [ "$hour" -ge 1730 ]; then
    echo "BLOCKED: After send window (current: $(date +%H:%M) CT, window closed 5:30 PM). Queue for tomorrow 9 AM CT."
    return 1
  fi

  echo "ALLOWED: $(date +%H:%M) CT is within send window (8:30 AM - 6:30 PM M-F). Channel: $channel"
  return 0
}

# ─── log_action ─────────────────────────────────────────────────
log_action() {
  local json_str="$1"
  local ts
  ts=$(now_ct)
  echo "{\"timestamp\":\"$ts\",$json_str}" >> "$EXEC_LOG"
}

# ─── deploy_project ─────────────────────────────────────────────
deploy_project() {
  local slug="$1"
  local project_path netlify_site_id

  project_path=$(python3 -c "
import json
with open('$PROJECT_REG') as f:
    reg = json.load(f)
for p in reg['projects']:
    if p['project_slug'] == '$slug':
        print(p.get('local_project_path', ''))
        break
" 2>/dev/null)

  netlify_site_id=$(python3 -c "
import json
with open('$PROJECT_REG') as f:
    reg = json.load(f)
for p in reg['projects']:
    if p['project_slug'] == '$slug':
        print(p.get('netlify_site_id', '') or '')
        break
" 2>/dev/null)

  if [ -z "$project_path" ] || [ ! -d "$project_path" ]; then
    echo "FAIL: Project '$slug' not found in registry or path missing."
    echo "Registered projects:"
    python3 -c "
import json
with open('$PROJECT_REG') as f:
    for p in json.load(f)['projects']:
        print(f\"  {p['project_slug']} -> {p.get('local_project_path','?')} [{p['status']}]\")
"
    return 1
  fi

  echo "Deploying: $slug"
  echo "  Path: $project_path"
  echo "  Netlify Site: ${netlify_site_id:-NOT SET}"

  if [ -z "$netlify_site_id" ]; then
    echo "FAIL: No netlify_site_id in registry. Set it first."
    return 1
  fi

  if ! command -v netlify &>/dev/null && ! command -v npx &>/dev/null; then
    echo "FAIL: netlify-cli not found. Install: npm install -g netlify-cli"
    return 1
  fi

  local deploy_cmd="npx netlify-cli deploy --prod --dir=$project_path --site=$netlify_site_id"
  echo "Running: $deploy_cmd"
  local result
  result=$($deploy_cmd 2>&1) || true
  echo "$result"

  local live_url
  live_url=$(echo "$result" | grep -oE 'https://[^ ]+\.netlify\.app' | head -1 || true)

  if [ -n "$live_url" ]; then
    echo ""
    echo "SUCCESS: Deployed to $live_url"
    echo "Updating project registry..."
    python3 -c "
import json
with open('$PROJECT_REG', 'r') as f:
    reg = json.load(f)
for p in reg['projects']:
    if p['project_slug'] == '$slug':
        p['permanent_live_url'] = '$live_url'
        p['status'] = 'live'
        p['last_updated_at'] = '$(date +%Y-%m-%d)'
with open('$PROJECT_REG', 'w') as f:
    json.dump(reg, f, indent=2)
print('Registry updated.')
"
    log_action "\"action\":\"deploy\",\"project\":\"$slug\",\"url\":\"$live_url\",\"success\":true"
  else
    echo ""
    echo "WARNING: Deploy may have failed or URL not captured."
    echo "Check Netlify dashboard: https://app.netlify.com/sites/$netlify_site_id"
    log_action "\"action\":\"deploy\",\"project\":\"$slug\",\"success\":false,\"error\":\"URL not captured\""
  fi
}

# ─── health_check ───────────────────────────────────────────────
health_check() {
  local pass=0 warn=0 fail=0

  echo "═══════════════════════════════════════════"
  echo "  RUFUS HEALTH CHECK — $(now_ct)"
  echo "═══════════════════════════════════════════"
  echo ""

  # Timezone
  printf "%-40s" "Timezone (America/Chicago):"
  if [ "$(date +%Z)" = "CDT" ] || [ "$(date +%Z)" = "CST" ]; then
    echo "PASS ($(date +%Z))"
    pass=$((pass+1))
  else
    echo "WARN ($(date +%Z) — expected CDT/CST)"
    warn=$((warn+1))
  fi

  # Send window
  printf "%-40s" "Send window status:"
  if can_send_now any false > /dev/null 2>&1; then
    echo "PASS (within window)"
    pass=$((pass+1))
  else
    echo "INFO (outside window — outbound queued)"
    pass=$((pass+1))
  fi

  # Registry files
  for reg in "$CLIENT_REG" "$PROJECT_REG" "$DATA_DIR/task_registry.json" "$LEAD_REG" "$POST_REG"; do
    local name
    name=$(basename "$reg")
    printf "%-40s" "Registry $name:"
    if [ -f "$reg" ]; then
      echo "PASS"
      pass=$((pass+1))
    else
      echo "FAIL (missing)"
      fail=$((fail+1))
    fi
  done

  # Execution log
  printf "%-40s" "Execution log:"
  if [ -f "$EXEC_LOG" ]; then
    local count
    count=$(wc -l < "$EXEC_LOG" | tr -d ' ')
    echo "PASS ($count entries)"
    pass=$((pass+1))
  else
    echo "FAIL (missing)"
    fail=$((fail+1))
  fi

  # .env file
  printf "%-40s" ".env file:"
  if [ -f "$ENV_FILE" ]; then
    echo "PASS"
    pass=$((pass+1))
  else
    echo "FAIL (missing)"
    fail=$((fail+1))
  fi

  # Meta API credentials
  source "$ENV_FILE" 2>/dev/null || true
  printf "%-40s" "META_ACCESS_TOKEN:"
  if [ -n "${META_ACCESS_TOKEN:-}" ]; then
    echo "PASS (set, ${#META_ACCESS_TOKEN} chars)"
    pass=$((pass+1))
  else
    echo "FAIL (not set in .env)"
    fail=$((fail+1))
  fi

  printf "%-40s" "META_PAGE_ID:"
  if [ -n "${META_PAGE_ID:-}" ]; then
    echo "PASS ($META_PAGE_ID)"
    pass=$((pass+1))
  else
    echo "FAIL (not set)"
    fail=$((fail+1))
  fi

  printf "%-40s" "META_IG_USER_ID:"
  if [ -n "${META_IG_USER_ID:-}" ]; then
    echo "PASS ($META_IG_USER_ID)"
    pass=$((pass+1))
  else
    echo "WARN (not set — IG posting will fail)"
    warn=$((warn+1))
  fi

  # Gateway
  printf "%-40s" "OpenClaw gateway:"
  if pgrep -f "openclaw-node" > /dev/null 2>&1; then
    echo "PASS (running)"
    pass=$((pass+1))
  else
    echo "FAIL (not running)"
    fail=$((fail+1))
  fi

  # iMessage
  printf "%-40s" "iMessage CLI:"
  if command -v imsg &>/dev/null; then
    echo "PASS ($(which imsg))"
    pass=$((pass+1))
  else
    echo "FAIL (imsg not found)"
    fail=$((fail+1))
  fi

  # Browser
  printf "%-40s" "Chrome (port 9222):"
  if curl -s http://127.0.0.1:9222/json/version > /dev/null 2>&1; then
    echo "PASS"
    pass=$((pass+1))
  else
    echo "WARN (not responding)"
    warn=$((warn+1))
  fi

  # Netlify CLI
  printf "%-40s" "Netlify CLI:"
  if command -v netlify &>/dev/null || npx netlify-cli --version &>/dev/null 2>&1; then
    echo "PASS"
    pass=$((pass+1))
  else
    echo "WARN (not installed — run: npm i -g netlify-cli)"
    warn=$((warn+1))
  fi

  # Lead sheets
  for sheet in "dbf/leads-tracker.csv" "med_spa_prospects.csv" "luxury_garage_condo_prospects.csv" "GTR_leads_final.csv"; do
    printf "%-40s" "Lead sheet $sheet:"
    if [ -f "$WORKSPACE/$sheet" ]; then
      local lines
      lines=$(wc -l < "$WORKSPACE/$sheet" | tr -d ' ')
      echo "PASS ($lines rows)"
      pass=$((pass+1))
    else
      echo "WARN (not found)"
      warn=$((warn+1))
    fi
  done

  # Failed jobs in last 24h
  printf "%-40s" "Failed actions (24h):"
  if [ -f "$EXEC_LOG" ] && [ -s "$EXEC_LOG" ]; then
    local failures
    failures=$(python3 - "$EXEC_LOG" <<'PYEOF'
import datetime as dt
import json
import sys

log_path = sys.argv[1]
now = dt.datetime.now(dt.timezone.utc)
cutoff = now - dt.timedelta(hours=24)
count = 0

with open(log_path) as f:
    for line in f:
        try:
            entry = json.loads(line)
        except json.JSONDecodeError:
            continue

        failed = entry.get("success") is False or entry.get("status") == "failed"
        if not failed:
            continue

        raw_ts = str(entry.get("timestamp", ""))
        normalized = raw_ts.replace("Z", "+00:00")
        if len(normalized) >= 5 and normalized[-5] in "+-" and normalized[-3] != ":":
            normalized = normalized[:-2] + ":" + normalized[-2:]

        try:
            ts = dt.datetime.fromisoformat(normalized)
        except ValueError:
            continue

        if ts.tzinfo is None:
            ts = ts.replace(tzinfo=dt.timezone.utc)

        if ts.astimezone(dt.timezone.utc) >= cutoff:
            count += 1

print(count)
PYEOF
)
    if [ "$failures" -gt 0 ]; then
      echo "WARN ($failures failures)"
      warn=$((warn+1))
    else
      echo "PASS (0 failures)"
      pass=$((pass+1))
    fi
  else
    echo "PASS (empty log)"
    pass=$((pass+1))
  fi

  echo ""
  echo "═══════════════════════════════════════════"
  echo "  PASS: $pass  |  WARN: $warn  |  FAIL: $fail"
  echo "═══════════════════════════════════════════"

  if [ "$fail" -gt 0 ]; then
    return 1
  fi
  return 0
}

# ─── show_today ─────────────────────────────────────────────────
show_today() {
  local today
  today=$(date +%Y-%m-%d)
  echo "Execution log entries for $today:"
  if [ -f "$EXEC_LOG" ] && [ -s "$EXEC_LOG" ]; then
    grep "$today" "$EXEC_LOG" 2>/dev/null || echo "  (none)"
  else
    echo "  (empty log)"
  fi
}

# ─── show_failed ────────────────────────────────────────────────
show_failed() {
  echo "Failed actions in execution log:"
  if [ -f "$EXEC_LOG" ] && [ -s "$EXEC_LOG" ]; then
    grep '"success":false' "$EXEC_LOG" 2>/dev/null | tail -20 || echo "  (none)"
  else
    echo "  (empty log)"
  fi
}

# ─── push_project ────────────────────────────────────────────────
push_project() {
  local slug="$1"
  local msg="${2:-update}"
  local project_dir="$WORKSPACE/$slug"

  if [ ! -d "$project_dir" ]; then
    echo "FAIL: Project folder not found: $project_dir"
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":false,\"error\":\"folder not found\""
    return 1
  fi

  if [ ! -d "$project_dir/.git" ]; then
    echo "FAIL: Not a git repo. Run: cd $project_dir && git init"
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":false,\"error\":\"not a git repo\""
    return 1
  fi

  cd "$project_dir" || return 1

  local remote
  remote=$(git remote get-url origin 2>/dev/null)
  if [ -z "$remote" ]; then
    echo "FAIL: No remote origin. Need GitHub repo link."
    echo "  Ask Lyth for the GitHub repo URL, then run:"
    echo "  cd $project_dir && git remote add origin <URL> && git push -u origin main"
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":false,\"error\":\"no remote origin\""
    return 1
  fi

  git add .
  local changes
  changes=$(git status --porcelain)
  if [ -z "$changes" ]; then
    echo "OK: Nothing to push — working tree clean."
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":true,\"note\":\"no changes\""
    return 0
  fi

  git commit -m "$msg"
  if git push 2>&1; then
    echo ""
    echo "PUSHED: $slug → $remote"
    echo "  Vercel will auto-deploy within ~60 seconds."
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":true,\"remote\":\"$remote\",\"message\":\"$msg\""
  else
    echo "FAIL: git push failed. Check auth or remote."
    log_action "\"action\":\"push\",\"project\":\"$slug\",\"success\":false,\"error\":\"git push failed\""
    return 1
  fi
}

# ─── init_project ────────────────────────────────────────────────
init_project() {
  local slug="$1"
  local repo_url="$2"
  local project_dir="$WORKSPACE/$slug"

  if [ ! -d "$project_dir" ]; then
    echo "Creating project folder: $project_dir"
    mkdir -p "$project_dir"
  fi

  cd "$project_dir" || return 1

  if [ ! -d ".git" ] || [ ! -f ".git/HEAD" ]; then
    rm -rf .git 2>/dev/null
    git init .
    echo "Git initialized at: $project_dir"
  fi

  if [ -n "$repo_url" ]; then
    git remote remove origin 2>/dev/null
    git remote add origin "$repo_url"
    echo "Remote set: $repo_url"
  fi

  git add -A 2>/dev/null
  if [ -n "$(git status --porcelain)" ]; then
    git commit -m "Initial build"
  fi

  if [ -n "$repo_url" ]; then
    git branch -M main
    git push -u origin main 2>&1 && echo "DONE: Pushed to $repo_url" || echo "WARN: Push failed — check GitHub auth"
  fi

  log_action "\"action\":\"init_project\",\"project\":\"$slug\",\"repo\":\"${repo_url:-none}\",\"success\":true"
  echo ""
  echo "Next steps:"
  echo "  1. If no repo yet: Create private repo on github.com, paste link here"
  echo "  2. Connect repo to Vercel for auto-deploy"
  echo "  3. Say 'push it' whenever you want changes live"
}

# ─── Main dispatcher ────────────────────────────────────────────
case "${1:-help}" in
  health)    health_check ;;
  can-send)  can_send_now "${2:-any}" "${3:-false}" ;;
  deploy)    deploy_project "${2:?Usage: rufus-ops.sh deploy <project-slug>}" ;;
  push)      push_project "${2:?Usage: rufus-ops.sh push <project-slug>}" "${3:-update}" ;;
  init)      init_project "${2:?Usage: rufus-ops.sh init <slug> [github-repo-url]}" "${3:-}" ;;
  log)       log_action "${2:?Usage: rufus-ops.sh log '<json>'}" ;;
  today)     show_today ;;
  failed)    show_failed ;;
  *)
    echo "rufus-ops.sh — Rufus operational infrastructure"
    echo ""
    echo "Commands:"
    echo "  health            Full system health check"
    echo "  can-send [ch]     Check if outbound allowed now"
    echo "  deploy <slug>     Deploy project (Netlify legacy)"
    echo "  push <slug> [msg] Git push to GitHub → Vercel auto-deploys"
    echo "  init <slug> [url] Initialize project folder + git + remote"
    echo "  log '<json>'      Append to execution log"
    echo "  today             Show today's execution log"
    echo "  failed            Show failed actions"
    ;;
esac
