#!/bin/sh
# 匯出網頁版到 web/，並裝上自動更新（tools/web_update.js）：版本編號＝index.pck 的雜湊前 12 碼，寫進 web/version.json 與 index.html。
# 用法（在 abendrot-godot 底下）：sh tools/export_web.sh
set -e
cd "$(dirname "$0")/.."
godot --headless --path . --export-release Web web/index.html 2>&1 | grep -E "^ERROR" || true
rm -f web/*.import
V=$(sha256sum web/index.pck | cut -c1-12)
printf '{"v":"%s"}\n' "$V" > web/version.json
python3 - "$V" <<'PY'
import sys
v = sys.argv[1]
js = open('tools/web_update.js', encoding='utf-8').read().replace("'__BUILD__'", "'" + v + "'")
p = 'web/index.html'
html = open(p, encoding='utf-8').read()
assert '<head>' in html and 'web_update' not in html
html = html.replace('<head>', '<head>\n<script>/* web_update */\n' + js + '</script>', 1)
open(p, 'w', encoding='utf-8').write(html)
PY
echo "網頁版已匯出，版本 $V"
