#!/usr/bin/env python3
"""Strip Anthropic extended-thinking blocks from an OpenClaw session JSONL.

When thinking signatures are missing/truncated in stored transcripts, Anthropic
rejects the next request: Invalid `signature` in `thinking` block.

Usage:
  python3 scripts/openclaw-strip-thinking-from-session.py ~/.openclaw/agents/main/sessions/<id>.jsonl

Creates <path>.thinking-strip.bak then rewrites in place.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path


def strip_line(line: str) -> str:
    line = line.strip()
    if not line:
        return line
    try:
        obj = json.loads(line)
    except json.JSONDecodeError:
        return line
    if obj.get("type") != "message":
        return line
    msg = obj.get("message") or {}
    if msg.get("role") != "assistant":
        return line
    content = msg.get("content")
    if not isinstance(content, list):
        return line
    newc = [b for b in content if not (isinstance(b, dict) and b.get("type") == "thinking")]
    if len(newc) == len(content):
        return line
    msg["content"] = newc
    obj["message"] = msg
    return json.dumps(obj, ensure_ascii=False)


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    p = Path(sys.argv[1]).expanduser()
    if not p.is_file():
        print(f"Not a file: {p}", file=sys.stderr)
        return 1
    bak = p.with_suffix(p.suffix + ".thinking-strip.bak")
    shutil.copy2(p, bak)
    text = p.read_text(encoding="utf-8", errors="replace")
    out: list[str] = []
    changed = 0
    for raw in text.splitlines():
        s = raw.strip()
        if not s:
            out.append("")
            continue
        newl = strip_line(s)
        if newl != s:
            changed += 1
        out.append(newl)
    p.write_text("\n".join(out) + ("\n" if out else ""), encoding="utf-8")
    print(f"Wrote {p} (backup {bak.name}, assistant messages stripped: {changed})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
