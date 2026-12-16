"""Independent MPV and FFmpeg/ALSA PCM backends; no system changes."""
import os, sys, time, signal, hashlib, shutil, subprocess
from pathlib import Path

def run(backend, filename, env, volume, paused, stopping):
    s=Path('.deepos'); track=Path(filename)
    required=['mpv'] if backend=='mpv' else ['ffmpeg','aplay']
    for name in required:
        if not shutil.which(name):
            print('Missing audio dependency:',name,flush=True); return 1
    device='plug:dmix'
    try:
        if 'dmixer' in subprocess.run(['aplay','-L'],capture_output=True,text=True,timeout=3).stdout.splitlines(): device='plug:dmixer'
    except (OSError,subprocess.TimeoutExpired): pass
    print('DeepMusic 8.2',backend,device,flush=True)
    key=hashlib.sha256((str(track)+str(track.stat().st_mtime_ns)).encode()).hexdigest()
    for name in ('title','artist','album','cover-id','duration','position','spectrum'):
        (s/name).unlink(missing_ok=True)
    analysis=subprocess.Popen([sys.executable,str(Path(__file__).with_name('analyze.py')),filename],env=env,start_new_session=True)
    children=[]; position=0.; last=time.monotonic(); old=None
    def put(name,value):
        tmp=s/(name+'.play.tmp'); tmp.write_text(str(value)+'\n'); tmp.replace(s/name)
    def stop():
        for p in reversed(children):
            if p.poll() is None: p.terminate()
        for p in children:
            try: p.wait(timeout=2)
            except subprocess.TimeoutExpired: p.kill(); p.wait()
        children.clear()
    def start(v):
        if backend=='mpv':
            children.append(subprocess.Popen(['mpv','--no-config','--no-video','--ao=alsa','--audio-device=alsa/'+device,'--start='+str(position),'--volume='+str(round(v*100/256)),'--no-terminal','--',filename],env=env,stdin=subprocess.DEVNULL))
        else:
            decoder=subprocess.Popen(['ffmpeg','-nostdin','-v','error','-ss',str(position),'-i',filename,'-vn','-af','volume='+str(v/256),'-f','s16le','-ac','2','-ar','48000','pipe:1'],stdout=subprocess.PIPE,env=env)
            children.append(decoder)
            try: children.append(subprocess.Popen(['aplay','-q','-D',device,'-t','raw','-f','S16_LE','-c','2','-r','48000'],stdin=decoder.stdout,env=env))
            finally: decoder.stdout.close()
    try:
        while not stopping():
            now=time.monotonic()
            if children: position+=now-last
            last=now
            if children and children[-1].poll() is not None:
                return children[-1].returncode
            v=volume(); seek=False
            try:
                delta=int((s/'seek').read_text()); (s/'seek').unlink(); position=max(0,position+delta); seek=True
            except (OSError,ValueError): pass
            if paused(): stop()
            elif not children or seek or v!=old:
                stop(); start(v); old=v; last=time.monotonic()
            put('position',round(position,2))
            try:
                if (s/'screen-off').exists() and (s/'screen-off').read_text().strip()=='1': raise OSError('screen off')
                with (s/'cache'/key/'bands.bin').open('rb') as f:
                    f.seek(int(position*10)*24); row=f.read(24)
                if len(row)==24: put('spectrum',' '.join(map(str,row)))
            except OSError: pass
            time.sleep(.2)
        return 0
    finally:
        stop()
        if analysis.poll() is None:
            os.killpg(analysis.pid,signal.SIGTERM); analysis.wait()
