"""Mux the Flutter capture with its own lesson recordings, 24 photograms/s."""
import subprocess,sys
from pathlib import Path
folder=Path(sys.argv[1])
pcm=bytearray()
for row in (folder/'segments').read_text().splitlines():
    name,frames=row.split()
    audio=subprocess.check_output(['ffmpeg','-v','error','-i',f'assets/audio/voice/lumo_free/{name}.m4a','-ac','1','-ar','24000','-f','s16le','-'])
    size=int(frames)*2000
    assert len(audio)<=size
    pcm.extend(audio.ljust(size,b'\0'))
subprocess.run(['ffmpeg','-y','-v','error','-framerate','24','-i',str(folder/'%d.png'),'-f','s16le','-ar','24000','-ac','1','-i','pipe:0','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-b:a','96k','-movflags','+faststart',sys.argv[2]],input=pcm,check=True)
