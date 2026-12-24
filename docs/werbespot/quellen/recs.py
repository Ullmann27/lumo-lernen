import json,sys,subprocess,os
from concurrent.futures import ThreadPoolExecutor
S='ARBEITSORDNER/film'
T=lambda **k:{"do":"tap",**k}; W=lambda s:{"do":"wait","s":s}; see=lambda k,**x:{"do":"see","key":k,**x}; ST={"do":"settle"}; X={"do":"stop"}
def topic(t): return [see("learning-call"),T(key="learning-call"),W(1),see("call-topic-"+t),W(.3),T(key="call-topic-"+t),{"do":"see","key":"study-card","a":0.0},ST]
def nx(s): return [T(key="study-next"),W(s)]
one=T(text="In jede Gruppe einen Stein legen")
M=dict(seed=1836,unit="Plus bis 100",grade=2,subject="Mathematik"); D=dict(grade=3,subject="Mathematik",unit="Division einstellig",seed=165)
SC={
 'home':(lambda p:[ST,'R',W(2.4),T(key="lumo-nav-learn"),W(2.6),T(key="learning-subject-Mathematik"),W(2.4)],{}),
 'bruecke':(lambda p:[see("home-tutor-start"),T(key="home-tutor-start"),W(1.5),see("tutor-bridge-lab"),W(.5),ST,T(key="tutor-bridge-lab"),W(.6),ST,'R',W(4.2)]+[T(text="Einen Stein dazulegen"),W(1.1)]*3+[W(2.6),T(text="12"),W(4)],{}),
 'teilen':(lambda p:[{"do":"see","text":"Vorrat","a":.22 if p else .16},ST,'R',W(.8)]+[one,W(1.7)]*3+[see("math-crystal-3",ms=700),W(.7),T(key="math-crystal-3"),W(3.5)],D),
 'tafel':(lambda p:[see("holo-direct"),ST,T(key="holo-direct"),W(.2),ST,'R',W(12)],D),
 'silben':(lambda p:topic("Silben")+['R',W(4.4)]+nx(5.5)+nx(5),M),
 'englisch':(lambda p:topic("Englisch")+['R',W(3)]+nx(3)+nx(4)+nx(3),M),
 'natur':(lambda p:topic("Natur")+['R',W(8)]+nx(6),M),
 'fuchs':(lambda p:[see("answer-option-rennt"),ST,'R',W(1.6),T(key="answer-option-rennt"),W(4)],dict(seed=17,unit="Wortarten-Jagd",grade=2,subject="Deutsch")),
 'call':(lambda p:[see("learning-call",a=.35),ST,'R',W(1.6),T(key="learning-call"),W(.4),ST,W(13.5),see("study-choice-3",ms=600,a=.75),W(.8),T(key="study-choice-3"),W(9.5),see("study-choice-62",ms=300,a=.75),W(.8),T(key="study-choice-62"),W(9)],M),
 'spiele':(lambda p:[T(key="lumo-nav-games"),W(1),ST,'R',W(5)],{}),
}
def job(a):
    n,p=a; f,cfg=SC[n]; w,h,r=(405,720,8/3) if p else (960,720,2.25); name=n+('_v' if p else '')
    st=[{"do":"rec","name":name} if x=='R' else x for x in f(p)]+[X]
    d={"out":S+"/rec","w":w,"h":h,"ratio":r,"grade":2,"name_log":name,"steps":st,**cfg}; q=f"{S}/sk/rec_{name}.json"; json.dump(d,open(q,'w'),ensure_ascii=False)
    o=subprocess.run([S+'/fl.sh',q],capture_output=True,text=True,env={**os.environ,'T':'900'}).stdout
    return name+' '+' | '.join(l[:220] for l in o.splitlines() if l.startswith(('REC','FEHLER')))
if __name__=='__main__':
    names=sys.argv[2:] or list(SC); jobs=[(n,p) for n in names for p in {'t':[0],'v':[1],'b':[0,1]}[sys.argv[1]]]
    with ThreadPoolExecutor(3) as ex:
        for r in ex.map(job,jobs): print(r,flush=True)
