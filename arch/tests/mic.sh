#!/bin/bash
# mic.sh: the clean microphone. A made-up microphone plays a known voice with fan noise; what a program records is measured.
# Root, in the dev VM. Needs espeak-ng, python-numpy.
L() { /usr/local/bin/L "$@"; }; fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
D=/tmp/mic; mkdir -p $D; chmod 777 $D
[ -s $D/noisy.wav ] || { espeak-ng -v en -s 140 -w $D/v.wav "Hello, can you hear me now? I am testing the microphone of this computer."
python3 - <<'P'
import wave, numpy as np
w=wave.open('/tmp/mic/v.wav'); r=w.getframerate(); v=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
n=int(len(v)*48000/r); v=np.interp(np.arange(n)*r/48000,np.arange(len(v)),v); v*=.25/np.abs(v).max()
s=np.concatenate([np.zeros(96000),v,np.zeros(96000)]); g=np.random.default_rng(1)
t=np.arange(len(s))/48000; fan=np.convolve(g.normal(0,1,len(s)),np.ones(6)/6,'same')*.018+.012*np.sin(2*np.pi*50*t)
def out(p,x):
    f=wave.open(p,'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(48000); f.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes())
out('/tmp/mic/clean.wav',s); out('/tmp/mic/noisy.wav',s+fan)
P
}
echo "== priority of the sound programs"
for p in pipewire wireplumber; do c=$(ps -L -o cls,rtprio,comm -p "$(pgrep -u live -xo $p)" | awk '/data-loop/{print $1,$2;exit}'); [[ $c == RR* || $c == FF* ]] && ok "$p runs in real time ($c)" || no "$p has no real-time priority ($c)"; done
echo "== noise"
old=$(L pactl get-default-source)
m=$(L pactl load-module module-pipe-source source_name=fakemic file=$D/pipe format=s16le rate=48000 channels=1 channel_map=mono); sleep .5; L pactl set-default-source fakemic; sleep .5
take() { L sh -c "timeout 9 parecord --channels=1 --rate=48000 --format=s16le --file-format=wav $D/$1.wav & sleep .6; tail -c +45 $D/noisy.wav > $D/pipe; wait"; }
L systemctl --user stop sputnik-mic; sleep .5; take off
L systemctl --user start sputnik-mic; sleep 1.5; L sh -c "timeout 3 parecord --channels=1 $D/x.wav & sleep 1.5; pw-link -l" > $D/links; sleep 1.6; take on
grep -A3 '^sputnik_clean_mic:' $D/links | grep -q '|-> parecord' && ! grep -A3 '^fakemic:' $D/links | grep -q '|-> parecord' && ok "a program that listens gets the cleaned voice, not the raw one" || no "links: $(cat $D/links)"
python3 - <<'P' && ok "fan noise is gone, the voice stays" || no "see the numbers"
import wave, numpy as np, sys
def rd(p): w=wave.open(p); return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
c=rd('/tmp/mic/clean.wav'); db=lambda x:20*np.log10(np.sqrt((x**2).mean())+1e-7); e=lambda x:np.sqrt(np.convolve(x**2,np.ones(960)/960,'same'))[::480]; r={}
for k in 'off','on':
    x=rd(f'/tmp/mic/{k}.wav'); n=2**20; ec,ex=e(c),e(x); q=np.fft.irfft(np.fft.rfft(ex-ex.mean(),8192)*np.conj(np.fft.rfft(ec-ec.mean(),8192))); d=int(q[:400].argmax())*480
    y=x[d:d+len(c)]; y=np.pad(y,(0,len(c)-len(y))); sp=e(c)>.02; g=e(y)
    r[k]=(db(y[24000:90000]), 20*np.log10(np.sqrt((g[sp]**2).mean())), np.corrcoef(e(c),g)[0,1]); print('    cleaner %-3s  noise in the pauses %6.1f dB   voice %6.1f dB   likeness to the clean voice %.3f'%(k,*r[k]))
sys.exit(0 if r['on'][0]<r['off'][0]-20 and abs(r['on'][1]-r['off'][1])<3 and r['on'][2]>.93 else 1)
P
echo "    memory: $(awk '/^Pss:/{print $2}' /proc/$(pgrep -f clean-mic.conf | head -1)/smaps_rollup) kB; processor while idle: $(top -b -n2 -d2 -p $(pgrep -f clean-mic.conf | head -1) | awk '/pipewire/{c=$9}END{print c}') %"
L pactl unload-module "$m"; L pactl set-default-source "$old"
echo; echo "$fails failed"
