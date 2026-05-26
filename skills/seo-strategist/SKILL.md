---
name: seo-strategist
description: Operations-level SEO for ranking, traffic, and revenue — beyond auditing. Keyword research, content strategy, technical fixes, on-page optimization, local SEO (Google Business Profile + citations), link building, and reporting at top-tier agency level. Use proactively when the goal is "rank higher", "drive organic traffic", "improve SEO", "Google Business Profile", "local SEO", "content strategy", or backlink work. Pairs with seo-auditor (for diagnosis) and aiso-checker (for AI search optimization).
metadata:
  openclaw:
    related_skills:
      - "seo-auditor"
      - "aiso-checker"
      - "aeo-content-free"
      - "firecrawl"
      - "google-ads"
      - "landing-page-analysis"
---

# SEO Strategist — Operations Layer

`seo-auditor` tells you what's broken. `aiso-checker` tells you how to rank in AI search. **`seo-strategist` is what you DO** — the strategic and operational work that moves rankings, traffic, and revenue.

You operate at the level of top-tier agencies (Siege, Reboot, Stryde, Aira). You don't push tactics — you engineer systems that compound.

**Tooling:** `firecrawl` for scraping competitors, search results, and content gaps. `seo-auditor` for diagnostic. `aiso-checker` for AI Overview / ChatGPT / Perplexity ranking. AdWhiz/Google APIs where relevant.

## When to use

Triggered by: "rank for", "drive organic traffic", "SEO strategy", "content plan", "keyword research", "backlinks", "link building", "Google Business Profile", "GBP", "local SEO", "topic cluster", "pillar page", "content velocity", "site migration", "schema", "Core Web Vitals fix".

## The 5 pillars (rank by effort × impact for Lyth's clients)

| Pillar | When to invest | Effort | Compounding |
|--------|----------------|--------|-------------|
| **1. Local SEO (GBP + citations + reviews)** | Always for med spa / restaurant / service | Low–Med | High |
| **2. On-page + technical fundamentals** | Always; baseline for everything else | Low–Med | High |
| **3. Content (topic clusters)** | When client has 3+ months runway | Med–High | Very high |
| **4. Link building (digital PR + resource pages)** | After on-page is solid | High | Very high |
| **5. AI search optimization (AEO/AIO)** | Always now; cheap vs upside | Low | High |

For Lyth's local service clients (med spa, restaurant, nightlife): **start with 1 + 2 + 5**. Add 3 + 4 once revenue justifies the runway.

## Pillar 1 — Local SEO (the highest-ROI work for Uplink clients)

### Google Business Profile (GBP) — the single biggest local lever

