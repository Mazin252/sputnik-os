#!/usr/bin/env python3
"""apps.txt -> apps.json for the app store.  store.py <out.json> [--check]   --check also asks Flathub and pacman whether everything exists."""
import json, os, subprocess, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
here = os.path.dirname(os.path.abspath(__file__)); apps, bad = [], []
for l in open(here + '/apps.txt', encoding='utf-8'):
    l = l.strip()
    if not l or l[0] == '#': continue
    f = [x.strip() for x in l.split(' | ')]
    if len(f) != 8 or f[1] not in 'games chat web media create office dev tools'.split() or f[2] not in ('arch', 'flathub'): sys.exit('apps.txt: ' + l)
    apps.append(dict(zip(('name', 'cat', 'src', 'pkg', 'desk', 'icon', 'en', 'ar'), f)))
if len({a['pkg'] for a in apps}) != len(apps): sys.exit('apps.txt: something is listed twice')
if '--check' in sys.argv:
    def get(u, m='HEAD'):
        try: return urllib.request.urlopen(urllib.request.Request(u, method=m, headers={'User-Agent': 'app-store-check'}), timeout=15).status == 200
        except Exception: return False
    arch = [p for a in apps if a['src'] == 'arch' for p in a['pkg'].split()]
    known = set(subprocess.run(['pacman', '-Ssq'], capture_output=True, text=True).stdout.split()); entries = {}
    for l in subprocess.run(['pacman', '-Fl', *[p for p in arch if p in known]], capture_output=True, text=True).stdout.splitlines():      # one call: the file list is large
        p, f = l.split(' ', 1)
        if f.startswith('usr/share/applications/') and f.endswith('.desktop'): entries.setdefault(p, []).append(f[23:-8])
    def look(a):
        r = []; main = a['pkg'].split()[0]
        if a['src'] == 'flathub' and not get('https://dl.flathub.org/repo/appstream/%s.flatpakref' % a['pkg']): r.append('not on Flathub')
        if a['icon'] != '-' and not get('https://dl.flathub.org/repo/appstream/x86_64/icons/128x128/%s.png' % a['icon']): r.append('no icon')
        if a['src'] == 'arch':
            r += ['not in Arch: ' + p for p in a['pkg'].split() if p not in known]
            if entries and a['desk'] not in entries.get(main, []): r.append('desktop entry is one of: ' + ' '.join(entries.get(main, [])))
        return [a['name'] + ': ' + x for x in r]
    with ThreadPoolExecutor(12) as p: bad = [x for r in p.map(look, apps) for x in r]
os.makedirs(os.path.dirname(os.path.abspath(sys.argv[1])), exist_ok=True)
json.dump({'apps': apps}, open(sys.argv[1], 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(len(apps), 'apps'); print('\n'.join(bad)); sys.exit(1 if bad else 0)
