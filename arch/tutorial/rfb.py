"""rfb.py OUT seconds [key@second,...]: minimal VNC client. Saves changed frames of the VM's screen as OUT/00012.34.png and presses keys"""
import socket, struct, sys, time, os
from PIL import Image
out, secs = sys.argv[1], float(sys.argv[2]); keys = [(float(k.split('@')[1]), k.split('@')[0]) for k in (sys.argv[3].split(',') if len(sys.argv) > 3 else [])]
os.makedirs(out, exist_ok=True); K = {'down': 0xff54, 'up': 0xff52, 'enter': 0xff0d, 'esc': 0xff1b}
t0 = time.time()
while True:
    try: s = socket.create_connection(('127.0.0.1', 5977), 3); break
    except OSError:
        if time.time() - t0 > 60: raise
        time.sleep(.2)
def rd(n):
    b = bytearray()
    while len(b) < n:
        c = s.recv(min(1 << 20, n - len(b)))
        if not c: raise EOFError
        b += c
    return bytes(b)
rd(12); s.sendall(b'RFB 003.008\n'); n = rd(1)[0]; types = rd(n); assert 1 in types, types
s.sendall(b'\x01'); assert rd(4) == b'\0\0\0\0'; s.sendall(b'\x01')
w, h = struct.unpack('>HH', rd(4)); rd(16); rd(struct.unpack('>I', rd(4))[0])
s.sendall(struct.pack('>BxxxBBBBHHHBBBxxx', 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0)); s.sendall(struct.pack('>BxHii', 2, 2, 0, -223))
img = Image.new('RGB', (w, h)); t0 = time.time(); last = None
def ask(inc): s.sendall(struct.pack('>BBHHHH', 3, inc, 0, 0, w, h))
ask(0); s.settimeout(.25); n = 0
while time.time() - t0 < secs:
    while keys and time.time() - t0 >= keys[0][0]:
        k = keys.pop(0)[1]
        for c in (open('tp.txt').read().strip() if k == 'pass' else [k]):
            for d in (1, 0): s.sendall(struct.pack('>BBxxI', 4, d, ord(c) if k == 'pass' else K[k])); time.sleep(.03)
    try: m = s.recv(1)
    except TimeoutError: continue
    if not m: break
    s.settimeout(20); m = m[0]
    if m == 0:
        rd(1); ch = False
        for _ in range(struct.unpack('>H', rd(2))[0]):
            x, y, rw, rh, e = struct.unpack('>HHHHi', rd(12))
            if e == -223: w, h = rw, rh; img = Image.new('RGB', (w, h)); ask(0); continue
            assert e == 0, e
            if rw and rh: img.paste(Image.frombuffer('RGB', (rw, rh), rd(rw * rh * 4), 'raw', 'BGRX', 0, 1), (x, y)); ch = True
        if ch: img.save(f'{out}/{time.time() - t0:08.2f}.png', compress_level=1); n += 1
        time.sleep(.03); ask(1)
    elif m == 1: rd(5 - 2 + 0); c = struct.unpack('>H', rd(2))[0]; rd(6 * c)
    elif m == 3: rd(3); rd(struct.unpack('>I', rd(4))[0])
    s.settimeout(.25)
print(n, 'frames', w, h)
