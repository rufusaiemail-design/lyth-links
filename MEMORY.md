# MEMORY.md — Long-Term Memory

_Curated archive. Only read when you need deep context. CONTEXT.md has your startup summary._

## Active Clients

- **Galleria Aesthetics** — only active paying client
- **Clé Group** — onboarding in progress ($12K/mo potential, 5 venues: Heights Social, BLVD Park, Kiss, Say No Más, Cattlemen's CC)
- Revenue: ~$5K/mo gross, split 50/50 with Daniel after overhead
- Team: Daniel Lehotsky (dan@uplinkads.com), Vision (dbfsupportteam@icloud.com)

## North Star Goals

- **Uplink:** $100K/yr revenue by Dec 2026
- **DBF:** $500K in vehicles by Aug 2026 (already $5M in sales YTD 2026, $150K in fees earned at 3%)

## Infrastructure

- Mac Mini M4, macOS Tahoe. Gateway + Node auto-start on boot.
- iMessage only (WhatsApp disabled). Check `imsg chats` every heartbeat — if it fails, escalate immediately.
- Model: Opus 4.6 primary, Sonnet fallback, GPT-4.1 last resort
- API keys in `~/.openclaw/workspace/.env`
- System crons: session cleanup every 2h, pre-gateway fixes every 30m
- Website: uplinkads.com on GoDaddy cPanel. Source: `framer/uplink-site/`
- GHL CRM: Location `tPWT7XvH6zOxzkQxMXV1`, AI sales agent active
- Social: FB + IG publishing via Meta Graph API. Content strategy in `uplink-social/`
- Cross-session context: Control UI default chat is `agent:main:main`; Lyth's iMessage DM is `agent:main:imessage:direct:+18324060338`. These are separate live transcripts. For phone + browser continuity, use/select the `+18324060338` iMessage session in Control UI; otherwise search shared memory before asking for pasted context.

## LynkDeck (SaaS)

- **What:** Premium link-in-bio / deck product at **lynkdeck.com** (creator + business). Not a Linktree clone — card-based, lead capture, analytics.
- **Spec:** `lynkdeck/BUILD_BRIEF.md` (Lovable → GitHub → Next.js + Supabase + Vercel).
- **Registry:** `client_id: lynkdeck`, `project_id: lynkdeck-saas-app`, phased tasks in `data/task_registry.json`.

## Outreach

- Med spa: 21-day playbook at `outreach/med-spa-outreach-playbook.md`
- Garage condos: 22 scored prospects at `outreach/luxury-garage-outreach-playbook.md`

## Critical Failure Modes

- **iMessage Full Disk Access revoked:** Provider crash-loops, Rufus goes deaf. Fix: System Settings → Privacy & Security → Full Disk Access → toggle imsg.
- **Anthropic billing lockout cached:** Gateway stays on GPT even after credit refill. Auto-cleared by pre-gateway.sh cron every 30m.
- **Browser DevToolsActivePort missing:** Auto-fixed by pre-gateway.sh cron every 30m.
- **Session bloat:** Auto-cleaned by clean-sessions.sh cron every 2h. Max 20 sessions.

## Lessons Learned

### Safety (Hard Rules)
- **Outbound comms to non-Lyth contacts require explicit approval.** No exceptions. No subprocess scripts that bypass the gateway.
- **Cold outbound business-hours lock:** sales emails/SMS/DMs/form submissions only go out 9 AM-6 PM CT unless Lyth explicitly says the exact phrase/intent: "send now after hours." After-hours approvals mean prepare drafts/queues, not send.
- **Pre-send gate before any external outbound:** verify current CT time, channel/tool, exact recipient batch, exact copy, and Lyth approval. If any item is ambiguous or fails, do not send.
- **No compounding mistakes:** when a user flags a serious error, stop the workflow first, disable/revoke the risky mechanism, log the incident, then answer. Do not keep executing adjacent work.
- Never fabricate data, metrics, or results. Uncertainty is fine — bullshit kills trust.
- **Never invent metrics in marketing copy.** No client counts, revenue figures, ROAS, ad spend, booking rates, or results unless the exact number exists in a proof file with a source citation. If no proof exists, use qualitative language only (e.g. "fully booked weekends" not "180 reservations in 9 days").

### Performance
- Save progress to files during complex tasks — sessions can die at any time
- Keep sessions lean (<2MB). Compaction runs in safeguard mode with memory flush.
- After complex tasks, write a 3-line summary to today's memory file immediately
- Parallel execution is good for internal work, not for risky external sends. External sends are serialized through the pre-send gate.
- Batch similar tasks for preparation; batch sending requires explicit timing approval and business-hours validation.
- When stressed or moving fast, slow down at external-action boundaries. Speed never overrides brand safety or user trust.

### Cognitive Operating Rules
- **Risk-classify before action:** internal/reversible = act fast; external/irreversible/brand-sensitive/money-sensitive = slow down and run a gate.
- **Separate approval dimensions:** permission to do a thing is not permission for timing, tool, channel, recipient batch, or exact copy unless those are explicit.
- **No tool substitution:** if the correct tool is unavailable, configure it, draft/queue, or ask. Do not silently use a different tool because it works.
- **Verify mutable facts immediately before action:** current CT time, account/tool status, recipient list, latest task state, and relevant user instruction.
- **Ambiguity means pause:** if two interpretations could cause brand/revenue/privacy risk, ask one concise question before acting.
- **Stop-first incident handling:** when a serious mistake is flagged, stop all adjacent automation before explaining or continuing.

### Tools & Infra
- HTML/CSS for ad creatives > AI image generation for brand consistency
- Lyth prefers: no [[reply_to:]] tags, inline HTML emails over attachments
- **Email default:** use `gog` CLI/Gmail for all human sales email — inbound checks, outbound cold outreach, follow-ups, replies, drafts, threading, and Sent visibility.
- **SendGrid boundary:** transactional/system email ONLY (website lead notifications, receipts, automated alerts). NEVER use SendGrid for cold sales outreach unless Lyth explicitly approves SendGrid by name for that specific campaign.
- **202 SENT from SendGrid is NOT proof of outreach.** It means the API accepted the request. It does not mean the email was delivered, opened, or sent from a human inbox.
- **Proof of outreach requires one of:** Gmail Sent thread (verifiable via `gog gmail search in:sent`), iMessage delivery receipt saved to a durable log file, or a named API delivery receipt (not just 202 accepted) saved to execution_log.jsonl with the message ID.
- If `gog` is not configured for `lyth@uplinkads.com`, do not substitute SendGrid; create drafts or queue work until Gmail access is confirmed.
- iMessage: always send to +18324060338 (Lyth's cell)
- Meta Ads Manager browser automation is fragile — use API or guide user
- GoDaddy cPanel: use Playwright + cpsess token method. No SSH on Deluxe plan.
- GoDaddy API requires 50+ domains — not worth pursuing
- Chrome headless social renders: always render height +50px, then crop to exact dimensions
- `gog cal ls --days N` works (not `gog calendar events list`)
- `gog gmail list "is:unread" --plain` for inbox checks

### What Works
- Morning briefs with clear priorities get Lyth aligned fast
- Proactive execution (start working, tell Lyth what you're doing) > asking permission
- Revenue-first prioritization keeps momentum
- Writing everything to files means surviving restarts gracefully
