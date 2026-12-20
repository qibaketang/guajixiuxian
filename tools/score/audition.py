"""Generate a one-minute music sampler and check the loop boundary / headroom."""
from sound import AUDIO, SR, PREVIEW, sf, np

def audit():
    sampler = np.zeros((60*SR,2), dtype='f')
    fade = np.linspace(0,np.pi/2,2*SR,dtype='f')[:,None]
    for j,(name,start) in enumerate([('title',0),('cave',13),('realm',55),('trial',0)]):
        x,rate = sf.read(AUDIO/'bgm'/('bgm_'+name+'.ogg'),dtype='float32')
        assert rate==SR and x.shape[1]==2 and np.isfinite(x).all()
        rms = 20*np.log10(np.sqrt(np.mean(x*x)))
        peak = 20*np.log10(np.max(abs(x)))
        assert -26<rms<-20 and peak<-3
        # Compare adjacent samples at the wrap with real local transients.
        reference = np.max(abs(np.diff(np.r_[x[-1200:],x[:1200]],axis=0)),axis=0)
        edge = np.max(abs(np.r_[np.diff(x[:1200],axis=0),np.diff(x[-1200:],axis=0)]),axis=0)
        assert np.all(reference<edge*1.6+.0004)
        print('%s  %.2fs   RMS %.2f   peak %.2f dBFS'%(name,len(x)/rate,rms,peak))
        selection = x[start*SR:start*SR+round(16.5*SR)].copy()
        selection[:2*SR]*=np.sin(fade) if j else 1
        selection[-2*SR:]*=np.cos(fade)
        a=round(j*14.5*SR)
        sampler[a:a+len(selection)]+=selection
    cues = sorted((AUDIO/'sfx').glob('sfx_*.wav'))
    assert len(cues)==22
    for path in cues:
        x,rate=sf.read(path,dtype='float32')
        assert rate==SR and x.shape[1]==2 and .05<abs(x).max()<.5
        assert np.max(abs(x[[0,-1]]))<.0001
    PREVIEW.mkdir(parents=True,exist_ok=True)
    sampler[:882]*=np.linspace(0,1,882)[:,None]
    sampler*=.77/abs(sampler).max()
    sf.write(PREVIEW/'四境配乐串听.wav',sampler,SR,subtype='PCM_16')
    print('4 seamless masters, 22 stereo one-shots and 60 s sampler PASS')

if __name__=='__main__': audit()
