#!/usr/bin/env python3
"""Remove only the explicitly approved, fully preserved completed 2110 outputs."""
from __future__ import annotations
import argparse
from datetime import datetime, timezone
import hashlib
import importlib.util
import json
import os
from pathlib import Path, PurePosixPath
import resource
import shutil
import stat
import time

ROOT = Path('/run/lumo-host-2110-output')
BASE = Path('/workspace/scratch/a419059a55eb/apk2110-output-preservation-20261130')
PROOF = BASE / 'proof-v1'
PINS = {
 'source-inventory.json': 'e421b448a6ff93a350da16a3c8b61fbb2f419e6c0254502a041c9e8e371c54fa',
 'PRESERVATION_RESULT.json': 'd86c33bcc05a716fd74c3dadad60e4488ce73936bcb00d5085b3d0384804c4e4',
 'asset-jar-apk-comparison.json': 'd51bc4555feadb2030caddedb001e2bdb0273b6444331505a02604d1d377d4c5',
 'archive-readback.json': '897319468afc7ab84153f3d30be90aee220c7d97666c650b8600842108eb3f90',
 'library-upload-execution.json': 'c8604e4e83833c0cb8058a5b87737ad286b9397ebde597f4e246d47e8ebbbd6f',
 'library-upload-result.json': '7f7d821bb3e2b5a402071f5c33bec3555fc8a166cfde39fe41f1fbc1fedc6254',
}
LIBRARY_ID = 'libfile_fde3_f-b257c380d6dc8191a061988bc34a3640_6ebd937ff63881919793f20afab4b8a6'
ARCHIVE_SHA = '87cdd98894e6ae08c2b2646b45b8716a1cd10d3343637e4717262bc43a0924d1'
APK = Path('/workspace/scratch/a419059a55eb/lumo-2110-recovered-candidate/Lumo-Lernen-0.15.23-2110-arm64-preview.apk')
APK_SHA = '1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608'
PCK = Path('/run/lumo-native-candidate-9616e292/lumo3d.pck')
PCK_SHA = '4437edc584debcc1b1093d968bdc79a561d632fe0840797ab054ad36aaa9b2db'
DIR_FLAGS = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
FILE_FLAGS = os.O_RDONLY | os.O_NOFOLLOW
CHUNK = 256 * 1024


def now():
 return datetime.now(timezone.utc).isoformat()


def row(rel, info):
 kind = 'file' if stat.S_ISREG(info.st_mode) else 'directory' if stat.S_ISDIR(info.st_mode) else 'unexpected'
 if kind == 'unexpected':
  raise ValueError('Symlink or nonregular entry: ' + rel)
 return {'path':rel,'kind':kind,'bytes':info.st_size,'allocated_bytes':info.st_blocks*512,
         'mode':stat.S_IMODE(info.st_mode),'device':info.st_dev,'inode':info.st_ino,
         'hardlinks':info.st_nlink,'uid':info.st_uid,'gid':info.st_gid,
         'mtime_ns':info.st_mtime_ns,'ctime_ns':info.st_ctime_ns}


def digest_fd(fd):
 h=hashlib.sha256(); size=0
 while block:=os.read(fd,CHUNK):
  h.update(block); size+=len(block)
 return {'bytes':size,'sha256':h.hexdigest()}


def identity(path):
 # Every ancestor must be a real directory; the final open never follows a symlink.
 for ancestor in reversed(path.parents):
  if not stat.S_ISDIR(ancestor.lstat().st_mode):
   raise ValueError('Non-directory/symlink ancestor: '+str(ancestor))
 fd=os.open(path,FILE_FLAGS)
 try:
  before=os.fstat(fd)
  if not stat.S_ISREG(before.st_mode): raise ValueError('Not a regular file')
  value=digest_fd(fd)
  after=os.fstat(fd)
  if row('.',before)!=row('.',after): raise ValueError('File changed while hashing: '+str(path))
  return {**value,'device':before.st_dev,'inode':before.st_ino,'mode':stat.S_IMODE(before.st_mode),
          'hardlinks':before.st_nlink,'mtime_ns':before.st_mtime_ns,'ctime_ns':before.st_ctime_ns}
 finally:
  os.close(fd)


