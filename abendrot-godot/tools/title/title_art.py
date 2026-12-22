# 標題畫面封面的前處理（主人 2026-12-23：偽裝網上畫著的水珠卡在那裡不會動）。
# 用法（在 abendrot-godot 底下）：python3 tools/title/title_art.py     需要 numpy、scipy、pillow
# 讀原圖 ../abendrot-game/title/abendrot.webp（舊版的封面，不改它）與 assets/title/scene.json 的 drips（對著放大圖手描的水珠串位置），
# 把畫在圖上、停在半空的水珠抹掉，寫出 assets/title/abendrot.webp。遊戲裡在同樣的位置畫真的會掉的水珠（ui/title_scene.gd）。
# 只在每一串水珠那條窄窄的直帶裡找比周圍亮很多的小點，所以不會動到天空裡畫的雨絲。
# 試過整張圖自動分（用顏色分外面與掩體、自動找水珠）：下過雨的沙包表面反射天空也是冷色，遮罩會漏到沙包和望遠鏡上；
# 水珠會把畫的雨絲全算進去。所以外面的範圍與水珠的位置都改成手描（scene.json）。
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..', '..')
SRC = os.path.join(ROOT, '..', 'abendrot-game', 'title', 'abendrot.webp'); OUT = os.path.join(ROOT, 'assets', 'title')
drips = json.load(open(os.path.join(OUT, 'scene.json'), encoding='utf-8'))['drips']
im = Image.open(SRC).convert('RGB'); W, H = im.size
a = np.asarray(im).astype(np.float32)
lum = 0.3 * a[..., 0] + 0.5 * a[..., 1] + 0.2 * a[..., 2]
back = ndi.median_filter(lum, size=(17, 17))
band = np.zeros((H, W), bool)
for x, y, length in drips:
    band[int(y) + 5:int(y + length * 1.5) + 34, max(0, int(x) - 8):int(x) + 9] = True      # 從網尖下面一點開始（不要動到網繩），往下多抓一段
bead = (np.abs(lum - back) > 13.0) & band                        # 亮的反光與暗的水珠本體都算
erase = ndi.binary_dilation(bead, iterations=2) & ndi.binary_dilation(band, iterations=2)
w = (~erase).astype(np.float32)                                  # 用周圍沒被標到的像素補（被標到的不參與平均）
num = ndi.gaussian_filter(a * w[..., None], (5.0, 5.0, 0)); den = ndi.gaussian_filter(w, 5.0)[..., None]
k = ndi.gaussian_filter(erase.astype(np.float32), 0.8)[..., None]
clean = a * (1 - k) + (num / np.maximum(den, 1e-3)) * k
Image.fromarray(np.clip(clean, 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'abendrot.webp'), quality=93, method=6)
print('水珠串 %d 處　抹掉 %d 個像素（整張圖的 %.2f%%）' % (len(drips), int(erase.sum()), 100 * erase.mean()))
