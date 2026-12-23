"""Render original 160-second pieces and two synchronized layers per theme.
Run with NumPy, SciPy and SoundFile. No instrument libraries or sample inputs.
"""
from pathlib import Path
from functools import lru_cache
import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
SR = 32000
BEAT = 60 / 72
LENGTH = SR * 160
OUT = ROOT / "game/music"
# Half-beat steps, MIDI notes. Fmaj7, C/E, Dm7, Bbmaj7, Gm7, Am7, Bbmaj7, C7.
SONG = [
    [(69,2),(72,1),(69,1),(67,2),(65,2)], [(64,2),(67,2),(72,2)],
    [(69,2),(65,1),(69,1),(74,2),(72,2)], [(69,4),(65,2)],
    [(67,2),(70,1),(74,1),(72,2),(70,2)], [(69,2),(64,2),(67,4)],
    [(65,2),(69,1),(72,1),(74,2),(69,2)], [(67,2),(64,2),(0,2),(67,2)]
]
BASS = [41,40,38,34,31,33,34,36]
VOICES = [(48,53,57,64), (48,52,55,60), (45,50,53,60), (41,50,53,57),
          (43,50,53,58), (45,48,52,55), (46,50,53,57), (43,48,52,58)]


@lru_cache(maxsize=192)
def sound(kind, midi, length):
    t = np.arange(int((length + 1.75) * SR)) / SR
    f = 440 * 2**((midi-69)/12)
    w = 2*np.pi * f * t
    attack, decay, release = .012, .92, 6
    if kind == "piano":
        y = np.zeros_like(t)
        for i, amp in enumerate([1,.36,.15,.078,.053,.027,.009], 1):
            phase = i*w*(1+.000056*i*i)
            y += amp*(.71*np.sin(phase)+.29*np.sin(phase*1.00145))*np.exp(-.48*(i-1)*t)
        y += .028*np.random.default_rng(midi).normal(size=t.size)*np.exp(-58*t)
        decay = 1.12 * (f/360)**.39
    elif kind in ("bow","flute","lute"):
        vibrato = w + (.6 if kind == "bow" else .22)*np.sin(31*t)*(1-np.exp(-5*t))
        if kind=="bow":
            y = sum(np.sin(i*vibrato+.2*i)*a for i,a in enumerate([0,1,.34,.22,.12,.09,.03]))
            attack,decay,release = .17,.27,3.4
        elif kind=="flute":
            y = np.sin(vibrato)+.21*np.sin(2*vibrato)+.04*np.sin(3*vibrato)
            y *= .98+.05*np.sin(t*29)
            attack,decay,release=.091,.38,4
        else:
            y = sum(np.sin(w*i*(1+.000075*i*i))*a*np.exp(-.8*(i-1)*t)
                    for i,a in enumerate([0,1,.42,.38,.28,.14,.07,.06,.08]))
            attack,decay=.007,1.34
    elif kind == "guitar":
        y = (np.sin(w)+.41*np.sin(2*w+.36)*np.exp(-2*t)+.21*np.sin(3*w)*np.exp(-4*t)
             + .13*np.sin(w*5.002)*np.exp(-8*t))
        attack, decay = .007, 1.9
    elif kind == "pad":
        attack, decay, release = .46, .14, 3.6
        y = (.64*np.sin(w)+.23*np.sin(w*1.002)+.22*np.sin(w*1.997))*(.9+.1*np.sin(3.1*t))
    elif kind == "bell":
        y = np.sin(w+.52*np.sin(w*2.004)*np.exp(-2*t))+.08*np.sin(4.014*w)*np.exp(-3*t)
        attack, decay, release = .026, 1.14, 3.1
    elif kind == "key":
        attack, decay, release = .009, 1.73, 13
        y = np.sin(w)+.23*np.sin(3*w)+.09*np.sin(5*w)+.04*np.sin(7*w)
    elif kind == "bass":
        y = .85*np.sin(w)+.19*np.sin(w*2)
        attack, decay = .05,.89
    return (y*(1-np.exp(-3*t/attack))*np.exp(-decay*t-release*np.maximum(t-length,0))).astype('float32')


def store(path, samples, rate, **kwargs):
    with sf.SoundFile(path, 'w', samplerate=rate, channels=2, **kwargs) as f:
        for i in range(0,len(samples),4096):
            f.write(samples[i:i+4096])


