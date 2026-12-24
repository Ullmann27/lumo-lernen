"""Tonspur: eigene Musik (synthetisch komponiert), Sprecherin, Lumo-Originalclips, Klangzeichen."""
import numpy as np,soundfile as sf,json,subprocess,glob
S='ARBEITSORDNER/'; R=48000; TL=json.load(open(S+'film/tl.json')); D=TL['dur']; N=int(D*R)
def load(p):
    b=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','1','-ar',str(R),'-'],capture_output=True).stdout; return np.frombuffer(b,'f4').astype(float)
def norm(x,t): 
    a=x[abs(x)>.02]; return x*(10**(t/20)/np.sqrt((a**2).mean())) if len(a) else x
voice=np.zeros(N+R*4); mus=np.zeros((N+R*8,2)); fx=np.zeros((N+R*8,2))
def put(b,x,t,g=1,pan=0):
    i=int(t*R); x=x[:max(0,len(b)-i)]
    if b.ndim==1: b[i:i+len(x)]+=x*g
    else: b[i:i+len(x),0]+=x*g*(1-max(0,pan)); b[i:i+len(x),1]+=x*g*(1+min(0,pan))
for t,k in TL['nar']: x=load(S+f'film/vo/{k}.wav'); put(voice,norm(x,-19),t)
for t,i,mx in TL['lumo']:
    p=(glob.glob(S+f'app/assets/audio/voice/**/{i}.m4a',recursive=True) or [None])[0]
    if p:
        x=norm(load(p),-20)[:int(mx*R)].copy(); x[-2400:]*=np.linspace(1,0,2400); put(voice,x,t)
    else: print('FEHLT',i)
hz=lambda m:440*2**((m-69)/12)
def env(n,a,r): e=np.ones(n); a=int(a*R); r=int(r*R); e[:a]=np.linspace(0,1,a); e[-r:]*=np.linspace(1,0,r)**1.5; return e
def pad(m,d): 
    n=int(d*R); t=np.arange(n)/R; return sum(np.sin(2*np.pi*hz(m)*k*t*(1+c)+c*900)/k**1.7 for k in(1,2,3,4) for c in(-.0012,.0013))*env(n,1.1,1.2)*.12
def pluck(m,d=1.6,b=1.): 
    n=int(d*R); t=np.arange(n)/R; return (np.sin(2*np.pi*hz(m)*t)*np.exp(-3.2*t)+.45*b*np.sin(4*np.pi*hz(m)*t)*np.exp(-5*t)+.16*b*np.sin(2*np.pi*hz(m)*4.01*t)*np.exp(-11*t))*np.minimum(1,t/.004)
def bass(m,d): n=int(d*R); t=np.arange(n)/R; return np.tanh(1.6*np.sin(2*np.pi*hz(m)*t))*env(n,.012,.12)
def kick(): t=np.arange(int(.32*R))/R; return np.sin(2*np.pi*(46*t+34*(1-np.exp(-26*t))/26*2.6))*np.exp(-9*t)
rs=np.random.RandomState(3)
def hat(l=.05): t=np.arange(int(.12*R))/R; x=rs.randn(len(t)); return np.diff(x,prepend=0)*np.exp(-t/l*1.6)
def clap(): t=np.arange(int(.22*R))/R; x=rs.randn(len(t)); return (x-np.convolve(x,np.ones(9)/9,'same'))*np.exp(-t*22)
BPM=96; b=60/BPM; bar=4*b; CH=[(50,(62,66,69,74)),(47,(62,66,71,74)),(43,(62,67,71,74)),(45,(61,64,69,73))]
def sec(t): 
    for a,z,m in TL['mus']:
        if a<=t<z: return m
    return 0
mot=[0,2,1,3,2,1,3,2]
for i in range(int(D/bar)+1):
    t=i*bar; m=sec(t+.01); root,ch=CH[i%4]
    if t>D-3.5: break
    for q,p in zip(ch[:3],(-.4,.4,0)): put(mus,pad(q-12,bar+1),t,.5,p)
    for s in range(8):
        T=t+s*b/2; M=sec(T+.01)
        if M==0 and s%2: continue
        put(mus,pluck(ch[mot[s]]+(12 if M!=3 else 12)),T,[.10,.13,.13,.10][M],.5*(-1)**s)
        if M>=1 and s%2==0 or M==2: put(mus,bass(root-12,b*.46),T,[0,.06,.13,.05][M])
        if M==2:
            put(mus,hat(),T,.05,.3); 
            if s in(0,3,4): put(mus,kick(),T,.42)
            if s in(2,6): put(mus,clap(),T,.10)
            put(mus,pluck(ch[(s*3)%4]+24,.5,1.6),T+b/4,.045,-.4)
        elif M==1:
            if s in(0,4): put(mus,kick(),T,.2)
            if s%2: put(mus,hat(.03),T,.022,.3)
def chime(t,g=.16,ns=(74,78,81,86,90)): 
    for k,q in enumerate(ns): put(fx,pluck(q,2.6,1.4),t+k*.075,g,(-1)**k*.5)
def whoosh(t,g=.10):
    n=int(.75*R); x=rs.randn(n); X=np.fft.rfft(x); f=np.fft.rfftfreq(n,1/R); X*=np.exp(-((np.log(f+1)-6.9)/.75)**2); y=np.fft.irfft(X,n); y/=abs(y).max(); put(fx,y*np.sin(np.linspace(0,np.pi,n))**2,t-.35,g)
def tap(t): n=int(.05*R); q=np.arange(n)/R; put(fx,np.sin(2*np.pi*1150*q)*np.exp(-q*95),t,.10)
for t in TL['chime']: chime(t)
for t in TL['whoosh']: whoosh(t)
for t in TL['tap']: tap(t)
# Audio-Logo
for k,q in enumerate((69,74,78,81)): put(fx,pluck(q,3.2,1.2)+.4*pluck(q+12,3.2),TL['logo']+k*.19,.2)
def verb(x,w=.22):
    n=int(1.8*R); ir=rs.randn(n)*np.exp(-np.arange(n)/R*3.4); ir/=np.sqrt((ir**2).sum()); L=len(x)+n; F=np.fft.rfft(ir,L); return x+w*np.stack([np.fft.irfft(np.fft.rfft(x[:,c],L)*F,L)[:len(x)] for c in(0,1)],1)
mus=verb(mus,.35)[:N]; fx=verb(fx,.3)[:N]; voice=voice[:N]
from scipy.ndimage import uniform_filter1d; e=uniform_filter1d((abs(voice)>.012).astype(float),int(.36*R)); duck=1-.62*np.clip(e*1.7,0,1)
out=mus*.62*duck[:,None]+fx*.8+voice[:,None]
f=np.ones(N); f[:R]=np.linspace(0,1,R); f[-int(1.4*R):]=np.linspace(1,0,int(1.4*R)); out*=f[:,None]; out/=max(1,abs(out).max()/.95)
sf.write(S+'film/mix_raw.wav',out,R); subprocess.run(['ffmpeg','-y','-v','error','-i',S+'film/mix_raw.wav','-af','loudnorm=I=-16:TP=-1.5:LRA=9','-ar','48000',S+'film/mix.wav'])
