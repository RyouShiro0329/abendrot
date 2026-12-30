# 列出組好的頁面和線上不同的檔案。用法：python3 -I changed.py 網頁資料夾 線上那一份的資料夾（或 list_files 結果存成的 .json）
import json,hashlib,pathlib,sys
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
def scan(d): return {str(f.relative_to(d)):(f.stat().st_size,sha(f)) for f in sorted(d.rglob('*')) if f.is_file()}
page=scan(pathlib.Path(sys.argv[1])); o=pathlib.Path(sys.argv[2])
live=scan(o) if o.is_dir() else {f['path']:(f['size'],f['sha256']) for f in json.loads(o.read_text())['files']}
for k,(n,h) in page.items():
    if k not in live: print('新增',k,n)
    elif live[k][1]!=h: print('更新',k,live[k][0],'→',n)
print('線上有、這裡沒有：',sorted(set(live)-set(page)))
