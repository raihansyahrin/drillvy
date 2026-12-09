#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SRC_DIR="$ROOT/assets/brand/src"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if [[ ! -x "$CHROME" ]]; then
  echo "Google Chrome not found at: $CHROME" >&2
  exit 1
fi

extract_svg_inner() {
  local svg_file="$1"
  python3 -c '
import re, sys
s = open(sys.argv[1], "r", encoding="utf-8").read()
m = re.search(r"<svg[^>]*>(.*)</svg>", s, re.S)
if not m:
    raise SystemExit(f"Invalid SVG: {sys.argv[1]}")
print(m.group(1).strip())
' "$svg_file"
}

render_svg() {
  local svg_file="$1"
  local out_png="$2"
  local width="$3"
  local height="$4"
  local transparent="$5"
  local scale="$6"
  local inner
  inner="$(extract_svg_inner "$svg_file")"

  mkdir -p "$(dirname "$out_png")"
  local html_file="$TMP_DIR/render.html"
  local bg="transparent"
  if [[ "$transparent" -eq 0 ]]; then
    bg="#000000"
  fi

  cat > "$html_file" <<EOF
<!doctype html>
<html>
<head><meta charset="utf-8"></head>
<body style="margin:0;padding:0;width:${width}px;height:${height}px;overflow:hidden;background:${bg};">
  <svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 1024 1024" style="display:block;">
    <g transform="translate(512,512) scale(${scale}) translate(-512,-512)">
      ${inner}
    </g>
  </svg>
</body>
</html>
EOF

  local args=(
    "--headless=new"
    "--disable-gpu"
    "--screenshot=$out_png"
    "--window-size=${width},${height}"
    "--force-device-scale-factor=1"
    "--hide-scrollbars"
  )
  if [[ "$transparent" -eq 1 ]]; then
    args+=("--default-background-color=00000000")
  fi

  "$CHROME" "${args[@]}" "file://$html_file" >/dev/null 2>&1
}

# 1. iOS single-size 1024x1024 (opaque, no alpha)
IOS_ICON="$ROOT/ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
render_svg "$SRC_DIR/app-icon.svg" "$IOS_ICON" 1024 1024 0 1.0

# 2. Android adaptive foreground, monochrome, and legacy square icons
RES_DIR="$ROOT/android/app/src/main/res"
DENSITIES=("mdpi:108:48" "hdpi:162:72" "xhdpi:216:96" "xxhdpi:324:144" "xxxhdpi:432:192")
for entry in "${DENSITIES[@]}"; do
  IFS=":" read -r dpi fg_px leg_px <<< "$entry"
  render_svg "$SRC_DIR/app-icon-bg.svg" "$RES_DIR/mipmap-${dpi}/ic_launcher_background.png" "$fg_px" "$fg_px" 0 1.0
  render_svg "$SRC_DIR/logo-mark.svg" "$RES_DIR/mipmap-${dpi}/ic_launcher_foreground.png" "$fg_px" "$fg_px" 1 0.80
  render_svg "$SRC_DIR/silhouette.svg" "$RES_DIR/mipmap-${dpi}/ic_launcher_monochrome.png" "$fg_px" "$fg_px" 1 0.80
  render_svg "$SRC_DIR/app-icon.svg" "$RES_DIR/mipmap-${dpi}/ic_launcher.png" "$leg_px" "$leg_px" 0 1.024
done

# 3. Android notification small icon (20/24 of box => scale = (20/24)/(580/1024) = 1.471264)
NOTIF_DENSITIES=("mdpi:24" "hdpi:36" "xhdpi:48" "xxhdpi:72" "xxxhdpi:96")
for entry in "${NOTIF_DENSITIES[@]}"; do
  IFS=":" read -r dpi px <<< "$entry"
  render_svg "$SRC_DIR/silhouette.svg" "$RES_DIR/drawable-${dpi}/ic_stat_drillvy.png" "$px" "$px" 1 1.471264
done

# 4. Splash source logo (1152x1152 transparent, symbol ~480px wide => scale = (480/1152)/(580/1024) = 0.735632)
SPLASH_LOGO="$ROOT/assets/brand/logo.png"
render_svg "$SRC_DIR/logo-mark.svg" "$SPLASH_LOGO" 1152 1152 1 0.735632

