"""Two original northern scores, and independent wind, river and hearth beds."""
import argparse
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt
from compose import sound, SR, OUT, store


def export(name, mix, level):
    a = np.sin(np.linspace(0,np.pi/2,SR//100))[:,None]**2
    mix[:len(a)] *= a
    mix[-len(a):] *= a[::-1]
    mix *= min(.69/np.max(abs(mix)), level/np.sqrt(np.mean(mix**2)))
    path = OUT / ("north_"+name+".ogg")
    store(path,mix,SR,subtype="VORBIS",compression_level=.63)
    data,rate = sf.read(path,dtype="float32")
    assert data.shape == mix.shape and rate==SR and abs(data).max()<.95
    assert np.max(abs(data[0]-data[-1]))<.005
    print(name, len(data)/rate, np.sqrt(np.mean(data**2)),flush=True)


def score(home):
    mix=np.zeros((SR*160,2),dtype='f')
    def play(beat,note,duration,voice,gain,pan=0):
        note=sound(voice,note,duration)[:,None]*gain*np.array([1-pan,1+pan])
        a=round(beat*SR)%len(mix)
        span=min(len(note),len(mix)-a)
        mix[a:a+span]+=note[:span]
        if span<len(note): mix[:len(note)-span]+=note[span:]
    theme=([62,64,69,67,64,62,59,57,55,59,62,64,67,62,59,57] if home else
           [57,62,64,69,67,64,62,57,59,62,67,69,71,69,64,62])
    roots=[38,43,40,45,47,43,45,38] if home else [35,38,40,43,38,33,40,35]
    for bar in range(40):
        pos=4*bar
        root=roots[bar%8]
        play(pos,root,3.7,'pad',.26)
        play(pos+.21,root+7,3.45,'pad',.14,-.26)
        for j,n in enumerate((12,19,24,19,26)):
            play(pos+j*.75,root+n,1.87,'guitar' if home else 'lute',.175,.14*(-1)**j)
        phrase=bar//8
        start=2*bar+phrase*4
        if phrase!=2 or bar%2==0:
            for j in range(1 if bar%4==3 else 2):
                n=theme[(start+j)%16]
                play(pos+2*j,n,1.67 if bar%4!=3 else 3.2,'bow' if home else 'flute',.32,.07)
        if bar%4 in (1,3):
            play(pos+2.75,theme[(start+2)%16]+12,1.07,'bell',.072,-.22)
        if home and phrase in [1,2,3]:
            play(pos+.5,theme[start%16]-12,2.68,'flute',.17,-.16)
    for sec,gain in [(.24,.17),(.51,.08),(.84,.065)]:
        mix += np.roll(mix[:,::-1],round(SR*sec),axis=0)*gain
    export('home' if home else 'night',mix,.096)


def environment(name):
    """Render short, irregular events with quiet space in between."""
    rng = np.random.default_rng({"wind": 499, "water": 642, "fire": 225}[name])
    seconds = 48
    t = np.arange(SR * seconds) / SR
    mix = np.zeros((len(t), 2))

    def texture(lo, hi, count):
        # One coherent source with a little stereo spread, also usable in mono.
        noise = rng.standard_normal((count, 2))
        noise[:, 1] = .88 * noise[:, 0] + .475 * noise[:, 1]
        filt = butter(3, [lo, hi], btype="bandpass", fs=SR, output="sos")
        x = sosfilt(filt, noise, axis=0)
        return x / x.std()

    def layer(at, duration, lo, hi, level, pan, power=1.6):
        start = round(at * SR)
        end = min(len(t), start + round(duration * SR))
        if end <= start:
            return
        u = np.linspace(0., 1., end - start)
        swell = np.sin(np.pi * u) ** power
        swell *= .84 + .16 * np.cos(u * rng.uniform(8., 21.) + rng.uniform(0., 6.))
        mix[start:end] += (texture(lo, hi, len(u)) * swell[:, None] *
                           level * np.array([1 - pan, 1 + pan]))

    if name == "wind":
        # Low gusts and brief swishes of grass. No continuous treble or bells.
        for at, duration in [(.3, 6.8), (5.4, 4.6), (12.7, 8.9), (21.1, 4.7),
                             (27.8, 6.2), (32.2, 5.1), (39.1, 8.4)]:
            pan = rng.uniform(-.25, .25)
            layer(at, duration, 94, rng.uniform(225, 370), rng.uniform(.58, 1.), pan)
            layer(at + duration * .26, duration * .55, 250, 520, .24, -pan)
            for _ in range(3):
                layer(at + duration * rng.uniform(.2, .72), rng.uniform(.49, 1.32),
                      410, 920, rng.uniform(.045, .11), -pan)
    elif name == "water":
        # Swells along the bank, then smaller ripples and short rising bubbles.
        for at in [.3, 3.8, 7., 11.8, 15.1, 19.6, 22.8, 28.4, 31.1, 35.8, 40., 44.2]:
            dur = rng.uniform(2.6, 4.1)
            pan = rng.uniform(-.22, .22)
            layer(at, dur, 155, 410, rng.uniform(.45, .82), pan)
            layer(at + .5, dur * .73, 360, 830, .31, -pan)
            for _ in range(rng.integers(8, 16)):
                j = round((at + dur * rng.uniform(.22, .72)) * SR)
                u = t[:round(SR * .12)]
                f = rng.uniform(315., 890.)
                wave = np.sin(2 * np.pi * f * u * (1 + .97 * u))
                wave *= (1 - np.exp(-u * 520)) * np.exp(-u * rng.uniform(53, 97))
                mix[j:j+len(u)] += wave[:, None] * rng.uniform(.22, .8) * np.array([1 - pan, 1 + pan])
    else:
        # Small groups of soft embers instead of broadband, sample-level clicks.
        for at in [.4, 5., 10.7, 16.2, 22.8, 29.1, 35.2, 41.3]:
            dur = rng.uniform(4., 6.25)
            layer(at, dur, 75, 204, rng.uniform(.38, .58), 0., 1.1)
            layer(at + .6, dur * .64, 180, 460, .12, .09)
            for _ in range(rng.integers(3, 7)):
                j = round((at + dur * rng.uniform(.13, .9)) * SR)
                u = t[:round(SR * .26)]
                tail = (1 - np.exp(-u * 210)) * np.exp(-u * rng.uniform(21, 46))
                pop = texture(240, rng.uniform(670, 1320), len(u))
                mix[j:j+len(u)] += pop * tail[:, None] * rng.uniform(.42, .86)

    # Soft peak control before matching each complete bed at about -40 dBFS.
    mix = np.tanh(mix * .8)
    export(name, mix, .0103)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ambience-only", action="store_true")
    if not parser.parse_args().ambience_only:
        for home in [True, False]:
            score(home)
    for name in ["wind", "water", "fire"]:
        environment(name)
