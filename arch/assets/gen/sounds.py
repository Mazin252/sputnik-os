# Original Sputnik notification sounds, synthesised: two soft glass tones (and the beep of 1957 as an option). sounds.py <out dir>
import sys, os, wave, numpy as np
OUT = sys.argv[1]; R = 48000; os.makedirs(OUT, exist_ok=True)
def tone(f, d, at, total, amp=.5, parts=((1, 1), (2.01, .35), (3.02, .12), (4.6, .05)), decay=7):
    t = np.arange(int(R*d))/R; w = sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-t*decay*(.7+.3*k)) for k, a in parts); w *= np.minimum(1, t/.006)*np.minimum(1, (d-t)/.03)
    o = np.zeros(int(R*total)); i = int(R*at); o[i:i+len(w)] += w*amp; return o
def save(n, a):
    a = a/np.abs(a).max()*.55; l = np.stack([a, np.roll(a, 90)*.96], 1)
    with wave.open(f'{OUT}/{n}.wav', 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(R); f.writeframes((l*32767).astype('<i2').tobytes())
save('orbit', tone(880, .55, 0, .75) + tone(1318.5, .6, .11, .75, .42))
save('glass', tone(1568, .5, 0, .55, parts=((1, 1), (2.76, .3), (5.4, .1)), decay=9))
save('beep', tone(1005, .16, 0, .5, parts=((1, 1),), decay=0) + tone(1005, .16, .3, .5, parts=((1, 1),), decay=0))
