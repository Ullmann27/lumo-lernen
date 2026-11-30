from pathlib import Path
import mmap,zipfile,struct,json,hashlib,collections,re
APK=Path('/workspace/library-files/lumo-production-a5882150/host/dist/Lumo-Lernen-Neu.apk')
apk_file=APK.open('rb')
mm=mmap.mmap(apk_file.fileno(),0,access=mmap.ACCESS_READ)
with zipfile.ZipFile(APK) as za:
 info=za.getinfo('assets/lumo_game.pck')
 assert info.compress_type==zipfile.ZIP_STORED and info.file_size==info.compress_size==479104212
 local=struct.unpack_from('<4s5H3I2H',mm,info.header_offset)
 assert local[0]==b'PK\x03\x04' and local[3]==0
 base=info.header_offset+30+local[-2]+local[-1]
magic,version,major,minor,patch,flags,file_base,dir_offset=struct.unpack_from('<4s5I2Q',mm,base)
assert (magic,version,major,minor,patch,flags)==(b'GDPC',3,4,6,3,2)
count=struct.unpack_from('<I',mm,base+dir_offset)[0]
position=base+dir_offset+4
entries=[]
for i in range(count):
 length=struct.unpack_from('<I',mm,position)[0];position+=4
 assert 0<length<65536
 path=mm[position:position+length].rstrip(b'\0').decode('utf-8');position+=length
 offset,size,md5,entry_flags=struct.unpack_from('<QQ16sI',mm,position);position+=36
 assert entry_flags==0 and 0<=offset and file_base+offset+size<=dir_offset
 entries.append({'path':path,'offset':offset,'bytes':size,'md5':md5.hex(),'absolute':base+file_base+offset})
assert position<=base+info.file_size
