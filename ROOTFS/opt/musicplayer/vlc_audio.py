#!/usr/bin/env python3
import os, sys, signal, subprocess, shutil, time, hashlib
from pathlib import Path
s=Path('.deepos'); desired=False; stopping=False

def sig(n,f):
    global desired,stopping
    if n==signal.SIGUSR1: desired=True
    elif n==signal.SIGUSR2: desired=False
    else: stopping=True
for n in (signal.SIGUSR1,signal.SIGUSR2,signal.SIGTERM,signal.SIGINT): signal.signal(n,sig)
def volume():
    try: return max(0,min(256,round(int((s/'volume').read_text())*256/32768)))
    except (OSError,ValueError): return 94
vlc=shutil.which('cvlc') or shutil.which('vlc')
env=os.environ.copy(); env.pop('LD_LIBRARY_PATH',None); env.pop('SDL_AUDIODRIVER',None)
try: backend=(s/'audio-backend').read_text().strip()
except OSError: backend='dmix'
if backend not in ('dmix','pulse','default','mpv','native'): backend='dmix'
if backend in ('mpv','native'):
    from alternate_audio import run
    sys.exit(run(backend, sys.argv[2], env, volume, lambda: desired, lambda: stopping))
if not vlc: sys.exit('VLC not installed')
opts=['--aout=alsa']
if backend=='dmix':
    # Prefer existing ArkOS mixer if configured; otherwise standard ALSA dmix.
    try: devices=subprocess.run(['aplay','-L'],capture_output=True,text=True,timeout=3).stdout.splitlines()
    except (OSError,subprocess.TimeoutExpired): devices=[]
    device='plug:dmixer' if 'dmixer' in devices else 'plug:dmix'
    opts+=['--alsa-audio-device='+device]
elif backend=='pulse': opts=['--aout=pulse']
print('DeepMusic 8.2:',backend,opts,flush=True)
p=subprocess.Popen([vlc,'-I','rc','--rc-fake-tty','--no-video','--no-one-instance','--no-loop','--no-repeat','--play-and-exit',*opts,'--',sys.argv[2]],stdin=subprocess.PIPE,env=env)
def send(cmd):
    try: p.stdin.write((cmd+'\n').encode()); p.stdin.flush()
    except (BrokenPipeError,OSError): pass
track=Path(sys.argv[2]); key=hashlib.sha256((str(track)+str(track.stat().st_mtime_ns)).encode()).hexdigest()
for name in ('title','artist','album','cover-id','duration','position','spectrum'):
    (s/name).unlink(missing_ok=True)
analysis=subprocess.Popen([sys.executable,str(Path(__file__).with_name('analyze.py')),str(track)],env=env,start_new_session=True)
paused=False; old=None; position=0.; last=time.monotonic()
def put(name,value):
    tmp=s/(name+'.play.tmp'); tmp.write_text(str(value)+'\n'); tmp.replace(s/name)
try:
    while p.poll() is None and not stopping:
        now=time.monotonic()
        if not paused: position+=now-last
        last=now; put('position',round(position,2))
        try:
            if (s/'screen-off').exists() and (s/'screen-off').read_text().strip()=='1': raise OSError('screen off')
            with (s/'cache'/key/'bands.bin').open('rb') as f:
                f.seek(int(position*10)*24); row=f.read(24)
            if len(row)==24: put('spectrum',' '.join(map(str,row)))
        except OSError: pass
        v=volume()
        if v!=old: send('volume '+str(v)); old=v
        if paused!=desired: send('pause'); paused=desired
        try:
            delta=int((s/'seek').read_text()); (s/'seek').unlink(); position=max(0,position+delta); send('seek '+str(int(position)))
        except (OSError,ValueError): pass
        time.sleep(.2)
finally:
    if analysis.poll() is None:
        os.killpg(analysis.pid,signal.SIGTERM); analysis.wait()
    if p.poll() is None:
        p.terminate()
        try: p.wait(timeout=3)
        except subprocess.TimeoutExpired: p.kill(); p.wait()
sys.exit(0 if stopping else p.returncode)
