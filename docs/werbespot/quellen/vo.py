import soundfile as sf,numpy as np,sys
from supertonic import TTS
t=TTS(auto_download=True); V=sys.argv[1]; st=t.get_voice_style(voice_name=V)
L={'n1':"Manchmal braucht es nur jemanden, der es noch einmal anders erklärt.",
'n2':"Lumo Lernen begleitet Kinder von der ersten bis zur vierten Klasse Volksschule.",
'n3':"Erst wird der Zehner voll. Dann geht es weiter. Schritt für Schritt.",
'n4':"Beim Teilen verteilt dein Kind selbst. Und findet die Lösung allein.",
'n5':"Silben klatschen, Wortarten entdecken, Englisch lernen, die Natur verstehen.",
'n6':"Und wenn eine Frage offenbleibt? Lumo anrufen.",
'n7':"Fragen stellen, gemeinsam entdecken und verstehen, statt nur eine fertige Antwort zu bekommen.",
'n8':"Und nach dem Lernen? Wartet eine ganze Spielewelt.",
'n9':"Lumo verbindet verständliche Schritt-für-Schritt-Erklärungen, persönliche Hilfe, kreative Visualisierungen und eine eigene Spielewelt.",
'n10':"Kinder schauen nicht nur zu. Sie machen mit, probieren aus und entdecken ihren eigenen Weg.",
'n11':"Geplant sind zwei Pakete: Nur Lernen um neun Euro neunundneunzig, Lernen und Spiele um vierzehn Euro neunundneunzig im Monat. Sieben Tage sind gratis.",
'n12':"Lumo Lernen. Wenn Lernen lebendig wird."}
for k,x in L.items():
    w,_=t.synthesize(x,voice_style=st,lang="de",total_steps=16,speed=0.98); w=np.squeeze(w); sf.write(f'vo/{k}.wav',w,t.sample_rate if hasattr(t,'sample_rate') else 44100); i=np.where(abs(w)>.01)[0]; print(k,round((i[-1]-i[0])/44100,2),len(x.split()))
