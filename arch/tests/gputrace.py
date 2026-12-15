import re,sys,collections
rx=re.compile(r'^\s*(.+)-(\d+)\s+\[\d+\]\s+\S+\s+([\d.]+): (\S+): (.*)$')
acts=[];flip=[];init={};fl=[];waits=collections.defaultdict(list);ws={}
for l in open(sys.argv[1],errors='replace'):
    m=rx.match(l)
    if not m: continue
    comm,pid,t,ev,rest=m.group(1),m.group(2),float(m.group(3))*1000,m.group(4),m.group(5)
    if ev=='tracing_mark_write' or 'ACT ' in rest:
        k=rest.find('ACT '); 
        if k>=0: acts.append((t,rest[k+4:].strip()))
    elif ev=='drm_vblank_event_delivered': flip.append(t)
    elif ev.startswith('dma_fence'):
        f=dict(re.findall(r'(\w+)=(\S+)',rest)); key=(f.get('driver'),f.get('context'),f.get('seqno'))
        if ev=='dma_fence_init': init[key]=(t,comm)
        elif ev=='dma_fence_signaled' and key in init: fl.append((init[key][0],t-init[key][0],init[key][1],f.get('driver')))
        elif ev=='dma_fence_wait_start': ws[(pid,key)]=t
        elif ev=='dma_fence_wait_end' and (pid,key) in ws: t0=ws.pop((pid,key)); waits[comm].append((t0,t-t0))
print(len(flip),'flips',len(fl),'fences; drivers',collections.Counter(x[3] for x in fl))
def pct(a,p): a=sorted(a); return a[min(len(a)-1,int(len(a)*p))] if a else 0
acts.append((1e15,'x'))
r=collections.OrderedDict()
for (t0,n),(t1,_) in zip(acts,acts[1:]):
    w=min(t1,t0+500)
    f=sorted(set(round(x,1) for x in flip if t0<=x<w)); g=[b-a for a,b in zip(f,f[1:])]
    fe=[x for x in fl if t0<=x[0]<w]
    wt={c:sum(d for s,d in v if t0<=s<w) for c,v in waits.items()}
    r.setdefault(n,[]).append((f[0]-t0 if f else -1,len(f),max(g or [0]),sum(1 for x in g if x>20),len(fe),pct([x[1] for x in fe],.5),pct([x[1] for x in fe],.95),max([x[1] for x in fe] or [0]),wt))
print(f"{'first 500 ms of':16} first  flips maxgap >20ms fences  p50   p95   max (ms host)   blocked waiting on GPU (ms)")
for n,v in r.items():
    for x in v: print(f"{n:16} {x[0]:5.0f} {x[1]:5d} {x[2]:6.0f} {x[3]:5d} {x[4]:6d} {x[5]:6.1f}{x[6]:6.1f}{x[7]:7.1f}         ", {c:round(d) for c,d in x[8].items() if d>=2})
