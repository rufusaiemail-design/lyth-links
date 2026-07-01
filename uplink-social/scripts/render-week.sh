#!/bin/bash
# Render all posts for the current week batch
# Usage: ./render-week.sh <batch-file>

set -e

BATCH_FILE="${1:-$HOME/.openclaw/workspace/uplink-social/week-apr28-batch.json}"
TEMPLATE_DIR="$HOME/.openclaw/workspace/uplink-social/templates"
RENDER_DIR="$HOME/.openclaw/workspace/uplink-social/rendered"
LOGO_DATA=$(cat /tmp/uplink-logo-base64.txt)

mkdir -p "$TEMPLATE_DIR" "$RENDER_DIR"

# Read batch and generate templates + render
python3 << 'PYTHON_SCRIPT'
import json, os, sys, subprocess, time

batch_file = os.path.expanduser(sys.argv[1]) if len(sys.argv) > 1 else os.path.expanduser("~/.openclaw/workspace/uplink-social/week-apr28-batch.json")
template_dir = os.path.expanduser("~/.openclaw/workspace/uplink-social/templates")
render_dir = os.path.expanduser("~/.openclaw/workspace/uplink-social/rendered")

with open("/tmp/uplink-logo-base64.txt") as f:
    logo_data = f.read().strip()

with open(batch_file) as f:
    batch = json.load(f)

# Color schemes for variety
schemes = [
    {"accent": "#f97316", "accent2": "#fbbf24", "glow1": "#f97316", "glow2": "#38bdf8"},  # orange/blue
    {"accent": "#8b5cf6", "accent2": "#c084fc", "glow1": "#8b5cf6", "glow2": "#f472b6"},  # purple/pink
    {"accent": "#059669", "accent2": "#34d399", "glow1": "#059669", "glow2": "#fbbf24"},  # green/gold
    {"accent": "#ec4899", "accent2": "#f472b6", "glow1": "#ec4899", "glow2": "#8b5cf6"},  # pink/purple
    {"accent": "#0ea5e9", "accent2": "#38bdf8", "glow1": "#0ea5e9", "glow2": "#34d399"},  # blue/green
    {"accent": "#f97316", "accent2": "#ef4444", "glow1": "#ef4444", "glow2": "#f97316"},  # red/orange
    {"accent": "#6366f1", "accent2": "#818cf8", "glow1": "#6366f1", "glow2": "#38bdf8"},  # indigo/blue
]

