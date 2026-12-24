import json,math
S='ARBEITSORDNER/film/'
d=json.load(open('ARBEITSORDNER/app/assets/audio/voice/lumo_free/website.json'))
def fnd(x,i):
    if isinstance(x,dict):
        if x.get('id')==i: return x
        for v in x.values():
            r=fnd(v,i)
            if r: return r
c=fnd(d,'web_e9297f2643a25f87')
def e(x): x=max(0,min(1,x)); return x*x*(3-2*x)
def bl(t): return max([max(0,1-abs(t-b)/.09) for b in (.5,2.9,5.2,8.1)])
def fr(clips,t,sp=None,smile=.55):
    m={'smile':smile,'blink':bl(t)*.95,'breathe':.5+.5*math.sin(t*1.9),'earLeft':.25*math.sin(t*1.3),'earRight':.25*math.sin(t*1.3+.8),'tailSwayLeft':max(0,math.sin(t*2.1))*.8,'tailSwayRight':max(0,-math.sin(t*2.1))*.8}
    if sp is not None and 0<=t-sp<c['ms']/1000:
        for w,g in ((-.03,.25),(0,.5),(.03,.25)):
            k=int((t-sp+w)/.02)
            if 0<=k<len(c['visemes']):
                v=c['visemes'][k]; a=(.35+.65*int(c['env'][k])/9)
                if v!='X': m[v]=m.get(v,0)+g*a
        m['smile']=.3
    return {'l':clips,'m':m}
def mix(a,ta,b,tb,w): return [(a,ta,1-w),(b,tb,w)] if 0<w<1 else [(b,tb,1)] if w>=1 else [(a,ta,1)]
I=[]
for i in range(110):
    t=i/25; w=e((t-.25)/.35)*(1-e((t-2.35)/.45)); I.append(fr(mix('tafel_sway',t,'tafel_wave',max(0,t-.3),w),t,.9))
json.dump(I,open(S+'seq_intro.json','w'))
A=[]
for i in range(110):
    t=i/25; w=e((t-.3)/.4)*(1-e((t-2.9)/.5)); A.append(fr(mix('tafel_sway',t+4,'tafel_show',max(0,t-.3),w),t))
json.dump(A,open(S+'seq_show.json','w'))
W=[]
for i in range(130):
    t=i/25; w=e((t-.2)/.35)*(1-e((t-2.2)/.45)); w2=e((t-2.9)/.35)*(1-e((t-4.9)/.45))
    cl=mix('tafel_sway',t+1,'tafel_wave',max(0,t-.2),w) if t<2.8 else mix('tafel_sway',t+1,'tafel_wave',max(0,t-2.9),w2); W.append(fr(cl,t,None,.7))
json.dump(W,open(S+'seq_wave.json','w'))
