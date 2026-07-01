#!/usr/bin/env python3
"""
gads.py — Uplink Ads Google Ads API CLI (multi-client, read-only, dry-run safe)

Usage:
  python3 scripts/gads.py pull campaigns   --client vaughn [--days 7]
  python3 scripts/gads.py pull keywords    --client vaughn [--days 7]
  python3 scripts/gads.py pull search-terms --client vaughn [--days 7]
  python3 scripts/gads.py pull conversions  --client vaughn [--days 30]
  python3 scripts/gads.py pull spend        --client vaughn [--days 30]
  python3 scripts/gads.py pull pacing       --client vaughn
  python3 scripts/gads.py report weekly     --client vaughn
  python3 scripts/gads.py draft neg-keywords --client vaughn --keywords "DIY,kit,how to"
  python3 scripts/gads.py diff              --client vaughn --draft <path>
  python3 scripts/gads.py clients           (list configured clients)
  python3 scripts/gads.py auth-test         --client vaughn

Flags:
  --client <key>     Client slug matching clients/<key>/google_ads.json
  --days <N>         Date range in days back (default 7)
  --keywords <csv>   Comma-separated keywords for draft neg-keywords
  --draft <path>     Path to draft JSON file for diff/apply
  --dry-run          Show what would happen without writing (always on for writes)
  --json             Output raw JSON
  --approved         Required flag to apply changes (writes disabled until set)

Secrets (set in .env, never in code or logs):
  GADS_DEVELOPER_TOKEN
  GADS_CLIENT_ID
  GADS_CLIENT_SECRET
  GADS_REFRESH_TOKEN
  GADS_LOGIN_CUSTOMER_ID   (MCC account ID, no dashes)

Per-client config: clients/<key>/google_ads.json
"""

import sys, os, json, argparse
from datetime import datetime, timedelta, timezone
from pathlib import Path

WORKSPACE = Path(__file__).parent.parent
CLIENTS_DIR = WORKSPACE / "clients"
EXEC_LOG = WORKSPACE / "data" / "execution_log.jsonl"

# ── Arg parsing ──────────────────────────────────────────────────────────────

parser = argparse.ArgumentParser(description="Uplink Ads Google Ads CLI")
parser.add_argument("command", choices=["pull","report","draft","diff","apply","clients","auth-test"])
parser.add_argument("subcommand", nargs="?", default=None)
parser.add_argument("--client", default=None)
parser.add_argument("--days", type=int, default=7)
parser.add_argument("--keywords", default=None)
parser.add_argument("--draft", default=None)
parser.add_argument("--dry-run", action="store_true")
parser.add_argument("--json", action="store_true", dest="output_json")
parser.add_argument("--approved", action="store_true")
args = parser.parse_args()

NOW = datetime.now(timezone.utc)
TODAY = NOW.strftime("%Y-%m-%d")


# ── Helpers ──────────────────────────────────────────────────────────────────

def log(msg):
    print(f"[gads] {msg}", file=sys.stderr)

def die(msg):
    print(f"[gads] ERROR: {msg}", file=sys.stderr)
    sys.exit(1)

def load_env():
    """Load .env into environment without printing values."""
    env_path = WORKSPACE / ".env"
    if not env_path.exists():
        return
    with open(env_path) as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, _, val = line.partition("=")
            key = key.strip()
            val = val.strip().strip('"').strip("'")
            if key not in os.environ:
                os.environ[key] = val

def load_client(client_key):
    cfg_path = CLIENTS_DIR / client_key / "google_ads.json"
    if not cfg_path.exists():
        die(f"No google_ads.json for client '{client_key}'. Create: clients/{client_key}/google_ads.json")
    with open(cfg_path) as f:
        cfg = json.load(f)
    cfg["_client_key"] = client_key
    cfg["_log_dir"] = CLIENTS_DIR / client_key / "logs"
    cfg["_log_dir"].mkdir(parents=True, exist_ok=True)
    return cfg

def require_credentials():
    load_env()
    required = ["GADS_DEVELOPER_TOKEN","GADS_CLIENT_ID","GADS_CLIENT_SECRET",
                "GADS_REFRESH_TOKEN","GADS_LOGIN_CUSTOMER_ID"]
    missing = [k for k in required if not os.environ.get(k)]
    if missing:
        die(
            f"Missing credentials: {', '.join(missing)}\n"
            f"  → See: workspace/google_ads_credentials_needed.md\n"
            f"  → Add to: workspace/.env"
        )

