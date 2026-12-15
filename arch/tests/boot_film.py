#!/usr/bin/env python3
"""Boots an ISO in QEMU as a USB FLASH DRIVE (or CD) and films the start.  Runs in any Linux with KVM.
   boot_film.py ISO OUTDIR [--uefi OVMF_CODE OVMF_VARS] [--cd] [--secs 70] [--fps 5] [--mem 2048] [--smp 2]"""
import argparse, json, os, socket, subprocess, sys, time
p = argparse.ArgumentParser(); p.add_argument('iso'); p.add_argument('out'); p.add_argument('--uefi', nargs=2); p.add_argument('--cd', action='store_true')
p.add_argument('--secs', type=float, default=70); p.add_argument('--fps', type=float, default=5); p.add_argument('--mem', default='2048'); p.add_argument('--smp', default='2'); p.add_argument('--kernel', nargs=3, metavar=('VMLINUZ', 'INITRD', 'CMDLINE')); p.add_argument('--vga', default='virtio'); p.add_argument('--ssh', default=''); a = p.parse_args()
os.makedirs(a.out, exist_ok=True); qs = f'/tmp/qmp{os.getpid()}.sock'
cmd = ['qemu-system-x86_64', '-enable-kvm', '-cpu', 'host', '-smp', a.smp, '-m', a.mem, '-display', 'none', '-vga', a.vga, '-qmp', f'unix:{qs},server,nowait', '-nic', 'user,model=virtio-net-pci' + (f',hostfwd=tcp::{a.ssh}-:22' if a.ssh else ''), '-serial', f'file:{a.out}/serial.log']
if a.cd: cmd += ['-cdrom', a.iso, '-boot', 'd']
else: cmd += ['-device', 'qemu-xhci', '-drive', f'if=none,id=stick,format=raw,readonly=on,file={a.iso}', '-device', 'usb-storage,drive=stick,removable=on,bootindex=1']
if a.uefi:
    v = f'/tmp/vars{os.getpid()}.fd'; subprocess.run(['cp', a.uefi[1], v], check=True)
    cmd += ['-machine', 'q35', '-drive', f'if=pflash,format=raw,readonly=on,file={a.uefi[0]}', '-drive', f'if=pflash,format=raw,file={v}']
if a.kernel: cmd += ['-kernel', a.kernel[0], '-initrd', a.kernel[1], '-append', a.kernel[2]]
q = subprocess.Popen(cmd)
for _ in range(60):
    try: s = socket.socket(socket.AF_UNIX); s.connect(qs); break
    except OSError: time.sleep(.2)
f = s.makefile('rw'); f.readline()
def c(x, **k):
    f.write(json.dumps({'execute': x, 'arguments': k}) + '\n'); f.flush()
    for l in iter(f.readline, ''):
        r = json.loads(l)
        if 'event' not in r: return r
c('qmp_capabilities'); t0 = time.time(); n = 0
while time.time() - t0 < a.secs and q.poll() is None:
    due = t0 + n / a.fps; time.sleep(max(0, due - time.time()))
    c('screendump', filename=f'{a.out}/f{n:04d}.ppm'); n += 1
print(n, 'frames', 'qemu ended early' if q.poll() is not None else ''); 
if q.poll() is None: c('quit'); q.wait()
