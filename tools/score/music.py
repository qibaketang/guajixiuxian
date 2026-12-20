"""Four connected pentatonic pieces. F and C in the score mean F# and C#."""
import sys
import sound as s
from sound import Stage, pluck, flute, bow, drum, bell, hz, AUDIO, SR, np, sf

# The numbers on the score are beats, with each line spanning two four-beat bars.
def pitch(note):
    return 12+12*int(note[1])+dict(C=1,D=2,E=4,F=6,G=7,A=9,B=11)[note[0]]

def theme(stage,start,bpm,score,part,gain,pan):
    beat = 60/bpm
    cursor = start
    for item in score.split():
        key,_,value=item.partition(':')
        dur = float(value or '1')
        if key!='-':
            midi=pitch(key)
            at=cursor*beat+s.rng.normal(0,.013)
            vol=gain*s.rng.uniform(.89,1.08)*(.74 if dur<.51 else 1.)
            if part=='xiao':
                wave=flute(midi,beat*dur*.92,-172 if '/' in key else 0,174 if '~' in key else 0)
            elif part=='hu':
                wave=bow(midi,beat*dur+.15)
            else:
                wave=pluck(midi,part,min(4.9,beat*dur*1.36+1.0),93 if '~' in key else 0)
            stage.put(at,wave,vol,pan)
        cursor+=dur

# Root, answering low notes, inner voices and points of distant light.
HARMONY={
 'D': 'D2 A2 D3 F3 A3 D4 E4 F4 A4',
 'B': 'B1 F2 B2 D3 F3 B3 D4 F4 A4',
 'G': 'G2 D3 G3 B3 D4 E4 A4 B4 D5',
 'A': 'A2 E3 A3 B3 E4 F4 A4 B4 D5',
 'E': 'E2 B2 E3 G3 B3 E4 F4 A4 B4',
 'F': 'F2 A2 F3 A3 B3 D4 F4 A4 B4',
 'a': 'A1 E2 A2 D3 E3 A3 B3 D4 E4',
 'd': 'D2 A2 D3 E3 A3 D4 F4 A4 B4',
 'b': 'B1 F2 B2 D3 A3 B3 D4 E4 F4'
}
def stream(stage,amount,beat):
    length=len(stage.mix)/SR
    for i in range(int(length/5)):
        stage.put(i*5,s.breeze(12,88,490,.54),amount*.42,s.rng.uniform(-.57,.57))
        stage.put(i*5+1,s.breeze(11,460,3900,.43),amount*.16,s.rng.uniform(-.9,.9))
    for mark in (19.5,63.3,127.8,159.8):
        if mark*beat>length: continue
        for d,m in [(0,78),(.24,81),(.89,76)]:
            t=s.clock(.27)
            chirp=np.sin(s.TAU*hz(m+12)*(t+.015*np.sin(12*t)))*s.env(t,.068,.178)
            stage.put(mark*beat+d,chirp,amount*1.88,.63)

def sweep(out,at,ascending,volume):
    notes='A3 B3 D4 E4 F4 A4 B4 D5'.split()
    if not ascending: notes.reverse()
    for j,n in enumerate(notes):
        out.put(at-.31+j*.044,pluck(pitch(n),'zheng',1.48),volume*(.51+j*.07),-.42+.08*j)

