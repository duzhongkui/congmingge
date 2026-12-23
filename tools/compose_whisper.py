"""枕水轻吟 / Canal Lullaby. Original score, 40 bars at 60 bpm.

Run this file alone to rebuild the finished stereo loop. No samples,
models, soundfonts, recorded performances or external scores are read.
"""
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

if __package__:
    from .compose_south import LENGTH, SR, T, band, place, smooth_loop, voice
else:
    from compose_south import LENGTH, SR, T, band, place, smooth_loop, voice


# F, G, A, C, D. Each row is eight bars of the pipa accompaniment.
# The lowest note and spacing change as the tune comes back over the water.
HARMONY = ("FAGCFDGC", "DAFGCAGC", "GFDCAGFC", "DFAGDCGA", "FGDCADCF")
CHORDS = {"F": (53, 60, 65, 69), "A": (45, 57, 60, 67), "G": (43, 55, 62, 65),
          "C": (48, 55, 60, 67), "D": (50, 57, 62, 65)}

# The melody is passed between pipa and xiao. Pairs are MIDI pitch and
# duration in eighth notes. A rest separates breaths even within one phrase.
LUTE = [
    (0.53, "69:3 72:1 67:2 65:4 0:1 60:2 62:2"),
    (15.55, "67:1 69:2 65:3 60:2 0:2 62:3 60:1"),
    (34.00, "65:2 67:1 69:3 72:2 69:3 67:1 65:4"),
    (52.46, "67:3 62:1 65:2 67:2 0:1 72:3 69:2 67:2"),
    (63.98, "67:2 69:1 72:3 74:2 72:3 67:1 65:2 62:2"),
    (80.54, "69:3 65:2 62:1 60:4"),
    (96.00, "62:2 65:2 69:3 72:1 69:2 67:1 65:3"),
    (112.57, "74:3 72:1 69:2 65:2 0:1 67:1 69:2 67:2 60:2"),
    (128.50, "69:3 72:1 67:2 65:4 62:2 60:3"),
    (152.04, "67:2 69:1 65:4 60:1 65:5"),
]
XIAO = [
    (8.12, "62:2 65:1 67:3 69:2 67:3 65:1 60:3"),
    (19.91, "60:1 62:3 65:2 62:1"),
    (42.17, "69:3 67:1 65:2 60:2 62:2 65:1 67:4"),
    (60.02, "65:1 62:2 60:4"),
    (72.17, "62:2 65:2 67:1 72:3 69:3 67:2 65:2"),
    (103.94, "69:3 72:1 74:3 72:1 67:2 69:1 65:4"),
    (120.35, "67:3 65:1 62:3 60:1 62:2 65:4"),
    (136.07, "62:2 65:2 67:3 65:1 60:3"),
    (148.23, "65:3 62:1 60:3"),
]
# One open /a/ per breath. Keep the original entrances and rests.
AH = [
    (24.18, "65:3 67:2 69:3 67:2 65:4"),
    (87.86, "62:2 65:3 67:3 69:2 67:2 65:4"),
    (141.97, "65:3 69:2 67:3 65:2 62:3"),
]


def notes(line):
    for pair in line.split():
        key, ticks = map(int, pair.split(":"))
        yield key, ticks * .5


def ease(x):
    x = np.clip(x, 0, 1)
    return x*x*(3 - 2*x)


def open_vowel(t, freq, phase, air, rng):
    """Light head voice. Keep the first two resonances open through the release."""
    # Broad formants keep the vowel stable as a harmonic moves past a peak.
    lift = np.sin(np.pi*t/t[-1])**2
    f1 = 875 + 45*lift
    f2 = 1440 + 75*lift
    y = np.zeros_like(t)
    power = np.zeros_like(t)
    for k in range(1, 16):
        f = k*freq
        amp = .44 + 1.44*np.exp(-((f-f1)/315)**2)
        amp += 1.05*np.exp(-((f-f2)/340)**2)
        amp += .68*np.exp(-((f-3100)/465)**2)
        amp /= k**1.48
        power += amp**2
        y += amp*np.sin(k*phase+.16*k)
    # Normalize the oscillator envelope, never individual waveform samples.
    y *= .85/np.sqrt(power)
    return y + .075*air + .018*band(t, 730, 1570, rng)


