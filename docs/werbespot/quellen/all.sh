cd ARBEITSORDNER/film; PY=ARBEITSORDNER/tools/tts/bin/python; B=ARBEITSORDNER/tools/bl/blender-4.2.3-linux-x64/blender
for q in intro wave show; do $B -b --python lumo_seq.py -- $q > rec/seq_$q.txt 2>&1; done
./finish.sh v 1 LUMO-Werbespot_9x16_1080x1920 18
./finish.sh h 2 LUMO-Werbespot_16x9_4K 19
ffmpeg -y -v error -i fertig/LUMO-Werbespot_16x9_4K.mp4 -vf scale=1920:1080:flags=lanczos -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -c:a copy -movflags +faststart fertig/LUMO-Werbespot_16x9_1080p.mp4
ffmpeg -y -v error -i fertig/LUMO-Werbespot_16x9_4K.mp4 -t 11.2 -af afade=t=out:st=10.6:d=0.6 -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart fertig/LUMO-Intro.mp4
ffmpeg -y -v error -ss 116.6 -i fertig/LUMO-Werbespot_16x9_4K.mp4 -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a aac -b:a 256k -movflags +faststart fertig/LUMO-Outro.mp4
echo ALLES FERTIG
