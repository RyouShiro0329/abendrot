import subprocess,base64,re,sys,os
from fontTools import subset
from fontTools.ttLib import TTFont
F='node_modules/@fontsource/fusion-pixel-12px-proportional-tc/files/fusion-pixel-12px-proportional-tc-latin-400-normal.woff2'
t=open('tpl.html').read();txt=set(t+open('game.js').read()+open('prog.js').read()+open('models.js').read()+open('emplace.js').read()+open('mp.js').read())
with open('../更新說明.txt',encoding='utf-8') as notes:
 version=re.search(r'v[0-9]+(?:\.[0-9]+)+',notes.readline()).group()
t=t.replace('__VERSION__',version)
f=TTFont(F);cm=f.getBestCmap();print('missing',[c for c in txt if ord(c) not in cm and ord(c)>127])
o=subset.Options();o.flavor='woff2';o.layout_features=[];s=subset.Subsetter(o);s.populate(unicodes=[ord(c) for c in txt]);s.subset(f);f.flavor='woff2';f.save('px.woff2')
for key,asset in [("__STORM__","title/storm.ogg"),("__COVER__","title/abendrot.webp"),("__TITLE_FONT__","title/title.woff2")]:
 t=t.replace(key,base64.b64encode(open(asset,"rb").read()).decode())
b=base64.b64encode(open('px.woff2','rb').read()).decode()
for dev in('true','false'):
 subprocess.run(['npx','esbuild','game.js','--bundle','--minify','--format=iife',f'--define:DEV={dev}','--outfile=o.js','--log-level=warning'],check=True)
 h=t.replace('__FONT__',b).replace('__JS__',open('o.js').read().replace('</script','<\\/script'))
 open('dev.html' if dev=='true' else 'index.html','w').write(h)
print(len(h))
# 模型檢視頁（樣品）
vt=open('vtpl.html').read()
from fontTools.ttLib import TTFont as TF
f=TF(F);o2=subset.Options();o2.flavor='woff2';o2.layout_features=[];s2=subset.Subsetter(o2);s2.populate(unicodes=[ord(c) for c in set(vt+open('viewer.js').read()+open('vmodels.js').read())]);s2.subset(f);f.flavor='woff2';f.save('/tmp/vpx.woff2')
subprocess.run(['npx','esbuild','viewer.js','--bundle','--minify','--format=iife','--outfile=/tmp/v.js','--log-level=warning'],check=True)
open('viewer.html','w').write(vt.replace('__FONT__',base64.b64encode(open('/tmp/vpx.woff2','rb').read()).decode()).replace('__JS__',open('/tmp/v.js').read().replace('</script','<\\/script')))
print('viewer',os.path.getsize('viewer.html'))