def root_fd():
 parent=os.open('/run',DIR_FLAGS)
 try:
  return os.open(ROOT.name,DIR_FLAGS,dir_fd=parent)
 finally:
  os.close(parent)


def scan_tree(fd, rel='.'):
 before=row(rel,os.fstat(fd)); rows=[before]
 for name in sorted(os.listdir(fd)):
  if name in ('.','..') or '/' in name: raise ValueError('Invalid directory entry')
  path=name if rel=='.' else rel+'/'+name
  value=row(path,os.stat(name,dir_fd=fd,follow_symlinks=False))
  if value['kind']=='directory':
   child=os.open(name,DIR_FLAGS,dir_fd=fd)
   try:
    if row(path,os.fstat(child))!=value: raise ValueError('Directory identity changed')
    rows.extend(scan_tree(child,path))
   finally: os.close(child)
  else:
   child=os.open(name,FILE_FLAGS,dir_fd=fd)
   try:
    if row(path,os.fstat(child))!=value: raise ValueError('File identity changed')
    digest=digest_fd(child)
    if row(path,os.fstat(child))!=value or digest['bytes']!=value['bytes']:
     raise ValueError('File changed during hashing: '+path)
    rows.append({**value,'sha256':digest['sha256']})
   finally: os.close(child)
 if row(rel,os.fstat(fd))!=before: raise ValueError('Directory changed during scan: '+rel)
 return sorted(rows,key=lambda value:value['path'])


def process_access(rows):
 code=BASE/'preserve_completed_outputs.py'
 if hashlib.sha256(code.read_bytes()).hexdigest()!='6fdbc123295fa31caa3c2867d963fa5e499630c3d7c90ad4afbd6a0f1ebcc81e':
  raise ValueError('Process scanner source changed')
 spec=importlib.util.spec_from_file_location('preservation_reader',code)
 module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
 result=module.process_access(rows)
 result['visible_build_processes']=[]
 for p in Path('/proc').iterdir():
  if not p.name.isdigit() or int(p.name)==os.getpid():continue
  try:
   args=(p/'cmdline').read_bytes().split(b'\0')
  except FileNotFoundError:continue
  except PermissionError:
   result['unreadable_process_entries'].append({'pid':int(p.name),'kind':'cmdline'});continue
  if not args:continue
  executable=Path(os.fsdecode(args[0])).name.lower()
  build=executable in ('blender','flutter','godot','gradle') or executable.startswith('godot_v')
  if executable in ('java','java.exe') and any(b'gradle' in a.lower() or b'kotlin' in a.lower() for a in args[1:]):build=True
  if build:result['visible_build_processes'].append({'pid':int(p.name),'executable':executable})
 if result['active_references'] or result['unreadable_process_entries'] or result['visible_build_processes']:
  raise ValueError('Visible process-access gate failed: '+json.dumps(result))
 return result


def write_json(path,value):
 with path.open('x') as f:
  json.dump(value,f,ensure_ascii=False,indent=2);f.write('\n');f.flush();os.fsync(f.fileno())


