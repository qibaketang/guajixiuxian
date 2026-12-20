"""Render original one-shot cues. Peaks apply before the game's volume controls."""
import sound as s
from sound import Stage, bell, drum, breeze, pluck, hz, sf, SR, np, AUDIO, PREVIEW

OUT=AUDIO/'sfx'
OUT.mkdir(parents=True,exist_ok=True)
PREVIEW.mkdir(parents=True,exist_ok=True)
s.reset(782)
bank={}

def cue(name,duration,peak,layers,wet=.105):
    track=Stage(duration,False)
    for layer in layers: track.put(*layer)
    x=track.finish(max(.44,min(1.72,duration*1.18)),wet,peak,-1,True)
    sf.write(OUT/('sfx_'+name+'.wav'),x,SR,subtype='PCM_16')
    bank[name]=x

def jade(freq,t=.085): return bell(freq,t)
def wood(freq,t=.044): return bell(freq,t,True)
def rustle(t=.17): return breeze(t,860,4400,.32)
def silk(pitch,life=.93): return pluck(pitch,'zheng',life)
def air(t=.35): return breeze(t,140,1300,.48)

# A jade game piece against wood. The second contact is deliberately uneven.
for i,(lo,hi) in enumerate([(376,1177),(439,988),(489,1318)]):
    cue(['click','click_b','click_c'][i],.215,-17.8,[
        (0,wood(lo,.026),1),(.011,jade(hi,.034),.355),(.001,rustle(.048),.108),
        (.035,wood(lo*.77,.021),.213)],.059)
cue('page',.347,-20.5,[(0,rustle(.112),.224,-.18),(.049,breeze(.198,410,2050,.4),.235,.19),
                       (.093,wood(432,.041),.83),(.12,jade(878,.058),.27)])
cue('tap',.44,-16,[(0,wood(265),.68),(.018,jade(662,.093),.69),(.067,jade(991,.067),.39)])
cue('error',.53,-17.5,[(0,wood(251,.058),.83),(.098,wood(192,.064),.75),(.033,air(.2),.096)])
cue('coin',.68,-15,[(0,wood(592),.56),(.024,jade(881,.102),.8,-.15),(.106,jade(1318,.119),.59,.18),
                    (.179,jade(1761,.094),.21)],.134)
cue('equip',.704,-14,[(0,rustle(.18),.093),(.043,air(.2),.115),(.094,wood(322,.065),.75),
                       (.117,jade(591,.105),.76),(.142,jade(886,.118),.43),(.237,wood(277,.04),.272)])
cue('loot',.96,-17,[(0,breeze(.26,610,3660,.6),.048),(.03,jade(737,.19),.65,-.13),
                    (.113,jade(990,.209),.48,.17),(.238,jade(1476,.184),.14)],.144)
cue('chest',1.96,-10.7,[
    (0,wood(198,.092),.91),(.068,wood(288),.43),(.103,rustle(.3),.114),(.123,air(.45),.088),
    (.204,silk(62,1.2),.65,-.21),(.283,silk(69,1.3),.64,.16),(.391,silk(71,1.22),.556,-.13),
    (.552,jade(hz(74),.394),.687,.06),(.579,jade(hz(81),.41),.172,-.13),
    (.736,jade(hz(86),.285),.095,.22)],.197)
cue('star',2.06,-11.2,[
    (0,air(.435),.092),(.06,silk(59),.56,-.26),(.156,silk(66),.59,.26),(.251,silk(69),.48,-.11),
    (.347,drum(147,.126),.29),(.362,jade(hz(78),.373),.42,.13),(.37,jade(hz(71),.373),.63)],.189)
cue('breakthrough',3.62,-9.7,[
    (0,air(.973),.151),(.06,pluck(50,'qin',2.33),.755),(.21,pluck(57,'qin',2.19),.533),
    (.343,silk(62,1.55),.588,-.2),(.459,silk(64,1.46),.514,.22),(.572,silk(66,1.76),.481,-.15),
    (.695,silk(69,1.93),.721,.21),(.792,drum(81,.435),.529),
    (.83,bell(hz(74),.823),.489),(.823,s.bow(62,2.55),.35),
    (1.007,s.bow(69,1.98),.172,.22),(1.18,jade(hz(81),.455),.153,.34)],.226)

# Short, quiet turn cues. Impact occurs just after the breath of the movement.
for i,(f,hit) in enumerate([(176,0.144),(139,.168),(212,.127)]):
    cue(['hit','hit_b','hit_c'][i],.568,-18.4,[
        (0,breeze(hit*1.33,490,3400,.69),.184,-.14),
        (.035,breeze(hit*1.48,137,860,.6),.224,.14),
        (hit,drum(f*.78,.068),.575,.11),(hit,wood(f*1.82,.04),.494,.12),
        (hit+.018,jade(f*3.31,.077),.115,.18)],.081)
cue('hurt',.482,-21,[(0,breeze(.238,114,736,.572),.186,.13),
                      (.154,drum(113,.077),.52,-.15),(.164,wood(242,.032),.234,-.17)],.09)
cue('guard',.631,-19,[(0,air(.25),.234),(.121,wood(248,.036),.66),(.145,jade(493,.13),.58),
                       (.162,jade(744,.084),.32)],.131)
cue('evade',.322,-22,[(0,breeze(.223,370,2400,.47),.447,-.24),(.079,air(.22),.36,.24)],.07)
cue('clear',.799,-18,[(0,air(.265),.125),(.039,pluck(57,'ruan',.59),.57),
                       (.124,jade(589,.161),.381)],.132)
cue('fail',.66,-20,[(0,wood(147,.076),.7),(.106,pluck(47,'ruan',.48),.81),(.057,air(.33),.147)])
cue('win',2.61,-11.4,[(0,drum(88,.341),.585),(.024,silk(59),.699),(.175,silk(62),.56,-.21),
                      (.289,silk(66),.592,.21),(.411,silk(69),.534,-.08),(.665,silk(74,1.76),.657),
                      (.669,s.bow(62,1.91),.294),(.671,bell(hz(81),.476),.213)],.163)
cue('lose',1.922,-14,[(0,drum(93,.278),.406),(0,pluck(57,'qin',1.6),.61),
                      (.247,pluck(54,'qin',1.48),.586),(.479,pluck(47,'qin',1.5),.686)],.125)

# Audition reel with the same relative levels as the assets.
order='click click_b click_c page tap equip coin chest loot hit hit_b hurt guard evade clear star breakthrough fail win lose'.split()
reel=np.concatenate([np.pad(bank[k],((0,round(.086*SR)),(0,0))) for k in order])
sf.write(PREVIEW/'音效连听.wav',reel,SR,subtype='PCM_16')
print(len(bank),'sound cues,',round(len(reel)/SR,2),'s reel')
