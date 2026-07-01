import json

# Load prospect data
with open('/Users/lythelkour/.openclaw/workspace/outreach/prospect-research-batch2.json') as f:
    batch2 = json.load(f)

# Original batch 1 prospects (from the markdown file - manually defined)
batch1 = [
    {"name": "Alex Hormozi",       "contact_email": "info@acquisition.com",           "warmth": 5, "batch": 1},
    {"name": "Mark Cuban",         "contact_email": "mcuban@gmail.com",               "warmth": 5, "batch": 1},
    {"name": "Bun B",              "contact_email": "info@trillburgers.com",           "warmth": 5, "batch": 1},
    {"name": "Antonio Brown",      "contact_email": "abdeal@gmail.com",               "warmth": 5, "batch": 1},
    {"name": "Grant Cardone",      "contact_email": "info@cardonecapital.com",        "warmth": 5, "batch": 1},
    {"name": "Adin Ross",          "contact_email": "business@adin.gg",               "warmth": 4, "batch": 1},
    {"name": "FaZe Adapt",         "contact_email": "fazeadaptbusiness@gmail.com",    "warmth": 4, "batch": 1},
    {"name": "Patrick Bet-David",  "contact_email": "info@valuetainment.com",         "warmth": 4, "batch": 1},
    {"name": "Jake Paul",          "contact_email": "pitch@antifund.vc",              "warmth": 3, "batch": 1},
    {"name": "MrBeast",            "contact_email": "business@mrbeast.com",           "warmth": 3, "batch": 1},
    {"name": "Logan Paul",         "contact_email": "logan@loganpaul.com",            "warmth": 3, "batch": 1},
    {"name": "Dude Perfect",       "contact_email": "info@dudeperfect.com",           "warmth": 3, "batch": 1},
    {"name": "FaZe Rug",           "contact_email": "njayaram@excelsm.com",           "warmth": 2, "batch": 1},
    {"name": "Justin Bieber",      "contact_email": "N/A - Will Bracey LinkedIn",     "warmth": 2, "batch": 1},
    {"name": "Kim Kardashian",     "contact_email": "mediainquiries@jenner.com",      "warmth": 2, "batch": 1},
    {"name": "Kanye West",         "contact_email": "contact@yeezy.com",              "warmth": 2, "batch": 1},
    {"name": "Travis Scott",       "contact_email": "N/A - Jordan Webster LinkedIn",  "warmth": 2, "batch": 1},
    {"name": "Tilman Fertitta",    "contact_email": "SScheinthal@ldry.com",           "warmth": 2, "batch": 1},
    {"name": "Dan Friedkin",       "contact_email": "N/A - Friedkin Group contact",   "warmth": 2, "batch": 1},
]

# Build combined list from batch2
all_prospects = []
for p in batch1:
    all_prospects.append({
        "name": p["name"],
        "email": p["contact_email"],
        "warmth": p["warmth"],
        "batch": 1
    })

for p in batch2:
    email = p.get("contact_email", "N/A")
    all_prospects.append({
        "name": p["name"],
        "email": email,
        "warmth": int(p.get("warmth", 2)),
        "batch": 2
    })

# Filter to only ones with real email addresses (not N/A or Instagram DMs for cron sends)
sendable = [p for p in all_prospects if not p["email"].startswith("N/A") and "@" in p["email"]]
needs_manual = [p for p in all_prospects if p["email"].startswith("N/A") or "@" not in p["email"]]

# Sort by warmth descending
sendable.sort(key=lambda x: -x["warmth"])

print(f"Sendable via email: {len(sendable)}")
print(f"Needs manual/DM: {len(needs_manual)}")
print("\nTop 10 send order:")
for i, p in enumerate(sendable[:10]):
    print(f"  {i+1}. {p['name']} -> {p['email']} (warmth {p['warmth']})")

# Write queue file
with open('/Users/lythelkour/.openclaw/workspace/outreach/send-queue.json', 'w') as f:
    json.dump({
        "sendable": sendable,
        "needs_manual": needs_manual,
        "total_sendable": len(sendable),
        "total_manual": len(needs_manual)
    }, f, indent=2)

print(f"\nQueue written to send-queue.json")
