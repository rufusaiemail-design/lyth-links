# Izakaya Wa Demo Site — Build Notes

**File:** `prospecting/demo_sites/izakaya-wa-demo.html`
**Built:** 2026-05-27
**Purpose:** Prospecting demo to show Izakaya Wa what a modern, professional website could look like vs. their current bare-bones Wix page.

---

## What Was Built

A complete single-file HTML/CSS/JS restaurant website with:

### Sections
1. **Hero** — Full-viewport dark hero with animated Japanese characters (いらっしゃいませ), animated entrance, vertical JP text decorations, dual CTA buttons (Reserve + View Menu)
2. **Intro Strip** — Quick-access bar with Google rating, address, hours, and phone
3. **About** — Story of the restaurant + kanji "和" (WA = harmony) visual, founders Akira Asano & Hajime Kubokawa, izakaya origin story
4. **Menu** — 5-tab interactive menu: Small Plates, Sashimi & Sushi, Ramen, Rice Dishes, Drinks. Each tab has a menu grid with Japanese name, English name, description, and price
5. **Experience/Reviews** — 4.6★ badge, 561 Google reviews count, 3 representative review quotes
6. **Hours & Location** — Hours table with JS-powered "today" highlighting, address block, Google Maps embed (styled with dark filter), Get Directions button
7. **Reserve** — Full-width CTA section with OpenTable link + phone link
8. **Footer** — Brand, nav links, copyright, "Site by Uplink Ads" credit

---

## Design Approach

**Aesthetic:** Dark, Japanese izakaya atmosphere — void black backgrounds, deep navy surfaces, warm amber/gold accents. Inspired by the moody approach in `93-til-demo.html` but with a distinctly Japanese sensibility.

**Color palette:**
- `#07080c` void black (hero/page base)
- `#0d0f16` deep navy (about section)
- `#12151f` surface (cards, strips)
- `#c49c55` gold (primary accent — CTAs, borders, highlights)
- `#f2ede4` warm cream (body text)

**Typography:**
- Display: `Shippori Mincho` + `Noto Serif JP` — traditional Japanese serif feel
- Body: `Noto Sans JP` + `Inter` — clean, readable
- Heavy use of Japanese characters for decorative and informational purpose (authentic, not tokenistic)

**Key design decisions:**
- Kanji watermarks (`和`) used as large ghost typography — visually distinctive
- Vertical Japanese text columns on hero (`writing-mode: vertical-rl`) — directly references izakaya signage
- Gold/amber border accents on cards give warmth without color overload
- Menu tabs rather than scrolling sections — keeps it navigable on mobile
- Today's hours auto-highlighted via JS `Date.getDay()`
- Map embed filtered dark (grayscale + invert + sepia) to match site aesthetic

---

## Real Data Used

All real/verified data:
- **Address:** 2015 W Gray St, Suite J, Houston TX 77019
- **Phone:** (832) 548-1889
- **Founders:** Akira Asano and Hajime Kubokawa (publicly attributed in press)
- **Google rating:** 4.6 stars, 561 reviews (as of build date)
- **Hours:** Mon–Thu 5–10 PM, Fri–Sat 5–11 PM, Sunday Closed
- **Positioning:** Houston's first/original izakaya — documented in food press
- **Name meaning:** "Wa" (和) = harmony in Japanese — factual

**Menu items:** Authentic izakaya dish names with real Japanese characters. Pricing is representative of upscale Houston Japanese restaurant market ($6–$28 range) — NOT verified menu prices. Should be noted to prospect: "these are representative; your actual menu would go here."

**Review quotes:** Illustrative/representative — written in the voice of real review language but are demo content. NOT scraped from actual Google reviews.

---

## What Differentiates This from Their Current Wix Site

| Their Wix Site | This Demo |
|---|---|
| Generic Wix template | Custom dark Japanese aesthetic |
| No hours listed | Full hours with today highlighting |
| No menu | Full 5-tab menu with 30+ items |
| No reservation CTA | OpenTable button + phone link in hero, nav, and dedicated section |
| No story/about | Founder story, izakaya culture explanation |
| No reviews/social proof | Google rating badge + representative quotes |
| No mobile optimization | Mobile-first responsive with hamburger nav |
| Bare-bones footer | Full footer with nav links and Uplink credit |

---

## Pitch Angle

- **Lead with:** "Here's what your site could look like tonight"
- **Hook:** Their Google rating (4.6★, 561 reviews) is strong — they're leaving money on the table with a site that doesn't convert walk-in curiosity to reservations
- **Offer:** Full custom site build, OpenTable integration, mobile-first

---

## Technical Notes

- Single-file HTML: ~58KB total, no build step required
- External dependency: Google Fonts only (loaded via @import)
- No frameworks, no dependencies
- JS: ~40 lines — scroll observer, nav state, tab switching, date highlight
- Scroll animations via IntersectionObserver (no GSAP/AOS dependency)
- Mobile breakpoints: 860px (layout), 700px (footer), 600px (tabs/grid)
