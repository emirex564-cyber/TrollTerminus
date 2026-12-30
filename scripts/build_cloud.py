#!/usr/bin/env python3
import os, sys, json, shutil, subprocess, plistlib, zipfile, hashlib
sys.path.insert(0,'/home/superbot/work')
ROOT=os.environ.get('TT_ROOT','/home/superbot/work/TrollTerminus')
OUTP='/home/superbot/work/tt_out'
os.makedirs(ROOT+'/scripts',exist_ok=True)
_d=json.load(open('/home/superbot/work/paths.json'))
json.dump({k:(v.replace('/home/superbot/work/zenmine',ROOT,1) if isinstance(v,str) and v.startswith('/home/superbot/work/zenmine') else v) for k,v in _d.items()}, open(ROOT+'/scripts/tt_paths.json','w'))
src=open('/home/superbot/work/build_frameworks.py').read().replace("/home/superbot/work/zenmine", ROOT).replace("/home/superbot/work/paths.json", ROOT+"/scripts/tt_paths.json").replace("/home/superbot/work/out", OUTP).replace("if __name__=='__main__':","if False:")
G={}
exec(compile(src,'bf','exec'), G)
globals().update({k:v for k,v in G.items() if not k.startswith('__')})

def all_header_dirs():
    dirs=set()
    for root,_,files in os.walk(APP+'/Dopamine'):
        for f in files:
            if f.endswith('.h'): dirs.add(root)
    return sorted(dirs)


def compile_strings_to_binary(path):
    """Parse an old-style .strings file and rewrite it as a binary plist (what Xcode's builtin-copyStrings does)."""
    src = open(path, encoding='utf-8').read()
    i, n = 0, len(src)
    def skip():
        nonlocal i
        while i < n:
            if src[i] in ' \t\r\n':
                i += 1
            elif src.startswith('//', i):
                j = src.find('\n', i); i = n if j < 0 else j + 1
            elif src.startswith('/*', i):
                j = src.find('*/', i)
                if j < 0: raise ValueError('unterminated comment')
                i = j + 2
            else:
                break
    def quoted():
        nonlocal i
        if src[i] != '"': raise ValueError('expected quote at %d: %r' % (i, src[i:i+40]))
        i += 1; out = []
        while i < n:
            c = src[i]
            if c == '\\':
                e = src[i+1]
                if e == 'n': out.append('\n')
                elif e == 't': out.append('\t')
                elif e == 'r': out.append('\r')
                elif e == 'u' and i+5 < n and all(x in '0123456789abcdefABCDEF' for x in src[i+2:i+6]):
                    out.append(chr(int(src[i+2:i+6], 16))); i += 6; continue
                else: out.append(e)
                i += 2; continue
            if c == '"':
                i += 1; return ''.join(out)
            out.append(c); i += 1
        raise ValueError('unterminated string')
    d = {}
    while True:
        skip()
        if i >= n: break
        k = quoted(); skip()
        if src[i] != '=': raise ValueError('expected = at %d: %r' % (i, src[i:i+40]))
        i += 1; skip()
        v = quoted(); skip()
        if src[i] != ';': raise ValueError('expected ; at %d: %r' % (i, src[i:i+40]))
        i += 1
        d[k] = v
    with open(path, 'wb') as f:
        plistlib.dump(d, f, fmt=plistlib.FMT_BINARY)
    return len(d)


