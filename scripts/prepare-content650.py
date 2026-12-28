"""Validate 00390 masters and prepare pure data files for the Android release."""
import sys, json, zipfile, hashlib, subprocess, concurrent.futures, csv, shutil, re
from pathlib import Path
d,out,ff=map(Path,sys.argv[1:])
src=out/'sources'
src.mkdir(exist_ok=True)
packs=out/'content'
packs.mkdir(exist_ok=True)
def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream,'sha256').hexdigest()
jobs=[]
relics={}
times={}
for line in next(d.glob('00*.md')).read_text(encoding='utf-8-sig').splitlines():
    if not re.match(r'^[a-f0-9]{64} ',line):continue
    h,name=line.split(None,1)
    p=d/name.strip()
    assert sha(p)==h,name
    with zipfile.ZipFile(p) as z:
        if 'MASTER_INDEX.json' in z.namelist():
            for ch in json.loads(z.read('MASTER_INDEX.json')):
                n=ch['chapter']
                for part in ch['parts']:
                    key=part['part']
                    assert abs(part['duration_delta_s'])<.042
                    times.setdefault(n,{})[key]=part['video']['duration']
                    for kind in ('audio','video'):
                        rec=part[kind]
                        file=Path(z.extract(rec['entry'],src))
                        assert sha(file)==rec['sha256']
                        jobs.append((file,n,key,kind,part['video']['duration']))
        elif 'ASSET_INDEX.json' in z.namelist():
            labels=json.loads(z.read('CH06-08/labels.json'))
            for obj in json.loads(z.read('ASSET_INDEX.json')):
                n,slot=obj['chapter'],obj['slot']
                name=labels[f'CH{n:02}'][slot] if n<9 else json.loads(z.read(f'CH{n:02}/{slot}/source.json'))['name']
                relics.setdefault(n,{})[slot]=name
                for rec in obj['files']:
                    data=z.read(rec['entry'])
                    assert hashlib.sha256(data).hexdigest()==rec['sha256']
                    typ=Path(rec['entry']).stem
                    if typ in ['game_icon','reconstruction']:
                        dest=src/f'CH{n:02}'
                        dest.mkdir(exist_ok=True)
                        (dest/f'{slot}_{typ}.png').write_bytes(data)
        else:assert z.testzip() is None
    print('verified',p.name,flush=True)
assert len(jobs)==104 and len(relics)==25
voice=Path('game/assets/ayun650')
voice.mkdir(exist_ok=True)
for row in csv.DictReader((d/'voice_manifest.csv').open(encoding='utf-8-sig')):
    p=d/row['asset_path']
    assert sha(p)==row['sha256']
    shutil.copyfile(p,voice/p.name)
(out/'times.json').write_text(json.dumps(times))
(out/'relics.json').write_text(json.dumps(relics,ensure_ascii=False),encoding='utf8')
def encode(job):
    p,n,key,kind,secs=job
    audio=kind=='audio'
    f=src/f'CH{n:02}'/(key+('.ogg' if audio else '.ogv'))
    tmp=f.with_name('tmp_'+f.name)
    if not f.exists():
        frames=round(secs*24)
    args=['-vn','-af','apad','-t',str(secs),'-c:a','libvorbis','-q:a','5'] if audio else ['-an','-vf','fps=24,tpad=stop_mode=clone:stop_duration=1','-frames:v',str(frames),'-force_key_frames',str((frames-1)/24),'-c:v','libtheora','-pix_fmt','yuv420p','-q:v','7','-g','48']
        subprocess.run([ff,'-v','error','-y','-threads','2','-i',p,*args,tmp],check=True)
        tmp.replace(f)
    print(f, f.stat().st_size,flush=True)
with concurrent.futures.ThreadPoolExecutor(7) as pool:
    list(pool.map(encode,jobs))
