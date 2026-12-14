import numpy as n,json,re,onnxruntime as ort,itertools,os
o=ort.SessionOptions();o.intra_op_num_threads=4;o.inter_op_num_threads=1;o.graph_optimization_level=ort.GraphOptimizationLevel.ORT_ENABLE_BASIC
s=ort.InferenceSession('model.onnx',o,providers=['CPUExecutionProvider'])
print([(a.name,a.shape,a.type) for a in s.get_inputs()],flush=True)
v=json.load(open('tokenizer.json'))['model']['vocab'];rev={i:c for c,i in v.items()}
import sys
for k,lines in enumerate(json.load(open('all.json'))):
 if k!=int(sys.argv[1]):continue
 a=n.fromfile(f'a{k}.raw','f');chunks=[]
 for start in range(0,len(a),160000):
  lo=max(0,start-16000);x=a[lo:start+176000];x=(x-x.mean())/(x.std()+1e-6)
  inp={s.get_inputs()[0].name:x[None]}
  for z in s.get_inputs()[1:]:inp[z.name]=n.ones((1,len(x)),dtype=n.int64)
  out=s.run(None,inp)[0][0];j=(start-lo)//320;chunks.append(out[j:j+500])
  print(k,start,out.shape,flush=True)
 p=n.concatenate(chunks);n.save(f'log{k}',p);print(''.join(rev[t] for t,_ in itertools.groupby(p.argmax(1)) if t),flush=True)