def build_trollstorelite_deb(appdir):
    """Package TrollStoreLite.app as a rootless .deb (same layout as sileo.deb) + postinst uicache."""
    import io, tarfile, time
    app = os.path.join(appdir, 'TrollStoreLite.app')
    if not os.path.isdir(app):
        return
    # make sure the version keys exist in Info.plist
    ip = os.path.join(app, 'Info.plist')
    try:
        d = plistlib.load(open(ip, 'rb'))
        changed = False
        if not d.get('CFBundleShortVersionString'):
            d['CFBundleShortVersionString'] = d.get('CFBundleVersion', '2.1.2'); changed = True
        if not d.get('MinimumOSVersion'):
            d['MinimumOSVersion'] = '14.0'; changed = True
        # iOS 27: the old armv7 capability requirement is dropped; arm64 is always true on iPhone 11
        if d.get('UIRequiredDeviceCapabilities') != ['arm64']:
            d['UIRequiredDeviceCapabilities'] = ['arm64']; changed = True
        if changed:
            with open(ip, 'wb') as f: plistlib.dump(d, f, fmt=plistlib.FMT_BINARY)
    except Exception as e:
        print('TrollStoreLite Info.plist patch failed:', e)
    out = os.path.join(appdir, 'trollstorelite.deb')
    now = int(time.time())
    def tarinfo(name, size=0, mode=0o644, isdir=False):
        ti = tarfile.TarInfo(name); ti.size = size; ti.mode = mode; ti.uid = 0; ti.gid = 0
        ti.uname = 'root'; ti.gname = 'wheel'; ti.mtime = now
        if isdir: ti.type = tarfile.DIRTYPE
        return ti
    dbuf = io.BytesIO()
    with tarfile.open(fileobj=dbuf, mode='w:gz', format=tarfile.GNU_FORMAT) as tf:
        for pth in ('./var', './var/jb', './var/jb/Applications', './var/jb/Applications/TrollStoreLite.app'):
            tf.addfile(tarinfo(pth, 0, 0o755, True))
        for root, dirs, files in os.walk(app):
            dirs.sort()
            for dd in sorted(dirs):
                p2 = os.path.join(root, dd)
                arc = './var/jb/Applications/TrollStoreLite.app/' + os.path.relpath(p2, app)
                tf.addfile(tarinfo(arc, 0, 0o755, True))
            for f in sorted(files):
                p2 = os.path.join(root, f)
                arc = './var/jb/Applications/TrollStoreLite.app/' + os.path.relpath(p2, app)
                data = open(p2, 'rb').read()
                mode = 0o755 if f in ('TrollStoreLite', 'trollstorehelper', 'ldid') else 0o644
                tf.addfile(tarinfo(arc, len(data), mode), io.BytesIO(data))
    control = ('Package: com.opa334.trollstorelite\n'
               'Name: TrollStore Lite\n'
               'Version: 2.1.2\n'
               'Architecture: iphoneos-arm64\n'
               'Author: opa334\n'
               'Maintainer: opa334\n'
               'Section: Applications\n'
               'Description: TrollStore for jailbroken iOS (TrollTerminus bundle)\n')
    postinst = r"""#!/bin/sh
JB=/var/jb
APP="$JB/Applications/TrollStoreLite.app"
[ -d "$APP" ] || APP="/Applications/TrollStoreLite.app"
UICACHE="$JB/usr/bin/uicache"
[ -x "$UICACHE" ] || UICACHE="$(command -v uicache 2>/dev/null)"
if [ -n "$UICACHE" ] && [ -x "$UICACHE" ]; then
    "$UICACHE" -p "$APP" >/dev/null 2>&1 || true
    "$UICACHE" -a >/dev/null 2>&1 || true
fi
exit 0
"""
    cbuf = io.BytesIO()
    with tarfile.open(fileobj=cbuf, mode='w:gz', format=tarfile.GNU_FORMAT) as tf:
        for name, data, mode in (('./control', control.encode(), 0o644), ('./postinst', postinst.encode(), 0o755)):
            tf.addfile(tarinfo(name, len(data), mode), io.BytesIO(data))
    with open(out, 'wb') as f:
        f.write(b'!<arch>\n')
        for name, data in (('debian-binary', b'2.0\n'), ('control.tar.gz', cbuf.getvalue()), ('data.tar.gz', dbuf.getvalue())):
            hdr = '%-16s%-12d%-6d%-6d%-8s%-10d' % (name, now, 0, 0, '100644', len(data))
            f.write(hdr.encode() + bytes([96]) + b'\n')
            f.write(data)
            if len(data) % 2: f.write(b'\n')
    print('built trollstorelite.deb', os.path.getsize(out), 'bytes')