def get_ads_client(cfg):
    """Return an initialized GoogleAdsClient. Fails clearly if credentials missing."""
    try:
        from google.ads.googleads.client import GoogleAdsClient as GadsClient
    except ImportError:
        die(
            "google-ads package not installed.\n"
            "  → Run: pip3 install google-ads\n"
            "  → Then retry."
        )
    require_credentials()
    config = {
        "developer_token": os.environ["GADS_DEVELOPER_TOKEN"],
        "client_id": os.environ["GADS_CLIENT_ID"],
        "client_secret": os.environ["GADS_CLIENT_SECRET"],
        "refresh_token": os.environ["GADS_REFRESH_TOKEN"],
        "login_customer_id": os.environ["GADS_LOGIN_CUSTOMER_ID"],
        "use_proto_plus": True,
    }
    return GadsClient.load_from_dict(config)

def customer_id_clean(cfg):
    """Return customer ID without dashes."""
    return cfg["customer_id"].replace("-","")

def date_range(days):
    end = NOW.strftime("%Y-%m-%d")
    start = (NOW - timedelta(days=days)).strftime("%Y-%m-%d")
    return start, end

def write_exec_log(action, client_key, detail, result="success", files=None):
    entry = {
        "timestamp": NOW.isoformat(),
        "action": action,
        "client": client_key,
        "detail": detail,
        "result": result,
    }
    if files:
        entry["files_updated"] = files
    with open(EXEC_LOG, "a") as f:
        f.write(json.dumps(entry) + "\n")


# ── Commands ─────────────────────────────────────────────────────────────────

def cmd_clients():
    """List all configured clients."""
    clients = []
    for d in sorted(CLIENTS_DIR.iterdir()):
        gads_cfg = d / "google_ads.json"
        if gads_cfg.exists():
            with open(gads_cfg) as f:
                c = json.load(f)
            clients.append({
                "key": d.name,
                "name": c.get("client_name",""),
                "customer_id": c.get("customer_id",""),
                "mode": c.get("mode","read_only"),
            })
    print(json.dumps(clients, indent=2) if args.output_json else
          "\n".join(f"  {c['key']:12} | {c['customer_id']:12} | {c['mode']:12} | {c['name']}" for c in clients))


def cmd_auth_test(cfg):
    """Verify credentials and API access without pulling real data."""
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    query = "SELECT customer.id, customer.descriptive_name FROM customer LIMIT 1"
    try:
        response = ga_service.search(customer_id=cid, query=query)
        for row in response:
            name = row.customer.descriptive_name
            actual_id = row.customer.id
        log(f"Auth OK — customer: {name} ({actual_id})")
        print(f"Auth OK: {name} ({actual_id})")
        write_exec_log("gads_auth_test", cfg["_client_key"], f"Auth OK: {name} ({actual_id})")
    except Exception as e:
        die(f"Auth failed: {e}")


def cmd_pull_campaigns(cfg):
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(args.days)

    query = f"""
        SELECT
            campaign.id,
            campaign.name,
            campaign.status,
            campaign.advertising_channel_type,
            campaign_budget.amount_micros,
            metrics.impressions,
            metrics.clicks,
            metrics.cost_micros,
            metrics.conversions,
            metrics.conversions_value,
            metrics.ctr,
            metrics.average_cpc,
            metrics.cost_per_conversion
        FROM campaign
        WHERE segments.date BETWEEN '{start}' AND '{end}'
          AND campaign.status != 'REMOVED'
        ORDER BY metrics.cost_micros DESC
    """

    rows = []
    for row in ga_service.search(customer_id=cid, query=query):
        rows.append({
            "campaign_id": row.campaign.id,
            "campaign_name": row.campaign.name,
            "status": row.campaign.status.name,
            "daily_budget": round(row.campaign_budget.amount_micros / 1_000_000, 2),
            "impressions": row.metrics.impressions,
            "clicks": row.metrics.clicks,
            "spend": round(row.metrics.cost_micros / 1_000_000, 2),
            "conversions": round(row.metrics.conversions, 2),
            "ctr_pct": round(row.metrics.ctr * 100, 2),
            "avg_cpc": round(row.metrics.average_cpc / 1_000_000, 2),
            "cpa": round(row.metrics.cost_per_conversion / 1_000_000, 2) if row.metrics.conversions > 0 else None,
            "date_range": f"{start} to {end}",
        })

    _output(rows, f"Campaigns — {cfg['client_name']} — last {args.days}d")
    write_exec_log("gads_pull_campaigns", cfg["_client_key"],
                   f"Pulled {len(rows)} campaigns ({start} to {end})")


