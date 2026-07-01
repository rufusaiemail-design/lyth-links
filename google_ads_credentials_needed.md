# Google Ads API — Credentials Needed

**For:** Uplink Ads multi-client Google Ads system (`scripts/gads.py`)  
**Mode:** Read-only first. No campaign changes until write mode is explicitly enabled per client.  
**Secrets go in:** `~/.openclaw/workspace/.env` (gitignored, never in logs or prompts)

---

## What You Need to Gather

### 1. Google Ads Manager Account ID (MCC)

This is the **top-level Uplink Ads manager account** that contains all client accounts underneath it.

**Where to find it:**
1. Go to [ads.google.com](https://ads.google.com)
2. Log in as `lyth@uplinkads.com` (or whichever account owns the MCC)
3. In the top bar, look for the account switcher — the MCC shows as "Manager account"
4. The ID is the 10-digit number (e.g. `123-456-7890`)

**If you don't have an MCC yet:**
- You can use the direct client account instead as the login customer ID
- The Shop Houston account ID is already known: `370-167-6633`
- Enter that as both `GADS_LOGIN_CUSTOMER_ID` and the client customer ID for Vaughn

```
GADS_LOGIN_CUSTOMER_ID=3701676633   ← no dashes
```

---

### 2. Developer Token

**Where to get it:**
1. Go to [Google Ads API Center](https://developers.google.com/google-ads/api/docs/get-started/dev-token)
2. In Google Ads UI: Tools & Settings → API Center
3. Apply for access (Basic Access is enough for read-only reporting)
4. Token looks like: `AbCdEfGhIjKlMnOpQrStUv`

> **Note:** Test accounts get a test developer token. Production tokens require Google approval (1–3 business days). For read-only reporting you can use the test environment token first.

```
GADS_DEVELOPER_TOKEN=your_token_here
```

---

### 3. OAuth Client ID + Client Secret

**Where to create:**
1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Create a new project (e.g. "Uplink Ads API") or use existing
3. Enable the **Google Ads API** under APIs & Services → Library
4. Go to APIs & Services → Credentials → Create Credentials → OAuth 2.0 Client ID
5. Application type: **Desktop App**
6. Download the JSON — you need `client_id` and `client_secret`

```
GADS_CLIENT_ID=123456789-abcdefg.apps.googleusercontent.com
GADS_CLIENT_SECRET=GOCSPX-your_secret_here
```

---

### 4. Refresh Token

Once you have the Client ID + Secret, I generate the refresh token for you via an OAuth flow.

**How it works:**
1. You paste `GADS_CLIENT_ID` and `GADS_CLIENT_SECRET` into `.env`
2. I run: `python3 scripts/gads_oauth.py` (I'll build this script)
3. It opens a browser URL — you log in as `lyth@uplinkads.com` and approve access
4. It prints a refresh token — you paste it into `.env`
5. Done. Token is long-lived (doesn't expire unless revoked)

```
GADS_REFRESH_TOKEN=1//your_refresh_token_here
```

---

### 5. Client Customer IDs

Each client account under the MCC needs its own entry.

| Client Key | Client Name | Customer ID | Mode |
|---|---|---|---|
| `vaughn` | The Shop Houston | `370-167-6633` | read_only |
| `galleria` | Galleria Aesthetics | _pending_ | read_only |

Add more as you onboard clients:
```
# No env var needed — these live in clients/<key>/google_ads.json
```

---

## Where Everything Goes

Create or edit `~/.openclaw/workspace/.env` and add:

```bash
# ── Google Ads API ─────────────────────────────────────────────────────────
GADS_DEVELOPER_TOKEN=
GADS_CLIENT_ID=
GADS_CLIENT_SECRET=
GADS_REFRESH_TOKEN=
GADS_LOGIN_CUSTOMER_ID=   # MCC ID or direct account ID, no dashes
```

> `.env` is already gitignored. Never paste these values into TASK.md, execution logs, chat, iMessage, or screenshots.

---

## How I Will Test Read-Only Access

Once you paste the credentials, I run this exact sequence — no writes, no changes:

### Step 1 — Auth test (zero data pulled)
```bash
python3 scripts/gads.py auth-test --client vaughn
```
Expected output:
```
Auth OK: The Shop Houston (3701676633)
```
If this fails, the credentials are wrong. I'll tell you exactly which one.

### Step 2 — Pull campaign list (read-only)
```bash
python3 scripts/gads.py pull campaigns --client vaughn --days 7 --json
```
Expected: JSON with campaign name, status, spend, impressions, clicks for the last 7 days.

### Step 3 — Pull search terms (read-only)
```bash
python3 scripts/gads.py pull search-terms --client vaughn --days 7
```
Expected: Table of what people actually typed to trigger the ads.

### Step 4 — Weekly report
```bash
python3 scripts/gads.py report weekly --client vaughn
```
Expected: Spend, CTR, conversions, CPA summary saved to `clients/vaughn/logs/weekly-report-YYYY-MM-DD.json`

**No writes happen during any of these steps.** Mode is locked to `read_only` in `clients/vaughn/google_ads.json`.

---

## Install the Google Ads Python Package

Run this once before using `gads.py`:
```bash
pip3 install google-ads
```

Or if you want it workspace-scoped:
```bash
cd ~/.openclaw/workspace && pip3 install google-ads --target=.pip
```

---

## Summary Checklist

- [ ] `GADS_DEVELOPER_TOKEN` — from Google Ads UI → Tools → API Center
- [ ] `GADS_CLIENT_ID` — from Google Cloud Console → OAuth credentials
- [ ] `GADS_CLIENT_SECRET` — same as above
- [ ] `GADS_REFRESH_TOKEN` — I generate this via OAuth flow after you have Client ID/Secret
- [ ] `GADS_LOGIN_CUSTOMER_ID` — MCC ID (or `3701676633` if no MCC yet)
- [ ] `pip3 install google-ads` — run once

**Fastest path if you have no MCC:**
- Use `3701676633` as `GADS_LOGIN_CUSTOMER_ID`
- Skip MCC setup for now — single client works fine
- Add MCC later when you have a second ad account to manage

Once all 5 env vars are in `.env`, tell me and I'll run the auth test immediately.
