# 聽音工具

聽不到聲音的 AI 靠這裡的工具量遊戲音效、找錄音。好不好聽由主人決定。

| 檔案 | 用途 |
|---|---|
| `setup.sh` | 安裝 Earshot（MIT）。雲端環境重開後要再跑一次，下載約 1.5 GB，不動專案 |
| `listen.py` | 開遊戲把聲音錄下來，量音量、手機喇叭聽到的音量、爆音，用法見檔頭 |
| `events.gd` | `listen.py` 用的：把每種事件照戰場上的音量、音高、距離播一遍 |
| `mix_engines.py` | 從 CC0 錄音剪出引擎聲（`assets/sfx/` 的 heli、prop、diesel、roll、chuff），要換錄音或調大小改這裡再跑一次 |
| `mix_effects.py` | 從 CC0 錄音剪出座機機砲、敵機俯衝、空投箱落地、小號、維修、登陸艇、爆破等音效，建築倒塌磨動的循環（grind，從 pd_6 剪）；`olds()` 把舊版錄音開頭的空白剪掉。檔頭列出每段的用途。煙幕彈、換彈種在 `workbench/tools/cut_metal.py` |
| `mix_naval.py` | 從 CC0 錄音剪出搶灘過場的戰艦主砲（近、遠）、砲彈飛過頭上、近失彈後的耳鳴；`--cand` 另外輸出工作台的候選 |
| `mix_impact.py` | 從 CC0 錄音剪出戰艦砲彈落地的爆炸（四段）；`--cand` 另外輸出工作台的候選 |
| `landing_music.py`、`landing_score.py` | 搶灘開場的配樂：前者剪接、調響度、對上畫面的時間；後者是自己作曲的兩首（樂譜與演奏） |
| `mix_kept.py` | 主人指定用的 8 個合成音：敵方 MG 42、跳彈、登陸艇擱淺、投入天賦、空襲來襲、火箭齊射來襲（舊版原本的）、完成一項目標（叮咚）、補給箱到了（對講機開機聲） |
| `cutter.py` | 上面幾支共用的剪輯工具：下載錄音、濾波、淡入淡出、接成循環、調音量 |
| `openverse.py` | 到 Openverse 找 CC0 與公有領域的錄音，不用安裝。一天只能搜 10 次，常被同一個網路位址的其他人用完 |

單一音檔可以直接問 Earshot，描述用英文寫：

```
E=~/.cache/lunexia/earshot/bin
$E/earshot describe assets/sfx/rf_0.ogg                      # 聽起來像什麼
$E/earshot match assets/sfx/hit_0.ogg "a shell hitting steel"  # 像不像這個描述
$E/earshot ab 舊.ogg 新.ogg                                  # 兩個聲音差在哪裡
```

- 可以相信：音量、時間長短、「是不是這一類聲音」。只能參考：混在一起的聲音裡各是什麼、0.5 秒以下短音的分類。不能判斷：好不好聽、合不合氣氛、授權。
- 跟著動作響的聲音，主要的那一聲要在開頭 30 毫秒內（剪輯用 `cutter.py` 的 `prompt()`，把關是 `tests/sync.gd`）；開頭留空白，聽起來就是「動作做完了聲音才來」。
- 看音量要看「手機喇叭」那一欄，主人用手機玩；引擎這類低音在耳機聽得到、手機上會消失。那一欄是濾掉 350 Hz 以下的估計值，不是實機量的。
- `earshot llm` 會把聲音上傳給 Google，不使用。`earshot make` 是合成音，除了主人指定的 8 個，遊戲不用合成音（`docs/DESIGN.md`「音效」）。
- 錄音要進遊戲之前，到來源頁面再確認一次授權。
