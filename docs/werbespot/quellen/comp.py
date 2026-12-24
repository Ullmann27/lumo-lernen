"""Schnitt/Compositing. comp.py <h|v> <skala> <teil> <teile> [t]"""
import cv2,numpy as np,json,sys,glob,subprocess,os
from PIL import Image,ImageDraw,ImageFont
S='ARBEITSORDNER/'; F=S+'film/'; A=S+'app/assets/'; FPS=25; cv2.setNumThreads(1)
V=sys.argv[1]=='v'; K=float(sys.argv[2]); W,H=(int(1080*K),int(1920*K)) if V else (int(1920*K),int(1080*K)); TL=json.load(open(F+'tl.json'))
def e(x): x=min(1,max(0,x)); return x*x*(3-2*x)
def lin(a,b,u): return [p+(q-p)*u for p,q in zip(a,b)]
plate=cv2.imread(F+'plate/desk.png').astype('f4')/255; ph,pw=plate.shape[:2]; PJ=json.load(open(F+'plate/plate.json'))
FN={'b':A+'fonts/Nunito-ExtraBold.ttf','k':A+'fonts/Nunito-Black.ttf','r':A+'fonts/Nunito-Bold.ttf'}
CA={}
def text(s,size,col=(255,255,255),f='k',glow=None,sp=1.18,al='center'):
    key=(s,size,col,f,glow,al)
    if key in CA: return CA[key]
    ft=ImageFont.truetype(FN[f],int(size*K)); im=Image.new('RGBA',(10,10)); d=ImageDraw.Draw(im); L=s.split('\n'); w=max(d.textlength(l,font=ft) for l in L); p=int(size*K*.9); h=int(size*K*sp*len(L))
    im=Image.new('RGBA',(int(w)+2*p,h+2*p),(0,0,0,0)); d=ImageDraw.Draw(im)
    for i,l in enumerate(L): x=p if al=='left' else p+(w-d.textlength(l,font=ft))/2; d.text((x,p+i*size*K*sp),l,font=ft,fill=(*col,255))
    a=np.asarray(im).astype('f4')/255; m=a[...,3:]; g=cv2.GaussianBlur(m,(0,0),size*K*.16)[...,None]; c=np.array(glow or (0,0,0),'f4')/255; k=(.9 if glow else .65); ga=np.clip(g*k*1.4,0,1)
    al_=m+ga*(1-m); rgb=(a[...,:3]*m+c*ga*(1-m))/np.maximum(al_,1e-4); o=np.concatenate([rgb[...,::-1],al_],2); CA[key]=o; return o
def over(fr,im,cx,cy,a=1,s=1):
    if a<=0: return
    if s!=1: im=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC)
    h,w=im.shape[:2]; x=int(cx-w/2); y=int(cy-h/2); x0,y0,x1,y1=max(0,x),max(0,y),min(W,x+w),min(H,y+h)
    if x1<=x0 or y1<=y0: return
    q=im[y0-y:y1-y,x0-x:x1-x]; m=np.clip(q[...,3:]*a,0,1); fr[y0:y1,x0:x1]=fr[y0:y1,x0:x1]*(1-m)+q[...,:3]*m
class Vid:
    C={}
    def __init__(s,p): s.c=cv2.VideoCapture(p); s.i=-1; s.f=None; s.n=int(s.c.get(7))
    def at(s,i):
        i=max(0,min(s.n-1,int(i)))
        if i<s.i or i>s.i+60: s.c.set(1,i); s.i=i-1
        while s.i<i:
            ok,f=s.c.read(); s.i+=1
            if ok: s.f=f
        return s.f
def vid(n): 
    if n not in Vid.C: Vid.C[n]=Vid(F+'rec/%s.mp4'%n)
    return Vid.C[n]
_t={}
def taps(n):
    if n not in _t:
        try:_t[n]=json.load(open(F+'rec/ton_%s.json'%n))['taps']
        except Exception:_t[n]=[]
    return _t[n]
def app(n,t):
    i=int(t*FPS); f=vid(n).at(i).copy(); s=f.shape[1]/960
    for q in taps(n):
        d=i-q['frame']
        if -3<=d<14:
            o=f.copy(); r=int((16+max(0,d)*2.6)*s); c=(int(q['x']*s),int(q['y']*s)); cv2.circle(o,c,int(15*s),(255,255,255),-1,cv2.LINE_AA); a=.55*(1-max(0,d)/14); f=cv2.addWeighted(o,a,f,1-a,0); cv2.circle(f,c,r,(120,214,255),max(1,int(3*s*(1-max(0,d)/14))),cv2.LINE_AA)
    return f