def arrange(name,bpm,progression,lead,volume):
    unit=60/bpm
    st=Stage(4*len(progression)*unit)
    is_cave=name=='cave'
    battle=name in ('realm','trial')
    trial=name=='trial'
    if not battle: stream(st,.011 if is_cave else .007,unit)
    for bar,chord in enumerate(progression):
        time=bar*4*unit
        notes=list(map(pitch,HARMONY[chord].split()))
        def strike(beat,k,v,part='qin',slide=0):
            t=time+beat*unit+s.rng.normal(0,.014)
            y=pluck(notes[k],part,3.59 if part=='qin' else 2.74,slide)
            st.put(t,y,v*s.rng.uniform(.85,1.13),s.rng.uniform(-.43,-.16) if part=='qin' else .29)
        def sustain(index,at,dur,amp,pan,reed):
            st.put(time+unit*at,bow(notes[index],dur*unit,reed),amp,pan)
        # Alternating unison and open fifth. Allow individual bars to decay to air.
        spare = (bar%16 in (7,15)) or (is_cave and bar%12 in (3,4,10))
        if not spare or battle:
            sustain(0,-.36,4.78,.24 if battle else .139,0,False)
            sustain(2,.24,4.07,.126 if battle else .079,.23,True)
            if bar%4!=3: sustain(4,.63,3.96,.079 if battle else .044,-.42,True)
        if is_cave or name=='title':
            if not spare or bar%2==0: strike(0,1,.274 if is_cave else .313)
            if bar%8 not in (3,6,7):
                strike([1.52,1.02,2.51,.75][bar%4],2,.178)
            if not is_cave:
                strike(.5,3,.15,'zheng')
                strike(2.5,4,.133,'zheng')
                if bar%4==2: strike(3.49,5,.12,'zheng')
            if bar%8 in (1,5): strike(3.07,7,.133,'fan')
            if bar%8==4: strike(2.02,4,.21,'qin',82)
            if bar%8==7: strike(1.02,5,.115,'fan')
            if bar in (0,16,32): st.put(time+.15,bell(hz(notes[6]),1.13),.038,.49)
        else:
            # Compound accents across the beat, leaving the middle open for gameplay.
            patterns=[
                [(0,1),(.75,2),(1.5,4),(2.5,3),(3,2)],
                [(0,1),(1,3),(1.5,4),(2,5),(3.5,4)],
                [(0,1),(.5,2),(1.5,3),(2.5,4),(3.25,2)],
                [(0,1),(1.5,2),(2,4)]
            ]
            line=patterns[bar%4]
            if not trial and bar%16 in [7,11,12,15]: line=line[:2]
            for j,(b,k) in enumerate(line):
                strike(b,k,.293 if not j else .177,'ruan')
            if bar%2==0: strike(2.06,5,.18,'qin',128)
            if trial or bar%8 in [4,5,6]:
                for t,k in [(0,4),(.5,5),(1.5,6),(2,4),(3,6),(3.5,5)]:
                    if trial or t>1: strike(t,k,.11,'pi')
            def beat(offset,f,v):
                st.put(time+unit*offset,drum(f,.36 if f<80 else .18,.76),v,(f-70)/180)
            if trial or bar%16 not in [0,1,11,12,15]:
                beat(0,69,.39 if trial else .221)
                if bar%2==0: beat(2.5,97,.146 if trial else .109)
            if trial:
                beat(1.5,91,.25)
                beat(2.75,68,.26)
                if bar%4==3:
                    for n in range(4): beat(3+n*.25,119,.12+.053*n)
            if bar%8==0: st.put(time-.51,s.breeze(1.65,215,6300,.32),.022,.33)
        if not is_cave and bar%8==0: sweep(st,time,bar%16==0,.101)
    for index,part,offset,gain,score in lead:
        theme(st,8*index+offset,bpm,score,part,gain,{'xiao':.105,'hu':.175,'qin':-.19,'fan':.42}.get(part,-.23))
    mix=st.finish(3.55 if is_cave else (2.18 if battle else 2.86),.165 if battle else .216,volume,-4.8)
    path=AUDIO/'bgm'/('bgm_'+name+'.ogg')
    path.parent.mkdir(exist_ok=True,parents=True)
    s.PREVIEW.mkdir(parents=True,exist_ok=True)
    assert np.isfinite(mix).all()
    sf.write(s.PREVIEW/(name+'.flac'),mix,SR,subtype='PCM_16')
    with sf.SoundFile(path,'w',SR,2,format='OGG',subtype='VORBIS',compression_level=.50) as f:
        for a in range(0,len(mix),4096): f.write(mix[a:a+4096])
    assert abs(sf.info(path).frames-len(mix))<2
    print(path.name,round(len(mix)/SR,2),'sec',round(20*np.log10(np.sqrt(np.mean(mix**2))),2),'dB RMS',flush=True)

