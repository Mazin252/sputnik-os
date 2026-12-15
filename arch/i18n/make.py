#!/usr/bin/env python3
"""Builds the Qt translation files.  make.py <shell dir> <i18n dir> <out dir> [--check]
Texts are the qsTr("...") literals in the QML files; ar.txt holds one "English = العربية" per line. Strings that reach qsTr()
through a variable (theme names and the like) are listed in dynamic.txt as "Context: text". Missing translations are reported."""
import glob, html, os, re, subprocess, sys
shell, src, out = sys.argv[1:4]; check = '--check' in sys.argv
lit = re.compile(r'qsTr\("((?:[^"\\]|\\.)*)"')
ctx = {}
for p in sorted(glob.glob(shell + '/**/*.qml', recursive=True)):
    for m in lit.findall(open(p, encoding='utf-8').read()):
        ctx.setdefault(os.path.basename(p)[:-4], set()).add(bytes(m, 'utf-8').decode('unicode_escape').encode('latin1').decode('utf-8') if '\\' in m else m)
d = src + '/dynamic.txt'
if os.path.exists(d):
    for l in open(d, encoding='utf-8'):
        if ': ' in l: c, t = l.rstrip('\n').split(': ', 1); ctx.setdefault(c, set()).add(t)
tr = {}
for l in open(src + '/ar.txt', encoding='utf-8'):
    l = l.rstrip('\n')
    if ' = ' in l and not l.startswith('##'): a, b = l.split(' = ', 1); tr[a.replace('␠', ' ')] = b.replace('␠', ' ')
missing = sorted({t for s in ctx.values() for t in s if t not in tr})
total = len({t for s in ctx.values() for t in s})
print(f'translations: {total - len(missing)} of {total} texts in Arabic')
for m in missing[:400]: print('  missing:', repr(m))
if check: sys.exit(1 if missing else 0)
e = html.escape
ts = ['<?xml version="1.0" encoding="utf-8"?><!DOCTYPE TS><TS version="2.1" language="ar_BH" sourcelanguage="en">']
for c in sorted(ctx):
    ts.append(f'<context><name>{e(c)}</name>')
    ts += [f'<message><source>{e(t)}</source><translation>{e(tr[t])}</translation></message>' for t in sorted(ctx[c]) if t in tr]
    ts.append('</context>')
ts.append('</TS>')
os.makedirs(out, exist_ok=True); f = out + '/sputnik_ar.ts'
open(f, 'w', encoding='utf-8').write('\n'.join(ts))
lr = next((x for x in ('/usr/lib/qt6/bin/lrelease', '/usr/bin/lrelease6', '/usr/bin/lrelease') if os.path.exists(x)), 'lrelease')
subprocess.run([lr, '-silent', f, '-qm', out + '/sputnik_ar.qm'], check=True); os.remove(f)
