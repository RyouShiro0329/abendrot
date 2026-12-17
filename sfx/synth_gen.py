import numpy as np,subprocess,os
SR=44100;rng=np.random.default_rng(3)
def env(n,a,d):t=np.arange(n)/SR;return (1-np.exp(-t/a))*np.exp(-t/d)
def noise(n):return rng.standard_normal(n)
def lp(x,f):
    a=np.exp(-2*np.pi*f/SR);y=np.zeros_like(x);s=0
    for i,v in enumerate(x):s=a*s+(1-a)*v;y[i]=s
    return y
def hp(x,f):return x-lp(x,f)
def bp(x,f1,f2):return hp(lp(x,f2),f1)
def modal(dur,fr,dec,amps):
    n=int(dur*SR);t=np.arange(n)/SR;y=np.zeros(n)
    for f,d,a in zip(fr,dec,amps):y+=a*np.sin(2*np.pi*f*t+rng.random()*6)*np.exp(-t/d)
    return y
def sat(x,k=2):return np.tanh(k*x)/np.tanh(k)
def save(name,x,gain=.9):
    x=x/np.max(np.abs(x)+1e-9)*gain;w=(x*32767).astype('<i2')
    import wave;f=wave.open(name+'.wav','wb');f.setnchannels(1);f.setsampwidth(2);f.setframerate(SR);f.writeframes(w.tobytes());f.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',name+'.wav','-c:a','libvorbis','-q:a','4',name+'.ogg']);os.remove(name+'.wav')
def pad(x,n):return np.pad(x,(0,max(0,n-len(x))))[:n]
# ---- metal hit: heavy armour struck by a round (clang + crack + low thud)
for i,(base,ring) in enumerate([(310,.35),(190,.55),(520,.22),(140,.8)]):
    fr=base*np.array([1,1.59,2.14,2.65,3.49,4.3,5.8]);dec=ring*np.array([1,.8,.6,.5,.35,.25,.15]);am=[1,.7,.6,.5,.35,.25,.2]
    n=int(1.2*SR);cl=modal(1.2,fr,dec,am)
    crack=bp(noise(n),1500,7000)*env(n,.0005,.018)*2.2
    thud=modal(1.2,[70,105],[.09,.06],[1,.6])*1.4
    save(f'hit_s{i+1}',sat(cl*.6+crack+thud,1.6))
# ---- part break: metal shear + bolts snapping + falling debris
for i in range(3):
    dur=1.8;n=int(dur*SR);t=np.arange(n)/SR
    shear=bp(noise(n),600+i*300,3500)*np.exp(-t/.25)*(1+.8*np.sin(2*np.pi*(18+i*7)*t))
    groan=modal(dur,[90+i*25,143+i*30,211],[.4,.3,.2],[1,.6,.4])*np.exp(-t/.5)
    snaps=np.zeros(n)
    for k in range(5+i*2):
        s=int(rng.uniform(0,.35)*SR);m=int(.05*SR);snaps[s:s+m]+=bp(noise(m),2000,9000)*env(m,.0003,.008)*rng.uniform(.6,1.4)
    debris=np.zeros(n)
    for k in range(8):
        s=int(rng.uniform(.3,1.5)*SR);m=int(.25*SR);f=rng.uniform(600,2200);debris[s:s+m]+=pad(modal(.25,[f,f*1.7,f*2.6],[.06,.04,.03],[1,.5,.3]),m)*rng.uniform(.2,.5)
    boom=modal(dur,[48,62],[.18,.12],[1,.7])*1.2
    save(f'brk_s{i+1}',sat(shear*.9+groan+snaps*1.6+debris+boom,1.8))
# ---- machine gun: burst of heavy rounds (each = sharp crack + body + low punch), slight variation
for i,(rpm,cnt,body) in enumerate([(900,6,180),(1200,8,240),(650,5,140),(2400,12,300)]):
    gap=60/rpm;dur=gap*cnt+.5;n=int(dur*SR);y=np.zeros(n)
    for k in range(cnt):
        s=max(0,int((k*gap+rng.uniform(-.004,.004))*SR));m=int(.4*SR)
        crack=hp(noise(m),1800)*env(m,.0002,.006)*1.6
        bod=bp(noise(m),body,body*6)*env(m,.0008,.035)*1.4
        pun=modal(.4,[body*.45,body*.3],[.05,.08],[1,.8])*1.3
        tail=lp(noise(m),900)*env(m,.003,.12)*.35
        y[s:s+m]+=pad((crack+bod+pun+tail)*rng.uniform(.85,1.1),min(m,n-s))
    save(f'mg_s{i+1}',sat(y,2.2))
print(sorted(os.listdir('.')))