for post in batch["posts"]:
    idx = post["order"] - 1
    scheme = schemes[idx % len(schemes)]
    filename = post["filename"]
    headline = post["headline"]
    subtext = post["subtext"]
    points = post["body_points"]

    # Build bullet points HTML
    bullets_html = ""
    for pt in points:
        bullets_html += f'<div class="bullet"><span class="bullet-dot">→</span> {pt}</div>\n'

    html = f'''<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  @import url('https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700;800&family=Inter:wght@400;500;600&display=swap');
  html, body {{ width: 1080px; height: 1130px; background: #070b14; font-family: 'Inter', sans-serif; color: #f8fafc; overflow: hidden; position: relative; }}
  .bg-glow {{ position: absolute; width: 600px; height: 600px; border-radius: 50%; filter: blur(120px); opacity: 0.15; }}
  .bg-glow-1 {{ top: -200px; left: -100px; background: {scheme["glow1"]}; }}
  .bg-glow-2 {{ bottom: -200px; right: -100px; background: {scheme["glow2"]}; }}
  .container {{ position: relative; z-index: 1; padding: 72px; height: 100%; display: flex; flex-direction: column; justify-content: space-between; }}
  .eyebrow {{ font-size: 14px; font-weight: 600; letter-spacing: 0.15em; text-transform: uppercase; color: {scheme["accent"]}; margin-bottom: 16px; }}
  .headline {{ font-family: 'Sora', sans-serif; font-size: 52px; font-weight: 800; line-height: 1.15; background: linear-gradient(135deg, {scheme["accent"]}, {scheme["accent2"]}); -webkit-background-clip: text; -webkit-text-fill-color: transparent; margin-bottom: 16px; }}
  .subtext {{ font-size: 22px; color: rgba(255,255,255,0.6); margin-bottom: 40px; font-weight: 500; }}
  .divider {{ width: 60px; height: 3px; background: linear-gradient(90deg, {scheme["accent"]}, {scheme["accent2"]}); border-radius: 2px; margin-bottom: 32px; }}
  .bullets {{ display: flex; flex-direction: column; gap: 18px; }}
  .bullet {{ font-size: 20px; color: rgba(255,255,255,0.8); display: flex; align-items: center; gap: 14px; font-weight: 500; }}
  .bullet-dot {{ color: {scheme["accent"]}; font-weight: 700; font-size: 22px; }}
  .footer-bar {{ position: absolute; bottom: 50px; left: 72px; right: 72px; display: flex; justify-content: space-between; align-items: center; border-top: 1px solid rgba(255,255,255,0.12); padding-top: 24px; }}
  .footer-logo {{ height: 56px; width: auto; }}
  .footer-right {{ text-align: right; }}
  .footer-url {{ font-family: 'Sora', sans-serif; font-size: 20px; font-weight: 700; color: rgba(255,255,255,0.9); }}
  .footer-loc {{ font-size: 14px; color: rgba(255,255,255,0.5); margin-top: 4px; }}
</style></head>
<body>
  <div class="bg-glow bg-glow-1"></div>
  <div class="bg-glow bg-glow-2"></div>
  <div class="container">
    <div>
      <div class="eyebrow">Uplink Ads</div>
      <div class="headline">{headline}</div>
      <div class="subtext">{subtext}</div>
      <div class="divider"></div>
      <div class="bullets">
        {bullets_html}
      </div>
    </div>
    <div class="footer-bar">
      <img src="{logo_data}" class="footer-logo" alt="Uplink Ads">
      <div class="footer-right">
        <div class="footer-url">uplinkads.com</div>
        <div class="footer-loc">📍 Houston, TX</div>
      </div>
    </div>
  </div>
</body></html>'''

    # Write template
    template_path = os.path.join(template_dir, f"{filename}.html")
    with open(template_path, "w") as f:
        f.write(html)
    print(f"✅ Template: {filename}.html")

print(f"\n📝 Created {len(batch['posts'])} templates")
print("Now rendering PNGs...")
PYTHON_SCRIPT

echo "Templates created. Starting Chrome headless rendering..."

# Build list of filenames dynamically from the batch file
FILENAMES=$(python3 -c "
import json, sys
batch_file = '$BATCH_FILE'
with open(batch_file) as f:
    batch = json.load(f)
for post in batch['posts']:
    print(post['filename'])
")

# Kill any stale Chrome instances
pkill -9 -f "Google Chrome" 2>/dev/null || true
sleep 2

# Render each template to PNG using Chrome headless
for filename in $FILENAMES; do
  template="$TEMPLATE_DIR/${filename}.html"
  output="$RENDER_DIR/${filename}.png"

  if [ ! -f "$template" ]; then
    echo "❌ Template missing: ${filename}.html — skipping"
    continue
  fi

  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    --headless=new \
    --disable-gpu \
    --no-sandbox \
    --screenshot="$output" \
    --window-size=1080,1130 \
    --default-background-color=0 \
    "file://$template" 2>/dev/null

  if [ -f "$output" ]; then
    size=$(stat -f%z "$output" 2>/dev/null || stat -c%s "$output" 2>/dev/null)
    echo "✅ Rendered: ${filename}.png (${size} bytes)"
  else
    echo "❌ Failed: ${filename}.png"
  fi
done

echo ""
echo "🎉 Rendering complete!"
ls -la "$RENDER_DIR"/*.png 2>/dev/null
