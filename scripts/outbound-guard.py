#!/usr/bin/env python3
"""Fail closed if outbound content crosses campaign or recipient boundaries."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

LYTH_PHONE = "+18324060338"

CAMPAIGN_FORBIDDEN = {
    "dbf": [
        "uplink",
        "med spa",
        "medspa",
        "artavi",
        "ageless",
        "austin med spa",
        "glo laser",
        "lip med spa",
        "paid ads",
        "lead flow",
        "gmail",
        "bounced",
        "prospect list",
    ],
    "uplink-medspa": [
        "lamborghini",
        "aventador",
        "svj",
        "digital barn finds",
        "dbf",
        "sourcing network",
        "private sellers",
    ],
}


def normalize_phone(value: str) -> str:
    digits = re.sub(r"\D", "", value)
    if len(digits) == 10:
        return "+1" + digits
    if len(digits) == 11 and digits.startswith("1"):
        return "+" + digits
    return value.strip()


def fail(reason: str) -> None:
    print(f"OUTBOUND GUARD BLOCKED: {reason}", file=sys.stderr)
    raise SystemExit(2)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--campaign", required=True)
    parser.add_argument("--channel", required=True, choices=["imessage", "email", "internal"])
    parser.add_argument("--to", required=True)
    parser.add_argument("--body", required=True)
    parser.add_argument("--allow-external", action="store_true")
    args = parser.parse_args()

    campaign = args.campaign.strip().lower()
    body = args.body or ""
    body_l = body.lower()
    recipient = normalize_phone(args.to)

    if args.channel == "imessage" and recipient != LYTH_PHONE and not args.allow_external:
        fail(f"external iMessage to {recipient} requires explicit allow-external proof")

    for term in CAMPAIGN_FORBIDDEN.get(campaign, []):
        if term in body_l:
            fail(f"{campaign} message contains cross-campaign term: {term}")

    if args.channel == "imessage" and recipient != LYTH_PHONE:
        # External lead texts must be short, campaign-specific, and not internal ops dumps.
        if len(body) > 700:
            fail("external lead iMessage is too long; likely internal context leak")
        if "```" in body or "**" in body or "{" in body or "}" in body:
            fail("external lead iMessage contains markdown/json formatting")
        if "\n\n" in body:
            fail("external lead iMessage contains multi-paragraph internal formatting")

    print(json.dumps({"ok": True, "campaign": campaign, "channel": args.channel, "to": recipient}))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
