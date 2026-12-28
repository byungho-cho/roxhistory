from pathlib import Path
import sys,shutil,json,hashlib,re,subprocess,csv
out=Path(sys.argv[1])
root=Path('game')
intro=Path(sys.argv[2])
packs=out/'content'
times=json.loads((out/'times.json').read_text())
relics=json.loads((out/'relics.json').read_text('utf8'))
def sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def duration(file):
    with file.open('rb') as f:
        init=f.read(100)
        f.seek(max(0,file.stat().st_size-150000))
        tail=f.read()
    at=tail.rindex(b'OggS')
    gran=int.from_bytes(tail[at+6:at+14],'little')
    if file.suffix=='.ogg':
        i=init.index(b'vorbis')
        return gran/int.from_bytes(init[i+11:i+15],'little')
    i=init.index(b'theora')-1
    shift=(int.from_bytes(init[i+40:i+42],'big')>>5)&31
    assert int.from_bytes(init[i+14:i+17],'big')==1280
    return ((gran>>shift)+(gran%2**shift))*int.from_bytes(init[i+26:i+30],'big')/int.from_bytes(init[i+22:i+26],'big')
def finish_still(file,secs):
    # Theora emits zero-length packets for duplicate frames. FFmpeg omits
    # these at EOF. Restore only those final holds, with no re-encoding.
    missing=round((secs-duration(file))*24)
    if missing==0:return
    assert 0<missing<=8,(file,missing)
    with file.open("rb") as f:
        f.seek(-70000,2)
        tail=f.read()
    page=bytearray(tail[tail.rindex(b"OggS"):])
    count=page[26]
    g=int.from_bytes(page[6:14],"little")
    assert page[5]&4 and len(page)==27+count+sum(page[27:27+count]) and (g&63)+missing<64 and count+missing<=255
    assert page[26+count]<255
    at=file.stat().st_size-len(page)
    page[6:14]=(g+missing).to_bytes(8,"little")
    page[26]+=missing
    page[27+count:27+count]=bytes(missing)
    page[22:26]=bytes(4)
    crc=0
    for b in page:
        crc^=b<<24
        for _ in range(8):
            crc=((crc<<1)^(0x04c11db7 if crc&0x80000000 else 0))&0xffffffff
    page[22:26]=crc.to_bytes(4,"little")
    with file.open("r+b") as f:
        f.seek(at)
        f.write(page)
for n in range(1,5):
    folder=intro/f'CH{n:02}'
    dst=out/'sources'/folder.name
    dst.mkdir(exist_ok=True)
    items=[p for p in next(folder.glob('02_*')).rglob('*') if p.suffix in ['.ogv','.ogg']]
    assert len(items)==4
    manifest='\n'.join(p.read_text(encoding='utf-8-sig') for p in [*folder.glob('*.csv'),*folder.glob('02_*/**/SHA256SUMS.txt')])
    for p in items:
        slot='closing' if 'closing' in p.name or p.name.startswith('end') else 'opening'
        assert sha(p) in manifest.lower(),p
        f=dst/(slot+p.suffix)
        shutil.copyfile(p,f)
        print(n,p.name,round(duration(f),3),flush=True)
        if n==1:
            target=root/('assets/video/chapter-one/'+('intro.ogv' if p.suffix=='.ogv' else 'chapter1_voice.ogg') if slot=='opening' else 'assets/dawn158/'+('end1.ogv' if p.suffix=='.ogv' else 'end1_mix.ogg'))
            if sha(target)!=sha(p):shutil.copyfile(p,target)
manifest={}
for n in range(1,31):
    dst=out/'sources'/f'CH{n:02}'
    if n>5 and "partial" in sys.argv:continue
    row=dict(files={},duration={},relics=relics.get(str(n),{}))
    files=[]
    for slot in ['opening','closing']:
        video=dst/(slot+'.ogv')
        audio=dst/(slot+'.ogg')
        if n>=5:finish_still(video,times[str(n)][slot])
        t=duration(video)
        print(n,slot,t,duration(audio),flush=True)
        assert abs(t-duration(audio))<.085 and (n<5 or abs(t-times[str(n)][slot])<.001)
        row['duration'][slot]=round(t,6)
        files.extend([video,audio])
    files+=sorted(dst.glob('*.png'))
    assert len(files)==(8 if n>=6 else 4)
    if n>1:
        pack=packs/f'chapter{n:02}.bin'
        with pack.open('wb') as fp:
            for f in files:
                row['files'][f.name]=[f.stat().st_size,sha(f)]
                with f.open('rb') as stream:shutil.copyfileobj(stream,fp)
        row.update(size=pack.stat().st_size,sha=sha(pack),name=pack.name)
    manifest[str(n)]=row
if len(manifest)==30 or "partial" in sys.argv:
    (root/'data/content650.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=1),encoding='utf8')