def build_app():
    name='Dopamine'
    settings=settings_for(name)
    deploy=settings.get('IPHONEOS_DEPLOYMENT_TARGET','15.0')
    srcs=[s for s in sources_for(name) if s.endswith(('.m','.c','.S','.s','.mm','.cpp'))]
    print('app sources', len(srcs))
    extra=set(all_header_dirs()); extra.add(APP+'/Dopamine/Headers')
    inc=sorted(extra)
    objs_out=compile_target('Dopamine', srcs, deploy, inc, os.path.join(OBJ,'Dopamine'))
    appdir=os.path.join(PROD,'TrollTerminus.app')
    if os.path.exists(appdir): shutil.rmtree(appdir)
    os.makedirs(appdir)
    fws, others = framework_inputs('Dopamine')
    print('fws', fws); print('others', others)
    binp=os.path.join(appdir,'TrollTerminus')
    cmd=[CLANG,'-target','arm64-apple-ios%s'%deploy,'-isysroot',SDK,'-F'+PROD,'-F'+APP+'/Frameworks',
         '-L'+ROOT+'/BaseBin/.build','-L'+APP+'/Dopamine/Dependencies',
         '-Xlinker','-rpath','-Xlinker','@executable_path/Frameworks','-o',binp]+objs_out
    for f in fws: cmd+=['-framework',f]
    # resolve others: replace relative group paths
    realothers=[]
    for o in others:
        if o.startswith('-l'): realothers.append(o); continue
        if not os.path.exists(o):
            base=os.path.basename(o)
            for r,_,files in os.walk(APP):
                if base in files: o=os.path.join(r,base); break
        realothers.append(o)
    realothers.append('/home/superbot/work/libzstd-arm64.a')
    cmd+=realothers
    run(cmd)
    # Info.plist
    ip=os.path.join(APP,'Dopamine','Info.plist')
    pl=plistlib.load(open(ip,'rb'))
    gen={
      'CFBundleDevelopmentRegion':'en',
      'CFBundleDisplayName':'TrollTerminus Installer (TrollStore Lite)',
      'CFBundleExecutable':'TrollTerminus',
      'CFBundleIdentifier':'com.trollterminus.installer',
      'CFBundleInfoDictionaryVersion':'6.0',
      'CFBundleName':'TrollTerminus Installer',
      'CFBundleLocalizations':['en'],
      'CFBundlePackageType':'APPL',
      'CFBundleShortVersionString':'1.4.0',
      'CFBundleVersion':'10',
      'LSRequiresIPhoneOS':True,
      'MinimumOSVersion':'15.0',
      'UIDeviceFamily':[1,2],
      'CFBundleSupportedPlatforms':['iPhoneOS'],
      'DTPlatformName':'iphoneos',
      'DTSDKName':'iphoneos16.5',
      'NSPhotoLibraryUsageDescription':'TrollTerminus needs access to your photo library to pick a boot logo',
      'UIApplicationSupportsIndirectInputEvents':True,
      'UILaunchStoryboardName':'LaunchScreen',
      'UISupportedInterfaceOrientations':['UIInterfaceOrientationPortrait','UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'],
      'UISupportedInterfaceOrientations~ipad':['UIInterfaceOrientationPortrait','UIInterfaceOrientationPortraitUpsideDown','UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'],
      'UIFileSharingEnabled':True,
      'UILaunchScreen':{},
      'CFBundleIcons':{'CFBundlePrimaryIcon':{'CFBundleIconFiles':['Icon-60@2x','Icon-60@3x','Icon-Small@2x','Icon-Small@3x','Icon-76@2x','Icon-83.5@2x','Icon-40@2x','Icon-40@3x','Icon-29@2x','Icon-29@3x'],'CFBundleIconName':'AppIcon'}},
    }
    m=dict(gen); m.update(pl)
    # workflow's final tweaks (ensure)
    m['UIFileSharingEnabled']=True
    m['UILaunchScreen']={}
    with open(os.path.join(appdir,'Info.plist'),'wb') as f: plistlib.dump(m,f,fmt=plistlib.FMT_BINARY)
    open(os.path.join(appdir,'PkgInfo'),'w').write('APPL????')
    # resources
    for kind,nm,val in resources_for(name):
        if kind=='file':
            if val is None: continue
            v=val
            if not isinstance(v,str) or not os.path.exists(v):
                print('  skip missing resource', nm, v); continue
            if os.path.basename(v)=='Info.plist' and '/Resources/' in v: pass
            if v.endswith('.xcassets'):
                copy_assets(v, appdir); continue
            if os.path.isdir(v):
                print('  SKIP dir resource', v); continue
            shutil.copy2(v, os.path.join(appdir, os.path.basename(v)))
        else:
            # variant group: name, kids [(childid,'en.lproj/Localizable.strings'),...]
            if nm=='LaunchScreen.storyboard':
                continue
            for cid,cp in val:
                full=paths.get(cid)
                if not full or not isinstance(full,str) or not os.path.exists(full):
                    # try relative to app Dopamine dir
                    cand=os.path.join(APP,'Dopamine',cp)
                    full=cand if os.path.exists(cand) else None
                if full:
                    dst=os.path.join(appdir, cp)
                    os.makedirs(os.path.dirname(dst), exist_ok=True)
                    shutil.copy2(full,dst)

    # ---- English only: drop every localization except en.lproj ----
    for entry in os.listdir(appdir):
        if entry.endswith('.lproj') and entry not in ('en.lproj',):
            ep = os.path.join(appdir, entry)
            if os.path.isdir(ep): shutil.rmtree(ep)
            else: os.remove(ep)

    # ---- compile en.lproj/Localizable.strings to a binary plist (validates it too) ----
    lp = os.path.join(appdir, 'en.lproj', 'Localizable.strings')
    if os.path.exists(lp):
        try:
            print('compiled Localizable.strings:', compile_strings_to_binary(lp), 'keys')
        except Exception as e:
            raise SystemExit('Localizable.strings failed to compile: %s' % e)

    # ---- TrollTerminus branding + embedded TrollStore Lite ----
    for f in sorted(os.listdir(ROOT+'/Branding')):
        shutil.copy2(os.path.join(ROOT,'Branding',f), os.path.join(appdir,f))
    emb=os.path.join(appdir,'TrollStoreLite.app')
    if os.path.exists(emb): shutil.rmtree(emb)
    shutil.copytree(ROOT+'/Embedded/TrollStoreLite.app', emb)
    shutil.copy2(ROOT+'/Embedded/TrollStoreLiteIcon.png', os.path.join(appdir,'TrollStoreLiteIcon.png'))
    # iOS 27 exec fix: CS_ADHOC in the CodeDirectory of the app binary + root helper
    run([sys.executable, os.path.join(ROOT,'scripts','csadhoc.py'),
         os.path.join(emb,'TrollStoreLite'), os.path.join(emb,'trollstorehelper')])
    print('branding + embedded TrollStoreLite applied')
    # embed frameworks (remove headers)
    fwdst=os.path.join(appdir,'Frameworks'); os.makedirs(fwdst, exist_ok=True)
    for fw in ['DarkSword','Terminus','ClearSword','weightBufs','kfd','dmaFail','momentarius','multicast_bytecopy','Titan','badRecovery']:
        s=os.path.join(PROD, fw+'.framework'); d=os.path.join(fwdst, fw+'.framework')
        if os.path.exists(d): shutil.rmtree(d)
        shutil.copytree(s,d)
        h=os.path.join(d,'Headers')
        if os.path.exists(h): shutil.rmtree(h)
    for lib in ['libchoma.dylib','libjailbreak.dylib','libxpf.dylib']:
        shutil.copy2(os.path.join(ROOT,'BaseBin/.build',lib), os.path.join(appdir,lib))
    # carry over compiled assets/extra resources from the working Zenmine build
    oldapp='/home/superbot/work/out/Products/Zenmine.app'
    for rel in ['Assets.car','zenmine-ssh.tar','Base.lproj/LaunchScreen.storyboardc','Frameworks/weightBufs.framework/model_tmp.hwx','Frameworks/Titan.framework/Frameworks/libjailbreak.dylib','Frameworks/momentarius.framework/Frameworks/libjailbreak.dylib']:
        srcf=os.path.join(oldapp,rel); dstf=os.path.join(appdir,rel)
        if os.path.isdir(srcf):
            if os.path.exists(dstf): shutil.rmtree(dstf)
            shutil.copytree(srcf,dstf)
        elif os.path.exists(srcf):
            os.makedirs(os.path.dirname(dstf),exist_ok=True)
            shutil.copy2(srcf,dstf)


    build_trollstorelite_deb(appdir)
    print('app bundle ready')

