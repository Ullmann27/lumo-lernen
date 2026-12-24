import json,soundfile as sf,sys
S='ARBEITSORDNER/film/'; T=json.load(open(S+'tl.json'))
src=open(S+'vo.py').read(); N={k:v for k,v in __import__('re').findall(r"'(n\d+)':\"([^\"]+)\"",src)}
N['n11']="Geplant sind zwei Pakete: „Nur Lernen“ um 9,99 €, „Lernen & Spiele“ um 14,99 € im Monat. Sieben Tage sind gratis."
L={'web_e9297f2643a25f87':"Kein Problem, wir schaffen das zusammen.",'web_e877cba7dd08efec':"Genau richtig!",'web_a4236ca05a98e8a2f9be790c':"Ba. na. ne. Klatsche bei jeder Silbe einmal.",'web_a4a1308486260576d3855dad':"Wie viele Einer fehlen links bis zum nächsten Zehner?",'web_453ec4540e9cc85f92115a73':"Schiebe 3 von rechts nach links. Aus 37 wird 40.",'web_e72bc489efe51688fe3303f9':"Genau! Schauen wir uns das an.",'web_59530b0298281efaa7009a8f':"Genau! 37 plus 25 ist gleich 62.",'web_6baba3f0d5694563006103da':"Lasst uns spielen."}
R=[(t,t+sf.info(S+f'vo/{k}.wav').duration,N[k].replace('Lumo Lernen','LUMO Lernen').replace('Lumo anrufen','LUMO anrufen').replace('Lumo verb','LUMO verb')) for t,k in T['nar']]+[(t,t+m,'LUMO: '+L[i]) for t,i,m in T['lumo']]
R.sort(); O=[]
for a,z,x in R:
    w=x.split(' '); P=[]; c=''
    for q in w:
        if len(c)+len(q)>76: P.append(c); c=q
        else: c=(c+' '+q).strip()
    P.append(c); tot=sum(map(len,P)); t=a
    for p in P: d=(z-a)*len(p)/tot; O.append([t,t+d,p]); t+=d
f=lambda t:'%02d:%02d:%02d,%03d'%(t//3600,t//60%60,t%60,round(t%1*1000)%1000)
def two(p):
    if len(p)<=42: return p
    w=p.split(' '); b=min(range(1,len(w)),key=lambda i:abs(len(' '.join(w[:i]))-len(p)/2)); return ' '.join(w[:b])+'\n'+' '.join(w[b:])
for i in range(len(O)-1): O[i][1]=min(O[i][1],O[i+1][0]-.04)
open(S+'fertig/LUMO-Werbespot_DE.srt','w').write('\n'.join(f'{i+1}\n{f(a)} --> {f(z)}\n{two(p)}\n' for i,(a,z,p) in enumerate(O)))
