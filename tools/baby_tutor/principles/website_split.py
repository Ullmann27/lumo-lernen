import hashlib,itertools,json,re,subprocess,sys
from pathlib import Path
import numpy as np

from scipy.ndimage import gaussian_filter1d

root=Path(sys.argv[1])
folder=Path(sys.argv[2])
folder.mkdir(exist_ok=True)
vocab=json.loads((root/'tokenizer.json').read_text())['model']['vocab']
reverse={v:k for k,v in vocab.items()}
def align(logits,text):
    labels=np.zeros(len(text)*2+1,dtype=int)
    labels[1::2]=[vocab[c] for c in text]
    score=np.full(len(labels),-1e20)
    score[0]=0
    path=[]
    skip=(labels!=0)&(labels!=np.roll(labels,2))
    skip[:2]=False
    for row in logits:
        options=np.stack([score,np.r_[-1e20,score[:-1]],np.where(skip,np.roll(score,2),-1e20)])
        path.append(options.argmax(0).astype(np.int8))
        score=options.max(0)+row[labels]
    j=len(labels)-1-int(score[-2]>score[-1])
    states=[]
    for row in reversed(path):
        states.append(j)
        j-=int(row[j])
    states=np.array(states[::-1])
    centers=np.array([np.where(states==2*i+1)[0].mean()*.02+.01 for i in range(len(text))])
    assert np.isfinite(centers).all()
    return centers

def track(audio,text,centers):
    rms=np.sqrt(np.mean(np.pad(audio,(0,(-len(audio))%320)).reshape(-1,320)**2,axis=1))
    power=gaussian_filter1d(rms,.8)
    t=np.arange(len(power))*.02+.01
    shapes='AEOMF'
    weights=np.zeros((len(t),5))
    for i,c in enumerate(text):
        if c=='|':continue
        shape='M' if c in 'mbp' else 'F' if c in 'fvw' else 'O' if c in 'ouöü' else 'A' if c=='a' else 'E'
        if text[i:i+2] in ('ei','ai','au'):shape='A'
        strength=1 if shape=='M' else .8 if c in 'aeiouäöü' else .55 if shape=='F' else .16
        width=np.clip(((centers[i+1] if i+1<len(text) else centers[i]+.11)-centers[i])*.65,.043,.12)
        w=strength*np.exp(-.5*((t-centers[i]+.035)/width)**2)
        k=shapes.index(shape)
        weights[:,k]=np.maximum(weights[:,k],w)
    weights=gaussian_filter1d(weights,1,axis=0)
    active=power>.004
    vis=''.join(shapes[row.argmax()] if on and row.max()>.065 else 'X' for row,on in zip(weights,active))
    env=''.join(str(max(1,min(9,round(9*v/power.max())))) if on else '0' for v,on in zip(power,active))
    starts=[round(max(0,centers[i]-.05)*1000) for i in range(len(text)) if i==0 or text[i-1]=='|']
    return dict(ms=round(len(audio)/16),env=env,visemes=vis,wordStarts=starts)

voice='AVYJxaX5Uon5HKPfdVo9'
def norm(s):return '|'.join(re.findall('[a-zäöü]+',s.lower().replace('ß','ss')))
for k in map(int,sys.argv[3:]):
    groups=json.loads((root/'all.json').read_text())
    rows=json.loads((root/'inventory.json').read_text())
    start=sum(map(len,groups[:k]))
    entries=rows[start:start+len(groups[k])]
    assert [e['spoken_text'] for e in entries]==groups[k]
    audio=np.fromfile(root/f'a{k}.raw','<f4')
    logits=np.load(root/f'log{k}.npy')
    lines=list(map(norm,groups[k]))
    centers=align(logits,'|'.join(lines))
    energy=gaussian_filter1d(np.abs(audio[::16]),18)
    cuts=[0];j=0
    for line in lines[:-1]:
        j+=len(line)
        a,b=centers[j-1],centers[j+1]
        t=np.arange(round(a*1000),round(b*1000))
        cut=t[np.argmin(energy[t]+.001*((t-t.mean())/len(t))**2)]
        cuts.append(cut*16)
        j+=1
    cuts.append(len(audio))
    j=0;clips={}
    import difflib
    for entry,line,lo,hi in zip(entries,lines,cuts,cuts[1:]):
        key=re.sub('[^a-z0-9äöüß]+',' ',entry['text'].lower()).strip()
        name='web_'+hashlib.sha256((voice+'|'+key).encode()).hexdigest()[:16]
        file=folder/(name+'.m4a')
        part=centers[j:j+len(line)]
        heard=''.join(reverse[i] for i,_ in itertools.groupby(logits[lo//320:hi//320].argmax(1)) if i).strip('|')
        score=difflib.SequenceMatcher(None,line,heard).ratio()
        print(round(score,3),name,line,heard,flush=True)
        lo=max(lo,int((part[0]-.23)*16000));hi=min(hi,int((part[-1]+.32)*16000))
        raw=audio[lo:hi].copy()
        raw[:80]*=np.linspace(0,1,80);raw[-80:]*=np.linspace(1,0,80)
        src=root/f'n{k}.mp3'
        subprocess.run(['ffmpeg','-y','-loglevel','error','-ss',str(lo/16000),'-i',str(src),'-t',str(len(raw)/16000),'-af',f'afade=t=in:d=0.005,afade=t=out:st={len(raw)/16000-.008}:d=0.008','-c:a','aac','-b:a','112k',str(file)],check=True)
        result=track(raw,line,part-lo/16000)
        clips[key]=dict(id=name,text=entry['text'],asset_sha256=hashlib.sha256(file.read_bytes()).hexdigest(),**result)
        j+=len(line)+1
    (root/f'clips{k}.json').write_text(json.dumps(clips,ensure_ascii=False))
