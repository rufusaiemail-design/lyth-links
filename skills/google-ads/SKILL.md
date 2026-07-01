# Google Ads Skill — Multi-Client MCC Architecture

## Overview
This skill manages Google Ads reporting and campaign operations for multiple Uplink Ads clients
through a single Manager Account (MCC). All destructive actions require explicit approval.
Default mode is read-only.

## Credential Storage
Credentials live in `.env` (gitignored). Never in TASK.md, logs, prompts, or screenshots.

Required env vars:
```
GADS_DEVELOPER_TOKEN=
GADS_CLIENT_ID=
GADS_CLIENT_SECRET=
GADS_REFRESH_TOKEN=
GADS_LOGIN_CUSTOMER_ID=   # MCC manager account ID (no dashes)
```

Per-client config: `clients/<name>/google_ads.json`

## Client Config Format

```json
// clients/vaughn/google_ads.json
{
  "client_name": "The Shop Houston",
  "customer_id": "3701676633",
  "login_customer_id": "<MCC_ID>",
  "mode": "read_only",
  "allowed_actions": [
    "pull_campaign_performance",
    "pull_keyword_performance",
    "pull_search_terms",
    "pull_conversion_data",
    "pull_spend_cpc_cpa_ctr",
    "recommend_changes",
    "draft_negative_keywords",
    "draft_bid_budget_changes",
    "draft_search_term_exclusions",
    "draft_keyword_additions"
  ],
  "require_approval_before": [
    "apply_negative_keywords",
    "apply_bid_changes",
    "apply_budget_changes",
    "apply_keyword_additions",
    "apply_keyword_pauses",
    "apply_ad_changes"
  ],
  "dry_run_default": true
}
```

## Pull Operations (read-only, no approval needed)

### Campaign performance
```bash
python3 scripts/gads.py pull campaigns --client vaughn --date-range LAST_7_DAYS
```

### Keyword performance
```bash
python3 scripts/gads.py pull keywords --client vaughn --date-range LAST_7_DAYS
```

### Search terms (what people actually typed)
```bash
python3 scripts/gads.py pull search-terms --client vaughn --date-range LAST_7_DAYS
```

### Conversion data
```bash
python3 scripts/gads.py pull conversions --client vaughn --date-range LAST_30_DAYS
```

### Spend summary
```bash
python3 scripts/gads.py pull spend --client vaughn --date-range THIS_MONTH
```

## Change Workflow (approval-required)

All changes go through a 3-step diff → review → apply flow:

### Step 1: Draft the change
```bash
python3 scripts/gads.py draft negative-keywords --client vaughn \
  --keywords "DIY,kit,how to,YouTube,free,cheap" \
  --reason "Filtering non-commercial intent from search terms report"
# Output: clients/vaughn/logs/draft-negative-kws-2026-06-09.json
```

### Step 2: Review the diff
```bash
python3 scripts/gads.py diff --client vaughn --draft clients/vaughn/logs/draft-negative-kws-2026-06-09.json
# Shows exactly what will change, what it affects, estimated impact
```

### Step 3: Apply (requires explicit Lyth approval in session)
```bash
python3 scripts/gads.py apply --client vaughn --draft clients/vaughn/logs/draft-negative-kws-2026-06-09.json --approved
# Never run without --approved flag
# Logs result to clients/vaughn/logs/applied-2026-06-09.json
```

## Allowed Actions Per Client

| Action | Vaughn | Galleria | DBF |
|--------|--------|----------|-----|
| Pull performance | ✓ | ✓ | — |
| Pull search terms | ✓ | ✓ | — |
| Draft neg keywords | ✓ | ✓ | — |
| Draft bid changes | ✓ (approval) | ✓ (approval) | — |
| Apply changes | Lyth approval | Lyth approval | — |

## Weekly Report Format
Auto-generated every Monday morning:

```
Client: The Shop Houston
Period: Jun 2–8
Spend: $X.XX / $25.00 daily
Clicks: N | Impressions: N | CTR: X%
Conversions: N calls | CPA: $X.XX
Top keywords: [walnut blasting houston], [carbon cleaning near me]
Low performers: [auto engine cleaning houston] — 0 clicks, low vol
Search terms flagged for review: N new queries
Recommendations: [drafted, pending Lyth approval]
```

## Security
- No customer IDs, tokens, or keys in any log file
- Logs reference client slug only (`vaughn`, `galleria`)
- Draft files stored in `clients/<name>/logs/` (gitignored)
- Applied changes logged with timestamp + approver note

## Files
```
clients/
  vaughn/
    config.json          ← contact info, budget, campaign IDs
    google_ads.json      ← MCC config, allowed actions, mode
    sheets.json          ← sheet IDs for this client
    logs/                ← draft + applied change history
  galleria/
    ...
  dbf/
    ...
scripts/
  gads.py               ← main CLI (to be built after credentials provided)
  bounce-scanner.py     ← live
  task-reconciler.py    ← live
skills/
  google-ads/SKILL.md   ← this file
  google-sheets/SKILL.md
```
