"""Render the original 16-bar score and one-shots. Run once with Python and NumPy."""
from pathlib import Path
from math import tau
import wave
import numpy as np

OUT = Path(__file__).parent / "assets"
OUT.mkdir(exist_ok=True)
RATE = 32000
rng = np.random.default_rng(903)
def write(name, samples):
    samples = np.tanh(samples)
    print(name, "peak %.3f, RMS %.3f" % (abs(samples).max(), np.mean(samples**2)**.5))
    with wave.open(str(OUT / (name+".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes((samples * 31900).astype("<i2").tobytes())

def clock(length):
    return np.arange(round(length*RATE))/RATE
def fade(t, decay, attack=.003):
    return np.minimum(1, t/attack) * np.minimum(1, (t[-1]-t)*130) * np.exp(-t*decay)
def sweep(t, a, b, k=22):
    return np.sin(tau*(t*b+(a-b)*(1-np.exp(-k*t))/k))
def air(t, cutoff):
    x = rng.normal(0, 1, len(t))
    return np.convolve(x, np.ones(cutoff)/cutoff**.5, mode="same")
def bell(t, note):
    p = tau*440*2**((note-69)/12)*t
    return np.sin(p+.77*np.sin(p*2)*np.exp(-t*23))+.24*np.sin(p*2.007)+.14*np.sin(4.006*p)*np.exp(-t*9)

t=clock(.33)
kick=sweep(t,204,51,38)*fade(t,14)
snare=(sweep(t,328,147,66)+.68*air(t,3))*fade(t,21)
hat=(air(t,1)-air(t,2)*.12)*fade(t,45,.0006)
write("wallop",kick*1.54+snare*.44+air(t,6)*fade(t,37)*.42)
write("pick",(.51*bell(t,81)+.32*bell(t,88))*fade(t,12))
write("flick",air(t,11)*fade(t,25,.036)*.37+sweep(t,719,122)*fade(t,21)*.27)
write("serve",sweep(t,192,913,6)*fade(t,13)*.53+air(t,7)*fade(t,19)*.13)
write("jet",air(t,14)*fade(t,9,.033)*.31+sweep(t,94,380,7)*fade(t,11)*.37)
write("clang",(bell(t,84)+.42*bell(t,91))*fade(t,11)*.6+snare*.35)
for i,base in enumerate([620,297,820,462],1):
    voice = np.zeros_like(t)
    for j,step in enumerate([[0,5,12],[0,-5],[0,7,4,12],[5,12,7]][i-1]):
        pos=round(j*RATE*.066)
        z=t[:len(t)-pos]
        f=base*2**(step/12)
        voice[pos:]+=.52*sweep(z,f*.73,f,70)*fade(z,25)
    write("chirp"+str(i),voice)
t=clock(.92)
write("out",.67*sweep(t,846,61,4)*fade(t,3)+air(t,3)*fade(t,4,.133)*.26)
write("gong",(.6*bell(t,86)+.21*bell(t,92)+.25*bell(t,74))*fade(t,4))

# Each bar has 16 steps. A short keyboard answer sits in the space after the pluck.
mix=np.zeros(RATE*32)
def place(step, wave, gain):
    i=round(step*RATE/8)
    ix=(np.arange(len(wave))+i)%len(mix)
    mix[ix]+=wave*gain

chords=[(38,[62,66,69,73]),(35,[59,62,66,69]),(31,[59,62,66,71]),(33,[57,61,64,71]),
        (38,[57,62,66,73]),(42,[57,61,66,69]),(31,[59,62,66,69]),(33,[61,64,67,71])]
melody=[
    [(0,78),(3,81),(5,83),(8,85),(11,81)],
    [(2,78),(4,76),(6,74),(10,71),(13,74)],
    [(0,78),(3,79),(5,83),(9,81),(12,78)],
    [(2,76),(5,73),(8,76),(11,81),(14,76)],
    [(0,78),(3,81),(5,83),(8,85),(10,86),(13,81)],
    [(0,85),(3,81),(6,78),(10,76)],
    [(0,74),(4,78),(7,79),(10,81),(12,83)],
    [(0,81),(4,76),(7,73),(11,71),(14,73)]]
for bar in range(16):
    start=16*bar
    root,chord=chords[bar%8]
    for beat in ([0,6,8,11,14] if bar%4==3 else [0,3,8,10]):
        place(start+beat,kick,.48 if beat%4==0 else .32)
    for beat in [4,12]: place(start+beat,snare,.22)
    for beat in range(0,16,2):
        place(start+beat+.045,hat,.075 if beat%4 else .043)
    if bar%4==3:
        for beat in [13,14,15]: place(start+beat,snare,.081)
    for beat,step in [(0,0),(3,12),(6,7),(8,0),(11,12),(14,7)]:
        t=clock(.21 if beat!=0 else .32)
        p=tau*440*2**((root+step-69)/12)*t
        place(start+beat,np.sin(p+.48*np.sin(p))*fade(t,5),.31)
    for beat in [2,7,10,15]:
        t=clock(.24)
        place(start+beat+.06,sum(bell(t,n) for n in chord)*fade(t,9),.053)
    for beat,note in melody[bar%8]:
        t=clock(.37)
        if bar in [8,9,10,11]: note-=12
        lead=bell(t,note)*fade(t,8)
        place(start+beat,lead,.19)
        place(start+beat+3,lead,.031)
        if bar>=12: place(start+beat+.08,bell(t,note-12)*fade(t,9),.077)
write("express",mix)

