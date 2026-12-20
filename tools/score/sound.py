"""Original voices for Yunhai. No recorded samples. Render offline only."""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf

SR = 44100
TAU = 2*np.pi
ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / 'assets' / 'audio'
PREVIEW = ROOT.parent / '素材试听' / '云海归途-0.22.3'
rng = np.random.default_rng(430)
def reset(seed):
    global rng
    rng = np.random.default_rng(seed)

def clock(seconds):
    return np.arange(round(SR*seconds),dtype=np.float64)/SR

def db(n):
    return 10**(n/20)

def hz(midi):
    return 440*2**((midi-69)/12)

def noise(n,lo,hi):
    sos = signal.butter(2,[lo,hi],btype="bandpass",fs=SR,output="sos")
    x = signal.sosfilt(sos,rng.standard_normal(n))
    return x/(1e-8+x.std())

def smooth(x):
    x = np.clip(x,0.,1.)
    return x*x*(3-2*x)

def env(t,attack,release):
    return smooth(t/attack)*smooth((t[-1]-t)/release)

def resonator(x,freq,q):
    y = signal.lfilter(*signal.iirpeak(freq,q,fs=SR),x)
    return y/(1e-7+np.max(abs(y)))

def pluck(midi,style='qin',length=None,bend=0):
    """Bridge, finger scrape and two-stage decay of a stopped or open silk string."""
    f = hz(midi+rng.normal(0,.021))
    life,bright,point,b,loss,click = {
        'qin': (1.14, .79, .183, .000043, .50, .10),
        'zheng': (1.40, 1.03, .127, .000031, .42, .075),
        'ruan': (.55,.66,.243,.000067,.62,.14),
        'fan': (1.65,.25,.34,.000019,.45,.038),
        'pi': (.38,1.24,.132,.000065,.75,.18)
    }[style]
    life *= (246/f)**.27 * rng.uniform(.93,1.06)
    point += rng.uniform(-.024,.024)
    t = clock(min(life*5.0,length if length else 6.0))
    # Pitch briefly sharp on release. A finger slide begins after the transient.
    cents = 6.2*np.exp(-27*t)+bend*(smooth((t-.115)/.18)-smooth((t-.37)/.27))
    if style=='qin':
        cents += 7.2*np.sin(TAU*4.7*t)*smooth((t-.26)/.42)*np.exp(-.75*t)
    phase = np.cumsum((TAU*f/SR)*2**(cents/1200))
    y = np.zeros_like(t)
    for k in range(1,min(19,int(9400/f))+1):
        brightness = (bright if k>1 else 1)*np.sin(point*k*np.pi)/(k**1.32*np.sin(point*np.pi))
        if k>1 and style=='fan': brightness *= .48
        tau = life/(1+loss*(k-1)+.009*k*k)
        size = min(len(t),round(tau*7*SR))
        tk = t[:size]
        angle = phase[:size]*k*np.sqrt(1+b*k*k)
        # The two polarizations of the string separate slightly as it rings out.
        wave = np.cos(angle+.03*k)+.22*np.cos(angle*1.00175+.11*k)
        decay = .73*np.exp(-tk/tau)+.27*np.exp(-tk/(.13*tau))
        y[:size] += brightness*decay*wave
    n = min(len(t),int(SR*.16))
    strike = noise(n,650,5500)*np.exp(-t[:n]*123)
    body = noise(n,100,1220)*np.exp(-t[:n]*58)
    y[:n] += click*(1.35*strike+1.48*body+1.75*resonator(body,198,4.1))
    if bend:
        y += .032*noise(len(t),460,2100)*np.exp(-((t-.21)/.063)**2)
    y = signal.sosfilt(signal.butter(2,4700 if style=='qin' else 6550,fs=SR,output='sos'),y)
    onset = {'qin':.0066,'zheng':.0049,'pi':.003,'ruan':.004,'fan':.011}[style]
    y *= env(t,onset,min(.14,t[-1]*.27))
    if style in ('qin','zheng'):
        # The finger meets the string before the main vibration develops.
        tap = resonator(body,173 if style=='qin' else 241,6.3)
        rim = resonator(strike,670,4.8)
        y[:n] += (.146*tap+.056*rim)*smooth(t[:n]/.0015)*smooth((t[n-1]-t[:n])/.028)
        y *= 1-.27*np.exp(-t*12.)
        y = .84*np.tanh(1.23*y)
    return .74*y

def flute(midi,length,slide=0,shake=0.0):
    """Low bamboo flute with air jet, finger-portamento and delayed vibrato."""
    t = clock(length+.105)
    f = hz(midi+rng.normal(0,.013))
    dt = t[-1]-t
    rise = min(length*.27,.118)
    pressure = env(t,rise+.035,.127)*(.88+.09*np.sin(t*4+.1)+.035*noise(len(t),3,14))
    cents = -33*np.exp(-t*21)-23*np.exp(-dt*14)
    cents += slide*(1-smooth((t-.023)/.091))
    cents += (13*np.sin(TAU*rng.uniform(4.65,5.42)*t+.33*np.sin(4*t)))*smooth((t-.18)/.35)
    cents += 2.35*noise(len(t),2,19)
    if shake: cents += shake*(smooth((t-.105)/.035)-smooth((t-.175)/.039))
    angle = np.cumsum(TAU*f/SR*2**(cents/1200))
    breath = noise(len(t),1250,6700)
    hiss = noise(len(t),f*.89,f*1.23)
    s = np.sin(angle)+.225*pressure*np.sin(2*angle+.55)+.132*np.sin(3*angle+.28)
    s += .044*pressure*np.sin(4*angle)+.035*np.sin(5*angle+.45)
    s += .029*breath+.047*hiss
    s = s*pressure+.054*(breath+.7*hiss)*np.exp(-t*16)*env(t,.023,.07)
    return s*.70

