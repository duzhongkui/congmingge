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
HUM = [
    (24.18, "65:3 67:1 69:3 65:1 62:2 60:4"),
    (87.86, "60:2 62:1 65:3 69:2 67:3 65:1 62:4"),
    (141.97, "62:1 65:3 67:1 69:2 65:2 62:1 60:3"),
]


def notes(line):
    for pair in line.split():
        key, ticks = map(int, pair.split(":"))
        yield key, ticks * .5


def ease(x):
    x = np.clip(x, 0, 1)
    return x*x*(3 - 2*x)


def breath(line, sung, rng):
    """A single continuous exhalation, including the pitch slides between notes."""
    events = list(notes(line))
    length = sum(d for _, d in events)
    t = np.arange(round(length*SR))/SR
    prev = events[0][0]
    pitch = prev - (.68 if sung else .36)*np.exp(-10*t)
    pressure = np.ones_like(t)
    at = 0
    for key, duration in events:
        glide = min(.23 if sung else .104, duration*.35)
        if at:
            pitch += (key-prev)*ease((t-at)/glide+.49)
            pressure -= (.20 if sung else .36)*np.exp(-((t-at)/.088)**2)
        if sung and duration >= 1.4:
            # A small inflection before a downward turn.
            pitch += .20*np.exp(-((t-at-.31)/.16)**2)
        at += duration
        prev = key
    x = t/length
    vibrato = np.sin(T*5.04*t + .29*np.sin(4.2*t) + .56*np.sin(1.17*t))
    pitch += (.14 if sung else .055)*vibrato*ease((t-.21)/.64)
    pitch += .035*np.sin(9.31*t) - (.52 if sung else .22)*ease((x-.91)/.09)
    freq = 440*np.exp2((pitch-69)/12)
    phase = T/SR*np.cumsum(freq)
    air = band(t, 1200, 5300, rng)
    if sung:
        # A soft glottal source into moving nasal and oral formants.
        # Closed lips -> rounded oo -> open ah -> closed hum. No phoneme bank.
        opening = np.interp(x, [0,.12,.34,.46,.59,.79,.94,1], [0,.05,.47,.82,.93,.49,.10,0])
        opening += .034*np.sin(t*3.1)
        y = np.sin(phase)*.86
        for harmonic in range(2, 15):
            f = harmonic*freq
            envelope = .14 + 1.28*np.exp(-((f-330-444*opening)/154)**2)
            envelope += .67*np.exp(-((f-870-432*opening)/195)**2)
            envelope += .44*np.exp(-((f-2690)/315)**2)
            y += envelope/harmonic**1.25*np.sin(harmonic*phase+.18*harmonic)
        y += air*(.023+.043*opening) + .012*band(t, 430, 1010, rng)
        y *= .82+.19*opening+.047*vibrato
    else:
        y = np.sin(phase) + .14*np.sin(2*phase+.3) + .075*np.sin(3*phase)
        y += .023*np.sin(4*phase) + .068*air + .095*band(t, 400, 1090, rng)
        y *= .95+.027*vibrato
    pressure *= ease(t/(.36 if sung else .19))*ease((length-t)/(.65 if sung else .42))
    pressure *= .64+.32*np.sin(np.pi*x)+.047*np.sin(5.31*t)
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
    for at, line in HUM:
        put(2, at, breath(line, True, rng), .177, .01)
    for stem, wet in zip(stems, (.18,.24,.27)):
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