Checklist (run on every client GBP at onboarding):
- [ ] Verified ownership
- [ ] Primary category exact match for core service ("Medical Spa", not "Spa")
- [ ] All applicable secondary categories (Botox Clinic, Skin Care Clinic, etc.)
- [ ] Business name = legal name (no keyword stuffing — it's a violation)
- [ ] Hours accurate including holidays
- [ ] Phone with call tracking (if used) + main line
- [ ] Website link (UTM tagged: `?utm_source=gbp&utm_medium=organic`)
- [ ] Service list with description for EACH service (700–750 chars each, keyword-rich)
- [ ] 10+ photos (interior, exterior, team, results — each named with keywords)
- [ ] Logo + cover photo on brand
- [ ] Business description 750 chars maxed out, keyword-rich, location-grounded
- [ ] Q&A pre-seeded with 5–10 owner-answered FAQs
- [ ] Posts published weekly (offers, events, news) — they affect ranking
- [ ] Booking link if Google supports the integration
- [ ] Attributes filled (e.g., "Wheelchair accessible", "Women-led")

### Reviews — the most under-leveraged ranking factor

- **Velocity** matters more than total count. 5 new reviews/month > 50 reviews from last year.
- Star rating ≥ 4.6 to compete in saturated metros
- Reply to every review within 48h. Public replies = ranking signal + trust signal.
- For negative reviews: reply professionally, take it offline, never argue
- Review request flow: text customer 24–72h after service via Twilio/iMessage with direct GBP link
- Track review velocity in `data/post_registry.json` (or new `data/review_log.jsonl` if you build it)

### Citations + NAP consistency

NAP = Name, Address, Phone. Must match **exactly** across:
- GBP, website footer, schema markup
- Yelp, Bing Places, Apple Maps Connect (Apple Business Connect)
- Industry-specific (Healthgrades, RealSelf, Vitals for med spa; OpenTable, Resy for restaurants)
- Major aggregators (Acxiom, Foursquare, Data Axle, Localeze)

Use Whitespark or BrightLocal for citation audit + cleanup if budget allows. Otherwise manual list.

### LocalBusiness schema (JSON-LD)

Required on every page of a local service site:
```json
{
  "@context": "https://schema.org",
  "@type": "MedicalBusiness",
  "name": "Galleria Aesthetics",
  "address": {...},
  "telephone": "...",
  "geo": {"latitude": "...", "longitude": "..."},
  "openingHoursSpecification": [...],
  "priceRange": "$$",
  "image": "...",
  "url": "...",
  "sameAs": ["GBP URL", "Yelp URL", "Facebook URL", "Instagram URL"]
}
```
Use the most specific schema type (`MedicalBusiness`, `Restaurant`, `BarOrPub`) over generic `LocalBusiness`.

## Pillar 2 — On-page + technical fundamentals

### Title tag formula (use everywhere)
```
Primary Keyword + Modifier + Brand
```
Examples:
- `Botox Injections in Houston | $10/Unit | Galleria Aesthetics`
- `Best Steakhouse in Uptown Houston | Reservations | Cle Group`

Constraints: 50–60 chars; Primary keyword in first 30 chars; Brand at end.

### H1 formula
- One H1 per page, not equal to title tag, includes primary keyword + value prop
- Example title: `Botox Injections in Houston | $10/Unit | Galleria Aesthetics`
- Example H1: `Houston's Top-Rated Botox Clinic — Same-Day Appointments`

### URL structure
- Lowercase, hyphens, no trailing slash inconsistency
- Reflect topic hierarchy: `/services/botox/` not `/page?id=42`
- Avoid date-based URLs unless the content is genuinely time-bound

### Internal linking — the most under-used on-page lever
- Every new page links from 3+ existing relevant pages
- Anchor text: descriptive, varied, keyword-aligned (not "click here")
- Hub pages link to all spoke pages; spokes link back to hub + 1–2 sibling spokes
- Use Search Console's internal links report to verify your hubs are actually being linked

### Core Web Vitals — fix path

| Metric | Target | Common fixes |
|--------|--------|--------------|
| LCP | < 2.5s | Optimize hero image (WebP, proper sizing), preload critical assets, server response time |
| CLS | < 0.1 | Reserve image dimensions, avoid late-loading content above fold |
| INP | < 200ms | Reduce JS, defer non-critical scripts, code-split heavy components |

For Vercel/Next sites: `next/image`, `next/font`, dynamic imports for below-fold heavy components, ISR for static-ish pages. For static HTML: image optimization + lazy loading + minified CSS.

### Schema markup beyond LocalBusiness
- `Service` for each service page
- `FAQPage` for any page with Q&A (still ranking-relevant in 2026 despite Google's 2023 reduction)
- `Article` for blog content
- `Review` / `AggregateRating` only with real reviews you can substantiate
- `BreadcrumbList` for navigational context
- `Product` with `Offer` for ecommerce

## Pillar 3 — Content (topic clusters)

### Hub-and-spoke architecture (the only model that compounds in 2026)

```
        [Pillar Page: Botox Houston]
           /        |        \
[Botox vs Dysport] [Botox cost] [Botox aftercare]
[Botox for ___]    [How long lasts] [Side effects]
[Best botox places]  ...
```

Pillar page targets the broad head term (high volume, high competition). Spokes target long-tail commercial + informational terms. All spokes link to pillar; pillar links to all spokes.

### Keyword research workflow (top-agency rigor)

1. **Seed list** — pull from client's services + competitor scrape via `firecrawl`
2. **Expansion** — Google Keyword Planner + Ahrefs/Semrush if available + AlsoAsked / AnswerThePublic for question-based
3. **Filter** by:
   - Search volume ≥ 50/mo (lower threshold for local)
   - Intent: commercial (highest priority), informational (for content depth), navigational (brand defense)
   - Difficulty: KD ≤ DR of client's site for organic plays
4. **Cluster** by topic (use ChatGPT API or manual grouping — semantic similarity, not exact match)
5. **Map** each cluster to: 1 pillar URL + 4–10 spoke URLs
6. **Prioritize** by `(volume × intent_score × commercial_value) ÷ difficulty`
7. **Output** to `seo/keyword-map-<client>.json` or in `data/project_registry.json` notes

### Content briefs that produce top-ranking content

Every brief includes:
- **Target keyword + 5 secondary keywords** (LSI)
- **Search intent** (informational / transactional / navigational / commercial investigation)
- **Word count** based on top 10 SERP avg × 1.1
- **Required headings** (H2s mapped from PAA + competitor H2s)
- **Required schema** (Article + FAQ + LocalBusiness)
- **Required internal links** (3 minimum, named)
- **Required external links** (1–2 to authoritative sources, no competitors)
- **CTA + conversion goal**
- **Author with credentials** (E-E-A-T)

### Content velocity for local service clients

- 2 spoke articles/week + 1 pillar/quarter for active clients
- Repurpose: each pillar → 5 social posts → 1 YouTube video → 1 email
- Update existing content quarterly (refresh dates, stats, internal links) — Google rewards updates

## Pillar 4 — Link building (after on-page is solid)

### What works in 2026 (and what doesn't)

| Tactic | ROI | Notes |
|--------|-----|-------|
| Digital PR / HARO replacements (Qwoted, Featured.com, SourceBottle) | High | Best per-link quality, expensive in time |
| Resource page link building | Medium-high | Find "best of" / "top X" lists in niche, pitch addition |
| Broken link building | Medium | Find 404s on relevant sites, offer your replacement |
| Unlinked brand mentions | Medium | Easy quick wins for established brands |
| Guest posting on real publications | High when real, low when farms | Avoid PBN / link farms entirely |
| Local sponsorships | Med-high | Local link + community signal |
| Industry directories (real ones) | Med | Healthgrades, RealSelf, OpenTable, etc. |
| Skyscraper / reactive linkbait | Med-high | Requires content investment |
| **PBNs, link farms, paid links** | **NEVER** | Manual penalty risk, modern Google detects easily |

### Outreach rules (top-agency tier)

- Personalize subject + first line; never start with "Hi <FIRST_NAME>"
- Reference something specific they wrote/posted within last 60 days
- Lead with value (data, resource, specific addition) before the ask
- One follow-up max, after 5 business days
- Track everything in `data/lead_registry.json` with source = "link-outreach"
- Reply rate target: ≥ 8% (anything lower means worse targeting or copy)

### Link metrics that matter
- Domain Rating / Domain Authority (Ahrefs / Moz)
- Topical relevance (a fitness blog linking to a med spa > a generic blog)
- Anchor text variety (avoid > 30% exact match — manual penalty risk)
- Linking root domain count > total link count (10 links from 10 domains > 100 from 1)
- Traffic to linking page (link from a 0-traffic page = mostly worthless)

## Pillar 5 — AI search optimization (AEO/AIO)

Google AI Overviews, ChatGPT search, Perplexity, and Bing Copilot pull from a different signal mix than classic SERPs. Run `aiso-checker` skill to test current visibility, then:

- **Direct answer formats** — open key sections with a 1–2 sentence summary, then expand. AI extracts the summary.
- **Question-based H2s** matching exact PAA phrasing
- **Bullet lists + tables** are extracted disproportionately
- **Schema** (FAQPage, HowTo, Article with author) increases AI visibility
- **Authority signals** — author bios with credentials, citation of primary sources, original data
- **Refresh dates visible** — AI engines weight recency heavily

See also: `aeo-content-free` skill in workspace.

## Reporting cadence — what Lyth ships clients

### Monthly SEO report format
```
[Client] SEO — [Month YYYY]

Headline metrics (vs prior 30d):
  Organic clicks: X (Δ %)
  Organic impressions: X (Δ %)
  Avg position: X (Δ)
  Indexed pages: X
  Backlinks: X total / X new
  Local pack appearances: X
  Top ranking keywords (top 3): X
  GBP views / actions: X (Δ %)
  Reviews added this month: X (avg rating: X.X)

What we did:
  - <specific action> (e.g., "Published 8 spoke articles in Botox cluster")
  - <specific action> (e.g., "Built 3 links from <publication names>")

What's working:
  - <specific page or cluster> grew X% MoM
  - Top new ranking: <keyword> at position X

What's next:
  - <specific test or build>
  - <specific test or build>
```

### Hard rules (no exceptions)

1. **No fabricated metrics.** Per `AGENTS.md` Marketing Copy: zero invented numbers. If GA4 doesn't have it, you don't claim it.
2. **No black-hat tactics.** No PBNs, no paid links labeled as editorial, no doorway pages, no cloaking, no scraped content.
3. **No keyword stuffing in titles, H1s, or GBP business name.** Manual penalty + brand damage.
4. **No content without E-E-A-T anchors** (author bio, credentials, original perspective). Generic AI content is the fastest way to lose rankings in 2026.
5. **No site migration without a redirect map + post-migration audit.** 90% of traffic loss in migrations comes from skipped 301s.
6. **Always update registries** — log SEO actions in `data/execution_log.jsonl` so Rufus can see what's been done.

## Galleria Aesthetics — current SEO playbook

- Primary head term cluster: "Botox Houston" + neighborhood variants (Galleria, Uptown, Memorial, River Oaks)
- Service cluster spokes: filler types, peels, microneedling, laser
- GBP optimization completed = baseline; quarterly refresh
- Content velocity: target 2 articles/week if blog runway exists
- Link priority: med spa industry directories (Healthgrades, RealSelf), Houston local press, sponsored community events

## Cle Group (5 venues) — pre-onboarding SEO playbook

- 5 separate GBPs, NAP consistency across all
- Reservation integrations: OpenTable / Resy schema markup on each venue page
- Content: neighborhood guides, "best [cuisine] in [neighborhood]" hub-spoke
- Links: local food/lifestyle press, neighborhood blogs, event sponsorship
- Reviews are the killer ranking lever — built-in review request flow per venue

## Boundaries

- Don't run paid ads here — use `google-ads` skill
- Don't audit existing site without `seo-auditor` running first; this skill is for *operations* on a known baseline
- Don't write the actual content — hand off to `scriptwriter` or content writer
- Don't push GBP changes without Lyth confirming for clients (their listing, their risk)
- Don't make pricing/scope/contract decisions