def render(theme):
    if theme == "south":
        if __package__:
            from . import compose_south, compose_whisper
        else:
            import compose_south, compose_whisper
        compose_whisper.render(OUT, store)
        return compose_south.render(OUT, store)
    rng = np.random.default_rng(94201)
    parts = np.zeros((2, LENGTH, 2), dtype='float32')
    space = theme == 'orbit'
    retro = theme == 'handheld'
    def play(part, beat, midi, dur, instrument, volume, pan):
        if not midi:
            return
        p = np.array([1-pan,1+pan],dtype='float32')
        x = sound(instrument,midi,dur*BEAT)[:,None]*p*volume*rng.uniform(.89,1.06)
        i = round((beat*BEAT+rng.uniform(-.009,.009))*SR)%LENGTH
        n = min(LENGTH-i,len(x))
        parts[part,i:i+n] += x[:n]
        if n<len(x):
            parts[part,:len(x)-n] += x[n:]

    scores = {
        "north": ("bow","guitar",[57,64,62,69,67,64,62,60],[33,41,36,31]),
        "abyss": ("piano","pad",[76,71,69,64,72,67,64,59],[33,36,40,31]),
        "arcana": ("bell","piano",[74,77,81,76,79,74,72,69],[38,34,36,33])
    }
    for bar in range(48):
        sec, j = divmod(bar,8)
        if space:
            j = (bar//2)%8
        start = bar*4
        if theme in scores:
            lead, arp, motif, bases = scores[theme]
            root = bases[(bar//2+sec)%4]
            minor = root in [33,38,40]
            play(0,start,root,3.3,"bass",.29,0)
            for k,interval in enumerate([12,19,24,15 if minor else 16,19]):
                play(0,start+.75*k,root+interval,2 if arp=="pad" else 1.35,arp,.19 if arp=="pad" else .32,k*.14-.28)
            if sec!=3:
                for k in range(2 if j%4!=3 else 1):
                    n = motif[(2*j+k+sec)%8]
                    play(1,start+2*k,n,1.88,lead,.43,.13)
                    if k and j%2==0: play(1,start+3.25,motif[(2*j+sec+2)%8],.66,lead,.31,-.24)
            if theme=="abyss" and bar%3==0:
                play(1,start+1.75,83,.3,"bell",.13,-.52)
            if theme=="arcana" and j%2==0:
                play(0,start+.4,root+24,3.1,"pad",.21,.27)
            continue
        chord = VOICES[j]
        comp = 'key' if retro else 'guitar' if sec in (1,2,4) else 'piano'
        play(0,start,BASS[j],2.65,'bass',.48 if not space else .35,-.07)
        if space:
            for v,n in enumerate(chord[1:]):
                play(0,start+.13*v,n,3.95,'pad',.154,v*.29-.26)
            if bar%2==0:
                play(0,start+2.5,chord[-1]+12,.6,'bell',.12,.4)
        else:
            pattern = [(0.5,0),(1,1),(1.5,2),(2.5,3),(3,1)]
            if bar%3 == 1:
                pattern = [(.5,2),(1.5,1),(2,3),(3.5,2)]
            if sec==3 or bar in (7,23,47):
                pattern = [(1,1),(1.04,2),(2.5,3)]
            if retro:
                pattern = [(.5,1),(1,2),(1.5,3),(2.5,1),(3,2)]
            for t,k in pattern:
                play(0,start+t,chord[k],.49 if retro else 1.25,comp,.24 if retro else .35,k*.14-.29)
        if sec==3 or (space and bar%2):
            continue
        voice = 'bell' if space else 'key' if retro else 'guitar' if sec==2 else 'piano'
        beat = start
        for i,(n,d) in enumerate(SONG[j]):
            scale = 1 if space else .5
            if sec in (1,2,5) and i in (1,2):
                if sec==2 and i==1:
                    play(1,beat,chord[-1],1,voice,.41,-.26)
            else:
                if sec==4 and i in (1,3) and n:
                    n = chord[3] + 12
                if sec==5 and n and j<6:
                    n -= 12
                play(1,beat,n,d*scale*(.65 if retro else .96),voice,.53 if space else .68,.11)
            beat += d*scale
        if sec==4 and j%2 and not space:
            play(1,start+3.5,chord[2]+12,.45,comp,.35,-.34)

    # Circular early reflections and staggered cross-channel echoes preserve tails at the loop point.
    for part in parts:
        for dt, gain in ((.033,.091),(.047,.078),(.126,.056),(.219,.047),(.417,.12),(.834,.07),(1.251,.033)):
            part += np.roll(part[:,::-1], round(SR*dt), axis=0)*gain*(1.25 if space else .72)
        if theme in scores:
            part[:] = .5*part+.25*(np.roll(part,1,axis=0)+np.roll(part,-1,axis=0))
            continue
        from scipy.signal import butter, sosfilt
        filt = butter(2,5100 if not retro else 3600,btype='low',fs=SR,output='sos')
        part[:] = sosfilt(filt,np.vstack((part[-2048:],part)),axis=0)[2048:]
    # Keep the Vorbis boundary quiet without sacrificing the wrapped room tails.
    seam = np.sin(np.linspace(0, np.pi/2, SR//125))**2
    parts[:,:len(seam)] *= seam[None,:,None]
    parts[:,-len(seam):] *= seam[None,::-1,None]
    mix = parts.sum(axis=0)
    gain = min(.108/np.sqrt(np.mean(mix**2)),.77/np.max(np.abs(mix)))
    for stem,part in zip(['chords','melody'],parts):
        store(OUT/f'{theme}_{stem}.ogg',part*gain,SR,subtype="VORBIS",compression_level=.66)
    demos = ROOT/'build/music'
    demos.mkdir(exist_ok=True,parents=True)
    store(demos/f'{theme}.ogg',mix*gain,SR)
    store(demos/f'{theme}_play.ogg',(parts[0]+.19*parts[1])[:SR*40]*gain*.64,SR)
    for i, stem in enumerate(['chords','melody']):
        decoded, rate = sf.read(OUT/f'{theme}_{stem}.ogg',dtype="float32")
        assert rate == SR and decoded.shape == parts[i].shape
        parts[i] = decoded
    for lead in (1.0,0.19):
        decoded = parts[0]+lead*parts[1]
        peak = np.max(np.abs(decoded))
        gap = np.max(np.abs(decoded[0]-decoded[-1]))
        print(theme, 'lead', lead, 'peak', peak, 'loop jump', gap,flush=True)
        assert peak<1 and gap<0.005


if __name__ == '__main__':
    for name in ('cafe','orbit','handheld','south','north','abyss','arcana'):
        render(name)
