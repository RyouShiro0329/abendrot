"""把整段語音切成一句一句、加無線電質感、照時間表疊進開場的錄影，做成工作台試聽用的整段聲音（遊戲本身沒有動到）。
用法：voice_mix.py 錄影.avi 開場在錄影第幾秒開始（1.3） 語音資料夾（cand/voice） a|b 輸出.wav 比背景大幾分貝（4.5）
cand/voice/plan.json 的 lines＝[第幾秒, 語音檔, 從第幾秒, 到第幾秒, 加快幾倍, 0 遠方電台｜1 船上對講機]。需要 numpy、scipy、soundfile、ffmpeg"""
import sys, json, subprocess, numpy as np, soundfile as sf, tempfile, os
avi,t0,folder,plan,out,gain=sys.argv[1],float(sys.argv[2]),sys.argv[3],json.load(open(f"{sys.argv[3]}/plan.json"))[sys.argv[4]],sys.argv[5],float(sys.argv[6])
def ff(*a): subprocess.run(["ffmpeg","-v","error","-y",*a],check=True)
tmp=tempfile.mkdtemp(); ff("-i",avi,"-vn","-ar","48000","-ac","2",f"{tmp}/base.wav"); base,_=sf.read(f"{tmp}/base.wav",dtype="float32"); dry=base.copy()
from scipy.signal import butter,sosfilt
B=butter(4,[500,3000],"band",fs=48000,output="sos"); rms=lambda x: float(np.sqrt((sosfilt(B,x)**2).mean()))
rng=np.random.default_rng(1); report=[]
for i,(at,src,a,b,tempo,near) in enumerate(plan["lines"]):
    # near＝0 遠方電台（窄、雜訊多）、1 船上對講機（寬一點、乾淨一點）
    hp,lp,ns=(330,3600,0.022) if not near else (230,5000,0.012)
    f=f"highpass=f={hp}:p=2,highpass=f={hp}:p=2,lowpass=f={lp}:p=2,lowpass=f={lp}:p=2,acompressor=threshold=-26dB:ratio=6:attack=3:release=80:makeup=8dB,volume=4dB,treble=g=4:f=2500,asoftclip=type=tanh:threshold=0.7,lowpass=f={lp+500}"
    ff("-ss",str(a),"-t",str(b-a),"-i",f"{folder}/{src}.ogg","-af",f"silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=-1:stop_threshold=-42dB:stop_duration=0.14,areverse,silenceremove=start_periods=1:start_threshold=-42dB,areverse,atempo={tempo},aresample=48000,{f}","-ac","1",f"{tmp}/l{i}.wav")
    v,_=sf.read(f"{tmp}/l{i}.wav",dtype="float32"); v=v/np.sqrt((v[abs(v)>0.02]**2).mean())*0.16
    pad=int(.09*48000); n=len(v)+2*pad
    noise=rng.standard_normal(n).astype(np.float32); sf.write(f"{tmp}/n.wav",noise*0.2,48000); ff("-i",f"{tmp}/n.wav","-af",f"highpass=f={hp},lowpass=f={lp}",f"{tmp}/n2.wav")
    ns_,_=sf.read(f"{tmp}/n2.wav",dtype="float32"); w=ns_[:n]/ns_.std()*ns
    e=np.ones(n,np.float32); r=int(.006*48000); e[:r]=np.linspace(0,1,r); e[-r:]=np.linspace(1,0,r); w*=e
    c=int(.02*48000); w[-c:]*=3.0                              # 放開通話鍵的那一下「沙」
    w[pad:pad+len(v)]+=v
    s=int((t0+at)*48000)-pad; bg=rms(dry[s:s+n].mean(1)); g=float(np.clip(bg*10**(gain/20)/rms(w),0.7,2.1)); base[s:s+n]+=(w*g)[:,None]
    report.append((round(at,2),round(at+len(v)/48000,2),src,"x%.2f"%g,"背景 %.3f"%bg))
print(report); print("最大 %.2f，超過 1 的取樣 %.3f%%"%(abs(base).max(),(abs(base)>1).mean()*100)); sf.write(out,np.where(abs(base)>.85,np.sign(base)*(.85+.15*np.tanh((abs(base)-.85)/.15)),base),48000,subtype="PCM_16")
