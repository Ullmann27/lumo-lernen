#!/bin/bash
# finish.sh h|v skala name crf
cd ARBEITSORDNER/film; PY=ARBEITSORDNER/tools/tts/bin/python; rm -f out/$1_$2_*.mp4
for i in $(seq 0 7); do echo $i; done | xargs -P 4 -I{} $PY comp.py $1 $2 {} 8 > out/$1_$2.log 2>&1
for i in 0 1 2 3 4 5 6 7; do echo "file 'ARBEITSORDNER/film/out/$1_$2_0$i.mp4'"; done > out/$1_$2.txt
ffmpeg -y -v error -f concat -safe 0 -i out/$1_$2.txt -i mix.wav -map 0:v -map 1:a -c:v libx264 -preset medium -crf $4 -profile:v high -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -shortest -movflags +faststart fertig/$3.mp4 && echo FERTIG $3