def bow(midi,length,reed=False):
    """Soft bowed silk and breath-like reed support, never a wide-band saw."""
    t = clock(length)
    f = hz(midi)
    vibrato = (3 if reed else 11)*np.sin(TAU*rng.uniform(4.15,5.5)*t)*smooth(t/.67)
    drift = np.sin(t*1.43)*3 + noise(len(t),1,5)*1.64
    phase = np.cumsum(TAU*f/SR*2**((drift+vibrato)/1200))
    y = np.zeros_like(t)
    for k,amp in enumerate((1,.41,.22,.095,.064,.055,.037,.015),1):
        y += amp*np.sin(phase*k+rng.uniform(-3,3))
    y += .021*noise(len(t),550,2600)
    return .53*y*env(t,min(.9,length*.38),min(.96,length*.38))*(.95+.05*np.sin(t*2.9))

def bell(f,tau=.68,wood=False):
    t = clock(min(tau*6,5.5))
    y = np.zeros_like(t)
    modes = [(1,1,1),(1.512,.16,.68),(2.01,.22,.73),(2.76,.055,.22),(4.2,.031,.2)]
    if wood: modes = [(1,1,1),(1.413,.47,.6),(2.19,.32,.36),(3.63,.18,.21)]
    for k,a,b in modes:
        y += np.sin(TAU*t*f*k)*np.exp(-t/(tau*b))*a
    y += noise(len(t),660,3750)*np.exp(-t*170)*(.28 if wood else .059)
    return y*env(t,.0019,.046)

def drum(f=77,life=.35,edge=1):
    t = clock(life*6)
    body = TAU*f*(t+.013*(1-np.exp(-41*t)))
    y = np.sin(body)*np.exp(-t/life)
    y += .44*np.sin(1.53*body)*np.exp(-t*2.07/life)
    y += (.31*np.sin(2.05*body)+.22*np.sin(2.48*body))*np.exp(-t*4.44/life)
    y += edge*(.42*noise(len(t),100,460)*np.exp(-t*41)+.13*noise(len(t),800,3100)*np.exp(-t*86))
    return env(t,.002,.053)*np.tanh(y*1.13)

def breeze(sec,low,high,peak=.4):
    t=clock(sec)
    return noise(len(t),low,high)*env(t,sec*peak,sec*(1-peak))**1.7

def wide_reverb(x,rt,level,loop):
    # Independent early reflections and spectrally damped late field.
    t=clock(rt)
    mono=x.mean(axis=1)
    coated=x.copy()
    for ch in range(2):
        tail = noise(len(t),170,5000)*np.exp(-8.8*t/rt)
        tail += noise(len(t),105,1450)*np.exp(-6.85*t/rt)
        tail *= smooth((t-.029)/.057)
        ir = tail/(np.linalg.norm(tail)+1e-9)
        for j,delay in enumerate([.021,.043,.076,.116,.187,.294]):
            ir[round(SR*min(rt-.01,delay+rng.uniform(-.004,.006)))] += (-1)**(ch+j)*.55*(.84**j)
        wet = signal.oaconvolve(mono,ir.astype('f'))
        coated[:,ch]+=level*wet[:len(x)]
        if loop:
            coated[:len(wet)-len(x),ch]+=level*wet[len(x):]
    return coated

class Stage:
    def __init__(self,length,loop=True):
        self.loop=loop
        self.mix=np.zeros((round(length*SR),2),dtype='f')
    def put(self,time,y,gain=1,pan=0):
        a=round(SR*time)
        if self.loop: a%=len(self.mix)
        p=np.clip(pan,-1,1)*.785398+.785398
        left=max(0,-a)
        for ch,g in enumerate([gain*np.cos(p),gain*np.sin(p)]):
            right=min(len(y),len(self.mix)-a)
            if right>left: self.mix[a+left:a+right,ch]+=y[left:right]*g
            if self.loop and right<len(y): self.mix[:len(y)-right,ch]+=y[right:]*g
    def finish(self,rt,wet,level,ceiling=-5,peak=False):
        # Feed a copy of the preceding second to the EQ on looped masters.
        x=wide_reverb(self.mix,rt,wet,self.loop)
        sos=signal.butter(2,[39,11300],fs=SR,output='sos',btype='bandpass')
        for ch in range(2):
            zi=np.zeros((len(sos),2))
            if self.loop: _,zi=signal.sosfilt(sos,x[-SR:,ch],zi=zi)
            x[:,ch],_=signal.sosfilt(sos,x[:,ch],zi=zi)
        target = db(level)
        value=abs(x).max() if peak else np.sqrt(np.mean(x*x))
        x*=target/max(1e-8,value)
        x=db(ceiling)*np.tanh(x/db(ceiling))
        if not self.loop: x*=env(np.arange(len(x))/SR,.002,min(.115,len(x)/SR*.22))[:,None]
        return x
