import sys
from PIL import Image
bg=Image.open('/tmp/mk/clean.png').convert('RGBA')
for id in sys.argv[1:]:
    l=Image.open(f'/tmp/mk/l_{id}.png').convert('RGBA')
    # harden alpha to keep pixel look
    a=l.split()[3].point(lambda v:0 if v<40 else v)
    l.putalpha(a)
    l=l.resize((1280,576),Image.NEAREST)
    o=bg.copy();o.alpha_composite(l);o=o.convert('RGB');o.save(f'/tmp/mk/full_{id}.png')
    o.crop((840,280,1280,576)).save(f'/tmp/mk/crop_{id}.png')
