#!/usr/bin/env python3
"""
task-reconciler.py — Daily TASK.md auto-reconciler.

What it does:
  1. Reads data/task_registry.json (source of truth for tasks)
  2. Reads data/execution_log.jsonl (proof of work done)
  3. Rebuilds the ACTIVE, QUEUED, BACKGROUND, and COMPLETED tables
  4. Marks stale tasks (no execution_log entry in >3 days)
  5. Marks blocked tasks (blocker field set)
  6. Marks completed tasks (status=done in registry)
  7. Backs up the current TASK.md before overwriting
  8. Writes a clean TASK.md

Usage:
  python3 scripts/task-reconciler.py [--dry-run]

Flags:
  --dry-run    Print new TASK.md to stdout without writing
"""

import json, sys, shutil
from datetime import datetime, timedelta, timezone
from pathlib import Path
from collections import defaultdict

WORKSPACE   = Path(__file__).parent.parent
TASK_FILE   = WORKSPACE / "TASK.md"
REGISTRY    = WORKSPACE / "data" / "task_registry.json"
EXEC_LOG    = WORKSPACE / "data" / "execution_log.jsonl"
BACKUP_DIR  = WORKSPACE / "data" / "task-backups"

DRY_RUN = "--dry-run" in sys.argv
NOW     = datetime.now(timezone.utc)
TODAY   = NOW.strftime("%Y-%m-%d")
TODAY_DISPLAY = NOW.strftime("%Y-%m-%d (%A %I:%M %p CT)")

BACKUP_DIR.mkdir(parents=True, exist_ok=True)

print(f"[task-reconciler] Starting | dry_run={DRY_RUN} | date={TODAY}")


# ── 1. Load task registry ────────────────────────────────────────────────────

if not REGISTRY.exists():
    print(f"[task-reconciler] ERROR: {REGISTRY} not found")
    sys.exit(1)

with open(REGISTRY) as f:
    registry = json.load(f)

tasks = registry if isinstance(registry, list) else registry.get("tasks", [])
print(f"[task-reconciler] Loaded {len(tasks)} tasks from registry")


# ── 2. Load execution log — build last-touched map ──────────────────────────

last_touched  = defaultdict(str)   # task_id → last ISO date
completed_ids = set()

if EXEC_LOG.exists():
    with open(EXEC_LOG) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
                tid = entry.get("task_id") or entry.get("client") or ""
                ts  = entry.get("timestamp", "")[:10]
                if tid and ts > last_touched[tid]:
                    last_touched[tid] = ts
                # Mark completed if result=done
                if entry.get("result") in ("done", "completed", "success") and tid:
                    completed_ids.add(tid)
            except Exception:
                pass

print(f"[task-reconciler] Execution log: {len(last_touched)} touched tasks, {len(completed_ids)} completed")


# ── 3. Classify tasks ────────────────────────────────────────────────────────

STALE_DAYS = 3

active    = []
queued    = []
background= []
completed = []

for t in tasks:
    tid     = t.get("id", t.get("task_id", ""))
    status  = t.get("status", "todo").lower()
    blocker = t.get("blocker", t.get("blocked_by", ""))
    last    = last_touched.get(tid, "")
    stale   = last and (NOW - datetime.fromisoformat(last + "T00:00:00+00:00")).days > STALE_DAYS

    # Determine effective status
    if status in ("done", "completed", "complete"):
        completed.append(t)
    elif status == "background":
        background.append(t)
    elif blocker:
        t["_effective"] = "blocked"
        t["_stale"] = stale
        queued.append(t)
    elif status in ("todo", "in_progress", "active"):
        t["_effective"] = "stale" if stale else "active"
        t["_stale"] = stale
        active.append(t)
    else:
        t["_effective"] = status
        t["_stale"] = stale
        queued.append(t)

# Sort active: stale last, then by priority desc
def sort_key(t):
    stale_flag = 1 if t.get("_stale") else 0
    priority   = t.get("priority", 5)
    if isinstance(priority, str):
        priority = {"high": 1, "medium": 2, "low": 3}.get(priority.lower(), 5)
    return (stale_flag, priority)

active.sort(key=sort_key)
queued.sort(key=lambda t: (0 if t.get("blocker") else 1, sort_key(t)))


# ── 4. Build TASK.md content ─────────────────────────────────────────────────

