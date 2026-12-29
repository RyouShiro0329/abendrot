#!/usr/bin/env python3
"""把這一版寫進三份紀錄：根目錄「更新說明.txt」最上面、docs/VERSIONS.md 表格最上面、docs/HANDOFF.md 的版本那一行。
用法（倉庫根目錄）：python3 tools/release/notes.py 說明檔 "VERSIONS 那一格的一句話"
說明檔只寫「一、…」「二、…」這些條目，標題與日期自動補上。版本號＝100＋「Android APK」打包次數＋1，自動查出來。"""
import datetime, re, subprocess, sys

if len(sys.argv) != 3:
    sys.exit(__doc__)
items, line = open(sys.argv[1], encoding='utf-8').read().strip(), sys.argv[2].strip()
last = subprocess.run(['gh', 'api', 'repos/RyouShiro0329/abendrot/actions/workflows/android-apk.yml/runs?per_page=1', '--jq', '.workflow_runs[0].run_number'], capture_output=True, text=True, check=True).stdout
ver = 'v0.%d.0' % (100 + int(last) + 1)
day = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=8)).strftime('%Y-%m-%d')

def put(path, change):
    text = open(path, encoding='utf-8').read()
    new = change(text)
    assert new != text, path + ' 沒有改到'
    open(path, 'w', encoding='utf-8').write(new)

assert ver not in open('更新說明.txt', encoding='utf-8').read(), ver + ' 已經寫過了'
put('更新說明.txt', lambda t: '往日餘暉 %s（Godot 版）\n時間：%s（Asia/Taipei）\n%s\n\n%s' % (ver, day, items, t))
put('docs/VERSIONS.md', lambda t: re.sub(r'^\| v0\.', '| %s | %s | 見 main | %s |\n| v0.' % (ver, day, line.replace('\\', '\\\\')), t, count=1, flags=re.M))
put('docs/HANDOFF.md', lambda t: re.sub(r'^- 版本：v[\d.]+（Godot 版，[\d-]+）', '- 版本：%s（Godot 版，%s）' % (ver, day), t, count=1, flags=re.M))
print('寫好', ver, day)