def title():
    # 云开山门. Three plucked calls, then the same contour carried by the flute.
    score=[
      (0,'qin',.32,.51,'D4:1.5 E4:.5 F4~:1.5 A4:.5 B4:1.5 A4:.5 F4:2'),
      (1,'zheng',.1,.36,'E4:1.5 D4:.5 B3:1 A3:1 D4:2.5 E4:.5 F4:1'),
      (2,'xiao',.15,.449,'A4/:2.5 B4:.5 D5:1 B4:1.5 A4:.5 F4:2'),
      (3,'xiao',.04,.449,'E4~:1.5 F4:.5 A4:1 B3:1 D4/:3'),
      (3,'fan',4.8,.172,'A4:.5 B4:.5 D5:2'),
      (4,'xiao',.06,.424,'B4/:2 D5:.75 E5:1.25 D5:1.5 B4:.5 A4:2'),
      (5,'xiao',.25,.415,'F4:1 A4:1.5 B4:.5 D5:1 E5:1 F5:2'),
      (6,'xiao',0,.393,'E5/:1.5 D5:.5 B4:1 A4:1 B4~:2.25 A4:.75 F4:1'),
      (7,'zheng',.06,.354,'A4:1.5 F4:.5 E4:1 D4:3 A3:.5 B3:.5 D4:1'),
      (8,'hu',.16,.273,'B3:2 A3:2 F3:1.5 A3:.5 B3:2'),
      (8,'zheng',1,.262,'F4:1 B4:.5 A4:.5 F4:2 E4:1 B3:1'),
      (9,'hu',.04,.26,'D4:3 E4:1 F4:2.75'),
      (9,'qin',.45,.37,'B3~:1.5 A3:.5 F3:1.5 E3:1 D3:2'),
      (10,'fan',.12,.3,'D5:1 B4:.5 A4:1.5 F4:1 E4:1.5 F4:.5 A4:2'),
      (11,'qin',.08,.426,'B3:1.5 D4:.5 E4~:2 D4:3'),
      (12,'xiao',.06,.435,'D4/:1.5 E4:.5 F4:1.5 A4:.5 B4:1.5 A4:.5 F4:2'),
      (13,'xiao',.12,.412,'E4~:2 A4:1 F4:1 E4:1 D4:2.25'),
      (14,'xiao',.04,.431,'A4:1 B4:.5 D5:2 B4:.5 A4/:1.5 F4:.5 E4:2'),
      (15,'qin',.04,.457,'D4:2.5 A3:.5 B3:1 A3:3'),
      (15,'fan',3.63,.26,'E5:1 D5:2')
    ]
    arrange('title',72,'DBGA'+'dBGA'+'GBEA'+'GAdA'+'BFGD'+'EBGa'+'DBGA'+'GAdA',score,-22.7)