def main():
 parser=argparse.ArgumentParser()
 parser.add_argument('--apply-approved-cleanup',action='store_true')
 args=parser.parse_args()
 output=BASE/('cleanup-v1' if args.apply_approved_cleanup else 'cleanup-preflight-v1')
 if output.exists() or output.is_symlink():raise ValueError('Fresh proof directory required')
 output.mkdir(mode=0o700)
 started=time.monotonic()
 report={'schema':'lumo.completed-output-cleanup/v1','status':'failed','root':str(ROOT),
         'started_at':now(),'apply_requested':args.apply_approved_cleanup,'deleted_files':0,
         'removed_directories':0,'archive_is_not_a_release_acceptance':True}
 try:
  docs={}
  for name,expected in PINS.items():
   raw=(PROOF/name).read_bytes()
   if hashlib.sha256(raw).hexdigest()!=expected:raise ValueError('Preservation proof changed: '+name)
   docs[name]=json.loads(raw)
  inventory=docs['source-inventory.json']
  if inventory['root']!=str(ROOT):raise ValueError('Wrong inventory root')
  rows=inventory['entries'];index={r['path']:r for r in rows}
  if len(index)!=len(rows):raise ValueError('Duplicate inventory path')
  for r in rows:
   p=PurePosixPath(r['path'])
   if p.is_absolute() or '..' in p.parts or (r['path']!='.' and str(p)!=r['path']):raise ValueError('Unsafe inventory path')
   if r['kind']=='file' and r['hardlinks']!=1:raise ValueError('Shared file inode in deletion scope: '+r['path'])
  files=[r for r in rows if r['kind']=='file']
  jars=docs['asset-jar-apk-comparison.json']['jars']
  archived=docs['archive-readback.json']['entries']
  cover={r['jar_path']:r['jar_sha256'] for r in jars}
  for r in archived:
   if r['path'] in cover:raise ValueError('Duplicate recovery coverage')
   cover[r['path']]=r['sha256']
  if cover!={r['path']:r['sha256'] for r in files}:raise ValueError('Recovery coverage does not equal deletion scope')
  if docs['PRESERVATION_RESULT.json']['status']!='preserved_and_verified':raise ValueError('Preservation did not pass')
  upload=docs['library-upload-execution.json'];entry=docs['library-upload-result.json']['results']
  if upload['exit_code']!=0 or upload['sha256']!=ARCHIVE_SHA or upload['bytes']!=44068099:
   raise ValueError('Library helper execution mismatch')
  if len(entry)!=1 or entry[0]['status']!='succeeded' or entry[0]['library_file_id']!=LIBRARY_ID:
   raise ValueError('Library durable copy is not confirmed')
  report['library_file_id']=LIBRARY_ID;report['proof_sha256']=PINS
  archive=identity(PROOF/'remaining-build-intermediates.zip')
  if archive['sha256']!=ARCHIVE_SHA or archive['bytes']!=44068099:raise ValueError('Archive changed')
  protected={str(APK):identity(APK),str(PCK):identity(PCK)}
  if protected[str(APK)]['sha256']!=APK_SHA or protected[str(APK)]['bytes']!=738346182:raise ValueError('APK mismatch')
  if protected[str(PCK)]['sha256']!=PCK_SHA or protected[str(PCK)]['bytes']!=479107220:raise ValueError('PCK mismatch')
  report['protected_files_before']=protected
  access=process_access(rows);write_json(output/'process-access-before.json',access)
  fd=root_fd()
  try: fresh=scan_tree(fd)
  finally:os.close(fd)
  if fresh!=rows:raise ValueError('Current full hash/inode inventory differs from preserved source')
  report['complete_predelete_inventory_equal']=True
  report['source_inventory_sha256']=PINS['source-inventory.json']
  report['expected_file_count']=len(files);report['expected_directory_count']=len(rows)-len(files)
  report['expected_logical_file_bytes']=sum(r['bytes'] for r in files)
  report['expected_allocated_bytes']=sum(r['allocated_bytes'] for r in rows)
  report['run_free_before']=shutil.disk_usage('/run').free
  report['process_gate_immediately_before']=process_access(rows)
  if not args.apply_approved_cleanup:
   report['status']='verified_only_no_deletion'
  else:
   children={r['path']:[] for r in rows if r['kind']=='directory'}
   for r in rows:
    if r['path']=='.':continue
    parent=str(PurePosixPath(r['path']).parent)
    children[parent].append(r)
   def remove(fd,rel,journal):
    current=row(rel,os.fstat(fd));original=index[rel]
    if current!=original:raise ValueError('Directory changed before deletion: '+rel)
    expected_names=sorted(PurePosixPath(r['path']).name for r in children[rel])
    if sorted(os.listdir(fd))!=expected_names:raise ValueError('Directory membership changed: '+rel)
    for item in sorted(children[rel],key=lambda r:r['path']):
     name=PurePosixPath(item['path']).name
     if item['kind']=='directory':
      child=os.open(name,DIR_FLAGS,dir_fd=fd)
      try:remove(child,item['path'],journal)
      finally:os.close(child)
      info=os.stat(name,dir_fd=fd,follow_symlinks=False)
      if not stat.S_ISDIR(info.st_mode) or (info.st_dev,info.st_ino)!=(item['device'],item['inode']):
       raise ValueError('Directory replaced during deletion')
      os.rmdir(name,dir_fd=fd);report['removed_directories']+=1
     else:
      expected={k:v for k,v in item.items() if k!='sha256'}
      child=os.open(name,FILE_FLAGS,dir_fd=fd)
      try:
       if row(item['path'],os.fstat(child))!=expected:raise ValueError('File changed immediately before removal')
       digest=digest_fd(child)
       if digest!={'bytes':item['bytes'],'sha256':item['sha256']} or row(item['path'],os.fstat(child))!=expected:
        raise ValueError('File content changed immediately before removal')
       if row(item['path'],os.stat(name,dir_fd=fd,follow_symlinks=False))!=expected:raise ValueError('File path identity changed')
       os.unlink(name,dir_fd=fd)
      finally:os.close(child)
      report['deleted_files']+=1
     journal.write(json.dumps({'path':item['path'],'kind':item['kind'],'device':item['device'],'inode':item['inode'],
                               'bytes':item['bytes'],'sha256':item.get('sha256'),'operation':'unlink' if item['kind']=='file' else 'rmdir'})+'\n')
     journal.flush()
    if os.listdir(fd):raise ValueError('New entry appeared during deletion')
   root_parent=os.open('/run',DIR_FLAGS)
   try:
    fd=os.open(ROOT.name,DIR_FLAGS,dir_fd=root_parent)
    try:
     with (output/'deletion-journal.jsonl').open('x') as journal:
      remove(fd,'.',journal);os.fsync(journal.fileno())
    finally:os.close(fd)
    final=os.stat(ROOT.name,dir_fd=root_parent,follow_symlinks=False)
    if not stat.S_ISDIR(final.st_mode) or (final.st_dev,final.st_ino)!=(index['.']['device'],index['.']['inode']):
     raise ValueError('Root identity changed')
    os.rmdir(ROOT.name,dir_fd=root_parent);report['removed_directories']+=1
   finally:os.close(root_parent)
   if ROOT.exists() or ROOT.is_symlink():raise ValueError('Deletion root still exists')
   after={str(APK):identity(APK),str(PCK):identity(PCK)}
   if after!=protected:raise ValueError('Protected APK/PCK changed')
   if identity(PROOF/'remaining-build-intermediates.zip')!=archive:raise ValueError('Retained archive changed')
   report['protected_files_after']=after;report['retained_archive_unchanged']=True
   report['postcondition_root_absent']=True
   report['process_gate_after']=process_access(rows)
   if report['deleted_files']!=len(files) or report['removed_directories']!=len(rows)-len(files):raise ValueError('Deletion count mismatch')
   report['status']='approved_completed_outputs_removed'
  report['run_free_after']=shutil.disk_usage('/run').free
  report['observed_run_free_delta']=report['run_free_after']-report['run_free_before']
 except Exception as exc:
  report['error']=type(exc).__name__+': '+str(exc)
 finally:
  report['finished_at']=now();report['elapsed_seconds']=time.monotonic()-started
  report['peak_rss_kib']=resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
  write_json(output/'CLEANUP_RESULT.json',report)
 print(json.dumps(report,ensure_ascii=False))
 return 0 if report['status'] in ('verified_only_no_deletion','approved_completed_outputs_removed') else 1


if __name__=='__main__':raise SystemExit(main())

