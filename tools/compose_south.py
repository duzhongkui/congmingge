"""Original instrumental miniatures for the canal scenes, and two independent water loops.

Render only these files with python tools/compose_south.py. No recordings,
soundfonts or MIDI files are used. Both pieces last 160 seconds.
"""
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 32000
T = 2 * np.pi
LENGTH = 160 * SR

# D-gong pentatonic. Each pair is a scale degree and a duration in eighths.
# A zero gives the player breathing room between the phrases.
PITCHES = [0, 54, 57, 59, 62, 64, 66, 69, 71, 74, 76]
# X is the high E above the ninth degree.
WILLOW = "02 61 71 83 71|93 81 72 62|51 61 73 51 42|54 04|63 51 42 32|41 51 62 73 81|72 51 61 52 32|45 03"
BRIDGE = "22 31 41 54|63 51 42 02|32 42 62 72|84 71 61 52|43 51 63 71|51 41 34 02|21 31 41 51 62 52|42 31 21 22 02"
SAIL = "71 81 92 X2 92|83 71 62 72|81 91 X3 91 82|75 03|62 51 41 52 62|72 81 91 82 62|73 61 53 41|34 04"
# B-yu nocturne. A slower six-note arc in the erhu, answered by a distant flute.
MOON = "02 33 41 52|65 51 42|32 22 13 21|34 04|43 51 63 71|84 62 02|53 41 62 52|36 02"
LANTERN = "01 81 72 63 51|44 02 52|63 71 82 92|83 71 64|02 51 61 74|62 42 32 02|42 53 41 32|24 04"
# A bass and four notes within reach of the right hand.
VOICES = {"D": (38, 50, 57, 62, 66), "B": (47, 54, 59, 62, 66),
          "E": (40, 52, 59, 64, 69), "A": (45, 52, 57, 64, 69),
          "F": (42, 54, 62, 66, 71)}
DAY = [(WILLOW, "DBEADEAD", "dizi"), (BRIDGE, "ADBFDBEA", "erhu"),
       (SAIL, "DBEADEAB", "pipa"), (BRIDGE, "ADBFDBEA", "zheng"),
       (SAIL, "DBEADEAB", "dizi"), (WILLOW, "DBEADEAD", "erhu")]
NIGHT = [(MOON, "BDFBDAEB", "erhu"), (LANTERN, "BDDBAEBA", "dizi"),
         (MOON, "BDFBDAEB", "zheng"), (LANTERN, "BDDBAEBA", "erhu"),
         (MOON, "BDFBDAEB", "pipa")]


def band(t, low, high, rng):
    noise = rng.standard_normal(len(t))
    filt = butter(2, [low, high], btype="bandpass", fs=SR, output="sos")
    return sosfilt(filt, noise)


def voice(kind, midi, length, rng, bend):
    """Return one articulated note. Bend is in semitones."""
    plucked = kind in ("zheng", "pipa")
    t = np.arange(round(SR * (length + (1.55 if plucked else .6)))) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    if plucked:
        lute = kind == "pipa"
        # String stiffness, slight paired-string beating and a left-hand press.
        rise = np.clip((t - .13) / .25, 0, 1)
        pitch = bend * rise * np.exp(-2.3 * np.maximum(t - .38, 0))
        pitch += .12 * np.exp(-46*t)
        pitch += .042 * np.sin(T*5.2*t) * rise
        decay = (2.05 if lute else .81) * (f / 320) ** .28
        amps = [1, .68, .31, .19, .24, .065, .1, .048] if lute else [1, .36, .27, .105, .042, .03]
        attack = .0024 if lute else .0065
        release = 5 if lute else 2.6
    else:
        bow = kind == "erhu"
        # The bow approaches a note from the last pitch. Air vibrato is
        # shallower and slower to develop than finger vibrato on the erhu.
        rate = rng.uniform(5.1, 5.75)
        rise = 1 - np.exp(-4 * np.maximum(t - .07, 0))
        pitch = bend * np.exp(-t / (.043 if bow else .021))
        pitch += (.22 if bow else .082) * rise * np.sin(T*rate*t + .26*np.sin(9*t))
        amps = [1, .50, .31, .22, .17, .13, .065, .048] if bow else [1, .24, .08, .063, .031]
        decay = .13 if bow else .23
        attack = min(.112 if bow else .069, .29*length)
        release = 10 if bow else 14
    # Integrating pitch keeps consecutive samples continuous during a slide.
    phase = T * f / SR * np.cumsum(np.exp2(pitch / 12))
    y = np.zeros_like(t)
    for j, amp in enumerate(amps, 1):
        if j*f > 8700:
            continue
        if plucked:
            w = phase*j*(1 + .00008*j*j)
            y += amp * (.81*np.sin(w) + .19*np.sin(w*1.0019)) * np.exp(-.75*(j-1)*t)
        else:
            formant = np.exp(-((j*f - 1540) / 580)**2)
            y += amp * (1 + formant*.44*rise) * np.sin(phase*j + j*.12)
    if plucked:
        y += .13 * band(t, 900, 6200, rng) * np.exp(-86*t)
        y += .12 * np.sin(T*(345 if lute else 150)*t) * np.exp(-24*t)
    else:
        y *= .90 + .09 * np.sin(np.pi * np.clip(t / length, 0, 1)) + .036 * rise * np.sin(T*rate*t)
        y += (.024 if bow else .065) * band(t, 1250, 5200, rng) * (.42 + np.exp(-17*t))
    y *= (1 - np.exp(-2.9*t/attack)) * np.exp(-decay*t - release*np.maximum(0, t-length))
    y[-128:] *= np.linspace(1, 0, 128)
    return y.astype("float32")


