#!/bin/bash
# 安裝 Earshot（https://github.com/Leonxlnx/earshot ，MIT）：讓聽不到聲音的 AI 量音量、比對、描述音效，也能產生音效。
# 雲端環境重開就要再跑一次，約一分鐘。只裝在 ~/.cache，不動專案；下載約 1.5 GB，占用約 2.6 GB。
# 用法：sh tools/sound/setup.sh，之後的指令看 tools/sound/README.md。和露涅希亞倉庫（lunexia）的 tools/sfx/setup.sh 裝在同一個位置，裝過一次兩邊都能用。
set -e
REV=613c86743cc912c1dbbbf7a8c54ac472184b5b05      # 2026-12-19 的 1.0.0，2026-12-25 看過原始碼。要換新版先看過差異
V=$HOME/.cache/lunexia/earshot
command -v ffmpeg >/dev/null || { echo "缺 ffmpeg"; exit 1; }
if [ "$(cat "$V/rev" 2>/dev/null)" != "$REV" ]; then
  command -v uv >/dev/null || python3 -m pip install -q uv
  uv venv -q --clear "$V"
  uv pip install -q --python "$V/bin/python" torch --index-url https://download.pytorch.org/whl/cpu      # 只要 CPU 版，預設的會多抓好幾 GB
  uv pip install -q --python "$V/bin/python" "earshot[listen] @ git+https://github.com/Leonxlnx/earshot@$REV"
fi
OUT=$("$V/bin/earshot" doctor --fetch 2>&1) && grep -q '^problems: \[\]' <<< "$OUT" || { tail -5 <<< "$OUT"; echo "聽音模型沒有下載好，再跑一次看看"; exit 1; }
echo "$REV" > "$V/rev"
echo "裝好了：$V/bin/earshot"