# 4b. Full-screen splash background (1290x2796 opaque black, top-left glow to ~85% of the diagonal, bottom-right glow)
SPLASH_BG="$ROOT/assets/brand/splash-bg.png"
SPLASH_BG_HTML="$TMP_DIR/splash-bg.html"
cat > "$SPLASH_BG_HTML" <<'EOF'
<!doctype html>
<html>
<head><meta charset="utf-8"></head>
<body style="margin:0;padding:0;width:1290px;height:2796px;overflow:hidden;background-color:#000000;background-image:radial-gradient(circle 2617px at 0 0, rgba(252,76,2,0.45) 0%, rgba(252,76,2,0) 100%),radial-gradient(circle 1400px at 100% 100%, rgba(252,76,2,0.18) 0%, rgba(252,76,2,0) 100%);">
</body>
</html>
EOF
"$CHROME" \
  --headless=new \
  --disable-gpu \
  --screenshot="$SPLASH_BG" \
  --window-size=1290,2796 \
  --force-device-scale-factor=1 \
  --hide-scrollbars \
  "file://$SPLASH_BG_HTML" >/dev/null 2>&1

# 5. Preview sheet (1600x1000) built from the REAL generated PNGs
b64() {
  base64 < "$1" | tr -d '\n'
}

B64_IOS="$(b64 "$IOS_ICON")"
B64_BG="$(b64 "$RES_DIR/mipmap-xxxhdpi/ic_launcher_background.png")"
B64_FG="$(b64 "$RES_DIR/mipmap-xxxhdpi/ic_launcher_foreground.png")"
B64_MONO="$(b64 "$RES_DIR/mipmap-xxxhdpi/ic_launcher_monochrome.png")"
B64_LEG48="$(b64 "$RES_DIR/mipmap-mdpi/ic_launcher.png")"
B64_STAT24="$(b64 "$RES_DIR/drawable-mdpi/ic_stat_drillvy.png")"
B64_STAT48="$(b64 "$RES_DIR/drawable-xhdpi/ic_stat_drillvy.png")"
B64_SPLASH="$(b64 "$SPLASH_LOGO")"
B64_SPLASH_BG="$(b64 "$SPLASH_BG")"

PREVIEW_HTML="$TMP_DIR/preview.html"
PREVIEW_PNG="$ROOT/assets/brand/preview/icon-sheet.png"
mkdir -p "$(dirname "$PREVIEW_PNG")"