def cmd_pull_keywords(cfg):
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(args.days)

    query = f"""
        SELECT
            ad_group_criterion.keyword.text,
            ad_group_criterion.keyword.match_type,
            ad_group_criterion.status,
            campaign.name,
            ad_group.name,
            metrics.impressions,
            metrics.clicks,
            metrics.cost_micros,
            metrics.conversions,
            metrics.ctr,
            metrics.average_cpc,
            metrics.cost_per_conversion
        FROM keyword_view
        WHERE segments.date BETWEEN '{start}' AND '{end}'
          AND ad_group_criterion.status != 'REMOVED'
        ORDER BY metrics.cost_micros DESC
        LIMIT 100
    """

    rows = []
    for row in ga_service.search(customer_id=cid, query=query):
        rows.append({
            "keyword": row.ad_group_criterion.keyword.text,
            "match_type": row.ad_group_criterion.keyword.match_type.name,
            "status": row.ad_group_criterion.status.name,
            "campaign": row.campaign.name,
            "ad_group": row.ad_group.name,
            "impressions": row.metrics.impressions,
            "clicks": row.metrics.clicks,
            "spend": round(row.metrics.cost_micros / 1_000_000, 2),
            "conversions": round(row.metrics.conversions, 2),
            "ctr_pct": round(row.metrics.ctr * 100, 2),
            "avg_cpc": round(row.metrics.average_cpc / 1_000_000, 2),
            "cpa": round(row.metrics.cost_per_conversion / 1_000_000, 2) if row.metrics.conversions > 0 else None,
        })

    _output(rows, f"Keywords — {cfg['client_name']} — last {args.days}d")
    write_exec_log("gads_pull_keywords", cfg["_client_key"],
                   f"Pulled {len(rows)} keywords ({start} to {end})")


def cmd_pull_search_terms(cfg):
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(args.days)

    query = f"""
        SELECT
            search_term_view.search_term,
            search_term_view.status,
            campaign.name,
            ad_group.name,
            metrics.impressions,
            metrics.clicks,
            metrics.cost_micros,
            metrics.conversions,
            metrics.ctr,
            metrics.average_cpc
        FROM search_term_view
        WHERE segments.date BETWEEN '{start}' AND '{end}'
        ORDER BY metrics.impressions DESC
        LIMIT 200
    """

    rows = []
    for row in ga_service.search(customer_id=cid, query=query):
        rows.append({
            "search_term": row.search_term_view.search_term,
            "status": row.search_term_view.status.name,
            "campaign": row.campaign.name,
            "ad_group": row.ad_group.name,
            "impressions": row.metrics.impressions,
            "clicks": row.metrics.clicks,
            "spend": round(row.metrics.cost_micros / 1_000_000, 2),
            "conversions": round(row.metrics.conversions, 2),
            "ctr_pct": round(row.metrics.ctr * 100, 2),
            "avg_cpc": round(row.metrics.average_cpc / 1_000_000, 2),
        })

    # Flag potential negatives: clicks > 0 and conversions == 0 and spend > 1
    for r in rows:
        r["flag_as_negative"] = (
            r["clicks"] > 2 and r["conversions"] == 0 and r["spend"] > 1.0
            and any(kw in r["search_term"].lower() for kw in
                    ["diy","kit","how to","youtube","free","cheap","yourself","tutorial","reddit"])
        )

    _output(rows, f"Search Terms — {cfg['client_name']} — last {args.days}d")
    write_exec_log("gads_pull_search_terms", cfg["_client_key"],
                   f"Pulled {len(rows)} search terms ({start} to {end})")


