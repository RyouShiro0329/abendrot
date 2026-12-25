#!/usr/bin/env python3
"""從標題畫面的封面圖（assets/title/abendrot.webp）裁出 Android App 圖示，放到 assets/icon/。

主人 2026-12-25：App 圖示直接用遊戲封面照片。封面換了就重跑一次：python3 abendrot-godot/tools/bake_icon.py（需要 Pillow）

Android 的自適應圖示是 432×432，但桌面只露出中央 288×288（再套圓形或圓角遮罩），外圍是按住、滑動時才會露出一點的餘量。
所以 VISIBLE 是「看得到的範圍」，實際裁切寬度是它的 1.5 倍；超出封面邊緣的餘量用鏡射補滿。
圖示會編進 APK 外殼，資料包更新換不掉；改了圖示，scripts/boot/boot.gd 的 SHELL 要加一（docs/HANDOFF.md D-011）。
"""
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
VISIBLE = (1474, 535, 600)      # 中心 x、中心 y、邊長（封面 1774×887 的像素）：煤油燈、教堂廢墟、村莊火光都在圓形遮罩內
BACKDROP = (18, 20, 22)         # 背景層。前景是滿版不透明的照片，平常看不到


def extend(im: Image.Image, pad: int) -> Image.Image:
    """四邊各用鏡射補 pad 像素"""
    w, h = im.size
    out = Image.new("RGB", (w + 2 * pad, h + 2 * pad))
    for ix, x in ((-1, pad - w), (0, pad), (1, pad + w)):
        for iy, y in ((-1, pad - h), (0, pad), (1, pad + h)):
            t = ImageOps.mirror(im) if ix else im
            out.paste(ImageOps.flip(t) if iy else t, (x, y))
    return out


def main() -> None:
    cover = Image.open(ROOT / "assets/title/abendrot.webp").convert("RGB")
    cx, cy, side = VISIBLE
    pad = side
    big = extend(cover, pad)

    def crop(size: int, out: int) -> Image.Image:
        x, y = cx + pad - size // 2, cy + pad - size // 2
        return big.crop((x, y, x + size, y + size)).resize((out, out), Image.LANCZOS)

    dst = ROOT / "assets/icon"
    crop(side, 192).save(dst / "icon_192.png")
    crop(side * 3 // 2, 432).save(dst / "icon_foreground_432.png")
    Image.new("RGB", (432, 432), BACKDROP).save(dst / "icon_background_432.png")


if __name__ == "__main__":
    main()