def cave():
    # 松风入定. Sparse answering phrases with pauses between breaths.
    score=[
      (0,'qin',.63,.58,'D3:2.5 A3:1.5 D4~:2 E4:1 F4:1'),
      (1,'qin',.25,.5,'A4:2.5 F4:1.5 E4~:2.5'),
      (2,'xiao',.31,.345,'D4/:3.25 E4:.75 F4:1.5 A4:.5 F4:1.5'),
      (3,'xiao',.29,.317,'E4:1.5 D4:.5 B3:1 A3:3.5'),
      (3,'fan',5.51,.226,'D5:1 A4:1.5'),
      (4,'zheng',.53,.277,'B3:1.5 D4:.5 F4:2 -:1 A4:1 B4:2'),
      (5,'qin',1.5,.411,'F3:2.5 A3~:1.5 D4:1.75'),
      (6,'fan',.08,.24,'E5:1 D5:3 -:1 A4:2'),
      (7,'qin',.38,.475,'B3~:3.5 A3:2'),
      (8,'xiao',.38,.347,'F4:1.5 A4:.5 B4/:2 A4:2.8'),
      (9,'xiao',0,.332,'D5/:2.5 B4:.5 A4:1.5 F4:1.5 E4:1.5'),
      (10,'qin',.45,.494,'B3:1 D4:.5 E4~:2.5 F4:2 D4:1.5'),
      (11,'qin',.17,.419,'A3:2.5 E3:1.5 D3:3'),
      (12,'fan',1.01,.31,'D4:1 A4:1 B4:1.5 D5:2.5'),
      (13,'zheng',.13,.253,'F4:1.5 E4:.5 D4:2 B3:2 A3:1.5'),
      (14,'hu',.2,.204,'B3:2.5 D4:1.5 A3:3'),
      (15,'qin',.5,.447,'F3:1.5 A3:2 E4~:3'),
      (16,'xiao',.13,.32,'D4:2.5 E4:.5 F4:1 A4/:2.75'),
      (17,'xiao',.47,.337,'B4:1.5 A4:.5 F4:2 E4:3.1'),
      (18,'xiao',.08,.32,'F4:1 E4:.5 D4:2.5 B3:1 D4:2.38'),
      (19,'fan',.62,.255,'A4:2 D5:1 B4:2 A4:2'),
      (20,'qin',.03,.458,'E4~:1.5 D4:.5 B3:2 A3:3'),
      (21,'zheng',.55,.29,'D4:1.5 F4:1 A4:1 F4:2.5 E4:1'),
      (22,'qin',.1,.44,'B3:2 A3:1 D3:2.5'),
      (23,'fan',.25,.24,'A4:2 E4:2 D4:2')
    ]
    arrange('cave',54,'dAEB'+'DGDa'+'BFDG'+'EBda'+'DBGA'+'EBGA'+'dGBF'+'GAdA'+'DBGA'+'GAdB'+'EAda'+'GAdA',score,-24.2)

def realm():
    # 踏雾行. An eight-bar low-string ostinato alternates with the upper line.
    score=[
      (0,'qin',.11,.431,'B3:1.5 D4:.5 E4~:1 F4:1 A4:1.5 F4:.5 E4:2'),
      (1,'zheng',.09,.352,'D4:1 A3:.5 B3:1.5 D4:1 F4:2 E4:1 D4:1'),
      (2,'xiao',.06,.408,'F4/:1.5 A4:.5 B4:2 A4:1.5 F4:.5 E4:2'),
      (3,'xiao',.16,.443,'D4:1.5 E4:.5 F4~:2 B3:2.5'),
      (4,'xiao',.02,.383,'A4:1 B4:1 D5/:2 E5:1 D5:.5 B4:.5 A4:2'),
      (5,'xiao',.15,.424,'B4:1.5 A4:.5 F4:2 D4/:1.5 E4:.5 F4:2'),
      (6,'zheng',0,.344,'B4:.5 A4:.5 F4:1 B3:1.5 E4:.5 F4:1.5 A4:.5 B4:1 A4:1'),
      (7,'qin',.05,.353,'F4~:1.5 D4:.5 E4:1 B3:1 F3:2'),
      (8,'hu',.16,.283,'B3:2 F4:2 E4:1.5 D4:.5 B3:2'),
      (9,'hu',.02,.295,'A3:2.5 B3:.5 D4:1 E4:3'),
      (10,'qin',.19,.423,'F3:1.5 B3:.5 D4:1.5 E4:.5 F4:1.5 D4:.5 B3:2'),
      (11,'fan',.54,.317,'F4:1 A4:1 B4:2 D5:1 B4:.5 A4:.5 F4:1.5'),
      (12,'zheng',0,.386,'D4:1.5 E4:.5 F4:1 A4:.5 F4:.5 E4:1 F4:.5 A4:.5 B4:2'),
      (13,'qin',.1,.387,'B3:1.5 A3:.5 F3:1 D4~:1.5 A3:1.5 B3:1.5'),
      (14,'xiao',.1,.401,'D4/:2 E4:1 F4:1 B4/:2 A4:1.25 F4:.75'),
      (15,'xiao',0,.382,'E4:1 F4:1 A4:2.25 F4:.75 E4:1 D4:1.5'),
      (16,'xiao',.12,.397,'B3:1.5 D4:.5 E4:1 F4:1 A4:1.5 F4:.5 E4:2'),
      (17,'xiao',.02,.403,'D4:1.5 F4:.5 B4/:2 A4:1 F4:1 E4:1.5'),
      (18,'qin',0,.378,'B3:1 F4:.5 A4:.5 B4:2 A4:1 F4:.5 D4:.5 E4:2'),
      (19,'zheng',.08,.309,'F4:1.5 A4:.5 B4:1.5 D5:.5 E5:1 D5:1 B4:2'),
      (20,'hu',.2,.315,'E4:2 D4:1 B3:1 A3:2 B3:2'),
      (21,'fan',0,.288,'A4:1 F4:1 E4:2 D4:1 B3:1 F4:2'),
      (22,'qin',.12,.41,'E4~:1 D4:.5 B3:.5 F3:2 A3:1.5 B3:.5 D4:2'),
      (23,'qin',.13,.421,'F4:2 E4:1 D4:1 B3:2')
    ]
    arrange('realm',80,'bGDA'+'BGEF'+'dAEB'+'GBaF'+'BDEa'+'BGAF'+'dGAB'+'EBGa'+'BGDA'+'BEGF'+'EBdA'+'GEFb',score,-23.4)

