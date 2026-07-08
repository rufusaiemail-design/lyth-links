#!/usr/bin/env python3
"""King Steak HTX — July 2026 optimization (approved by Lyth 2026-07-06).

Changes:
1. Search campaign geo: remove USA (2840), add Houston city (1026481), presence-only
2. PMax campaign geo type: presence-only
3. Search: disable display network + search partners
4. Budgets: Search $65 -> $30/day, PMax $44 -> $30/day
5. Search bidding: Maximize Clicks -> Maximize Conversions (tCPA $12)
6. Campaign negatives on Search: brazilian, perry's, salt grass, benihana, churrascos
"""
import os
import sys
from pathlib import Path

WS = Path(__file__).resolve().parents[3]
for line in (WS / ".env").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#") or "=" not in line:
        continue
    k, _, v = line.partition("=")
    os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))

from google.ads.googleads.client import GoogleAdsClient
from google.api_core import protobuf_helpers

CID = "5752134903"
SEARCH_ID = 23939225181
PMAX_ID = 23949162397
SEARCH_BUDGET = "customers/5752134903/campaignBudgets/15657994540"
PMAX_BUDGET = "customers/5752134903/campaignBudgets/15648026594"
US_CRITERION = f"customers/{CID}/campaignCriteria/{SEARCH_ID}~2840"
HOUSTON_GEO = "geoTargetConstants/1026481"

client = GoogleAdsClient.load_from_dict({
    "developer_token": os.environ["GADS_DEVELOPER_TOKEN"],
    "client_id": os.environ["GADS_CLIENT_ID"],
    "client_secret": os.environ["GADS_CLIENT_SECRET"],
    "refresh_token": os.environ["GADS_KING_STEAK_HTX_REFRESH_TOKEN"],
    "login_customer_id": os.environ["GADS_KING_STEAK_HTX_LOGIN_CUSTOMER_ID"],
    "use_proto_plus": True,
})

dry_run = "--apply" not in sys.argv


def step(name):
    print(f"\n=== {name} {'(DRY RUN)' if dry_run else ''} ===")


# ── 1. Search geo: swap US -> Houston ────────────────────────────────────────
step("1. Search geo: remove US, add Houston city")
crit_svc = client.get_service("CampaignCriterionService")
camp_svc = client.get_service("CampaignService")
budget_svc = client.get_service("CampaignBudgetService")

ops = []
rm = client.get_type("CampaignCriterionOperation")
rm.remove = US_CRITERION
ops.append(rm)
add = client.get_type("CampaignCriterionOperation")
add.create.campaign = camp_svc.campaign_path(CID, SEARCH_ID)
add.create.location.geo_target_constant = HOUSTON_GEO
ops.append(add)
if not dry_run:
    resp = crit_svc.mutate_campaign_criteria(customer_id=CID, operations=ops)
    for r in resp.results:
        print(f"  OK: {r.resource_name}")
else:
    print(f"  would remove {US_CRITERION}, add Houston {HOUSTON_GEO}")

# ── 2. Both campaigns: presence-only geo + search networks + bidding ─────────
step("2. Search campaign: presence-only geo, no display/partners, MaxConv tCPA $12")
op = client.get_type("CampaignOperation")
c = op.update
c.resource_name = camp_svc.campaign_path(CID, SEARCH_ID)
c.geo_target_type_setting.positive_geo_target_type = (
    client.enums.PositiveGeoTargetTypeEnum.PRESENCE
)
c.network_settings.target_content_network = False
c.network_settings.target_search_network = False
c.maximize_conversions.target_cpa_micros = 12_000_000
op.update_mask.paths.extend([
        "geo_target_type_setting.positive_geo_target_type",
        "network_settings.target_content_network",
        "network_settings.target_search_network",
        "maximize_conversions.target_cpa_micros",
    ])
if not dry_run:
    resp = camp_svc.mutate_campaigns(customer_id=CID, operations=[op])
    print(f"  OK: {resp.results[0].resource_name}")
else:
    print("  would update search campaign settings")

step("3. PMax campaign: presence-only geo")
op2 = client.get_type("CampaignOperation")
c2 = op2.update
c2.resource_name = camp_svc.campaign_path(CID, PMAX_ID)
c2.geo_target_type_setting.positive_geo_target_type = (
    client.enums.PositiveGeoTargetTypeEnum.PRESENCE
)
op2.update_mask.paths.extend([
        "geo_target_type_setting.positive_geo_target_type",
    ])
if not dry_run:
    resp = camp_svc.mutate_campaigns(customer_id=CID, operations=[op2])
    print(f"  OK: {resp.results[0].resource_name}")
else:
    print("  would update pmax geo type")

# ── 4. Budgets ────────────────────────────────────────────────────────────────
step("4. Budgets: Search $30/day, PMax $30/day")
budget_ops = []
for res, amount in [(SEARCH_BUDGET, 30_000_000), (PMAX_BUDGET, 30_000_000)]:
    bop = client.get_type("CampaignBudgetOperation")
    b = bop.update
    b.resource_name = res
    b.amount_micros = amount
    bop.update_mask.paths.extend(["amount_micros"])
    budget_ops.append(bop)
if not dry_run:
    resp = budget_svc.mutate_campaign_budgets(customer_id=CID, operations=budget_ops)
    for r in resp.results:
        print(f"  OK: {r.resource_name}")
else:
    print("  would set both budgets to $30/day")

# ── 5. Negative keywords on Search ───────────────────────────────────────────
step("5. Negative keywords on Search campaign")
NEGATIVES = ["brazilian", "perry's", "salt grass", "benihana", "churrascos"]
neg_ops = []
for kw in NEGATIVES:
    nop = client.get_type("CampaignCriterionOperation")
    n = nop.create
    n.campaign = camp_svc.campaign_path(CID, SEARCH_ID)
    n.negative = True
    n.keyword.text = kw
    n.keyword.match_type = client.enums.KeywordMatchTypeEnum.PHRASE
    neg_ops.append(nop)
if not dry_run:
    resp = crit_svc.mutate_campaign_criteria(customer_id=CID, operations=neg_ops)
    for r in resp.results:
        print(f"  OK: {r.resource_name}")
else:
    print(f"  would add {len(NEGATIVES)} phrase negatives: {', '.join(NEGATIVES)}")

print("\nDone." if not dry_run else "\nDry run complete. Re-run with --apply to execute.")
