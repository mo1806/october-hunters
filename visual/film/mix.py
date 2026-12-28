"""Mix existing project WAVs only. Run with the project's NumPy environment."""
from pathlib import Path
import wave
import numpy as np

root = Path(__file__).resolve().parents[2]
rate = 44100
def source(key):
    with wave.open(str(root / "assets/sound" / (key + ".wav"))) as f:
        assert (f.getframerate(), f.getnchannels(), f.getsampwidth()) == (rate, 1, 2)
        return np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768.

mix = np.repeat(source("intro")[:, None], 2, axis=1)
def cue(key, at, length, gain, pitch=(1.,1.), pan=(0.,0.), fade=(.03,.08)):
    a = source(key)
    n = round(length * rate)
    time = np.arange(n) / rate
    pos = np.cumsum(np.linspace(*pitch,n)) - pitch[0]
    track = np.interp(pos % len(a), np.arange(len(a)), a)
    amp = np.minimum(1., time / fade[0]) * np.minimum(1., (length-time) / fade[1])
    balance = np.linspace(*pan,n)
    start = round(at * rate)
    mix[start:start+n] += (track * amp * gain)[:,None] * np.sqrt(np.stack((1-balance,1+balance),axis=1))
cue('city',0,5,.27,fade=(.5,1.2))
cue('door',2.32,.65,.43)
cue('eng_turbo_low',2.4,2.4,.095,(.53,.68),(-.3,.18),(.33,.19))
cue('eng_turbo_low',4.75,1.92,.195,(.67,1.81),(.1,-.21),(.11,.18))
cue('whoosh',6.39,.43,.5,pan=(-.75,.77))
cue('wind',6.45,9.65,.25,(.9,1.32),fade=(.6,1.))
for t,l,p0,p1,g in [(6.6,1.76,.78,1.18,.21),(8.42,2.28,.78,1.27,.18),(10.73,1.25,1.,1.14,.068),(12.,1.18,.98,1.22,.175),(13.23,.77,1.02,1.31,.165),(14.04,.44,1.18,.68,.118),(14.42,1.22,.93,1.42,.16)]:
    cue('eng_turbo_high',t,l,g,(p0,p1),(-.4,.32),(.1,.14))
cue('hiss',8.22,.51,.44,pan=(.2,-.55))
cue('near',10.57,.34,.32,pan=(-.76,.54))
cue('whoosh',13.82,.43,.81,pan=(-.88,.81))
cue('near',14.04,.34,.71,pan=(.92,-.6))
cue('wind',15.6,4.4,.145,(.79,.53),fade=(.08,1.5))
mix *= np.minimum(1.,np.arange(len(mix))[::-1]/(.32*rate))[:,None]
mix *= .947/np.max(np.abs(mix))
with wave.open(str(Path(__file__).with_name("mix.wav")),"wb") as f:
    f.setparams((2,2,rate,0,'NONE','NONE'))
    f.writeframes((mix * 32767).astype('<i2').tobytes())
