import json
S='ARBEITSORDNER/film/'
sh=[];T=[0.]
def add(k,d,**p): sh.append(dict(k=k,a=round(T[0],2),z=round(T[0]+d,2),**p)); T[0]+=d; return sh[-1]['a']
nar=[];lum=[];ch=[];wh=[]
L=lambda i:'web_'+i
C0,C1=[.5,.5,1.0],[.47,.50,.93]
add('desk',11.2,scr='call',st=.4,c0=C0,c1=C1,v0=[.60,.58,.42],v1=[.62,.58,.38],gold=5.4,seq='intro',**{'in':5.75},title=8.7,tint=[1,1,1]); nar.append((1.5,'n1')); lum.append((6.65,L('e9297f2643a25f87'),2.7)); ch+=[5.4]
a=add('app',6.2,src='home',**{'in':.6},z0=[.5,.5,1],z1=[.5,.45,.98],cap='Für die 1. bis 4. Klasse Volksschule',tilt=.06); nar.append((a+.5,'n2')); wh.append(a)
a=add('app',9.6,src='bruecke',**{'in':2.4},z0=[.5,.42,.97],z1=[.5,.40,.9],cap='Zehnerübergang an der grünen Tafel',sg=-1); nar.append((a+1.2,'n3')); wh.append(a)
a=add('app',8.2,src='teilen',**{'in':.2},z0=[.5,.45,.97],z1=[.5,.42,.92],cap='Teilen: selbst verteilen, selbst entdecken'); nar.append((a+.6,'n4')); lum.append((a+7.75,L('e877cba7dd08efec'),1.6)); wh.append(a)
a=add('app',5.6,src='silben',**{'in':4.35},z0=[.5,.4,1],z1=[.5,.42,.97],cap='Silben klatschen',sg=-1); lum.append((a+.15,L('a4236ca05a98e8a2f9be790c'),5.4)); wh.append(a)
a=add('app',2.0,src='fuchs',**{'in':.5},z0=[.5,.6,.8],z1=[.5,.6,.76],cap='Wortarten'); nar.append((a+.1,'n5')); add('app',1.7,src='englisch',**{'in':1},z0=[.5,.42,.9],z1=[.5,.42,.86],cap='Englisch',sg=-1); add('app',1.7,src='natur',**{'in':3},z0=[.5,.42,.9],z1=[.5,.42,.86],cap='Sachunterricht')
c=add('app',3.0,src='call',**{'in':0},sp=.6,z0=[.5,.4,.95],z1=[.5,.36,.7],cap='LUMO anrufen',tilt=.06); nar.append((c+.2,'n6')); wh.append(c); ch.append(c+2.75)
a=add('app',4.1,src='call',**{'in':6.1},z0=[.5,.45,1],z1=[.5,.5,.98]); lum.append((a+.1,L('a4a1308486260576d3855dad'),3.7))
a=add('app',8.6,src='call',**{'in':16.95},z0=[.5,.5,1],z1=[.5,.5,.98]); lum+=[(a+.55,L('453ec4540e9cc85f92115a73'),5.6),(a+6.25,L('e72bc489efe51688fe3303f9'),2.2)]
a=add('app',6.0,src='call',**{'in':31.95},z0=[.5,.45,1],z1=[.5,.4,.97]); lum.append((a+.05,L('59530b0298281efaa7009a8f'),6)); ch.append(a+5)
a=add('app',6.0,src='natur',**{'in':8.2},z0=[.5,.42,1],z1=[.5,.40,.97],cap='Gemeinsam entdecken und verstehen',sg=-1); nar.append((a+.25,'n7')); E1=T[0]
a=add('app',3.1,src='spiele',**{'in':.3},z0=[.5,.5,1],z1=[.5,.45,.94],cap='Die Spielewelt'); nar.append((a+.1,'n8')); wh.append(a); G=a
for s,n,i,d in(('kart_b','Lumo Kart',0,4.6),('st_a','Stellar League',0,4.0),('golf_a','Lumo Golf',.4,4.3)): a=add('game',d,src=s,**{'in':i},cap=n,x=.16); wh.append(a)
lum.append((G+3.2,L('6baba3f0d5694563006103da'),1.5)); E2=T[0]
a=add('desk',5.4,scr='call',st=23.5,c0=[.60,.58,.66],c1=[.60,.56,.6],v0=[.735,.6,.33],v1=[.735,.6,.31],seq='show',**{'in':-.2},fade=0,ly=.93,ls=.7,x=.6); nar.append((a+.4,'n9')); wh.append(a)
add('app',3.7,src='bruecke',**{'in':3.6},z0=[.5,.42,.95],z1=[.5,.41,.88],cap='Verstehen, Schritt für Schritt',x=.5); a=add('app',2.9,src='teilen',**{'in':2.3},z0=[.5,.45,.9],z1=[.5,.45,.86],cap='Selbst ausprobieren',sg=-1,x=.5); nar.append((a+.05,'n10')); add('app',3.0,src='fuchs',**{'in':1.2},z0=[.5,.6,.85],z1=[.5,.6,.8],cap='Und es schaffen',x=.5)
P=add('prices',11.6,scr='home',st=1.2,**{'in':0},fade=0,x=.6); nar.append((P+.35,'n11')); ch.append(P+.3)
O=add('outro',8.6,scr='home',st=1.2,**{'in':0},fade=0,x=.7); nar.append((O+1.4,'n12'))
tap=[]
for s in sh:
    if s['k']=='app':
        for q in json.load(open(S+'rec/ton_%s.json'%s['src']))['taps']:
            t=(q['frame']/25-s['in'])/s.get('sp',1)
            if 0<=t<s['z']-s['a']: tap.append(s['a']+t)
json.dump(dict(dur=T[0],shots=sh,nar=nar,lumo=lum,chime=ch,whoosh=wh,tap=tap,logo=O+.35,mus=[(0,11.2,0),(11.2,c,1),(c,G,3),(G,E2,2),(E2,P,3),(P,O,1),(O,999,3)]),open(S+'tl.json','w'),indent=0); print('DAUER',T[0],P,O)
