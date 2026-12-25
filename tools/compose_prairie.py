"""Two original northern scores, and independent wind, river and hearth beds."""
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
    rng=np.random.default_rng(499)
    t=np.arange(SR*48)/SR
    def band(lo,hi):
        a=sosfilt(butter(3,[lo,hi],btype="bandpass",fs=SR,output="sos"),rng.normal(size=(len(t),2)),axis=0)
        return a/a.std()
    if name=='wind':
        a=band(105,510)+.16*band(1400,5500)
        a*=(.75+.22*np.sin(t*.76)+.16*np.sin(t*1.37))[:,None]
        for start,n in [(5,81),(5.56,88),(25,86),(25.8,81),(40,83)]:
            x=sound('bell',n,.41)
            j=round(start*SR)
            a[j:j+len(x)]+=x[:,None]*1.27
    elif name=='water':
        a=.65*band(180,560)+.58*band(560,2280)+.2*band(2500,6100)
        a*=(.85+.12*np.sin(t*1.7)+.09*np.sin(t*2.8))[:,None]
    else:
        a=band(72,260)+.24*band(320,2010)
        for j in rng.integers(0,len(t)-2400,310):
            a[j:j+2400]+=rng.normal(size=(2400,2))*np.exp(-t[:2400]*145)[:,None]*2.15
    export(name,a,.033)


if __name__=="__main__":
    for home in [True,False]: score(home)
    for name in ['wind','water','fire']: environment(name)