def crop(im,cx,cy,w,hh=None):
    """Ausschnitt um (cx,cy), Breite w in Bildanteilen, füllt W×H"""
    h0,w0=im.shape[:2]; cw=w*w0; ch=cw*H/W; x=min(max(cx*w0-cw/2,0),w0-cw); y=min(max(cy*h0-ch/2,0),h0-ch); s=W/cw; return cv2.warpAffine(im,np.float32([[s,0,-x*s],[0,s,-y*s]]),(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE),(s*w0,x/w0,y/h0,s*h0)
bg_=None
def bgblur():
    global bg_
    if bg_ is None: q=cv2.GaussianBlur(cv2.resize(plate,(640,360)),(0,0),11)*np.array([1.05,.85,.8],'f4')*.62; bg_=q
    return bg_
def seq(n,i):
    L=sorted(glob.glob(F+'seq/%s/*.png'%n)); m=len(L); q=(i-m)%46; i=i if i<m else m-1-(q if q<23 else 46-q); im=cv2.imread(L[max(0,min(m-1,i))],-1).astype('f4')/(65535 if cv2.imread(L[0],-1).dtype=='uint16' else 255); return im
def logo():
    if 'logo' not in CA:
        im=cv2.imread(A+'lumo_design/logo/logo_lumo.png',-1).astype('f4')/255; ys,xs=np.where(im[...,3]>.05); CA['logo']=im[ys.min():ys.max()+1,xs.min():xs.max()+1]
    return CA['logo']
def light(fr,x,y,r,a,col=(.35,.75,1.0)):
    if a<=0: return
    X,Y=np.meshgrid(np.arange(0,W,4),np.arange(0,H,4)); g=np.exp(-((X-x)**2+(Y-y)**2)/(2*(r)**2)).astype('f4')*a; g=cv2.resize(g,(W,H))[...,None]; fr+=g*np.array(col,'f4')*(1-fr*.6)
rs=np.random.RandomState(8); DU=rs.rand(46,5)
def dust(fr,t,x,y,sp,a):
    for p in DU:
        u=(p[0]+t*.12*(.5+p[1]))%1; X=int(x+(p[2]-.5)*sp*2+20*K*np.sin(t+p[3]*9)); Y=int(y+(.5-u)*sp*1.6); al=a*np.sin(np.pi*u)*(.3+.7*p[4]); r=max(1,int((1+2.2*p[3])*K))
        if 8<X<W-8 and 8<Y<H-8: q=fr[Y-r*3:Y+r*3+1,X-r*3:X+r*3+1]; yy,xx=np.mgrid[-r*3:r*3+1,-r*3:r*3+1]; q+=(np.exp(-(xx**2+yy**2)/(1.3*r*r))*al)[:q.shape[0],:q.shape[1],None]*np.array([.45,.8,1],'f4')
def desk(p,u,t):
    """Schreibtisch: Kulisse, echte App-Ansicht im Bildschirm, LUMO"""
    base=plate*np.array(p.get('tint',[1,1,1]),'f4'); sc=app(p['scr'],p.get('st',0)+t) if p.get('live') else vid(p['scr']).at(int(p.get('st',0)*FPS))
    q=np.float32([[a*pw,b*ph] for a,b in PJ['screen']]); h0,w0=sc.shape[:2]; M=cv2.getPerspectiveTransform(np.float32([[0,0],[w0,0],[w0,h0],[0,h0]]),q)
    s2=cv2.warpPerspective(sc,M,(pw,ph),flags=cv2.INTER_AREA).astype('f4')/255; m=np.zeros((ph,pw),'f4'); cv2.fillConvexPoly(m,q.astype('i4'),1,cv2.LINE_AA); base=base*(1-m[...,None])+s2*m[...,None]*.95; base+=cv2.resize(cv2.GaussianBlur(cv2.resize(s2,(320,180)),(0,0),9),(pw,ph))*.16*(1-m[...,None])
    c=lin(p['v0'],p['v1'],e(u)) if V and 'v0' in p else lin(p['c0'],p['c1'],e(u)); fr,(sx,ox,oy,sy)=crop(base,*c)
    g=p.get('gold'); 
    fx=(p.get('lx',.735)-ox)*sx; fy=(p.get('ly',.80)-oy)*sy; ls=p.get('ls',.62)*sy
    if g: a=e((t-g)/.7)*(1-.55*e((t-g-1.2)/1.2)); light(fr,fx,fy-ls*.45,ls*.42,a*.75); 
    if p.get('seq'):
        t0=p.get('in',0); 
        if t>=t0:
            im=seq(p['seq'],int((t-t0)*FPS)); a=e((t-t0)/.45) if p.get('fade',1) else 1; k=ls/im.shape[0]*1.12; im=cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC)
            sh=np.zeros((H,W),'f4'); cv2.ellipse(sh,(int(fx),int(fy)),(int(ls*.27),int(ls*.045)),0,0,360,.62*a,-1); sh=cv2.GaussianBlur(sh,(0,0),max(1,ls*.022)); fr*=1-sh[...,None]
            over(fr,im,fx,fy-im.shape[0]*.315+(1-a)*ls*.05,a)
        if g: dust(fr,t,fx,fy-ls*.4,ls*.5,e((t-g)/.6)*(1-e((t-g-3.4)/1.5))*.8)
    return fr