def cmd_pull_conversions(cfg):
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(args.days)

    query = f"""
        SELECT
            conversion_action.name,
            conversion_action.category,
            metrics.conversions,
            metrics.conversions_value,
            metrics.cost_per_conversion,
            metrics.conversion_rate,
            campaign.name,
            segments.date
        FROM campaign
        WHERE segments.date BETWEEN '{start}' AND '{end}'
          AND metrics.conversions > 0
        ORDER BY segments.date DESC
    """

    rows = []
    for row in ga_service.search(customer_id=cid, query=query):
        rows.append({
            "date": row.segments.date,
            "campaign": row.campaign.name,
            "conversions": round(row.metrics.conversions, 2),
            "conversion_rate_pct": round(row.metrics.conversion_rate * 100, 2),
            "cpa": round(row.metrics.cost_per_conversion / 1_000_000, 2),
        })

    _output(rows, f"Conversions — {cfg['client_name']} — last {args.days}d")
    write_exec_log("gads_pull_conversions", cfg["_client_key"],
                   f"Pulled conversions ({start} to {end})")


def cmd_pull_spend(cfg):
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(args.days)

    query = f"""
        SELECT
            segments.date,
            campaign.name,
            metrics.cost_micros,
            metrics.impressions,
            metrics.clicks,
            metrics.ctr,
            metrics.average_cpc
        FROM campaign
        WHERE segments.date BETWEEN '{start}' AND '{end}'
          AND campaign.status != 'REMOVED'
        ORDER BY segments.date DESC
    """

    rows = []
    total_spend = 0
    for row in ga_service.search(customer_id=cid, query=query):
        spend = round(row.metrics.cost_micros / 1_000_000, 2)
        total_spend += spend
        rows.append({
            "date": row.segments.date,
            "campaign": row.campaign.name,
            "spend": spend,
            "impressions": row.metrics.impressions,
            "clicks": row.metrics.clicks,
            "ctr_pct": round(row.metrics.ctr * 100, 2),
            "avg_cpc": round(row.metrics.average_cpc / 1_000_000, 2),
        })

    summary = {
        "period": f"{start} to {end}",
        "total_spend": round(total_spend, 2),
        "daily_budget": cfg.get("daily_budget_override", 25.0),
        "days": args.days,
        "expected_spend": round(args.days * 25.0, 2),
        "pacing_pct": round((total_spend / (args.days * 25.0)) * 100, 1) if args.days > 0 else None,
        "detail": rows,
    }

    _output(summary, f"Spend — {cfg['client_name']} — last {args.days}d")
    write_exec_log("gads_pull_spend", cfg["_client_key"],
                   f"Spend: ${total_spend:.2f} over {args.days}d ({start} to {end})")


def cmd_pull_pacing(cfg):
    """Budget pacing: how much spent vs expected for the current month."""
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")

    month_start = NOW.replace(day=1).strftime("%Y-%m-%d")
    end = TODAY
    days_elapsed = NOW.day
    days_in_month = 30  # approximation; fine for pacing

    query = f"""
        SELECT
            campaign.name,
            campaign_budget.amount_micros,
            metrics.cost_micros
        FROM campaign
        WHERE segments.date BETWEEN '{month_start}' AND '{end}'
          AND campaign.status != 'REMOVED'
    """

    total_spend = 0
    daily_budget = 0
    for row in ga_service.search(customer_id=cid, query=query):
        total_spend += row.metrics.cost_micros / 1_000_000
        daily_budget = row.campaign_budget.amount_micros / 1_000_000

    expected = daily_budget * days_elapsed
    monthly_cap = daily_budget * days_in_month
    pacing_pct = round((total_spend / expected) * 100, 1) if expected > 0 else 0
    on_track = 90 <= pacing_pct <= 115

    result = {
        "client": cfg["client_name"],
        "month": NOW.strftime("%B %Y"),
        "days_elapsed": days_elapsed,
        "daily_budget": daily_budget,
        "total_spend_mtd": round(total_spend, 2),
        "expected_spend": round(expected, 2),
        "monthly_cap": round(monthly_cap, 2),
        "pacing_pct": pacing_pct,
        "on_track": on_track,
        "status": "ON TRACK" if on_track else ("UNDERPACING" if pacing_pct < 90 else "OVERPACING"),
    }

    _output(result, f"Budget Pacing — {cfg['client_name']}")
    write_exec_log("gads_pull_pacing", cfg["_client_key"],
                   f"Pacing: {pacing_pct}% ({result['status']})")