def place(dst, start, samples):
    i = round(SR*start) % len(dst)
    n = min(len(dst) - i, len(samples))
    dst[i:i+n] += samples[:n]
    if n < len(samples):
        dst[:len(samples)-n] += samples[n:]


def smooth_loop(samples):
    seam = np.sin(np.linspace(0, np.pi/2, SR//125))**2
    samples[:len(seam)] *= seam[:, None]
    samples[-len(seam):] *= seam[::-1, None]


def piece(night):
    score = NIGHT if night else DAY
    beat = 160 / (32 * len(score))
    stems = np.zeros((2, LENGTH, 2), dtype="float32")
    rng = np.random.default_rng(1527 if night else 421)
    pans = {"zheng": -.19, "pipa": .24, "dizi": -.065, "erhu": .074}

    def note(part, start, duration, key, kind, gain, bend=0):
        pan = pans[kind] * min(1, key/55)
        y = voice(kind, key, duration*beat, rng, bend)
        y *= gain * rng.uniform(.91, 1.06) * min(1., 1.05 - (key-62)*.012)
        place(stems[part], start*beat + rng.uniform(-.013, .013),
              y[:, None] * np.array([1-pan, 1+pan], dtype="float32"))

    def roll(at, key, gain, count):
        for i in range(count):
            note(1, at+.105*i, .25, key, "pipa", gain*(1-.45*i/count))

    for section, (melody, harmony, solo) in enumerate(score):
        for bar, events in enumerate(melody.split("|")):
            start = (8*section + bar)*4
            chord = VOICES[harmony[bar]]
            note(0, start+.035, 3.45, chord[0], "zheng", .47)
            # Alternating the bass response keeps space for the flute's breath.
            if bar % 4 == 3:
                arpeggio = [(.44, 1), (.51, 2), (.59, 3), (2.35, 4)]
            elif night:
                arpeggio = [(.81, 1), (1.64, 2), (2.5, 3), (3.4, 2)]
            elif (bar+section) % 3 == 0:
                arpeggio = [(.46, 1), (.96, 3), (1.67, 2), (2.49, 4), (3.23, 2)]
            else:
                arpeggio = [(.68, 2), (1.49, 3), (2.21, 1), (2.92, 2), (3.49, 3)]
            for slot, (at, idx) in enumerate(arpeggio):
                pluck = slot==1 or (slot==4 and bar%2)
                kind = "pipa" if pluck and not night else "zheng"
                note(0, start+at, 1.58, chord[idx], kind, .21 if kind=="pipa" else .25,
                     .28 if idx==3 and bar%3==0 else 0)
            if night and bar in (0, 4, 6):
                note(0, start+2.82, 1.4, chord[3]+12, "pipa", .11)
            if bar==7 and section+1<len(score):
                roll(start+3.04, chord[2], .11, 5)
            # A sparse middle interlude leaves only the two plucked voices.
            at = start
            previous = None
            for i, (degree, value) in enumerate(events.split()):
                key = PITCHES[10 if degree=="X" else int(degree)]
                ticks = int(value)
                duration = ticks * .5
                if key and not (solo=="zheng" and bar in [0, 3, 5, 7]):
                    kind = solo
                    if bar in (3, 7) and solo=="pipa":
                        kind = "erhu" if night else "dizi"
                    if solo=="erhu" and section==5 and bar in [0, 1, 5]:
                        kind = "dizi"
                    if kind=="erhu":
                        bend = np.clip(previous-key, -1.25, 1.15) if previous else -.47
                        gain = .32
                    elif kind=="dizi":
                        bend, gain = -.41, .40
                        if ticks>=3 and (bar+i)%3==0:
                            note(1, at-.14, .095, key+(3 if key%12 in [6, 11] else 2), kind, .185)
                    else:
                        gain = .36 if kind=="pipa" else .42
                        bend = .68 if ticks>=3 else 0
                        if ticks>=4 and kind=="pipa":
                            roll(at+.09, key, .105, 6)
                    note(1, at, duration*.9, key, kind, gain, bend)
                    previous = key
                at += duration
            assert at==start+4
    # Reflection tails wrap into the beginning. Stereo spread remains narrow.
    for stem in stems:
        for delay, gain in ((.023,.08),(.047,.073),(.095,.053),(.171,.063),(.317,.09),(.542,.057),(.824,.044)):
            stem += np.roll(stem[:, ::-1], round(SR*delay), axis=0)*gain
        filt = butter(2, [67, 5400 if night else 6250], btype="bandpass", fs=SR, output="sos")
        stem[:] = sosfilt(filt, np.vstack((stem[-2048:],stem)), axis=0)[2048:]
        smooth_loop(stem)
    mix = stems.sum(axis=0)
    stems *= min((.085 if night else .097)/np.sqrt(np.mean(mix**2)), .72/np.max(np.abs(mix)))
    return stems


def shore(rain):
    """Water lapping against a stone quay, oar swirls or rain under the eaves."""
    rng = np.random.default_rng(3599 if rain else 611)
    t = np.arange(48*SR)/SR
    wave = .65 + .16*np.cos(T*t*17/48) + .105*np.sin(T*t*31/48) + .071*np.cos(T*t*49/48)
    mono = wave*band(t, 135, 650, rng) + wave**2*.36*band(t, 430, 1950, rng)
    if rain:
        mono += (.29+.045*np.sin(T*t*4/48))*band(t, 850, 5600, rng)
    else:
        for at in [2.3, 5.7, 13.6, 16.9, 21.1, 31.7, 35.1, 40.6, 44.8]:
            x = t[:round(rng.uniform(1.35, 2.25)*SR)]
            eddy = 1.29*band(x, 155, 725, rng) + .52*band(x, 910, 3300, rng)
            place(mono, at, eddy*np.sin(np.linspace(0, np.pi, len(x)))**1.5)
    # Each surface impact has a short splash followed by a rising bubble tone.
    for _ in range(2150 if rain else 610):
        at = rng.uniform(0, 48)
        x = t[:round(SR*rng.uniform(.044, .127))]
        f = rng.uniform(660, 2700) if rain else rng.uniform(310, 1350)
        bubble = np.sin(T*f*(x+1.45*x*x)) + rng.normal(0, .44, len(x))
        impact = bubble * (1-np.exp(-940*x))*np.exp(-6*x/x[-1])
        place(mono, at, impact*rng.uniform(.017, .13 if rain else .175))
    mono = np.tanh(mono*1.8)
    mono *= (.021 if rain else .026)/np.sqrt(np.mean(mono**2))
    smooth_loop(mono[:, None])
    return mono.astype("float32")


def render(out, store):
    demos = out.parents[1]/"build/music"
    demos.mkdir(exist_ok=True, parents=True)
    for rain, name in [(False, "water"), (True, "rain")]:
        path = out/f"south_{name}.ogg"
        samples = shore(rain)
        with sf.SoundFile(path, "w", samplerate=SR, channels=1,
                          subtype="VORBIS", compression_level=.75) as file:
            for i in range(0, len(samples), 4096):
                file.write(samples[i:i+4096])
        y, rate = sf.read(path)
        assert rate==SR and len(y)==48*SR and abs(y[-1]-y[0])<.005
        print(name, "rms", np.std(y), "peak", np.max(np.abs(y)), flush=True)
    for night, name in [(False, "south"), (True, "south_night")]:
        stems = piece(night)
        for i, suffix in enumerate(("chords", "melody")):
            path = out/f"{name}_{suffix}.ogg"
            store(path, stems[i], SR, subtype="VORBIS", compression_level=.66)
            decoded, rate = sf.read(path, dtype="float32")
            assert rate==SR and decoded.shape==(LENGTH, 2)
            stems[i] = decoded
        for lead in (1, .19):
            mix = stems[0] + lead*stems[1]
            peak = np.max(np.abs(mix))
            gap = np.max(np.abs(mix[0]-mix[-1]))
            print(name, "lead", lead, "rms", np.std(mix), "peak", peak, "loop jump", gap, flush=True)
            assert peak < .85 and gap < .005
            target = name if lead==1 else name+"_play"
            store(demos/f"{target}.ogg", mix if lead==1 else mix*.56, SR, subtype="VORBIS")


if __name__ == "__main__":
    from compose import OUT, store
    render(OUT, store)
