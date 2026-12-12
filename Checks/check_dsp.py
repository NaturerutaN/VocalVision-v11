"""Run with Python 3 and a C compiler (CC or cc). Uses the application's C source."""
import ctypes as C
from pathlib import Path
import hashlib
import json
import math
import os
import struct
import subprocess
import sys
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[1]
F = C.c_float
ptr = C.POINTER(F)
tmp = tempfile.TemporaryDirectory()
libname = Path(tmp.name) / ("dsp.dll" if os.name == "nt" else "dsp.so")
subprocess.run([os.environ.get("CC", "gcc" if os.name == "nt" else "cc"),
                "-O2", "-shared", "-fPIC", str(ROOT/"SayLume/LabDSP.c"), str(ROOT/"SayLume/MapFusion.c"), "-lm", "-o", str(libname)],check=True)
lib = C.CDLL(str(libname))
lib.sl_window.argtypes = [ptr,C.c_int,C.c_double,ptr]
lib.sl_spectrum.argtypes = [ptr,ptr,ptr,ptr,ptr]

def analyze(x,rate=8000):
    data=(F*len(x))(*x)
    out=(F*200)()
    lib.sl_window(data,len(x),rate,out)
    bins=(F*257)()
    f0,rms,centroid=F(),F(),F()
    lib.sl_spectrum(out,bins,C.byref(f0),C.byref(rms),C.byref(centroid))
    return list(bins),f0.value,rms.value

def tone(f,rate):
    return [0.5*math.sin(2*math.pi*f*i/rate) for i in range(round(.025*rate))]
for rate in (8000,16000,44100,48000):
    bins,f0,rms=analyze(tone(440,rate),rate)
    peak=max(range(257),key=bins.__getitem__)*15.625
    assert abs(peak-440)<8 and abs(f0-440)<4 and abs(max(bins)+6.02)<.5
    print(f"{rate:5d} Hz: peak {peak:.2f} Hz, F0 {f0:.2f} Hz, magnitude {max(bins):.2f} dBFS")
bins,_,_=analyze([a+b for a,b in zip(tone(440,8000),tone(1200,8000))])
peaks=sorted((i for i in range(1,256) if bins[i]>bins[i-1] and bins[i]>bins[i+1]),key=bins.__getitem__,reverse=True)[:2]
assert sorted(peaks)==[28,77]
db,f0,rms=analyze([0]*200)
assert f0==rms==0 and all(v==-80 for v in db)
assert analyze(tone(6000,48000),48000)[2] < 0.04

def frames(samples):
    return [analyze((samples[i:i+200]+[0.0]*200)[:200])[0] for i in range(0,len(samples),80)]
for n in [0,1,79,80,200,201,8000]:
    assert len(frames([0.0]*n))==(n+79)//80
folder=ROOT/'SayLume/Resources/References'
manifest=json.loads((folder/'manifest.json').read_text())
for row in manifest:
    path=folder/row['file']
    assert hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256']
    with wave.open(str(path)) as f:
        assert (f.getnchannels(),f.getframerate(),f.getsampwidth())==(1,8000,2)
        samples=[x[0]/32768 for x in struct.iter_unpack('<h',f.readframes(f.getnframes()))]
        specs=frames(samples)
        assert len(specs)>1 and max(map(max,specs))>-45
        if row['file']=='0_jackson_0.wav': baseline=samples
        if row['file']=='1_jackson_0.wav': contrast=samples
