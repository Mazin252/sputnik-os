#!/usr/bin/env python3
"""Boots a Sputnik ISO in QEMU/KVM without 3D and takes screenshots. Runs inside the Arch build environment.
   qemu_test.py ISO OUTDIR [--bios|--uefi] [--usb] [--mem MB] [--at 20,40,60] [--keys "40:ret,50:meta_l"]"""
import argparse, json, os, socket, subprocess, sys, time
p = argparse.ArgumentParser(); p.add_argument('iso'); p.add_argument('out'); p.add_argument('--uefi', action='store_true'); p.add_argument('--bios', action='store_true')
p.add_argument('--mem', default='4096'); p.add_argument('--at', default='6,12,20,30,45,60'); p.add_argument('--keys', default=''); p.add_argument('--usb', action='store_true', help='attach the ISO as a USB flash drive, not as a DVD'); a = p.parse_args()
os.makedirs(a.out, exist_ok=True); qs = '/tmp/qmp.sock'
if os.path.exists(qs): os.unlink(qs)
cmd = ['qemu-system-x86_64', '-enable-kvm', '-cpu', 'host', '-smp', '4', '-m', a.mem, '-cdrom', a.iso, '-boot', 'd', '-display', 'none', '-device', 'virtio-vga', '-qmp', f'unix:{qs},server,nowait',
       '-nic', 'user,model=virtio-net-pci', '-device', 'virtio-tablet-pci', '-device', 'virtio-keyboard-pci', '-serial', f'file:{a.out}/serial.log']
if a.uefi:
    v = '/tmp/vars.fd'; subprocess.run(['cp', '/usr/share/edk2/x64/OVMF_VARS.4m.fd', v], check=True)
    cmd += ['-drive', 'if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd', '-drive', f'if=pflash,format=raw,file={v}']
if a.usb:
    i = cmd.index('-cdrom'); cmd[i:i + 4] = ['-drive', f'if=none,id=stick,format=raw,readonly=on,file={a.iso}', '-device', 'qemu-xhci', '-device', 'usb-storage,drive=stick,removable=on,bootindex=0']
q = subprocess.Popen(cmd); t0 = time.time()
for _ in range(50):
    try: s = socket.socket(socket.AF_UNIX); s.connect(qs); break
    except OSError: time.sleep(.2)
f = s.makefile('rw'); f.readline()
def c(x, **k): f.write(json.dumps({'execute': x, 'arguments': k}) + '\n'); f.flush(); return next(json.loads(l) for l in iter(f.readline, '') if 'event' not in json.loads(l))
c('qmp_capabilities')
ev = [(float(x), 'shot', None) for x in a.at.split(',') if x] + [(float(x.split(':')[0]), 'key', x.split(':')[1]) for x in a.keys.split(',') if x]
for t, k, v in sorted(ev):
    time.sleep(max(0, t - (time.time() - t0)))
    if q.poll() is not None: print('qemu ended', q.returncode); sys.exit(1)
    if k == 'shot': n = f'{a.out}/{int(t):03d}s.png'; r = c('screendump', filename=n, format='png'); print(n, r.get('error', 'ok'))
    else: c('send-key', keys=[{'type': 'qcode', 'data': d} for d in v.split('+')])
c('quit'); q.wait()
