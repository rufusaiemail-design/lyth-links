#!/usr/bin/env bash
# OpenClaw Gateway Watchdog
# Runs every 60s via ~/Library/LaunchAgents/ai.openclaw.gateway-watchdog.plist
# Auto-recovers gateway when offline; alerts Lyth only when auto-recovery is unsafe or fails.

set -uo pipefail

OPENCLAW=/opt/homebrew/bin/openclaw
IMSG=/opt/homebrew/bin/imsg
LYTH_PHONE="+18324060338"

LOG_DIR="$HOME/Library/Logs/openclaw"
LOG="$LOG_DIR/watchdog.log"
EXEC_LOG="$HOME/.openclaw/workspace/data/execution_log.jsonl"
COOLDOWN_FILE="/tmp/openclaw-watchdog.cooldown"
ALERT_COOLDOWN_SEC=900   # 15 min between alerts for same condition
RECOVERY_COOLDOWN_SEC=120  # 2 min between auto-recovery attempts

mkdir -p "$LOG_DIR"

now_epoch() { date +%s; }
now_iso() { date -u +'%Y-%m-%dT%H:%M:%SZ'; }

log() {
  echo "[$(now_iso)] $*" >> "$LOG"
}

exec_log() {
  local action="$1" detail="$2"
  printf '{"timestamp":"%s","action":"%s","detail":%s}\n' \
    "$(date +'%Y-%m-%dT%H:%M:%S%z')" \
    "$action" \
    "$(printf '%s' "$detail" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" \
    >> "$EXEC_LOG" 2>/dev/null || true
}

notify_lyth() {
  local condition="$1" msg="$2"
  local now last
  now=$(now_epoch)
  last=0
  if [[ -f "${COOLDOWN_FILE}.${condition}" ]]; then
    last=$(cat "${COOLDOWN_FILE}.${condition}" 2>/dev/null || echo 0)
  fi
  if (( now - last > ALERT_COOLDOWN_SEC )); then
    echo "$now" > "${COOLDOWN_FILE}.${condition}"
    if [[ -x "$IMSG" ]]; then
      "$IMSG" send "$LYTH_PHONE" "$msg" >> "$LOG" 2>&1 || log "imsg send failed"
      log "ALERT sent ($condition): $msg"
    else
      log "ALERT (imsg not found, would have sent): $msg"
    fi
  else
    log "ALERT suppressed by cooldown ($condition): $msg"
  fi
}

is_healthy() {
  # Fast TCP probe first
  if ! /usr/bin/nc -z -G 2 127.0.0.1 18789 2>/dev/null; then
    return 1
  fi
  # HTTP probe — gateway responds with HTML or auth challenge when up
  if ! /usr/bin/curl -s -m 3 -o /dev/null http://127.0.0.1:18789/ 2>/dev/null; then
    return 1
  fi
  return 0
}

config_valid() {
  "$OPENCLAW" config validate 2>&1 | grep -qE 'Config valid'
}

launchagent_loaded() {
  /bin/launchctl list 2>/dev/null | /usr/bin/grep -q '^[0-9-]\+	[0-9]\+	ai\.openclaw\.gateway$'
}

# ---------------- main ----------------

if is_healthy; then
  exit 0
fi

log "Gateway unhealthy — beginning triage"

# 1. Config validity is the highest-priority gate. If config is invalid,
#    auto-restart will just crash-loop. Alert and bail.
if ! config_valid; then
  CONFIG_ERR=$("$OPENCLAW" config validate 2>&1 | head -5 | tr '\n' ' ' | sed 's/  */ /g')
  log "Config invalid — refusing to auto-recover: $CONFIG_ERR"
  exec_log "gateway_watchdog_blocked" "config_invalid: $CONFIG_ERR"
  notify_lyth "config_invalid" "🚨 Rufus offline: config invalid. Auto-recovery skipped (would crash-loop). $CONFIG_ERR"
  exit 1
fi

# 2. Cooldown on auto-recovery attempts so we don't churn launchd if a fix
#    isn't actually working.
NOW=$(now_epoch)
LAST_RECOVERY=0
if [[ -f "${COOLDOWN_FILE}.recovery" ]]; then
  LAST_RECOVERY=$(cat "${COOLDOWN_FILE}.recovery" 2>/dev/null || echo 0)
fi
if (( NOW - LAST_RECOVERY < RECOVERY_COOLDOWN_SEC )); then
  log "Auto-recovery on cooldown — skipping this cycle"
  exit 0
fi
echo "$NOW" > "${COOLDOWN_FILE}.recovery"

# 3. If LaunchAgent unloaded (the post-update failure mode), reinstall.
if ! launchagent_loaded; then
  log "LaunchAgent unloaded — reinstalling"
  exec_log "gateway_watchdog_action" "launchagent_reinstall"
  "$OPENCLAW" gateway install >> "$LOG" 2>&1 || log "gateway install returned non-zero"
fi

# 4. Restart the gateway.
log "Restarting gateway"
"$OPENCLAW" gateway restart >> "$LOG" 2>&1 || log "gateway restart returned non-zero"
/bin/sleep 5

# 5. Verify.
if is_healthy; then
  log "Gateway auto-recovery succeeded"
  exec_log "gateway_watchdog_recovered" "auto_recovery_ok"
  # Reset cooldown on success
  /bin/rm -f "${COOLDOWN_FILE}.recovery"
  # Don't notify Lyth on routine successful recovery — keep it quiet
  exit 0
fi

# 6. Still down. Escalate.
log "Auto-recovery failed — escalating"
exec_log "gateway_watchdog_failed" "auto_recovery_failed_after_install_and_restart"
notify_lyth "recovery_failed" "🚨 Rufus offline + auto-recovery FAILED. Check ~/Library/Logs/openclaw/watchdog.log + run openclaw doctor."
exit 2
