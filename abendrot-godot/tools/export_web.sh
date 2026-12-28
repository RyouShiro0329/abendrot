#!/bin/sh
# 匯出網頁版到 web/，並裝上防破音（tools/web_audio.js）與自動更新（tools/web_update.js）：版本編號＝index.pck 的雜湊前 12 碼，寫進 web/version.json 與 index.html。
# 用法（在 abendrot-godot 底下）：sh tools/export_web.sh
# 遊戲裡顯示的版本號（scripts/release.gd）：匯出時把「合併後會是第幾版」（tools/next_version.sh）寫進 apk_version.json，匯出完刪掉。
set -e
cd "$(dirname "$0")/.."
CODE=$(sh tools/next_version.sh)
trap 'rm -f apk_version.json' EXIT
printf '{"code":%s,"name":"0.%s.0"}\n' "$CODE" "$CODE" > apk_version.json
godot --headless --path . --export-release Web web/index.html 2>&1 | grep -E "^ERROR" || true
rm -f web/*.import
V=$(sha256sum web/index.pck | cut -c1-12)
printf '{"v":"%s","code":%s}\n' "$V" "$CODE" > web/version.json
python3 - "$V" <<'PY'
import sys
v = sys.argv[1]
js = open('tools/web_update.js', encoding='utf-8').read().replace("'__BUILD__'", "'" + v + "'")
p = 'web/index.html'
html = open(p, encoding='utf-8').read()
sound = open('tools/web_audio.js', encoding='utf-8').read()
assert '<head>' in html and 'web_update' not in html and 'web_audio' not in html
html = html.replace('<head>', '<head>\n<script>/* web_audio */\n' + sound + '</script>\n<script>/* web_update */\n' + js + '</script>', 1)
open(p, 'w', encoding='utf-8').write(html)
PY
echo "網頁版已匯出，第 $CODE 版（$V）"
