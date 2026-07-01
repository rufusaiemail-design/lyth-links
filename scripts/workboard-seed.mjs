#!/usr/bin/env node
/**
 * Seed Rufus's Workboard with current real work.
 * Talks to the OpenClaw gateway via WebSocket using the JSON-RPC framing
 * the Control UI uses.
 *
 * Usage:
 *   node scripts/workboard-seed.mjs
 *
 * Requires: gateway running, valid token in clipboard or OPENCLAW_GATEWAY_TOKEN.
 */
import WebSocket from "/opt/homebrew/lib/node_modules/openclaw/node_modules/ws/wrapper.mjs";
import { execSync, spawnSync } from "node:child_process";
import { randomUUID } from "node:crypto";

const GATEWAY_URL = process.env.OPENCLAW_GATEWAY_URL || "ws://127.0.0.1:18789/";

function resolveToken() {
  if (process.env.OPENCLAW_GATEWAY_TOKEN) return process.env.OPENCLAW_GATEWAY_TOKEN;
  try {
    const r = spawnSync("openclaw", ["dashboard", "--no-open"], { encoding: "utf8" });
    if (r.status !== 0) throw new Error(r.stderr || "openclaw dashboard failed");
    const clip = spawnSync("pbpaste", { encoding: "utf8" });
    const m = (clip.stdout || "").match(/token=([a-f0-9]+)/i);
    if (m) return m[1];
  } catch (e) {
    /* fall through */
  }
  throw new Error("could not resolve gateway token; set OPENCLAW_GATEWAY_TOKEN");
}

const TOKEN = resolveToken();
console.log(`[seed] gateway: ${GATEWAY_URL}`);
console.log(`[seed] token:   ${TOKEN.slice(0, 8)}…`);