def row(t, show_blocker=False):
    tid      = t.get("id", t.get("task_id", "—"))
    name     = t.get("name", t.get("title", "Untitled"))
    status   = t.get("status", "todo")
    blocker  = t.get("blocker", t.get("blocked_by", ""))
    next_act = t.get("next_action", t.get("next_step", "—"))
    impact   = t.get("dollar_impact", t.get("impact", "—"))
    stale    = " ⚠ STALE" if t.get("_stale") else ""
    eff      = t.get("_effective", status)

    status_display = {
        "active":    "Active",
        "in_progress": "In Progress",
        "todo":      "Todo",
        "blocked":   f"BLOCKED — {blocker}" if blocker else "Blocked",
        "stale":     f"STALE{stale}",
        "queued":    "Queued",
    }.get(eff, eff.title())

    if show_blocker and blocker:
        return f"| `{tid}` | **{name}** | {status_display} | {next_act} | {impact} |"
    return f"| `{tid}` | **{name}** | {status_display}{stale} | {next_act} | {impact} |"

lines = []
lines.append(f"_Last updated: {TODAY_DISPLAY} — auto-reconciled by task-reconciler.py_\n")

# Active
lines.append("## ACTIVE — Work on these NOW\n")
lines.append("| ID | Task | Status | Next Action | $ Impact |")
lines.append("|---|------|--------|-------------|----------|")
for t in active:
    lines.append(row(t))
if not active:
    lines.append("| — | No active tasks | — | — | — |")
lines.append("")

# Queued / Blocked
lines.append("## QUEUED / BLOCKED\n")
lines.append("| ID | Task | Status | Next Action | $ Impact |")
lines.append("|---|------|--------|-------------|----------|")
for t in queued:
    lines.append(row(t, show_blocker=True))
if not queued:
    lines.append("| — | Queue empty | — | — | — |")
lines.append("")

# Background
if background:
    lines.append("## BACKGROUND — Keep running\n")
    for t in background:
        name = t.get("name", t.get("title", ""))
        lines.append(f"- {name}")
    lines.append("")

# Completed (last 7 days only)
recent_done = [
    t for t in completed
    if t.get("completed_date", t.get("done_date", "")) >= (NOW - timedelta(days=7)).strftime("%Y-%m-%d")
]
if recent_done:
    lines.append("## COMPLETED (Last 7 Days)\n")
    for t in recent_done:
        name  = t.get("name", t.get("title", ""))
        ddate = t.get("completed_date", t.get("done_date", ""))
        lines.append(f"- [x] {name} — {ddate}")
    lines.append("")

# Metrics stub
lines.append("## METRICS\n")
lines.append(f"- Active tasks: {len(active)} ({sum(1 for t in active if t.get('_stale'))} stale)")
lines.append(f"- Queued/blocked: {len(queued)}")
lines.append(f"- Completed (7d): {len(recent_done)}")
lines.append(f"- Reconciled: {TODAY}")

content = "\n".join(lines) + "\n"


# ── 5. Write output ──────────────────────────────────────────────────────────

if DRY_RUN:
    print("\n" + "="*60)
    print(content)
    print("="*60)
    print("[task-reconciler] DRY RUN — nothing written")
else:
    # Backup current TASK.md
    if TASK_FILE.exists():
        backup = BACKUP_DIR / f"TASK-{TODAY}-{NOW.strftime('%H%M%S')}.md"
        shutil.copy2(TASK_FILE, backup)
        print(f"[task-reconciler] Backed up TASK.md → {backup.name}")

    with open(TASK_FILE, "w") as f:
        f.write(content)
    print(f"[task-reconciler] Wrote new TASK.md ({len(lines)} lines)")

    # Append to execution log
    exec_entry = {
        "timestamp": NOW.isoformat(),
        "action": "task_reconcile",
        "client": "internal",
        "detail": f"TASK.md reconciled. Active: {len(active)}, Queued: {len(queued)}, Completed: {len(recent_done)}",
        "result": "success",
        "files_updated": [str(TASK_FILE)],
    }
    with open(EXEC_LOG, "a") as f:
        f.write(json.dumps(exec_entry) + "\n")

print(f"\n[task-reconciler] Done. Active={len(active)} Queued={len(queued)} Completed={len(recent_done)}")
