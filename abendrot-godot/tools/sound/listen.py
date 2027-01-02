#!/usr/bin/env python3
"""讓遊戲實際把聲音播出來、錄下來，再量給聽不到聲音的 AI 看。只量，不改任何檔案。
先跑一次 tools/sound/setup.sh，再用它裝好的 Python 執行（在 abendrot-godot/ 底下）：

  P=~/.cache/lunexia/earshot/bin/python
  $P tools/sound/listen.py 輸出資料夾                     # 每種事件一段：音量、手機喇叭聽到的音量，約 1 分半
  $P tools/sound/listen.py 輸出資料夾 --say               # 再加上「聽起來像什麼」，多約 40 秒
  $P tools/sound/listen.py 輸出資料夾 --battle "--at=-290,40"   # 錄 15 秒真正的戰鬥，看音量起伏與爆音，約 1 分半

音量是 LUFS（越接近 0 越大聲，差 10 大約是大聲一倍），取最大聲的 0.4 秒。
手機喇叭是估計值：把 350 Hz 以下濾掉。爆音＝超過上限被削平的波形。"""
import json, os, subprocess, sys
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[2]
SR = 48000
PARTS = 3                            # 分三份同時錄
# ITU-R BS.1770 的耳朵加權（48 kHz）
K = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, 0.73248077421585],
              [1.0, -2.0, 1.0, 1, -1.99004745483398, 0.99007225036621]])
PHONE = butter(4, 350, "highpass", fs=SR, output="sos")


def energy(x):
    return (sosfilt(K, x, axis=0) ** 2).sum(1)


def lufs(p):
    return -0.691 + 10 * np.log10(max(float(p), 1e-12))


def loud(x, win=0.4):
    n = int(win * SR)
    e = np.cumsum(np.pad(energy(x), (1, n)))
    return lufs((e[n:] - e[:-n]).max() / n)


def clipped(x):
    return (np.abs(x) >= 0.9995).any(1)


def record(avi, args, user, quit_after=0):
    """開遊戲錄影，傳回還在跑的程式"""
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", "godot", "--path", str(ROOT), "--rendering-driver", "opengl3",
           "--write-movie", str(avi), "--fixed-fps", "30", *(["--quit-after", str(quit_after)] if quit_after else []), *args, "--", *user]
    env = dict(os.environ, XDG_DATA_HOME=str(avi.with_suffix("")))      # 各用各的存檔，不會互相干擾
    return subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=open(avi.with_suffix(".log"), "w"), stderr=subprocess.STDOUT, env=env)


def wave(avi):
    out = avi.with_suffix(".wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(avi), "-vn", "-ar", str(SR), str(out)], check=True)
    avi.unlink()                     # 影片很大，只留聲音
    return sf.read(out, always_2d=True)[0]


def events(out, say):
    runs = [record(out / f"part{i}.avi", ["-s", str(ROOT / "tools/sound/events.gd")], [str(out / f"part{i}.json"), str(i), str(PARTS), "--vol=1"]) for i in range(PARTS)]
    for i, p in enumerate(runs):
        if p.wait(300) or not (out / f"part{i}.json").exists():
            sys.exit(f"錄音失敗，看 {out}/part{i}.log")
    rows = {}
    for i in range(PARTS):
        x = wave(out / f"part{i}.avi")
        for name, (a, n) in json.loads((out / f"part{i}.json").read_text()).items():
            y = x[int(a / 30 * SR):int((a + n) / 30 * SR)]
            f = out / (name.replace(" ", "_").replace("#", "_") + ".wav")
            sf.write(f, y, SR)
            rows.setdefault(name.split("#")[0], []).append((loud(sosfilt(PHONE, y, axis=0)), loud(y), clipped(y).mean() * 100, f))
    if say:
        from earshot import api
    print("手機喇叭   耳機  爆音%  事件")
    for name, v in sorted(rows.items(), key=lambda kv: -np.mean([r[0] for r in kv[1]])):
        like = ""
        if say:
            s = api.describe(str(v[0][3]))["summary"]
            like = "　" + s[s.find("Sounds most like") + 18:].split("[")[0].strip()[:90]
        print(f"{np.mean([r[0] for r in v]):7.1f} {np.mean([r[1] for r in v]):7.1f} {max(r[2] for r in v):6.2f}  {name}{like}")


def battle(out, args, sec=15):
    p = record(out / "battle.avi", [], ["--norotate", "--battle", "--nocine", "--grace=0", "--vol=1", *args.split()], sec * 30)
    if p.wait(400):
        sys.exit(f"錄音失敗，看 {out}/battle.log")
    x = wave(out / "battle.avi")
    n = len(x) // SR
    y = sosfilt(PHONE, x, axis=0)
    c = clipped(x)
    each = lambda z: " ".join(f"{lufs(energy(z)[i * SR:(i + 1) * SR].mean()):.0f}" for i in range(n))
    print(f"{n} 秒，爆音的波形占 {c.mean() * 100:.2f}%，有爆音的秒數 {sum(c[i * SR:(i + 1) * SR].any() for i in range(n))}")
    print("每秒音量　耳機", each(x))
    print("每秒音量　手機", each(y))


def main():
    a = sys.argv[1:]
    if not a or a[0].startswith("-"):
        sys.exit(__doc__)
    out = Path(a[0]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    if "--battle" in a:
        battle(out, a[a.index("--battle") + 1])
    else:
        events(out, "--say" in a)


if __name__ == "__main__":
    main()