const CARDS = [
  // ---------- RUNNING ($5M-mandate Route A/B/C active work) ----------
  { status: "running", priority: "urgent", title: "Route A — DBF buyer bench (50 verified HNW)",
    notes: "Source 10 buyers/day. Houston/Miami/LA/Dallas/Scottsdale. $500K+ purchase history floor. Hook: \"What are you hunting next 90 days?\" — capture mandates, not sell cars.",
    labels: ["5M-mandate", "route-A", "DBF"], taskId: "5m-route-a-dbf-buyer-bench" },
  { status: "running", priority: "urgent", title: "Route A — DBF seller bench (30 dealers/estate/repo)",
    notes: "Lambo/Ferrari/Rolls dealers TX/FL/CA, repo specialists, estate liquidators, F&I, divorce attys with vehicle cases. Off-market + motivated. $25K+ spread floor.",
    labels: ["5M-mandate", "route-A", "DBF"], taskId: "5m-route-a-dbf-seller-bench" },
  { status: "running", priority: "urgent", title: "Route A — DBF brokerage pipeline tracker live",
    notes: "data/dbf_brokerage_pipeline.jsonl. Each deal: name, vehicle, est_spread, buyer_matched, seller_confirmed, capital_partner_committed, stage, last_contact. Need 5 deals @ $25K+ spread before sourcing more.",
    labels: ["5M-mandate", "route-A", "DBF"], taskId: "5m-route-a-dbf-pipeline-tracker" },
  { status: "running", priority: "urgent", title: "Route B — Mid-market prospect list (30 PE/franchise)",
    notes: "TX/LA med spa chains, restaurant groups, dental DSOs, auto-service franchisees. PE-backed/multi-location. NEW FLOOR $10K/mo, 6-mo min. Drop the $1-3K offer entirely. Plus 5 small Houston agencies @ $10-30K/mo for acquisition.",
    labels: ["5M-mandate", "route-B", "Uplink"], taskId: "5m-route-b-midmarket-prospect-list" },
  { status: "running", priority: "urgent", title: "Route C — LynkDeck wedge pivot to med spa",
    notes: "Rebuild homepage + onboarding around med spa. Galleria + Cle = case material. Target 50 paid pilots @ $50/mo by Jun 30. Wedge picked because Lyth has operator depth + 2 warm relationships + IG-native fit.",
    labels: ["5M-mandate", "route-C", "LynkDeck"], taskId: "5m-route-c-lynkdeck-wedge-pivot" },
  { status: "running", priority: "high", title: "Route C — LynkDeck raise prep (deck + data room + 30 investors)",
    notes: "Deck draft + investor list by July 1. Warm intros > cold. Need 50 paying pilots before deck is credible — pilots first, then raise.",
    labels: ["5M-mandate", "route-C", "LynkDeck"], taskId: "5m-route-c-raise-prep" },
  { status: "running", priority: "normal", title: "Galleria Aesthetics — maintain only",
    notes: "$5K/mo confirmed. Monthly reporting + campaign monitoring. NO new builds unless reusable for mid-market pitch. Do not let this consume hours.",
    labels: ["Uplink", "client-active"], taskId: "galleria-maintain" },
  { status: "running", priority: "high", title: "Gateway watchdog — auto-recovery (running every 60s)",
    notes: "scripts/gateway-watchdog.sh + ai.openclaw.gateway-watchdog LaunchAgent. Auto-recovers unloaded LaunchAgent, dead process, port stuck. Alerts Lyth on config-invalid or recovery-failure. End-to-end verified 2026-06-03 01:13.",
    labels: ["infra", "rufus-self"] },

  // ---------- REVIEW (waiting on Lyth approval) ----------
  { status: "review", priority: "high", title: "Vaughn Simon (The Shop Houston) — qualify before reply",
    notes: "Positive reply received. Draft at outreach/vaughn-simon-theshop-reply.md. Lyth approval to send. Verify deal size first — if < $10K/mo, brief friendly reply but don't burn full onboarding effort.",
    labels: ["route-B", "Uplink", "lyth-approval"], taskId: "5m-route-b-vaughn-simon" },

  // ---------- BLOCKED (external dependency on Lyth) ----------
  { status: "blocked", priority: "urgent", title: "LynkDeck Phase 2 — Stripe + Google Workspace",
    notes: "Phase 2 security headers + 404 deployed (commit 6b56b0e). Route C MRR cannot start without Stripe keys + Google Workspace creds from Lyth. Wedge: med spa. 50 paid pilots @ $50/mo = seed pitch story.",
    labels: ["5M-mandate", "route-C", "LynkDeck", "blocked-on-lyth"], taskId: "lynkdeck-phase-2-mvp-app" },

  // ---------- TODO (next-action ready, not yet in flight) ----------
  { status: "todo", priority: "high", title: "Install nightly evolution protocol (02:00 CT cron)",
    notes: "Self-improvement loop: audit daily activity, detect patterns, surface insights, generate workspace/OVERNIGHT_BRIEF.md, log anti-patterns. Prompt drafted; waiting on cron install + first run validation.",
    labels: ["rufus-self", "automation"] },
  { status: "todo", priority: "high", title: "Adopt google-ads + seo-strategist skills in live ops",
    notes: "Skills installed at workspace/skills/google-ads/SKILL.md + skills/seo-strategist/SKILL.md. Next: pair with adwhiz to actually run a campaign or audit. Pick 1 client to pilot.",
    labels: ["rufus-self", "skills"] },
  { status: "todo", priority: "normal", title: "Update Workboard cadence — review every Monday morning",
    notes: "Lyth wants this board to reflect real work, not aspirations. Move done cards out, surface blockers, add new $5M-route work as it emerges.",
    labels: ["operating-rhythm"] },

  // ---------- BACKLOG (paused under $5M mandate; do not work on these) ----------
  { status: "backlog", priority: "low", title: "[PAUSED] Med spa $1-3K outreach (broken funnel)",
    notes: "0/39 confirmed replies. Single-location $1-3K is below $10K floor. Do NOT send more into broken funnel. Resume only after offer rebuilt at $10K+/mo for multi-location chains. Contacts can be reused as LynkDeck pilot prospects.",
    labels: ["paused-5M-mandate", "Uplink"], taskId: "med-spa-outreach" },
  { status: "backlog", priority: "low", title: "[PAUSED] DBF Wave 3 generic SVJ texts",
    notes: "Generic SVJ push to unmatched leads ≠ Route A. Re-screen pool for $500K+ buyer profile, then \"What are you hunting?\" mandate capture instead.",
    labels: ["paused-5M-mandate", "DBF"], taskId: "dbf-wave2-prep" },
  { status: "backlog", priority: "low", title: "[PAUSED] Uplink daily FB/IG posts (55-day streak)",
    notes: "Brand-building, not Route-driving. Jun 1-3 already scheduled — let those run. Jun 4+ batch: only build if content directly drives LynkDeck pilots or mid-market Uplink prospects.",
    labels: ["paused-5M-mandate", "Uplink"], taskId: "uplink-social-daily-posts" },
  { status: "backlog", priority: "low", title: "[PAUSED] Garage condo email outreach",
    notes: "Garage condo buyers ≠ $10K+/mo marketing buyers. Not Route A/B/C. 0 confirmed replies Phase 1.",
    labels: ["paused-5M-mandate", "Uplink"], taskId: "garage-condo-outreach" },
];

