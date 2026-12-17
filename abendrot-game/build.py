import subprocess,base64,re,sys
from fontTools import subset
from fontTools.ttLib import TTFont
F='node_modules/@fontsource/fusion-pixel-12px-proportional-tc/files/fusion-pixel-12px-proportional-tc-latin-400-normal.woff2'
t=open('tpl.html').read();txt=set(t+open('game.js').read()+open('models.js').read())
f=TTFont(F);cm=f.getBestCmap();print('missing',[c for c in txt if ord(c) not in cm and ord(c)>127])
o=subset.Options();o.flavor='woff2';o.layout_features=[];s=subset.Subsetter(o);s.populate(unicodes=[ord(c) for c in txt]);s.subset(f);f.flavor='woff2';f.save('px.woff2')
b=base64.b64encode(open('px.woff2','rb').read()).decode()
for dev in('true','false'):
 subprocess.run(['npx','esbuild','game.js','--bundle','--minify','--format=iife',f'--define:DEV={dev}','--outfile=o.js','--log-level=warning'],check=True)
 h=t.replace('__FONT__',b).replace('__JS__',open('o.js').read().replace('</script','<\\/script'))
 open('dev.html' if dev=='true' else 'index.html','w').write(h)
print(len(h))
