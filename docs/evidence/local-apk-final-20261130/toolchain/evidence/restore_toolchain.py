#!/usr/bin/env python3
"""Restore only this task's private LUMO Android toolchain from verified inputs."""
from pathlib import Path
import datetime, hashlib, json, os, shutil, stat, subprocess, tarfile, urllib.parse, urllib.request, xml.etree.ElementTree as ET, zipfile
BASE=Path('/workspace/library-files/lumo-production-a5882150/toolchain')
EV=BASE/'evidence'
STATE={'schema':'lumo.local-toolchain-recovery/v1','status':'running','started_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'root':str(BASE),'stages':[]}
def sha(path):
    h=hashlib.sha256()
    with Path(path).open('rb') as f:
        while chunk:=f.read(1024*1024):h.update(chunk)
    return h.hexdigest()
def checkpoint(name,**details):
    STATE['stages'].append({'name':name,'completed_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),**details})
    (EV/'RESTORATION-CHECKPOINT.json').write_text(json.dumps(STATE,indent=2)+'\n')
    print('CHECKPOINT',name,json.dumps(details),flush=True)
def command(name,args,env=None,limit=300):
    log=EV/(name+'.log')
    with log.open('w') as f:
        try:code=subprocess.run(args,env=env,cwd=BASE,stdin=subprocess.DEVNULL,stdout=f,stderr=subprocess.STDOUT,timeout=limit).returncode
        except subprocess.TimeoutExpired:code=124
    checkpoint(name,command=args,exit_code=code,log=str(log))
    print(log.read_text(errors='replace')[-1500:],flush=True)
    if code:raise RuntimeError(name+' failed: '+str(code))
def download(name,url,expected):
    path=BASE/'downloads'/name
    command('download-'+name,['curl','--fail','--location','--retry','2','--retry-delay','2','--connect-timeout','20','--max-time','300','--proto','=https','--proto-redir','=https','--silent','--show-error','--output',str(path),url],limit=310)
    actual=sha(path)
    if actual!=expected:raise RuntimeError('SHA256 mismatch for '+name)
    checkpoint('verified-'+name,url=url,sha256=actual,bytes=path.stat().st_size)
    return path
def extract_zip(path,top):
    with zipfile.ZipFile(path) as z:
        for item in z.infolist():
            p=Path(item.filename)
            if p.is_absolute() or '..' in p.parts or not p.parts or p.parts[0]!=top or stat.S_ISLNK(item.external_attr>>16):raise RuntimeError('Unexpected archive member')
        z.extractall(BASE)
        for item in z.infolist():
            mode=(item.external_attr>>16)&0o777
            if mode:(BASE/item.filename).chmod(mode)
try:
    source=Path('/workspace/scratch/4b4db79c455b/toolchain/sdk')
    copies=[]
    for rel in ['cmdline-tools/latest','platforms/android-36','platform-tools','licenses']:
        target=BASE/'sdk'/rel
        shutil.copytree(source/rel,target,symlinks=True)
        copies.append({'source':str(source/rel),'destination':str(target)})
    checkpoint('sdk-original-copies',copies=copies,android_jar_sha256=sha(BASE/'sdk/platforms/android-36/android.jar'))
    licenses={p.name:sha(p) for p in (BASE/'sdk/licenses').iterdir() if p.is_file()}
    (EV/'licenses-original-sha256.json').write_text(json.dumps(licenses,indent=2)+'\n')
    jdk_url='https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz'
    jdk_sha='0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4'
    archive=download('OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz',jdk_url,jdk_sha)
    with tarfile.open(archive,'r:gz') as tar:
        members=tar.getmembers()
        top={Path(m.name).parts[0] for m in members if Path(m.name).parts}
        if top!={'jdk-17.0.21.1+2'}:raise RuntimeError('Unexpected JDK archive root')
        tar.extractall(BASE,filter='data')
    (BASE/'jdk-17.0.21.1+2').rename(BASE/'jdk17')
    checkpoint('jdk-restored',version='17.0.21.1+2',archive_sha256=jdk_sha,java_sha256=sha(BASE/'jdk17/bin/java'))
    gradle_url='https://services.gradle.org/distributions/gradle-9.1.0-bin.zip'
    gradle_sha='a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806'
    checksum=BASE/'downloads/gradle-9.1.0-bin.zip.sha256'
    command('gradle-official-checksum',['curl','--fail','--location','--connect-timeout','20','--max-time','60','--silent','--show-error','--output',str(checksum),gradle_url+'.sha256'],limit=70)
    if checksum.read_text().strip()!=gradle_sha:raise RuntimeError('Gradle official SHA256 changed')
    archive=download('gradle-9.1.0-bin.zip',gradle_url,gradle_sha)
    extract_zip(archive,'gradle-9.1.0')
    checkpoint('gradle-restored',version='9.1.0',archive_sha256=gradle_sha)
    trust=BASE/'java-network-cacerts';shutil.copyfile(BASE/'jdk17/lib/security/cacerts',trust)
    cert=Path(os.environ['SSL_CERT_FILE'])
    command('java-platform-ca',[str(BASE/'jdk17/bin/keytool'),'-J-Xmx128m','-J-XX:-UsePerfData','-importcert','-noprompt','-alias','lumo-platform-network-ca','-keystore',str(trust),'-storepass','changeit','-file',str(cert)],limit=30)
    proxy=urllib.parse.urlsplit(os.environ['HTTPS_PROXY'])
    if proxy.scheme!='http' or proxy.username is not None or proxy.password is not None:raise RuntimeError('Unexpected proxy')
    network=['-Djavax.net.ssl.trustStore='+str(trust),'-Dhttp.proxyHost='+proxy.hostname,'-Dhttp.proxyPort='+str(proxy.port),'-Dhttps.proxyHost='+proxy.hostname,'-Dhttps.proxyPort='+str(proxy.port)]
    env=os.environ.copy()
    env.update({'JAVA_HOME':str(BASE/'jdk17'),'ANDROID_HOME':str(BASE/'sdk'),'ANDROID_SDK_ROOT':str(BASE/'sdk'),'ANDROID_USER_HOME':str(BASE/'android-user-home'),'TMPDIR':str(BASE/'tmp'),'GRADLE_USER_HOME':str(BASE/'gradle-version-cache'),'JAVA_OPTS':' '.join(['-Xms32m','-Xmx384m','-XX:ActiveProcessorCount=2','-XX:-UsePerfData','-Djava.io.tmpdir='+str(BASE/'tmp'),'-Duser.home='+str(BASE/'user-home')]+network),'PATH':str(BASE/'jdk17/bin')+':'+os.environ.get('PATH','')})
    for key in ['JAVA_TOOL_OPTIONS','_JAVA_OPTIONS','SDKMANAGER_OPTS','GRADLE_OPTS']:env.pop(key,None)
    (EV/'java-network-options.json').write_text(json.dumps({'session_specific_proxy':True,'jvm_options':network,'existing_platform_ca':str(cert),'ca_sha256':sha(cert),'tls_verification':True},indent=2)+'\n')
    command('build-tools-36',[str(BASE/'sdk/cmdline-tools/latest/bin/sdkmanager'),'--sdk_root='+str(BASE/'sdk'),'--install','build-tools;36.0.0'],env,300)
    command('ndk-28.2.13676358',['bash',str(EV/'install_ndk_for_build.original.sh'),str(EV)],env,550)
    checks=[('java-version',[str(BASE/'jdk17/bin/java'),'-XX:-UsePerfData','-version']),('javac-version',[str(BASE/'jdk17/bin/javac'),'-J-XX:-UsePerfData','-version']),('gradle-version',[str(BASE/'gradle-9.1.0/bin/gradle'),'--no-daemon','--console=plain','--version']),('aapt2-version',[str(BASE/'sdk/build-tools/36.0.0/aapt2'),'version']),('apksigner-version',[str(BASE/'sdk/build-tools/36.0.0/apksigner'),'version']),('d8-version',[str(BASE/'sdk/build-tools/36.0.0/d8'),'--version']),('adb-version',[str(BASE/'sdk/platform-tools/adb'),'version'])]
    for name,args in checks:command(name,args,env,60)
    llvm=BASE/'sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin'
    source=EV/'ndk-arm64-link-probe.c';output=EV/'ndk-arm64-link-probe.so'
    source.write_text('#include <stdint.h>\nint32_t lumo_toolchain_probe(void) { return 42; }\n')
    command('ndk-arm64-link-probe',[str(llvm/'aarch64-linux-android24-clang'),'-shared','-fPIC','-Werror','-Wl,--no-undefined',str(source),'-o',str(output)],env,30)
    command('ndk-arm64-link-probe-elf',[str(llvm/'llvm-readelf'),'--file-header',str(output)],env,20)
    if 'AArch64' not in (EV/'ndk-arm64-link-probe-elf.log').read_text():raise RuntimeError('Wrong probe ELF architecture')
    after={p.name:sha(p) for p in (BASE/'sdk/licenses').iterdir() if p.is_file()}
    if after!=licenses:raise RuntimeError('SDK license bytes changed')
    external=[];linkcount=0
    for directory,dirs,files in os.walk(BASE,followlinks=False):
        for name in dirs+files:
            p=Path(directory)/name
            if p.is_symlink():
                linkcount+=1
                if not p.resolve().is_relative_to(BASE):external.append(str(p))
    if external:raise RuntimeError('Toolchain symlinks resolve outside owned directory')
    STATE['status']='ready'
    checkpoint('complete',licenses_unchanged=True,new_licenses_accepted=False,symlinks_verified=linkcount,disk_free_bytes=shutil.disk_usage(BASE).free,actual_product_build=False)
except BaseException as error:
    STATE['status']='failed';STATE['error']=type(error).__name__+': '+str(error)
    (EV/'RESTORATION-CHECKPOINT.json').write_text(json.dumps(STATE,indent=2)+'\n')
    raise