def cmd_report_weekly(cfg):
    """Generate a full weekly performance summary."""
    log("Generating weekly report...")
    client = get_ads_client(cfg)
    cid = customer_id_clean(cfg)
    ga_service = client.get_service("GoogleAdsService")
    start, end = date_range(7)

    query = f"""
        SELECT
            campaign.name,
            metrics.impressions,
            metrics.clicks,
            metrics.cost_micros,
            metrics.conversions,
            metrics.ctr,
            metrics.average_cpc,
            metrics.cost_per_conversion,
            metrics.conversion_rate
        FROM campaign
        WHERE segments.date BETWEEN '{start}' AND '{end}'
          AND campaign.status != 'REMOVED'
    """

    totals = {"impressions":0,"clicks":0,"spend":0.0,"conversions":0.0}
    for row in ga_service.search(customer_id=cid, query=query):
        totals["impressions"] += row.metrics.impressions
        totals["clicks"] += row.metrics.clicks
        totals["spend"] += row.metrics.cost_micros / 1_000_000
        totals["conversions"] += row.metrics.conversions

    ctr = round((totals["clicks"] / totals["impressions"]) * 100, 2) if totals["impressions"] > 0 else 0
    cpa = round(totals["spend"] / totals["conversions"], 2) if totals["conversions"] > 0 else None
    avg_cpc = round(totals["spend"] / totals["clicks"], 2) if totals["clicks"] > 0 else None

    report = {
        "client": cfg["client_name"],
        "period": f"{start} to {end}",
        "generated": TODAY,
        "spend": round(totals["spend"], 2),
        "daily_budget": 25.0,
        "impressions": totals["impressions"],
        "clicks": totals["clicks"],
        "ctr_pct": ctr,
        "avg_cpc": avg_cpc,
        "conversions": round(totals["conversions"], 2),
        "cpa": cpa,
        "note": "Bid strategy in learning phase — CPA will stabilize after 30-50 conversions.",
    }

    # Save report
    report_path = cfg["_log_dir"] / f"weekly-report-{TODAY}.json"
    with open(report_path, "w") as f:
        json.dump(report, f, indent=2)
    log(f"Report saved: {report_path}")

    _output(report, f"Weekly Report — {cfg['client_name']}")
    write_exec_log("gads_weekly_report", cfg["_client_key"],
                   f"Weekly report generated. Spend: ${report['spend']:.2f}, Conversions: {report['conversions']}",
                   files=[str(report_path)])


def cmd_draft_neg_keywords(cfg):
    """Draft a negative keyword list for review — does NOT apply."""
    if not args.keywords:
        die("--keywords required. Example: --keywords 'DIY,kit,how to,YouTube,free'")

    keywords = [k.strip() for k in args.keywords.split(",") if k.strip()]
    draft = {
        "draft_type": "negative_keywords",
        "client": cfg["client_name"],
        "customer_id": cfg["customer_id"],
        "campaign_ids": cfg.get("campaign_ids", []),
        "created": TODAY,
        "status": "DRAFT_PENDING_REVIEW",
        "approved": False,
        "keywords": keywords,
        "match_type": "BROAD",
        "note": "Review this draft. Run `gads.py diff --client <key> --draft <path>` to preview impact. Apply only after explicit Lyth approval.",
    }

    draft_path = cfg["_log_dir"] / f"draft-neg-kws-{TODAY}.json"
    with open(draft_path, "w") as f:
        json.dump(draft, f, indent=2)

    print(f"\nDraft saved: {draft_path}")
    print(f"\nKeywords drafted as negatives ({len(keywords)}):")
    for kw in keywords:
        print(f"  - {kw}")
    print(f"\nNext: `python3 scripts/gads.py diff --client {cfg['_client_key']} --draft {draft_path}`")
    print("Do NOT apply without Lyth approval.")

    write_exec_log("gads_draft_neg_keywords", cfg["_client_key"],
                   f"Drafted {len(keywords)} negative keywords. Pending review.",
                   files=[str(draft_path)])


