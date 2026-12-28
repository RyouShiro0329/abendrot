#!/usr/bin/env python3
"""到 Openverse（https://openverse.org）找可以商用、不用標註的錄音。只列 CC0 與公有領域，不用安裝任何東西。

  tools/sound/openverse.py "wolf howl"                 # 搜尋，用英文關鍵字；--sec 5 只列 5 秒以內的
  tools/sound/openverse.py --get <編號> 存檔位置.mp3    # 下載，並印出要加進 CREDITS.txt 的那一行

沒有申請金鑰，一天只能搜 10 次，而且和同一個對外位址的其他人共用，所以有時候第一次就會被擋。下載不受這個限制。"""
import argparse, json, sys
import urllib.error, urllib.parse, urllib.request
from pathlib import Path

API = "https://api.openverse.org/v1/"
FREE = {"cc0", "pdm"}


def call(url):
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible)"}), timeout=60) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        why = e.read().decode(errors="replace")[:300]
        sys.exit("搜尋次數用完了，要等一段時間（秒數在後面）：" + why if e.code == 429 else f"Openverse 回報 {e.code}：{why}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("words", nargs="+", help="關鍵字；加 --get 時是編號與存檔位置")
    ap.add_argument("--get", action="store_true")
    ap.add_argument("--sec", type=float, default=0, help="最長幾秒")
    a = ap.parse_args()
    if a.get:
        if len(a.words) != 2:
            ap.error("--get 後面要接編號與存檔位置")
        r = json.loads(call(f"{API}audio/{urllib.parse.quote(a.words[0], safe='')}/"))
        if r["license"] not in FREE:
            sys.exit(f"授權是 {r['license']}，不是 CC0 或公有領域，不下載")
        Path(a.words[1]).write_bytes(call(r["url"]))
        print(f"- [{r['title']}]({r['foreign_landing_url']})，{r['creator']}")
        return
    q = urllib.parse.urlencode({"q": " ".join(a.words), "license": ",".join(sorted(FREE)), "page_size": 20})
    d = json.loads(call(f"{API}audio/?{q}"))
    print(f"共 {d['result_count']} 筆，列出前 {len(d['results'])} 筆裡符合的")
    for r in d["results"]:
        sec = (r["duration"] or 0) / 1000
        if not a.sec or 0 < sec <= a.sec:
            print(f"{r['id']}  {r['license']:4s} {sec:6.1f} 秒  {r['title']}  {r['foreign_landing_url']}")


if __name__ == "__main__":
    main()