first=frames(baseline)
assert first==frames(baseline)
second=frames(contrast)
diff=sum(abs(a-b) for a,b in zip(first[len(first)//2],second[len(second)//2]))/257
assert diff>1
print(f"PASS: two-tone, silence, anti-alias, frame lengths, 20 WAVs, identity and different-digit slice ({diff:.2f} dB mean difference)")
# Verify the log Mel/DCT scaling, stability to uniform gain, and LPC
# resonances against a known synthetic filter. Fixtures are never shipped as references.
lib.sl_mel.argtypes = [ptr, ptr, ptr]
lib.sl_formants.argtypes = [ptr, ptr]
def features(db):
    mel, cepstrum = (F*24)(), (F*12)()
    lib.sl_mel((F*257)(*db), mel, cepstrum)
    return list(mel), list(cepstrum)

flat, flat_ceps = features([-40]*257)
assert all(abs(value+40)<0.001 for value in flat)
assert all(abs(value)<0.001 for value in flat_ceps)
slope = [-22-k*0.11 for k in range(257)]
mel, mfcc = features(slope)
other_mel, other_mfcc = features([x-8 for x in slope])
assert max(abs(x-y) for x,y in zip(mfcc,other_mfcc)) < 0.001
assert abs(mfcc[0]) > 5 and all(x>y for x,y in zip(mel,mel[1:]))
assert abs(mel[0]-other_mel[0]-8)<0.001

import random
import statistics
for expected in [(500,1500,2600),(700,1200,2400),(360,2000,3060)]:
    results = []
    for seed in range(8):
        rng = random.Random(seed)
        signal = [rng.uniform(-1,1) for _ in range(600)]
        for hz in expected:
            radius = math.exp(-math.pi*80/8000)
            a = 2*radius*math.cos(2*math.pi*hz/8000)
            for j in range(2,len(signal)):
                signal[j] += a*signal[j-1]-radius**2*signal[j-2]
        peak = max(map(abs,signal))
        formants = (F*3)()
        lib.sl_formants((F*200)(*[v/peak for v in signal[-200:]]),formants)
        results.append(list(formants))
    measured = [statistics.median(column) for column in zip(*results)]
    print("LPC target",expected,"median",measured)
    assert all(abs(x-y)<=120 for x,y in zip(measured, expected))
lib.sl_formants((F*200)(),formants)
assert list(formants)==[0.0,0.0,0.0]
tones = json.loads((folder/"tones.json").read_text())
assert len(tones)==8
for tone_info in tones:
    data = (folder/tone_info["file"]).read_bytes()
    assert len(data)==tone_info["size"] and hashlib.sha256(data).hexdigest()==tone_info["sha256"]
print("PASS: 24 Mel channels, 12 MFCCs, three LPC filters, silence and 8 MP3 checksums")
# Exercise the same projection and paired regional comparisons called by Swift.
IP=C.POINTER(C.c_int)
lib.vv_project.argtypes=[ptr,C.c_int,F,ptr]
lib.vv_project.restype=None
lib.vv_regions.argtypes=[ptr,ptr,ptr,ptr,IP,C.c_int,C.c_int,ptr]
lib.vv_regions.restype=None
def vectors(samples):
    output=[]
    for i in range(0,len(samples),80):
        window=(F*200)(*samples[i:i+200])
        spectrum=(F*257)()
        f0,rms,centroid=F(),F(),F()
        lib.sl_spectrum(window,spectrum,C.byref(f0),C.byref(rms),C.byref(centroid))
        mel,cep,formants=(F*24)(),(F*12)(),(F*3)()
        lib.sl_mel(spectrum,mel,cep)
        if 0<f0.value<500 and rms.value>.004: lib.sl_formants(window,formants)
        output += [rms.value,f0.value]+list(mel)+list(cep)+list(formants)
    return (F*len(output))(*output)

def project(frames,gate=.0015):
    n=len(frames)//41
    drawn=(F*(n*25))()
    lib.vv_project(frames,n,gate,drawn)
    assert all((0<=x<=1 or (i%25==24 and x==-1)) for i,x in enumerate(drawn))
    return drawn

def compare(ref,take):
    n,m=len(ref)//41,len(take)//41
    lookup=(C.c_int*n)(*(round(i*(m-1)/max(1,n-1)) for i in range(n)))
    summary=(F*11)()
    lib.vv_regions(ref,take,project(ref),project(take),lookup,n,m,summary)
    return list(summary)
def pure(freq,length,amp=.36):
    return [amp*math.sin(2*math.pi*freq*i/8000) for i in range(length)]
for file in sorted(folder.glob('*.wav')):
    with wave.open(str(file),'rb') as w:
        raw=w.readframes(w.getnframes())
    rows=vectors([x/32768 for (x,) in struct.iter_unpack('<h',raw)])
    image=project(rows)
    assert max(v for i,v in enumerate(image) if i%25!=24)>.5
    assert compare(rows,rows)[:6]==[-1]*6, file
reference=vectors(pure(200,8000))
quiet=vectors(pure(200,8000,.12))
assert compare(reference,quiet)[:6]==[-1]*6
silent=project(vectors([0]*8000))
assert all(x==(-1 if i%25==24 else 0) for i,x in enumerate(silent))
mid=vectors(pure(200,2700)+pure(340,2600)+pure(200,2700))
summary=compare(reference,mid)
print("Middle change, texture and pitch spans:", [round(x,3) for x in summary[:6]])
assert summary[3]<=.5<=summary[4]
assert summary[0]<=.5<=summary[1]
gap=project(vectors(pure(200,2700)+[0]*2600+pure(200,2700)))
assert list(gap[50*25:50*25+25])==[0]*24+[-1]
assert compare(vectors(pure(200,480)),vectors(pure(300,480)))==[-1]*11
print("PASS: 20 real maps, identity, level invariance, blank silence, local change, internal gap and short sound")

if sys.platform=='win32':
    import _ctypes
    _ctypes.FreeLibrary(lib._handle)
tmp.cleanup()