def copy_assets(assets, appdir):
    # flatten imagesets: copy files as name[@2x][@3x].ext
    for root,dirs,files in os.walk(assets):
        if root.endswith('.imageset'):
            nm=os.path.basename(root)[:-len('.imageset')]
            cj=os.path.join(root,'Contents.json')
            scales={}
            if os.path.exists(cj):
                try:
                    d=json.load(open(cj))
                    for im in d.get('images',[]):
                        fn=im.get('filename'); sc=im.get('scale','1x')
                        if fn: scales[fn]=sc
                except Exception: pass
            for f in files:
                if f=='Contents.json': continue
                ext=os.path.splitext(f)[1]
                sc=scales.get(f,'1x')
                suffix='' if sc=='1x' else '@'+sc
                shutil.copy2(os.path.join(root,f), os.path.join(appdir, nm+suffix+ext))
    # app icons: copy to root
    icdir=os.path.join(assets,'AppIcon_Purple.appiconset')
    if os.path.isdir(icdir):
        for f in os.listdir(icdir):
            if f.endswith('.png'):
                shutil.copy2(os.path.join(icdir,f), os.path.join(appdir, f))


def package_ipa():
    appdir=os.path.join(PROD,'TrollTerminus.app')
    dist=os.path.join(ROOT,'dist'); os.makedirs(dist,exist_ok=True)
    ipa=os.path.join(dist,'TrollTerminus-unsigned.ipa')
    if os.path.exists(ipa): os.remove(ipa)
    # Repack with Info-ZIP (zip -r) so the archive carries explicit directory
    # entries (Payload/, Payload/TrollTerminus.app/, ...) and the exact layout
    # of an Xcode-exported IPA - eSign refuses archives without them.
    stage=os.path.join(dist,'_stage')
    if os.path.exists(stage): shutil.rmtree(stage)
    os.makedirs(os.path.join(stage,'Payload'))
    shutil.copytree(appdir, os.path.join(stage,'Payload','TrollTerminus.app'), symlinks=True)
    zipbin=shutil.which('zip') or '/home/superbot/opt/usr/bin/zip'
    subprocess.run([zipbin,'-r','-6','-q',ipa,'Payload'], cwd=stage, check=True)
    shutil.rmtree(stage)
    h=hashlib.sha256(open(ipa,'rb').read()).hexdigest()
    open(ipa+'.sha256','w').write(h+'  TrollTerminus-unsigned.ipa\n')
    ws='/space/spaces/sp_mya3jsgkmgsiuy/work'
    if os.path.isdir(ws):
        shutil.copy2(ipa, os.path.join(ws,'TrollTerminus-unsigned.ipa'))
        shutil.copy2(ipa+'.sha256', os.path.join(ws,'TrollTerminus-unsigned.ipa.sha256'))
    print('IPA', ipa, os.path.getsize(ipa), h)

if __name__=='__main__':
    build_app()
    package_ipa()