cat > "$PREVIEW_HTML" <<EOF
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    width: 1600px;
    height: 1000px;
    overflow: hidden;
    background: #0F1012;
    color: #F4F4F5;
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif;
    padding: 36px 40px;
  }
  .header {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-bottom: 24px;
    border-bottom: 1px solid #26272B;
    padding-bottom: 14px;
  }
  .header h1 { font-size: 22px; font-weight: 700; letter-spacing: -0.02em; }
  .header span { font-size: 13px; color: #A1A1AA; }
  .grid {
    display: grid;
    grid-template-columns: 1.35fr 1fr;
    grid-template-rows: 1fr 1fr;
    gap: 22px;
    height: 856px;
  }
  .card {
    background: #18191C;
    border: 1px solid #2A2B30;
    border-radius: 16px;
    padding: 22px 24px;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
  }
  .card-title {
    font-size: 13px;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.06em;
    color: #A1A1AA;
    margin-bottom: 14px;
  }
  .black-stage {
    background: #000000;
    border: 1px solid #27272A;
    border-radius: 12px;
    padding: 22px 24px;
    display: flex;
    flex-direction: column;
    gap: 20px;
    flex: 1;
    justify-content: center;
  }
  .row {
    display: flex;
    align-items: center;
    gap: 28px;
  }
  .col {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 8px;
  }
  .lbl { font-size: 11px; color: #9CA3AF; }
  .adaptive-box {
    position: relative;
    overflow: hidden;
    background: #000000;
    border: 1px solid rgba(255,255,255,0.12);
  }
  .adaptive-box img.bg,
  .adaptive-box img.fg {
    position: absolute;
    width: 150%;
    height: 150%;
    left: -25%;
    top: -25%;
    display: block;
  }
  .adaptive-box img.full {
    width: 100%;
    height: 100%;
    display: block;
  }
  .circle { border-radius: 50%; }
  .rounded { border-radius: 22%; }
  .squircle { clip-path: url(#squircleClip); border: none; }
  .notif-wrap {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 16px;
    flex: 1;
  }
  .notif-stage {
    border-radius: 12px;
    padding: 20px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 18px;
  }
  .notif-white { background: #FFFFFF; color: #18181B; border: 1px solid #E4E4E7; }
  .notif-gray { background: #2D2E32; color: #F4F4F5; border: 1px solid #3F3F46; }
  .notif-icons { display: flex; align-items: center; gap: 28px; }
  .pastel-stage {
    background: #EDF3EC;
    border-radius: 12px;
    padding: 24px;
    flex: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 40px;
    color: #273729;
  }
  .mono-tile {
    position: relative;
    overflow: hidden;
    background: #CBE0C8;
    border: 1px solid rgba(38,56,41,0.15);
  }
  .mono-tint {
    position: absolute;
    width: 150%;
    height: 150%;
    left: -25%;
    top: -25%;
    background: #233824;
    -webkit-mask-image: url("data:image/png;base64,${B64_MONO}");
    mask-image: url("data:image/png;base64,${B64_MONO}");
    -webkit-mask-size: 100% 100%;
    mask-size: 100% 100%;
  }
  .splash-stage {
    background: #0F1012;
    border: 1px solid #27272A;
    border-radius: 12px;
    flex: 1;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 28px;
    padding: 18px 22px;
  }
  .splash-phone {
    position: relative;
    width: 140px;
    height: 303px;
    border-radius: 22px;
    overflow: hidden;
    border: 2px solid #2F3136;
    background: #000000;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }
  .splash-phone img.bg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }
  .splash-phone img.mark {
    position: relative;
    width: 120px;
    height: 120px;
    display: block;
  }
  .splash-box {
    position: relative;
    width: 192px;
    height: 192px;
    background: #000000;
    border: 1px dashed #3F3F46;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }
  .splash-circle-guide {
    position: absolute;
    width: 128px;
    height: 128px;
    border-radius: 50%;
    border: 1px dashed rgba(252, 76, 2, 0.55);
    pointer-events: none;
  }
  .splash-box img {
    width: 192px;
    height: 192px;
    display: block;
  }
  .meta { font-size: 12px; color: #A1A1AA; line-height: 1.6; }
  .meta strong { color: #F4F4F5; font-weight: 600; }
</style>
</head>
<body>
  <svg width="0" height="0" style="position:absolute">
    <defs>
      <clipPath id="squircleClip" clipPathUnits="objectBoundingBox">
        <path d="M 0.5,0 C 0.88,0 1,0.12 1,0.5 C 1,0.88 0.88,1 0.5,1 C 0.12,1 0,0.88 0,0.5 C 0,0.12 0.12,0 0.5,0 Z"/>
      </clipPath>
    </defs>
  </svg>

  <div class="header">
    <h1>Drillvy Brand Assets Sheet</h1>
    <span>Mark #FC4C02 &middot; Base #000000 &middot; 1024 Master (+12 px optical shift)</span>
  </div>

  <div class="grid">
    <!-- 1. App Icon Masks on Black Wallpaper -->
    <div class="card">
      <div class="card-title">1. App Icon on Black Wallpaper (120 px &amp; 48 px)</div>
      <div class="black-stage">
        <div class="row">
          <div class="col">
            <div class="adaptive-box circle" style="width:120px;height:120px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Circle 120px (Android)</div>
          </div>
          <div class="col">
            <div class="adaptive-box squircle" style="width:120px;height:120px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Squircle 120px (Android)</div>
          </div>
          <div class="col">
            <div class="adaptive-box rounded" style="width:120px;height:120px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Rounded Sq 120px</div>
          </div>
          <div class="col">
            <div class="adaptive-box squircle" style="width:120px;height:120px;">
              <img class="full" src="data:image/png;base64,${B64_IOS}" alt="">
            </div>
            <div class="lbl">iOS 1024 Squircle</div>
          </div>
        </div>
        <div class="row">
          <div class="col">
            <div class="adaptive-box circle" style="width:48px;height:48px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Circle 48px</div>
          </div>
          <div class="col">
            <div class="adaptive-box squircle" style="width:48px;height:48px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Squircle 48px</div>
          </div>
          <div class="col">
            <div class="adaptive-box rounded" style="width:48px;height:48px;">
              <img class="bg" src="data:image/png;base64,${B64_BG}" alt="">
              <img class="fg" src="data:image/png;base64,${B64_FG}" alt="">
            </div>
            <div class="lbl">Rounded 48px</div>
          </div>
          <div class="col">
            <div class="adaptive-box" style="width:48px;height:48px;border-radius:8px;">
              <img class="full" src="data:image/png;base64,${B64_LEG48}" alt="">
            </div>
            <div class="lbl">Legacy 48px</div>
          </div>
        </div>
      </div>
    </div>

    <!-- 2. Notification Silhouette -->
    <div class="card">
      <div class="card-title">2. Notification Silhouette (ic_stat_drillvy at 24 px &amp; 48 px)</div>
      <div class="notif-wrap">
        <div class="notif-stage notif-white">
          <div class="notif-icons">
            <div class="col">
              <img src="data:image/png;base64,${B64_STAT24}" width="24" height="24" style="filter:brightness(0.1);" alt="">
              <span class="lbl" style="color:#52525B;">24px (tinted)</span>
            </div>
            <div class="col">
              <img src="data:image/png;base64,${B64_STAT48}" width="48" height="48" style="filter:brightness(0.1);" alt="">
              <span class="lbl" style="color:#52525B;">48px (tinted)</span>
            </div>
          </div>
          <div class="lbl" style="color:#52525B;">Light Status Bar Surface (#FFFFFF)</div>
        </div>
        <div class="notif-stage notif-gray">
          <div class="notif-icons">
            <div class="col">
              <img src="data:image/png;base64,${B64_STAT24}" width="24" height="24" alt="">
              <span class="lbl">24px (raw white)</span>
            </div>
            <div class="col">
              <img src="data:image/png;base64,${B64_STAT48}" width="48" height="48" alt="">
              <span class="lbl">48px (raw white)</span>
            </div>
          </div>
          <div class="lbl">Dark Status Bar Surface (#2D2E32)</div>
        </div>
      </div>
    </div>

    <!-- 3. Splash Screen with Top-Left Orange Glow -->
    <div class="card">
      <div class="card-title">3. Splash Screen (Gradient Launch BG &amp; Android 12+ Solid)</div>
      <div class="splash-stage">
        <div class="col">
          <div class="splash-phone">
            <img class="bg" src="data:image/png;base64,${B64_SPLASH_BG}" alt="">
            <img class="mark" src="data:image/png;base64,${B64_SPLASH}" alt="">
          </div>
          <div class="lbl">iOS / Android &lt;12 (splash-bg.png)</div>
        </div>
        <div class="col">
          <div class="splash-box">
            <div class="splash-circle-guide"></div>
            <img src="data:image/png;base64,${B64_SPLASH}" alt="">
          </div>
          <div class="lbl">Android 12+ (#000000 + 192dp circle)</div>
        </div>
        <div class="meta">
          <div><strong>BG:</strong> 1290x2796 #000000 + top-left #FC4C02 (0.30 &rarr; 0 @ 45% H)</div>
          <div><strong>Logo:</strong> 1152x1152 transparent (480px mark)</div>
          <div><strong>Android 12+:</strong> solid #000000 (API limit)</div>
        </div>
      </div>
    </div>

    <!-- 4. Monochrome Themed Icon -->
    <div class="card">
      <div class="card-title">4. Monochrome Themed Icon on Light Pastel Wallpaper</div>
      <div class="pastel-stage">
        <div class="col">
          <div class="mono-tile circle" style="width:120px;height:120px;">
            <div class="mono-tint"></div>
          </div>
          <div class="lbl" style="color:#364937;">Themed Circle 120px</div>
        </div>
        <div class="col">
          <div class="mono-tile squircle" style="width:120px;height:120px;">
            <div class="mono-tint"></div>
          </div>
          <div class="lbl" style="color:#364937;">Themed Squircle 120px</div>
        </div>
        <div class="col">
          <div class="mono-tile circle" style="width:48px;height:48px;">
            <div class="mono-tint"></div>
          </div>
          <div class="lbl" style="color:#364937;">Themed 48px</div>
        </div>
      </div>
    </div>
  </div>
</body>
</html>
EOF

"$CHROME" \
  --headless=new \
  --disable-gpu \
  --screenshot="$PREVIEW_PNG" \
  --window-size=1600,1000 \
  --force-device-scale-factor=1 \
  --hide-scrollbars \
  "file://$PREVIEW_HTML" >/dev/null 2>&1

echo "Generated all brand assets successfully."
