#!/usr/bin/env python3
# Child of the UI: restore hardware settings on EOF, including UI crashes.
import sys, pathlib, subprocess, signal, os
saved={}
def write(p,v):
    try: p.write_text(v); return True
    except OSError: return subprocess.run(['sudo','-n','tee',str(p)],input=v,text=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode==0

def change(p,v):
    try: old=p.read_text().strip()
    except OSError: return False
    if p.name=='trigger': old=next((x[1:-1] for x in old.split() if x.startswith('[')), 'none')
    if p not in saved: saved[p]=old
    try: return write(p,v)
    except OSError: return False

def restore():
    for p,v in reversed(list(saved.items())):
        try: write(p,v)
        except OSError: pass
    saved.clear()

def stop(*args): raise SystemExit
for sig in (signal.SIGTERM,signal.SIGINT,signal.SIGHUP): signal.signal(sig,stop)
try:
    for line in sys.stdin:
        cmd=line.strip()
        if cmd=='on': restore()
        elif cmd.startswith('off'):
            for p in pathlib.Path('/sys/class/backlight').glob('*/brightness'): change(p,'0')
            if cmd=='off-led':
                for d in pathlib.Path('/sys/class/leds').glob('*'):
                    if not any(x in d.name.lower() for x in ('heartbeat','power','status')): continue
                    if (d/'trigger').exists(): change(d/'trigger','none')
                    change(d/'brightness','0')
        elif cmd=='quit': break
finally:
    restore()
    try: pathlib.Path(".deepos/screen-off").write_text("0\n")
    except OSError: pass