def trial():
    # 破阵照夜. The motif is inverted, with drum pickups and rapid pipa replies.
    score=[
      (0,'zheng',0,.462,'B4:1 F4:.5 E4:.5 D4:1 F4:1 B3:.5 D4:.5 E4:.5 F4:.5 A4:1 B4:1'),
      (1,'qin',0,.485,'D4~:1.5 E4:.5 F4:1 B3:1 A3:1 B3:.5 D4:.5 F4:2'),
      (2,'xiao',.12,.489,'B4/:1.5 A4:.5 F4:1 E4:1 F4:1 A4:1 B4:2'),
      (3,'xiao',.04,.462,'D5:1 E5:.5 D5:.5 B4:1 A4:1 B4~:2 F4:1.5'),
      (4,'xiao',0,.438,'B4:1 D5:1 E5:1.5 F5:.5 E5:1 D5:1 B4:2'),
      (5,'xiao',0,.448,'A4:1 B4:.5 A4:.5 F4:1 D4:1 E4:1.5 F4:.5 B3:2'),
      (6,'pi',0,.502,'B3:.5 F4:.5 B4:.5 A4:.5 F4:.5 E4:.5 D4:1 A3:.5 D4:.5 E4:.5 F4:.5 B4:2'),
      (7,'qin',.1,.519,'D4:1.5 F4:.5 E4:1 D4:1 F3~:2'),
      (8,'hu',.05,.341,'B3:2 F4:1 E4:1 D4:1.5 B3:.5 A3:2'),
      (9,'hu',.03,.374,'F3:2 B3:2 D4:1.5 E4:.5 F4:2'),
      (10,'zheng',0,.466,'B4:1 A4:.5 F4:.5 D4:1 B3:1 F4:.5 A4:.5 B4:.5 D5:.5 E5:2'),
      (11,'qin',.08,.474,'E4:1.5 B3:.5 D4:1 A3:1 F3:1 B3:1 F4:2'),
      (12,'xiao',0,.46,'B4:1 F4:.5 E4:.5 D4:1 F4:1 A4/:1.5 B4:.5 D5:2'),
      (13,'xiao',.12,.453,'E5:1 D5:.5 B4:.5 A4:2 B4:1 A4:1 F4:2'),
      (14,'xiao',0,.468,'B4:1.5 D5:.5 E5:2 D5:1 B4:.5 A4:.5 F4:2'),
      (15,'zheng',0,.5,'F4:1 E4:.5 D4:.5 B3:1 F3:1 B3:1.5 F4:.5 B4:2')
    ]
    arrange('trial',100,'BGaF'+'BEGF'+'GADB'+'EaFB'+'bAGD'+'BFEF'+'BGDA'+'BEFb',score,-21.7)

if __name__=='__main__':
    for n,key in enumerate(['title','cave','realm','trial']):
        if key in sys.argv or len(sys.argv)==1:
            s.reset(7129+n)
            globals()[key]()