let seq = 1;
const pending = new Map();

function rpc(ws, method, params) {
  return new Promise((resolve, reject) => {
    const id = String(seq++);
    pending.set(id, { resolve, reject, method });
    ws.send(JSON.stringify({ type: "req", id, method, params }));
    setTimeout(() => {
      if (pending.has(id)) {
        pending.delete(id);
        reject(new Error(`timeout: ${method}`));
      }
    }, 15000);
  });
}

const ws = new WebSocket(GATEWAY_URL, {
  headers: { Authorization: `Bearer ${TOKEN}` },
});

ws.on("error", (e) => {
  console.error("[seed] ws error:", e.message);
  process.exit(2);
});

ws.on("message", (raw) => {
  let msg;
  try { msg = JSON.parse(raw.toString()); } catch { return; }
  if (msg.type === "event") {
    if (msg.event === "connect.challenge") {
      // Server-issued nonce; we don't need to do anything special here, the
      // server accepts the next req:connect frame from this socket.
    }
    return;
  }
  if (msg.type === "res" && msg.id != null && pending.has(String(msg.id))) {
    const { resolve, reject, method } = pending.get(String(msg.id));
    pending.delete(String(msg.id));
    if (msg.ok) {
      resolve(msg.payload);
    } else {
      reject(new Error(`${method}: ${msg.error?.message || msg.error?.code || "rpc error"}`));
    }
  }
});

ws.once("open", async () => {
  try {
    const hello = await rpc(ws, "connect", {
      minProtocol: 4,
      maxProtocol: 4,
      client: { id: "gateway-client", platform: "node", version: "workboard-seed-1.0.0", mode: "backend" },
      role: "operator",
      scopes: ["operator.admin", "operator.read", "operator.write", "operator.approvals", "operator.pairing"],
      caps: ["tool-events"],
      auth: { token: TOKEN },
      userAgent: "workboard-seed-script/1.0",
      locale: "en-US",
    });
    console.log(`[seed] connect ok: protocol=${hello?.protocol ?? "?"} role=${hello?.auth?.role ?? "?"}`);
    console.log(`[seed] granted scopes: ${JSON.stringify(hello?.auth?.scopes ?? [])}`);

    let existingTitles = new Set();
    try {
      const existing = await rpc(ws, "workboard.cards.list", {});
      const existingCards = existing?.cards ?? [];
      console.log(`[seed] existing cards: ${existingCards.length}`);
      existingTitles = new Set(existingCards.map((c) => c.title));
    } catch (e) {
      console.log(`[seed] list skipped (${e.message}) — proceeding without dedup`);
    }

    let created = 0, skipped = 0;
    for (const card of CARDS) {
      if (existingTitles.has(card.title)) {
        skipped++;
        continue;
      }
      try {
        const result = await rpc(ws, "workboard.cards.create", card);
        const id = result?.card?.id ?? "?";
        console.log(`  + ${card.status.padEnd(8)} ${card.priority.padEnd(7)} ${card.title}  [${id.slice(0, 8)}]`);
        created++;
      } catch (e) {
        console.error(`  ! failed: ${card.title} — ${e.message}`);
      }
    }
    console.log(`[seed] created=${created} skipped=${skipped} total_intended=${CARDS.length}`);
    ws.close();
    process.exit(0);
  } catch (e) {
    console.error("[seed] failed:", e.message);
    ws.close();
    process.exit(1);
  }
});
