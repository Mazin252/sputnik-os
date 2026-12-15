#!/usr/bin/env python3
"""Puts the dual-boot tutorial together. Runs in the Arch build environment: make.py WORKDIR OUT.mp4
WORKDIR holds cards/ (cards.py), tut.mp4 (the installer, recorded with wf-recorder), marks, and w1/ s1/ s2/ (frames of the boot menu and the login, rfb.py)"""
import glob, os, subprocess, sys
W, out = sys.argv[1:3]; P = '/tmp/tutparts'; os.makedirs(P, exist_ok=True); parts = []
def ff(*a): subprocess.run(['ffmpeg', '-y', '-v', 'error', *map(str, a)], check=True)
ENC = ['-r', '30', '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p', '-video_track_timescale', '15360']
def dur(f): return float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f]))
def add(name): parts.append(f'{P}/{name}.mp4'); return parts[-1]
def card(n, sec):
    ff('-loop', 1, '-framerate', 30, '-t', sec, '-i', f'{W}/cards/{n}.png', '-vf', f'fade=in:d=0.4,fade=out:st={sec - .4}:d=0.4,format=yuv420p', *ENC, add('card' + n))
def screen(name, src, cap, speed):      # src: ffmpeg input arguments and its length
    args, sec = src; t = sec / speed
    ff(*args, '-loop', 1, '-i', f'{W}/cards/bg.png', '-loop', 1, '-i', f'{W}/cards/{cap}.png', '-filter_complex',
       f'[0:v]setpts=(PTS-STARTPTS)/{speed},fps=30,scale=1536:960:force_original_aspect_ratio=decrease:flags=lanczos,pad=1536:960:(ow-iw)/2:(oh-ih)/2[v];[1:v][v]overlay=192:0:shortest=0[a];[a][2:v]overlay=0:0,format=yuv420p', '-t', f'{t:.3f}', *ENC, add(name))
rec = f'{W}/tut.mp4'; M = {l.split()[1]: float(l.split()[0]) for l in open(f'{W}/marks')}; off = dur(rec) - (M['done'] + 5.3); print('recording offset', round(off, 2))
def r(a, b): return (['-ss', f'{a + off:.3f}', '-t', f'{b - a:.3f}', '-i', rec], b - a)
def frames(d, a, b):
    fs = sorted(glob.glob(f'{W}/{d}/*.png')); ts = [float(os.path.basename(f)[:-4]) for f in fs]; l = f'{P}/{d}_{int(a * 100)}.txt'; first = max([i for i, t in enumerate(ts) if t <= a] or [0]); now = a
    with open(l, 'w') as o:
        for i in range(first, len(fs)):
            if ts[i] >= b: break
            end = min(b, ts[i + 1] if i + 1 < len(fs) else b)
            if end > now: o.write(f"file '{fs[i]}'\nduration {end - now:.3f}\n"); now = end; last = fs[i]
        o.write(f"file '{last}'\n")
    return (['-f', 'concat', '-safe', '0', '-i', l], b - a)
card('01', 5); card('02', 12); card('03', 15); card('04', 11); card('05', 10)
screen('welcome', r(1.5, M['lang'] - 3), 'c_welcome', 1.1)
screen('lang', r(M['lang'] - 3, M['kb']), 'c_lang', 1.6); screen('kb', r(M['kb'], M['zone']), 'c_kb', 1.6); screen('zone', r(M['zone'], M['disk']), 'c_zone', 1.8)
screen('disk', r(M['disk'], M['dual'] - 2), 'c_disk', 1.2); screen('dual', r(M['dual'] - 2, M['account']), 'c_dual', 1.3); screen('account', r(M['account'], M['summary']), 'c_account', 2)
screen('summary', r(M['summary'], M['install'] + .5), 'c_summary', 1.3); screen('install', r(M['install'] + .5, M['done'] - 1), 'c_install', 22); screen('done', r(M['done'], M['done'] + 4.8), 'c_done', .7)
screen('menu', frames('w1', 8.6, 11.9), 'c_menu', .5); screen('menu2', frames('s1', 11, 13.2), 'c_menu', .7); screen('boot', frames('s1', 31, 84), 'c_boot', 7); screen('login', frames('s2', 0, 23), 'c_boot', 1.8)
card('99', 12)
open(f'{P}/all.txt', 'w').write(''.join(f"file '{p}'\n" for p in parts))
ff('-f', 'concat', '-safe', '0', '-i', f'{P}/all.txt', '-c', 'copy', '-movflags', '+faststart', out); t = 0
for p in parts: print(f'{t:7.1f}  {os.path.basename(p)}'); t += dur(p)
print('total', round(t, 1), 's', os.path.getsize(out) // 1024, 'KiB')