def breath(line, sung, rng):
    """Continuous pitch and airflow. Start and stop only at phrase ends."""
    events = list(notes(line))
    length = sum(d for _, d in events)
    t = np.arange(round(length*SR))/SR
    prev = events[0][0]
    pitch = prev - (.18 if sung else .36)*np.exp(-10*t)
    pressure = np.ones_like(t)
    at = 0
    for key, duration in events:
        glide = min(.31 if sung else .104, duration*.35)
        if at:
            pitch += (key-prev)*ease((t-at)/glide+.49)
            pressure -= (.06 if sung else .36)*np.exp(-((t-at)/(.17 if sung else .088))**2)
        at += duration
        prev = key
    x = t/length
    vibrato = np.sin(T*5.04*t + .29*np.sin(4.2*t) + .56*np.sin(1.17*t))
    pitch += (.075 if sung else .055)*vibrato*ease((t-.21)/.64)
    pitch += .035*np.sin(9.31*t) - .22*ease((x-.91)/.09)
    freq = 440*np.exp2((pitch-69)/12)
    phase = T/SR*np.cumsum(freq)
    air = band(t, 1200, 5300, rng)
    if sung:
        y = open_vowel(t, freq, phase, air, rng)
        pressure *= .72+.21*np.sin(np.pi*x)+.023*np.sin(3.17*t)
    else:
        y = np.sin(phase) + .14*np.sin(2*phase+.3) + .075*np.sin(3*phase)
        y += .023*np.sin(4*phase) + .068*air + .095*band(t, 400, 1090, rng)
        y *= .95+.027*vibrato
        pressure *= .64+.32*np.sin(np.pi*x)+.047*np.sin(5.31*t)
    pressure *= ease(t/(.8 if sung else .19))*ease((length-t)/(1.06 if sung else .42))
    return (y*pressure).astype("float32")


def room(stem, wet, rng):
    """Short diffuse reflections. Wrap tails across the bar-40 seam."""
    t = np.arange(round(1.64*SR))/SR
    for side in range(2):
        impulse = rng.normal(size=len(t))*ease((t-.025)/.063)*np.exp(-4.26*t)
        impulse = sosfilt(butter(2, 3400, fs=SR, output="sos"), impulse)
        impulse *= wet/np.linalg.norm(impulse)
        tail = fftconvolve(stem[:, side], impulse.astype("float32"))
        stem[:, side] += tail[:LENGTH]
        stem[:len(tail)-LENGTH, side] += tail[LENGTH:]
    smooth_loop(stem)


def piece():
    rng = np.random.default_rng(41735)
    stems = np.zeros((3, LENGTH, 2), dtype="float32")

    def put(layer, when, y, gain, pan):
        place(stems[layer], when, y[:, None]*np.array([1-pan, 1+pan], "f")*gain)

    def pluck(layer, when, key, dur, gain, bend=0):
        y = voice("pipa", key, dur, rng, bend)
        y = sosfilt(butter(2, 3150, fs=SR, output="sos"), y).astype("f")
        put(layer, when+rng.uniform(-.017,.017), y, gain*rng.uniform(.91,1.04), -.11)

    for bar, chord in enumerate("".join(HARMONY)):
        start = bar*4+.06
        low, mid, upper, high = CHORDS[chord]
        pluck(0, start, low, 2.8, .39)
        if bar%4==3:
            for j, key in enumerate((mid,upper,high)):
                pluck(0, start+.86+.069*j, key, 1.5, .145)
            if bar!=39:
                pluck(0, start+2.63, upper, 1.2, .17, .18)
        else:
            pluck(0, start+(.74 if bar%2 else .95), mid, 1.9, .18)
            pluck(0, start+1.98, upper, 1.6, .21, .16)
            if bar%3!=1:
                pluck(0, start+3.06, high if bar%2 else mid, 1.2, .15)

    for at, line in LUTE:
        for key, duration in notes(line):
            if key:
                pluck(1, at, key, duration, .32, .29 if duration>=1.5 else .06)
                if duration>=2:
                    for j in range(4):
                        pluck(1, at+.14+j*.112, key, .31, .094-.012*j)
            at += duration
    for at, line in XIAO:
        put(1, at, breath(line, False, rng), .133, .12)
    for at, line in AH:
        put(2, at, breath(line, True, rng), .117, .01)
    for stem, wet in zip(stems, (.18,.24,.36)):
        room(stem, wet, rng)
    mix = stems.sum(axis=0)
    stems *= min(.078 / mix.std(), .74 / np.abs(mix).max())
    return stems


def render(out, store):
    # Mix the pipa, xiao and wordless voice once, before Vorbis encoding.
    mix = piece().sum(axis=0)
    path = out/"south_whisper.ogg"
    store(path, mix, SR, subtype="VORBIS", compression_level=.66)
    decoded, rate = sf.read(path, dtype="float32")
    assert rate == SR and decoded.shape == (LENGTH, 2)
    assert np.max(np.abs(decoded[0]-decoded[-1])) < .005
    assert .03 < decoded.std() < .11 and np.abs(decoded).max() < .85
    print("south_whisper", "rms", decoded.std(), "peak", np.max(np.abs(decoded)))
    demos = out.parents[1]/"build/music"
    demos.mkdir(exist_ok=True, parents=True)
    (demos/path.name).write_bytes(path.read_bytes())


if __name__ == "__main__":
    from compose import OUT, store
    render(OUT, store)
