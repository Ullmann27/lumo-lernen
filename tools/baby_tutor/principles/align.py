"""Align the German F2 lesson inventory to the final decoded AAC.
Arguments: wav2vec2 German CTC folder (model.onnx, tokenizer.json),
producer input JSON, producer output directory, destination catalog JSON.
Run after scripts/voice/produce_lumo_supertonic_voice.py at speed .96.
"""
import hashlib,itertools,json,re,subprocess,sys,time
from pathlib import Path
import numpy as np
import onnxruntime as ort
from scipy.ndimage import gaussian_filter1d

model,inventory,folder,dest=map(Path,sys.argv[1:5])
opts=ort.SessionOptions()
opts.intra_op_num_threads=2
session=ort.InferenceSession(str(model/'model.onnx'),opts,providers=['CPUExecutionProvider'])
vocab=json.loads((model/'tokenizer.json').read_text())['model']['vocab']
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
        path.append(options.argmax(0))
        score=options.max(0)+row[labels]
    j=len(labels)-1-int(score[-2]>score[-1])
    states=[]
    for row in reversed(path):
        states.append(j)
        j-=row[j]
    states=np.array(states[::-1])
    centers=np.array([np.where(states==2*i+1)[0].mean()*.02+.01 for i in range(len(text))])
    assert np.isfinite(centers).all()
    return centers

def track(file,spoken):
    audio=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(file),'-ar','16000','-ac','1','-f','f32le','-']),dtype='<f4')
    x=(audio-audio.mean())/(audio.std()+1e-6)
    inputs=session.get_inputs()
    data={inputs[0].name:x[None]}
    for field in inputs[1:]:data[field.name]=np.ones((1,len(x)),dtype=np.int64)
    logits=session.run(None,data)[0][0]
    print(file.stem,''.join(reverse[i] for i,_ in itertools.groupby(logits.argmax(1)) if i),flush=True)
    text='|'.join(re.findall('[a-zäöü]+',spoken.lower().replace('ß','ss')))
    centers=align(logits,text)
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

catalog=dict(variant='lumo-free-supertonic-de-v1',machine_generated=True,preset='F2',speaker_id=1,asset_directory='audio/voice/lumo_free',fps=50,clips={})
for entry in json.loads(inventory.read_text()):
    text=entry['text']
    key=re.sub('[^a-z0-9äöüß]+',' ',text.lower()).strip()
    name='free_'+hashlib.sha256(('lumo-free-supertonic-de-v1|F2|0.96|'+key).encode()).hexdigest()[:16]
    file=folder/(name+'.m4a')
    if '--wait' in sys.argv:
        while not file.exists():time.sleep(1)
        time.sleep(.25)
    result=track(file,entry['spoken_text'])
    catalog['clips'][key]=dict(id=name,text=text,asset_sha256=hashlib.sha256(file.read_bytes()).hexdigest(),**result)
    dest.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n')
