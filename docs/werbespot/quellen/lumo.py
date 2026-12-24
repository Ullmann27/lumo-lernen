"""Original-LUMO (Meshy-Modell + Meshy-Bewegungen der App) als Eckpunktfolge."""
import json, numpy as np
A='ARBEITSORDNER/app/assets/baby_tutor/'
def fo(v): t=np.clip(v,0,1); return t*t*(3-2*t)
class Lumo:
    def __init__(s):
        m=json.load(open(A+'mesh.json')); s.rest=np.array(m['positions'],float); s.uv=np.array(m['uvs'],float)
        s.tri=np.array(m['triangles'],int); s.mat=np.array(m['materials'],float); s.scale=m.get('materialScale')
        x,y,z=s.rest.T.copy(); tip=fo((z-.52)/.064)*fo((.155-abs(x+.005))/.066)*fo((.123-abs(y-1.328))/.055)
        s.rest[:,0]-=(x+.005)*.22*tip; s.rest[:,1]-=(y-1.352)*.39*tip; s.rest[:,2]-=.034*tip
        s.mo={}
        for k,v in m['morphs'].items():
            d=np.zeros_like(s.rest); v=np.array(v,float); d[v[:,0].astype(int)]=v[:,1:4]; s.mo[k]=d
        x,y,z=s.rest.T
        for side in(-1,1):
            X=x*side; inf=fo((y-1.78)/.16)*fo((X-.18)/.16); a=.18; dx,dy=X-.33,y-1.78
            s.mo['earLeft' if side<0 else 'earRight']=np.stack([side*(dx*(np.cos(a)-1)+dy*np.sin(a))*inf,(dy*(np.cos(a)-1)-dx*np.sin(a))*inf,-.014*inf],1)
            b=fo((.15-abs(X-.165))/.09)*fo((.115-abs(y-1.65))/.078)*fo((z-.27)/.11)
            s.mo['browLeft' if side<0 else 'browRight']=np.stack([0*b,.034*b,.005*b],1)
        g=s.mo['gazeRight']; s.mo['gazeDown']=np.stack([0*g[:,0],-.77*abs(g[:,0]),g[:,2]],1)
        s.sets={}
        for n in('motion','meshy_motion'):
            j=json.load(open(A+n+'.json')); b=open(A+n+'.bin','rb').read(); V=j['vertices']; w=j['weightsOffset']
            J=np.frombuffer(b,np.uint8,4*V).reshape(V,4); W=np.frombuffer(b,np.uint8,4*V,w).reshape(V,4)/255.
            W=W/np.maximum(W.sum(1,keepdims=True),1e-6)
            c={k:(np.frombuffer(b,np.float32,v['frames']*j['joints']*12,v['offset']).reshape(v['frames'],j['joints'],3,4),v['seconds'],v['loop']) for k,v in j['clips'].items()}
            s.sets[n]=(J,W,c)
        s.clips={k:n for n in s.sets for k in s.sets[n][2]}
    def mats(s,clip,t):
        P,sec,loop=s.sets[s.clips[clip]][2][clip]; f=t/sec; f=f%1 if loop else min(max(f,0),1)
        f*=len(P)-1; a=int(f); b=min(a+1,len(P)-1); return s.orth(P[a]+(P[b]-P[a])*(f-a))
    @staticmethod
    def orth(M):
        M=M.copy(); r0=M[:,0,:3]/np.linalg.norm(M[:,0,:3],axis=1,keepdims=True); r1=M[:,1,:3]; r1=r1-(r1*r0).sum(1,keepdims=True)*r0; r1/=np.linalg.norm(r1,axis=1,keepdims=True)
        M[:,0,:3]=r0;M[:,1,:3]=r1;M[:,2,:3]=np.cross(r0,r1); return M
    def pose(s,layers,morphs):
        """layers: [(clip,t,gewicht)], gleiche Skelettdatei je Mischung; morphs: {name:wert}"""
        p=s.rest.copy()
        for k,v in morphs.items():
            if abs(v)>1e-4: p+=s.mo[k]*v
        out=np.zeros_like(p); tot=sum(l[2] for l in layers); h=np.concatenate([p,np.ones((len(p),1))],1); by={}
        for c,t,w in layers:
            n=s.clips[c]; by.setdefault(n,[]).append((s.mats(c,t),w))
        for n,L in by.items():
            ww=sum(w for _,w in L); M=s.orth(sum(m*w for m,w in L)/ww) if len(L)>1 else L[0][0]
            J,W,_=s.sets[n]; q=np.einsum('vkij,vj->vki',M[J],h); out+=(q*W[...,None]).sum(1)*ww/tot
        return out
if __name__=='__main__':
    L=Lumo(); print(L.rest.min(0),L.rest.max(0),L.scale,L.mat[:3],L.tri[:3],L.uv[:3]); print({k:(v[1],v[2]) for n in L.sets for k,v in L.sets[n][2].items()})
    for c in('tafel_idle','tafel_wave','tutor_joy','tafel_show'): q=L.pose([(c,.8,1)],{}); print(c,q.min(0).round(2),q.max(0).round(2))
