import sys, subprocess, json, os, math, struct, hashlib
from pathlib import Path
s=Path('.deepos'); track=Path(sys.argv[1]); cache=s/'cache'; cache.mkdir(exist_ok=True)
key=hashlib.sha256((str(track)+str(track.stat().st_mtime_ns)).encode()).hexdigest(); c=cache/key; c.mkdir(exist_ok=True)
def put(name,value):
 p=s/(name+'.meta.tmp'); p.write_text(str(value).replace('\n',' ')+'\n'); p.replace(s/name)
def run(args): return subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,check=True).stdout
try:
 meta=json.loads(run(['ffprobe','-v','error','-show_format','-of','json',str(track)]))['format']; tags={k.lower():v for k,v in meta.get('tags',{}).items()}
except Exception: meta={}; tags={}
for k,v in [('title',tags.get('title',track.stem)),('artist',tags.get('artist','')),('album',tags.get('album','')),('duration',meta.get('duration',0))]: put(k,v)
cover=c/'cover.jpg'
if not cover.exists():
 for source in [track,track.with_suffix('.jpg'),track.with_suffix('.png'),track.parent/'cover.jpg',track.parent/'folder.jpg']:
  if not source.exists(): continue
  try:
   run(['ffmpeg','-nostdin','-v','error','-y','-i',str(source),'-map','0:v:0','-frames:v','1','-vf','scale=190:190:force_original_aspect_ratio=decrease,pad=190:190:(ow-iw)/2:(oh-ih)/2',str(cover)])
   if cover.stat().st_size: break
  except Exception: pass
if cover.exists() and cover.stat().st_size:
 tmp=s/'cover.tmp'; tmp.write_bytes(cover.read_bytes()); tmp.replace(s/'cover.jpg'); put('cover-id',key)
else: put('cover-id','')
# Analyze PCM offline, 10 frames/sec; no sound device is opened.
output=c/'bands.bin'
if not output.exists():
 tmp=c/'bands.tmp'; proc=None
 try:
  proc=subprocess.Popen(['ffmpeg','-nostdin','-v','error','-i',str(track),'-vn','-ac','1','-ar','22050','-f','s16le','-'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
  coeff=[2*math.cos(2*math.pi*55*(160**(k/23))/22050) for k in range(24)]; window=[.5-.5*math.cos(2*math.pi*i/1023) for i in range(1024)]
  with tmp.open('wb') as f:
   while True:
    raw=proc.stdout.read(4410)
    if len(raw)<2048: break
    samples=struct.unpack('<1024h',raw[:2048]); x=[a*b/32768 for a,b in zip(samples,window)]; row=[]
    for a in coeff:
     u=v=0.
     for z in x: u,v=z+a*u-v,u
     row.append(min(100,int(220*math.sqrt(math.sqrt(max(0,u*u+v*v-a*u*v))/1024))))
    f.write(bytes(row))
  if proc.wait()==0: tmp.replace(output)
 finally:
  if proc and proc.poll() is None: proc.terminate(); proc.wait()
  tmp.unlink(missing_ok=True)