def appshot(p,u,t):
    b=bgblur(); fr=crop(b,.5+.04*u,.5,.86 if not V else .5)[0]; im=app(p['src'],p['in']+t*p.get('sp',1)); h0,w0=im.shape[:2]
    if 'z0' not in p: p['z0']=[.5,.5,1]; p['z1']=[.5,.5,1]
    z=lin(p['z0'],p['z1'],e(u*1.15)); asp=(4/3) if not V else {'teilen':4/3,'fuchs':4/3,'bruecke':1.2,'natur':1.2,'home':4/3,'spiele':4/3}.get(p['src'],1.25 if p.get('sp') else 1.0)
    cw=(z[2] if not V else max(z[2],.96))*w0; ch=min(h0,cw/asp); cw=ch*asp; x=min(max(z[0]*w0-cw/2,0),w0-cw); y=min(max(z[1]*h0-ch/2,0),h0-ch)
    dw=(1.30*H if not V else W*.94)*(1+.02*e(u)); dh=dw/asp; cx=W/2+p.get('dx',0)*W*(1 if not V else 0); cy=H*((.455 if p.get('cap') else .5) if not V else .47)
    if not V: dh=min(dh,H*(.845 if p.get('cap') else .93)); dw=dh*asp
    r=(1-e(t/.9))*p.get('tilt',.035)+.004; sg=p.get('sg',1); d=dh*r
    q=np.float32([[cx-dw/2,cy-dh/2+(d if sg>0 else 0)],[cx+dw/2,cy-dh/2+(0 if sg>0 else d)],[cx+dw/2,cy+dh/2-(0 if sg>0 else d)],[cx-dw/2,cy+dh/2-(d if sg>0 else 0)]])
    bz=dh*.022; o=q+np.float32([[-bz,-bz],[bz,-bz],[bz,bz],[-bz,bz]]); sh=np.zeros((H//4,W//4),'f4'); cv2.fillConvexPoly(sh,((o+[0,dh*.03])/4).astype('i4'),.75); sh=cv2.resize(cv2.GaussianBlur(sh,(0,0),W/75),(W,H)); fr*=1-sh[...,None]
    m=np.zeros((H,W),'f4'); cv2.fillPoly(m,[o.astype('i4')],1,cv2.LINE_AA); cv2.polylines(m,[o.astype('i4')],True,1,int(bz*1.2),cv2.LINE_AA); fr=fr*(1-m[...,None])+np.float32([.055,.04,.032])*m[...,None]; cv2.polylines(fr,[o.astype('i4')],True,(.62,.45,.30),max(1,int(2*K)),cv2.LINE_AA)
    M=cv2.getPerspectiveTransform(np.float32([[x,y],[x+cw,y],[x+cw,y+ch],[x,y+ch]]),q); s2=cv2.warpPerspective(im,M,(W,H),flags=cv2.INTER_CUBIC if dw>cw else cv2.INTER_AREA).astype('f4')/255; m=np.zeros((H,W),'f4'); cv2.fillConvexPoly(m,q.astype('i4'),1,cv2.LINE_AA); fr=fr*(1-m[...,None])+s2*m[...,None]
    return fr
GF={}
def game(p,u,t):
    if p['src'] not in GF: GF[p['src']]=sorted(glob.glob(F+'games/%s/*.jpg'%p['src']))
    L=GF[p['src']]; im=cv2.imread(L[min(len(L)-1,int(p['in']*FPS+t*FPS*p.get('sp',1)))])
    if not V: return crop(im,.5,.5,1-.03*u)[0].astype('f4')/255
    b=crop(cv2.GaussianBlur(cv2.resize(im,(480,270)),(0,0),9),.5,.5,.31)[0].astype('f4')/255*.5; w=int(W); h=int(W*1.16); cw=int(im.shape[0]/1.16); x=int(p.get('vx',.5)*im.shape[1]-cw/2); c=cv2.resize(im[:,x:x+cw],(w,h),interpolation=cv2.INTER_CUBIC); y=int(H*.47-h/2); b[y:y+h]=c.astype('f4')/255; return b
def card(fr,cx,cy,w,h,a,gold):
    x0,y0,x1,y1=[int(v) for v in(cx-w/2,cy-h/2,cx+w/2,cy+h/2)]; m=np.zeros((H,W),'f4'); r=int(26*K); cv2.rectangle(m,(x0+r,y0),(x1-r,y1),1,-1); cv2.rectangle(m,(x0,y0+r),(x1,y1-r),1,-1)
    for X in(x0+r,x1-r):
        for Y in(y0+r,y1-r): cv2.circle(m,(X,Y),r,1,-1,cv2.LINE_AA)
    c=np.float32([.27,.10,.035]); fr[:]=fr*(1-m[...,None]*.88*a)+c*m[...,None]*.88*a; ed=cv2.morphologyEx(m,cv2.MORPH_GRADIENT,np.ones((3,3),'u1')); fr+=ed[...,None]*np.float32([.35,.75,1] if gold else [.95,.8,.3])*a*.9
def calm(fr):
    """beruhigt den Hintergrund unter der Schrift"""
    if not V: g=np.clip((.76-np.linspace(0,1,W))/.12,0,1)[None,:,None].astype('f4')
    else: g=np.clip((.70-np.linspace(0,1,H))/.05,0,1)[:,None,None].astype('f4')
    b=cv2.resize(cv2.GaussianBlur(cv2.resize(fr,(W//8,H//8),interpolation=cv2.INTER_AREA),(0,0),W/8/60),(W,H))*np.float32([.42,.34,.32]); fr[:]=fr*(1-g)+b*g
def prices(p,u,t):
    q=dict(p,seq='show',c0=[.60,.55,.86] if not V else [.735,.62,.30],c1=[.60,.55,.83] if not V else [.735,.62,.29],lx=.875 if not V else .735,ly=.93,ls=.70 if not V else .27); q['tint']=[.6,.52,.5]; fr=desk(q,u,t); calm(fr)
    P=[('Nur Lernen','9,99 €','Lernfächer, Aufgaben und\nanschauliche Erklärungen',.5,0),('Lernen & Spiele','14,99 €','Alles aus „Nur Lernen“\nund die Spielewelt',3.2,1)]
    head=text('Geplantes App-Angebot',46 if not V else 54,f='k'); over(fr,head,W*(.37 if not V else .5),H*(.13 if not V else .10),e(t/.5))
    for i,(n,pr,de,t0,g) in enumerate(P):
        a=e((t-t0)/.5); w,h=(560*K,560*K) if not V else (940*K,400*K); cx,cy=(W*(.205+.32*i),H*.49) if not V else (W/2,H*(.225+.215*i)); cy+=(1-a)*40*K; card(fr,cx,cy,w,h,a,g)
        o=-1 if V else -1; over(fr,text(n,50,(255,255,255)),cx,cy-(190 if not V else 135)*K,a); over(fr,text(pr,112,(255,214,120) if g else (130,226,255)),cx,cy-(70 if not V else 32)*K,a); over(fr,text('monatlich ab Tag 8',32,(214,228,250),'b'),cx,cy+(38 if not V else 55)*K,a); over(fr,text(de,33,(240,245,255),'b'),cx,cy+(150 if not V else 130)*K,a)
    a=e((t-5.6)/.5); over(fr,text('7 Tage gratis in beiden Paketen',50 if not V else 54,(255,224,140)),W*(.365 if not V else .5),H*(.83 if not V else .585),a); over(fr,text('Bei bestelltem Folgeabo durch Erwachsene. Vor Ablauf kündigen = keine Kosten.\nGeplante Endpreise für Österreich inkl. Steuern.' if not V else 'Bei bestelltem Folgeabo durch Erwachsene.\nVor Ablauf kündigen = keine Kosten.\nGeplante Endpreise für Österreich inkl. Steuern.',26 if not V else 31,(214,226,246),'b'),W*(.365 if not V else .5),H*(.92 if not V else .645),a)
    return fr
def title(fr,t,t0,cx,cy,w):
    a=e((t-t0)/1.1); L=logo(); k=w*(1.05-.05*a)/L.shape[1]; light(fr,cx,cy,w*.36,a*.28,(.9,.6,.2)); 
    im=cv2.resize(L,None,fx=k,fy=k,interpolation=cv2.INTER_AREA if k<1 else cv2.INTER_CUBIC); g=im.copy(); sweep=np.exp(-((np.arange(im.shape[1])/im.shape[1]-(-.2+1.5*(t-t0)/1.8))/.09)**2)[None,:,None]; g[...,:3]=np.clip(g[...,:3]+sweep*.55*np.float32([.5,.85,1]),0,1.3); over(fr,g,cx,cy,a)
def outro(p,u,t):
    fr=desk(dict(p,seq='wave',c0=[.62,.56,.84] if not V else [.735,.60,.315],c1=[.62,.56,.80] if not V else [.735,.60,.30],lx=.865 if not V else .735,ly=.93,ls=.72 if not V else .36,tint=[.62,.55,.52]),u,t)
    calm(fr)
    cx=W*(.35 if not V else .5); ys=(.27,.475,.555,.685,.80) if not V else (.15,.285,.345,.43,.52); k=1 if not V else 1.0
    title(fr,t,.3,cx,H*ys[0],W*(.36 if not V else .74)); over(fr,text('Lernen',64,(130,226,255)),cx,H*(ys[0]+(.135 if not V else .075)),e((t-.9)/.6))
    over(fr,text('Wenn Lernen lebendig wird.',64 if not V else 66,(255,232,170)),cx,H*ys[1]+30*K,e((t-1.5)/.6)); 
    over(fr,text('Voraussichtlich ab Ende Jänner 2027\nauf unserer Website zum Download.',42 if not V else 46,(255,255,255),'b'),cx,H*ys[3],e((t-2.4)/.6)); over(fr,text('lumo-familienwelt-v11.electemu.chatgpt.site',34 if not V else 40,(130,226,255),'k'),cx,H*ys[4],e((t-3.0)/.6)); return fr
KD={'desk':desk,'app':appshot,'game':game,'prices':prices,'outro':outro}
def shot(i,T): p=dict(TL['shots'][i]); t=T-p['a']; return KD[p['k']](p,min(1,max(0,t/(p['z']-p['a']))),t)
YY,XX=np.mgrid[0:H,0:W].astype('f4'); VG=(1-.30*np.clip((((XX/W-.5)/.72)**2+((YY/H-.5)/.72)**2),0,1)**1.6)[...,None]
def frame(T):
    SH=TL['shots']; i=max(k for k,s in enumerate(SH) if s['a']<=T+1e-6); p=SH[i]; fr=shot(i,T); x=p.get('x',.32)
    if i and T-p['a']<x: a=e((T-p['a'])/x); fr=shot(i-1,T)*(1-a)+fr*a
    if p['k'] in('desk',): fr*=VG
    if p.get('title') is not None: title(fr,T-p['a'],p['title'],W*(.735 if not V else .5),H*(.17 if not V else .13),W*(.30 if not V else .78))
    if p.get('cap'):
        t=T-p['a']; a=e((t-.25)/.4)*(1-e((T-p['z']+.3)/.3)); im=text(p['cap'],(40 if p['k']!='game' else 54) if not V else 60,(255,255,255),'k')
        if V: over(fr,im,W/2,H*.12,a,min(1,W*1.02/im.shape[1]))
        elif p['k']=='game': over(fr,im,W*.5,H*.865,a)
        else: over(fr,im,W*.5,H*.945,a)
    if V and p.get('sub'): t=T-p['a']; over(fr,text(p['sub'],42,(170,226,255),'b'),W/2,H*.84,e((t-.4)/.4)*(1-e((T-p['z']+.3)/.3)))
    if T<.8: fr=fr*e(T/.8)
    if T>TL['dur']-.7: fr=fr*(1-e((T-TL['dur']+.7)/.7))
    return (np.clip(fr,0,1)*255).astype('u1')
if __name__=='__main__':
    if len(sys.argv)>5: 
        for q in sys.argv[5].split(','): cv2.imwrite(F+'ex/c%s_%s.jpg'%(sys.argv[1],q),frame(float(q)))
        sys.exit()
    k,n=int(sys.argv[3]),int(sys.argv[4]); N=int(TL['dur']*FPS); a,z=N*k//n,N*(k+1)//n; o=F+'out/%s_%g_%02d.mp4'%(sys.argv[1],K,k); os.makedirs(F+'out',exist_ok=True)
    P=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','25','-i','-','-c:v','libx264','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-threads','1',o],stdin=subprocess.PIPE)
    for i in range(a,z): P.stdin.write(frame(i/FPS).tobytes())
    P.stdin.close(); P.wait(); print('TEIL',k,z-a)