def cmd_diff(cfg):
    """Show exactly what a draft would change — no writes."""
    if not args.draft:
        die("--draft <path> required")
    draft_path = Path(args.draft)
    if not draft_path.exists():
        die(f"Draft file not found: {args.draft}")

    with open(draft_path) as f:
        draft = json.load(f)

    print(f"\n{'='*60}")
    print(f"DIFF — {draft['draft_type'].upper()} — {draft['client']}")
    print(f"Draft date: {draft['created']}")
    print(f"Status: {draft['status']}")
    print(f"Approved: {draft.get('approved', False)}")
    print(f"{'='*60}")

    if draft["draft_type"] == "negative_keywords":
        print(f"\nWould add {len(draft['keywords'])} negative keywords (match: {draft.get('match_type','BROAD')}):")
        for kw in draft["keywords"]:
            print(f"  - [{kw}]")
        print(f"\nTo campaigns: {', '.join(draft.get('campaign_ids', []))}")
        print(f"\nEstimated effect: Blocks searches containing these terms.")
        print(f"  → Reduces wasted spend on non-buyer queries.")
        print(f"  → Does NOT remove any existing keywords.")

    print(f"\n{'='*60}")
    print("To apply: get Lyth approval, then run:")
    print(f"  python3 scripts/gads.py apply --client {cfg['_client_key']} --draft {draft_path} --approved")
    print(f"{'='*60}\n")


def cmd_apply(cfg):
    """Apply a draft — REQUIRES --approved flag AND write mode enabled in config."""
    if not args.approved:
        die("--approved flag required. Get explicit Lyth approval before applying changes.")
    if cfg.get("mode") == "read_only":
        die(f"Client '{cfg['_client_key']}' is in read_only mode. Change mode in clients/{cfg['_client_key']}/google_ads.json to enable writes.")
    if not args.draft:
        die("--draft <path> required")

    with open(args.draft) as f:
        draft = json.load(f)

    # Mark approved in draft
    draft["approved"] = True
    draft["approved_by"] = "lyth"
    draft["approved_at"] = NOW.isoformat()
    draft["status"] = "APPLYING"

    with open(args.draft, "w") as f:
        json.dump(draft, f, indent=2)

    log(f"Applying draft: {draft['draft_type']} — {len(draft.get('keywords',[]))} items")

    # TODO: actual API write calls go here once write mode is approved
    # google_ads_client.get_service("CampaignCriterionService").mutate_campaign_criteria(...)
    die("Write implementation placeholder — not yet active. Build out API mutation calls here after write mode is approved by Lyth.")


def _output(data, title=None):
    if args.output_json:
        print(json.dumps(data, indent=2, default=str))
    else:
        if title:
            print(f"\n{'─'*60}")
            print(f"  {title}")
            print(f"{'─'*60}")
        if isinstance(data, list):
            if not data:
                print("  (no data)")
                return
            keys = list(data[0].keys())
            col_w = {k: max(len(k), max(len(str(r.get(k,""))) for r in data)) for k in keys}
            header = "  " + "  ".join(k.ljust(col_w[k]) for k in keys)
            print(header)
            print("  " + "  ".join("-"*col_w[k] for k in keys))
            for row in data:
                print("  " + "  ".join(str(row.get(k,"")).ljust(col_w[k]) for k in keys))
        elif isinstance(data, dict):
            for k, v in data.items():
                if k == "detail" and isinstance(v, list):
                    continue  # Skip nested lists in tabular view
                print(f"  {k:<28} {v}")
        print()


# ── Dispatch ─────────────────────────────────────────────────────────────────

if args.command == "clients":
    cmd_clients()
    sys.exit(0)

if not args.client:
    die("--client <key> required. Run `python3 scripts/gads.py clients` to list configured clients.")

cfg = load_client(args.client)

dispatch = {
    ("pull", "campaigns"):    cmd_pull_campaigns,
    ("pull", "keywords"):     cmd_pull_keywords,
    ("pull", "search-terms"): cmd_pull_search_terms,
    ("pull", "conversions"):  cmd_pull_conversions,
    ("pull", "spend"):        cmd_pull_spend,
    ("pull", "pacing"):       cmd_pull_pacing,
    ("report", "weekly"):     cmd_report_weekly,
    ("draft", "neg-keywords"): cmd_draft_neg_keywords,
    ("diff", None):           cmd_diff,
    ("apply", None):          cmd_apply,
    ("auth-test", None):      cmd_auth_test,
}

fn = dispatch.get((args.command, args.subcommand))
if not fn:
    die(f"Unknown command: {args.command} {args.subcommand or ''}. Run --help for usage.")

fn(cfg)
