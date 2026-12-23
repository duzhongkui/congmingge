"""Original illustrated panoramas. Rebuild with Pillow and NumPy."""
from pathlib import Path
from functools import lru_cache
import random
from math import sin, cos, pi
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

out=Path(__file__).resolve().parents[1]/'game/themes/art/journeys'
out.mkdir(exist_ok=True)
S=2
R=random.uniform
pick=random.choice
def col(c):
    return tuple(bytes.fromhex(c)) if isinstance(c,str) else c
def mix(a,b,t):
    return tuple(round(x+(y-x)*t) for x,y in zip(col(a),col(b)))
def pt(v): return tuple(round(n*S) for n in v)
def poly(pts,c): d.polygon([pt(v) for v in pts],col(c))
def line(pts,c,r=1): d.line([pt(v) for v in pts],col(c),max(1,round(S*r)),joint='curve')
def dot(x,y,r,c,h=None):
    if h is None:h=r
    d.ellipse(pt((x-r,y-h,x+r,y+h)),col(c))
def box(x,y,w,h,c):d.rectangle(pt((x,y,x+w,y+h)),col(c))
def grad(a,b,y=0,end=450):
    for j in range(y*S,end*S):
        d.line((0,j,720*S,j),mix(a,b,(j-y*S)/((end-y)*S)))
def stops(*tones):
    for (a,c),(b,t) in zip(tones,tones[1:]): grad(c,t,a,b)

@lru_cache(maxsize=64)
def halo(size,intensity):
    y,x=np.ogrid[-1:1:complex(size),-1:1:complex(size)]
    return Image.fromarray((np.maximum(0,1-np.hypot(x,y))**2*intensity).astype('uint8'))

def glow(x,y,r,c,power=1):
    b=pt((x-r,y-r))
    n=max(2,round(2*r*S))
    img.paste(col(c),(*b,b[0]+n,b[1]+n),halo(n,round(power*255)))

def arc(x,y,w,h,a=0,b=2*pi,rot=0):
    return [(x+w*cos(t)*cos(rot)-h*sin(t)*sin(rot),y+w*cos(t)*sin(rot)+h*sin(t)*cos(rot))
            for t in np.linspace(a,b,64)]

def curve(*points):
    # Smooth interpolating spans through art-directed control points.
    p=np.array((points[0],*points,points[-1]),dtype=float)
    t=np.arange(8)[:,None]/8
    result=[]
    for a,b,c,e in zip(p,p[1:],p[2:],p[3:]):
        result.extend(b+.5*t*((c-a)+t*((2*a-5*b+4*c-e)+t*(3*(b-c)+e-a))))
    return result+[points[-1]]

def star(x,y,r,tone='fffecb',ratio=.62):
    poly([(x+r*ratio*(1 if i%2==0 else .26)*cos(i*pi/4),
           y+r*(1 if i%2==0 else .26)*sin(i*pi/4)) for i in range(8)],tone)

def wash(opacity,draw):
    old=img.copy()
    draw()
    img.paste(Image.blend(old,img,opacity))

def horizon(y,amp,tone,shift,rough=0):
    edge=[(x,y+amp*(sin(x/98+shift)+.37*sin(x/40+shift)+.14*cos(x/17))+R(-rough,rough))
          for x in range(-2,726,3)]
    poly(edge+[(728,455),(-4,455)],tone)
    return edge

def bank(edge,tone,light=None):
    pts=curve(*edge)
    poly(pts+[(730,455),(-5,455)],tone)
    if light: line(pts,light,2)

def cloud(x,y,w,tone):
    for j in range(31):
        a=R(-1,1)
        dot(x+a*w,y-R(0,.07)*w,w*R(.05,.24),tone,w*(1-a*a)*R(.03,.16))
    dot(x,y,w,tone,w*.031)

def pine(x,y,h,c,snow=False):
    line([(x,y),(x,y-h*.88)],c,h*.055)
    for j in range(5):
        w=h*(.28-.041*j)
        a=y-h*(.10+.165*j)
        poly([(x-w,a),(x,a-h*.30),(x+w,a),(x+.12*w,a-h*.03)],c)
        if snow:
            poly([(x-w,a-h*.044),(x,a-h*.30),(x+w,a-h*.044),(x+.25*w,a-h*.093),
                  (x-.06*w,a-h*.061),(x-.32*w,a-h*.105)],'fffdf3')

def birch(x,y,h,tones,lean=.08):
    # White bark, fine dark notches and separate clusters of illuminated leaves.
    for j in range(8):
        a=R(-.31,.31)*h
        b=R(.44,1.06)*h
        line([(x,y),(x+lean*h*.5,y-h*.44),(x+a+lean*b,y-b)],'715447',h*.017)
        for i in range(29):
            t=R(0,pi*2); r=R(0,.24)*h
            dot(x+a+lean*b+r*cos(t),y-b+r*sin(t),R(.02,.13)*h,pick(tones),R(.018,.075)*h)
    line([(x,y),(x+lean*h,y-h)],'d4a884',h*.061)
    line([(x+1,y),(x+lean*h+1,y-h)],'fff3d6',h*.047)
    for j in range(11):
        v=h*j*.077
        line([(x+lean*v-h*.021,y-v),(x+lean*v+R(0,.025)*h,y-v-h*.009)],'725040',h*.01)

def yurt(x,y,r,dusk=False):
    shadow,canvas,rim=('875464','fbc58f','be4b35') if dusk else ('cea884','fff5d7','c44635')
    dot(x+r*.26,y+r*.03,r*1.21,'785767' if dusk else '657e78',r*.145)
    box(x-r,y-r*.68,r*2,r*.68,shadow)
    dot(x,y,r,shadow,r*.12)
    box(x-r,y-r*.68,r*1.62,r*.69,canvas)
    dot(x-r*.19,y,r*.81,canvas,r*.11)
    poly([(x-r*1.05,y-r*.67),(x-r*.19,y-r*1.18),(x+r*.2,y-r*1.18),(x+r*1.06,y-r*.67)],canvas)
    poly([(x+r*.19,y-r*1.18),(x+r*1.06,y-r*.67),(x+r*.61,y-r*.67)],shadow)
    for i in [-.68,-.54,-.085]:
        line(arc(x,y+r*i,r*1.02,r*.098,0,pi),rim,r*(.066 if i!=-.54 else .035))
    box(x-r*.21,y-r*1.24,r*.43,r*.097,rim)
    box(x-r*.27,y-r*.35,r*.34,r*.45,'854139')
    box(x-r*.23,y-r*.31,r*.25,r*.4,'ffef83' if dusk else '593643')
    if dusk: glow(x-r*.12,y-r*.19,r*.8,'ffb33d',.84)

def sheep(x,y,r,dusk=False):
    c='fbbd8e' if dusk else 'fffce6'
    dot(x+r*.4,y+r*.53,r*1.13,'765571' if dusk else '718751',r*.2)
    for u in [-.44,.64]: line([(x+r*u,y),(x+r*u,y+.62*r)],'503637',max(1,r*.135))
    dot(x,y-r*.09,r,c,r*.57)
    dot(x-r*.06,y-r*.38,r*.58,c,r*.41)
    dot(x-r*.84,y-r*.11,r*.29,'48393e',r*.34)
    dot(x-r*.93,y-r*.31,r*.36,'48393e',r*.13)

def tor(x,y,w,h,palette):
    # A single irregular silhouette with a lit flank, capstone and eroded seams.
    shadow,face,light=palette
    n=max(9,int(h/12))
    lean=R(-.27,.27)
    left=[]; right=[]; fold=[]
    for i in range(n+1):
        t=i/n
        r=w*(.53-.21*t+.07*sin(11*t)+R(-.052,.03))
        if i==n: r*=R(.25,.77)
        u=x+w*lean*t+R(-.032,.032)*w
        v=y-t*h
        left.append((u-r,v+R(-.021,.025)*h))
        right.append((u+r,v+R(-.027,.023)*h))
        fold.append((u+r*R(-.27,.32),v))
    poly(left+right[::-1],shadow)
    poly(left+fold[::-1],face)
    poly(left[-3:]+right[-1:-4:-1]+[fold[-2]],light)
    for i in range(1,n-1):
        u,v=left[i]
        a,b=right[i]
        if i%2:
            line([(u,v),(fold[i][0],v-h*.02),(a,b)],mix(shadow,face,.58),R(.8,2))
        else:
            poly([(u,v),(u+(a-u)*R(.2,.76),v-R(.02,.043)*h),left[i+1]],mix(face,light,.46))
        for j in range(6):
            dot(R(u,a),v+R(-1,2),R(.29,.82),pick(palette))
    for j in range(3):
        i=random.randrange(2,n-1)
        u,v=fold[i]
        line([(u-w*.085,v-h*.061),(u-w*.12,v),(u-w*.064,v+h*.018),(u-w*.06,v+h*.091)],shadow,1.1)

def goose(x,y,r):
    c='583d51'
    line(curve((x-r,y-r*.58),(x-r*.42,y-r*.52),(x,y),(x+r*.36,y-r*.38),(x+r,y-r*.46)),c,max(1,r*.088))
    poly([(x-r*.89,y-r*.59),(x-.2*r,y-r*.18),(x,y),(x-.33*r,y-r*.47)],c)
    dot(x,y,.22*r,c,r*.083)
    line([(x-r*.45,y-r*.059),(x,y)],c,r*.073)

def lake(y,sky,deep,sx,ice=False):
    ref=img.crop(pt((0,0,720,y)))
    ref=ImageOps.flip(ref).resize(pt((720,450-y))).filter(ImageFilter.GaussianBlur(2*S))
    grad(sky,deep,y)
    img.paste(ref,pt((0,y)),Image.new('L',ref.size,106))
    for i in range(330):
        a=R(y,451); x=R(0,720)
        if i%3==0: x=sx+R(-1,1)*(10+(a-y)*.5)
        dot(x,a,R(1,22),pick([sky,'fff7cd' if abs(x-sx)<92 else 'a6e9ea']),R(.26,.94))
    if ice:
        for x,w in [(61,131),(494,226),(207,90),(677,111)]:
            line([(x-w,451),(x,385),(x-42,366),(x+w*.8,311),(x+w*.5,292),(x+w,266)],'f0fffc',1.8)
            line([(x,385),(x+w*.52,379),(x+w*.88,390)],'cffbfd',1)

def meadow(y,colors,flowers=None,drift=0):
    for i in range(1450):
        x=R(-8,728); a=R(y,458)
        h=(a-y)/(459-y)*R(3,22)
        u=x+R(-4,6)+drift*h
        line([(x,a),(u,a-h)],pick(colors),R(.4,2))
        if flowers and i%11==0:
            dot(u,a-h,h*.19+1,pick(flowers),h*.129+1)

def mountain_peaks(y,light,dark):
    for x,h in [(101,91),(243,63),(354,86),(485,131),(637,92)]:
        poly([(x-179,y),(x-83,y-h*.42),(x,y-h),(x+57,y-h*.53),(x+78,y-h*.61),(x+178,y)],dark)
        poly([(x-179,y),(x-83,y-h*.42),(x,y-h),(x-19,y-h*.56),(x+23,y-h*.36),(x-22,y)],light)
        poly([(x-47,y-h*.68),(x,y-h),(x+39,y-h*.68),(x+3,y-h*.83),
              (x-15,y-h*.66),(x-12,y-h*.79)],'fff6e2')

def northern_landscape(m):
    # Each entry places the light source and horizon as well as choosing the sky.
    sky,dawn,sx,sy,h,r=[
        ('81bde8','ffe4b4',469,140,239,36),('57548e','ffa479',199,160,218,45),
        ('4ebdc9','fff0b2',465,94,255,35),('79c2f0','fffbc9',494,143,231,33),
        ('459fce','fff3c9',252,94,213,32),('429aca','ffe8c1',520,110,190,30),
        ('2d9ccc','fcecc1',555,132,247,39),('a183ae','ffc877',491,198,268,62),
        ('508ebf','fed29b',276,132,259,44),('56accc','fff6ab',312,120,222,30),
        ('633c74','ff9a62',198,184,246,61),('102247','a6bbdc',515,101,254,26),
        ('64a5ca','ffe4b6',364,142,209,44)][m-1]
    grad(sky,dawn,0,h)
    dusk=m==11
    if m==12:
        for phase,color in [(1,'62ffcb'),(2.9,'9cd8ff')]:
            def aurora():
                for x in range(720):
                    y=75+55*sin(x/141+phase)+25*cos(x/83+phase)
                    line([(x,y),(x+16,y-R(38,125))],color,1.4)
            wash(.25,aurora)
            img.paste(img.filter(ImageFilter.GaussianBlur(3*S)))
        for j in range(180): dot(R(0,720),R(0,171),R(.36,1.42),'f6f7d1')
    else:
        for j in range(11):
            cloud(R(-28,748),R(55,h*.69),R(51,179),mix(sky,dawn,R(.6,.98)))
    glow(sx,sy,143,'ffdda6',.82)
    dot(sx,sy,r,'fffadc')
    if m==2: mountain_peaks(h+10,'d9a99b','846684')
    for i in range(3):
        tint=['527185','79618a','824f6a','315a7b'][1 if m==2 else 2 if dusk else 3 if m==12 else 0]
        horizon(h-21+16*i,17-i*2,mix(dawn,tint,.37+.23*i),m*.8+1.6*i,1.6)
    grass='c4deef d5f3ff a4bd80 8ab872 b8d656 82be58 b3bd54 c7ac62 d08741 d8a538 a05c4c afccec 97bc56'.split()[m-1]
    if m in (2,6,8):
        lake(h+9,'ffc896' if m==8 else '82d8e0','6f648f' if m==8 else '26709f',sx,m==2)
    else:
        for i in range(4):
            edge=horizon(h+19+i*43,18+i*3,mix(grass,'183753',i*.117),m*.74+i*2.6)
            line(edge,mix(grass,'fff9bc',.53),1.8)
    if m==1:
        for x,y,w in [(367,248,18),(306,257,26),(212,286,44)]: yurt(x,y,w)
        for i in range(28):
            t=i/27
            x=246+108*sin(4*t)-158*t+(10 if i%2 else -6)*(t+.28)
            y=289+t*t*168; w=2+t*6
            line(arc(x,y,w,w*1.3,-.11,pi+.4,.71),'6997b8',w*.58)
        for x in [-5,35,67,710,666]: pine(x,372,R(101,243),'326778',True)
    if m==2:
        for x in range(-20,736,13):
            if 96<x<576: continue
            pine(x,249,R(21,66),'434e73',True)
        bank([(-5,315),(90,341),(173,398),(260,416),(445,464),(725,459)],'cae5f8','fff8ea')
        bank([(-5,458),(380,466),(625,361),(726,331)],'b0cfee','fff6ca')
    if m==3:
        for x,y,w,a in [(579,296,58,106),(648,301,79,142),(112,311,96,201),(186,321,67,139),
                        (249,324,82,195),(50,343,110,244),(117,344,107,110)]:
            tor(x,y,w,a,('754d44','b4745b','e7aa73'))
        bank([(-5,332),(331,321),(482,307),(612,270),(724,284)],'8db463','c0cb77')
        bank([(-5,326),(201,293),(298,311),(536,394),(726,363)],'89a95e','efdf89')
    if m==4:
        bank([(-6,390),(249,360),(343,296),(512,276),(725,297)],'c2d979','fff4d8')
        for j in range(34): birch(R(7,719),R(247,286),R(16,51),['ffaf9a','fff1dc','f27d7c'])
        for x,y,a,l in [(104,333,148,.09),(694,371,176,-.05),(15,449,315,.37)]:
            birch(x,y,a,['f68c92','ffc9b5','fff0d8','f9998f'],l)
        line(curve((-11,329),(58,222),(126,192),(207,110),(291,95)),'633c42',12)
        for i in range(177):
            x=R(48,307); y=235-x*.5+R(-40,38)+15*sin(x*.04)
            dot(x,y,R(4,16),pick(['f3858a','ffc5b5','ffe6ca','ffafaa']),R(4,12))
        for i in range(103):
            x=R(78,625); y=R(65,392)
            poly(arc(x,y,4,1.4,rot=R(-2,2)),'ffddd2')
    if m==5:
        for x,y,w in [(526,226,17),(578,241,22),(624,251,29)]: yurt(x,y,w)
        for i in range(4):
            for j in range(6-i):
                y=263+i*23+R(-6,6)
                sheep(111+23*i+j*(42+i*4)+R(-6,6),y,7+3*i)
        for j in range(5):
            x=6+j*48; y=390-j*8
            line([(x,y),(x-7,y-58)],'96592e',9)
            line([(x-3,y-47),(x+53,y-56)],'c88a50',7)
    if m==6:
        bank([(-4,228),(179,252),(347,329),(536,357),(725,274)],'9ccd5a','fffed8')
        for i in range(21): birch(R(28,165),258,R(30,94),['b6cf45','68a03f','94bb48'])
        for j in range(87):
            x=R(-9,210); y=R(392,451); a=R(19,151)
            line([(x,y),(x+10,y-a)],pick(['427c4d','73a345']),3)
            if j%6==0: dot(x+10,y-a,3,'ad683a',13)
    if m==7:
        for i,(x,y,a) in enumerate([(242,299,115),(140,357,219),(48,417,339)]):
            line([(x,y),(x,y-a)],'774932',6)
            dot(x,y-a,7,'ffc847')
            for k,tint in enumerate(['e24d38','ffcc50','e7f9ed','38a8a5']):
                length=a*(.77-.087*k)
                wave=[(x+u*length,y-a+13+k*a*.088+u*23+sin(u*7+k*.69)*11) for u in np.linspace(0,1,40)]
                poly(wave+[(u,v+6+a*.026) for u,v in reversed(wave)],tint)
        meadow(266,['c0bf61','a8af48','e8d26d','7d9036'],['fff1aa'],1.8)
    if m==8:
        bank([(-5,293),(106,332),(311,386),(511,375),(725,285)],'aa8856','ffe28b')
        for i in range(11):
            goose(64+57*i,94+abs(i-4)*21,34-2*abs(i-4))
        for j in range(7): goose(154+j*24,223+abs(j-4)*9,10)
    if m==9:
        for j in range(15): tor(215+j*29,301,R(35,59),R(73,173),('956254','c2794a','efae73'))
        for x,y,w,a in [(604,311,89,184),(690,353,113,231),(118,328,132,194),(9,360,161,317)]:
            tor(x,y,w,a,('763938','b75d34','eea156'))
        bank([(-5,340),(207,261),(369,285),(562,278),(725,295)],'b76731','ffc167')
    if m==10:
        bank([(-4,398),(153,362),(291,321),(495,285),(725,297)],'ffb739','ffe598')
        for j in range(53):
            x=R(-40,746)
            if 202<x<435:continue
            birch(x,R(253,304),R(67,196),['e97a20','fdae2a','ffe477'])
        for x,y,r in [(674,385,325),(134,368,282),(27,440,365)]:
            birch(x,y,r,['f98a19','ec5d20','ffb531','ffda4c'],R(-.12,.17))
        for j in range(156):
            x=R(-2,720); y=R(34,430)
            poly(arc(x,y,R(1.3,5),1.8,rot=x),pick(['fff2a1','eb7318','ffb819']))
    if m==11:
        for x,y,w in [(239,294,22),(156,304,43),(64,329,61)]: yurt(x,y,w,True)
        for i in range(22):
            t=i/21
            sheep(180+R(-18,18)+269*t,315+sin(t*4.6)*20+42*t,6+t*7,True)
        for i in range(7): goose(402+i*34,125+abs(i-3)*9,13)
    if m==12:
        for j in range(59):
            x=R(-22,719)
            if 104<x<531: continue
            pine(x,R(283,319),R(38,162),'214660',True)
        yurt(245,293,29,True)
        yurt(159,310,58,True)
        bank([(-9,341),(124,325),(265,356),(532,306),(726,340)],'a4c5e4','fff8dd')
        for x in [-13,62,680,748]: pine(x,411,R(141,253),'245168',True)
    if m==13:
        # The four seasons flow across a single skyline, without panel seams.
        for x,y,a in [(31,353,209),(136,272,116),(212,249,70)]:
            birch(x,y,a,['ff9585','fff1e2','ffccc3'],.05)
        yurt(318,257,19); yurt(255,271,26)
        bank([(-5,462),(147,433),(387,279),(541,248),(728,272)],'df9534','ffdc7c')
        for x,y,a in [(466,289,93),(530,298,166),(604,324,184)]:
            birch(x,y,a,['ffc530','e17a29','fa9c12'])
        bank([(-5,472),(289,460),(522,361),(651,312),(725,298)],'e4f8ff','fffce9')
        for x in [641,699,736]: pine(x,363,R(115,252),'326778',True)
        for i in range(5): goose(233+i*43,85+abs(i-2)*9,12)
    if m in (1,12):
        for j in range(202): dot(R(0,720),R(0,450),R(.42,2.2),'fffdf8')
    if m in (3,4,5,6,8,9,10,11):
        meadow(352,[mix(grass,'243d47',t) for t in [.05,.15,.27,.48]],
               ['ffef83','fffbd7','ffa07e'] if m in (3,4,5,6) else None,.25)


# The moving whale occupies the central third of the home panorama. The largest
# shapes frame it, while secondary motifs remain visible on the standalone cards.
def fish(x,y,r,tone,angle=0,striped=False):
    def move(u,v):
        return (x+r*(u*cos(angle)-v*sin(angle)),y+r*(u*sin(angle)+v*cos(angle)))
    poly([move(-.56,0),move(-1.52,-.6),move(-1.36,0),move(-1.52,.56)],tone)
    poly(arc(x,y,r,r*.49,rot=angle),tone)
    if r>=8:
        poly([move(-.53,0),move(-.84,-.65),move(.51,-.39)],tone)
        if striped:
            for j in [-.51,.06,.49]:
                line([move(j-.03,-.39),move(j+.1,.08),move(j-.05,.38)],'fff4d2',r*.12)
        dot(*move(.62,-.07),r*.075,'113353')

def whale(x,y,w,base,belly):
    def p(a,b): return x+w*a/100,y+w*b/100
    def shape(c,*pts): poly(curve(*(p(*t) for t in pts)),c)
    shape(base,(-93,0),(-81,-16),(-28,-26),(17,-24),(52,-14),(91,-13),(111,-27),
          (124,-48),(151,-49),(135,-32),(123,-26),(145,-22),(166,-4),
          (139,-6),(119,-14),(111,-11),(63,12),(13,24),(-39,29),(-84,19))
    shape(belly,(-92,4),(-74,10),(-46,8),(-24,5),(13,14),(68,7),(31,21),(-28,29),(-80,20))
    for i in range(8):
        a=-86+i*5
        line(curve(p(a,11),p(a+8,18),p(a+24,23+.57*i)),mix(base,belly,.6),w*.005)
    shape(base,(-22,7),(19,17),(42,44),(19,38),(-8,22))
    line(curve(p(-79,-16),p(-37,-24),p(5,-24),p(39,-17)),mix(base,'b5fff6',.54),w*.012)
    dot(*p(-51,1),w*.019,'142954')
    dot(*p(-51,.35),w*.007,'ffffed')
    for i in range(34):
        dot(*p(R(-36,62),R(-11,-2)),R(.41,1.5),mix(base,'b5fff6',.35))

def jelly(x,y,r,tone):
    glow(x,y,r*2.05,tone,.63)
    for j in range(9):
        line([(x+r*((j-4)*.18+sin(q*7+j)*.1-.14*q*q),y+q*r)
              for q in np.linspace(.12,1.55+.5*sin(j),31)],mix(tone,'452a9c',.23),max(1,r*.038))
    dot(x,y,r,tone,.69*r)
    dot(x,y+r*.21,r*.96,mix(tone,'792783',.32),r*.36)
    for j in range(5):
        dot(x+(j-2)*r*.36,y+r*(.26+.11*cos(j-2)),r*.19,tone,r*.114)
    dot(x-r*.31,y-r*.38,r*.21,'fffaed',r*.086)
    for i in range(6): dot(x+R(-.72,.72)*r,y+r*R(-.26,0),r*.038,'fffde3')

def coral(x,y,r,tone,angle=-1.6):
    def branch(x,y,length,a,depth):
        u=x+length*cos(a); v=y+length*sin(a)
        line([(x,y),(u,v)],tone,max(1,length*.18))
        dot(u,v,length*.1,tone)
        if depth:
            for t in [-.48,.48]: branch(u,v,length*.74,a+t+R(-.32,.32),depth-1)
        else: dot(u,v,min(2.3,length*.19),mix(tone,'ffed8b',.72))
    branch(x,y,r,angle,5 if r>=28 else 4)

def kelp(x,y,h,tone):
    for i in range(7):
        w=R(.38,1)*h
        a=R(-.39,.4)
        pts=[(x+w*(a*t+.062*sin(t*8+i)),y-w*t) for t in np.linspace(0,1,19)]
        poly(pts+[(u+sin(j*pi/18)*w*.086,v) for j,(u,v) in enumerate(reversed(pts))],tone)

def shell(x,y,r):
    for i in range(11):
        t=i*.22-2.67
        poly(arc(x+r*.5*cos(t),y+r*.5*sin(t),r*.5,r*.14,rot=t),['ff8871','ffbc8a'][i%2])
        line([(x,y),(x+r*.91*cos(t),y+r*.91*sin(t))],'fff2bf',r*.025)

def starfish(x,y,r):
    for shift,c in [(4,'c27352'),(0,'ff815c')]:
        poly([(x+r*cos(i*pi/5+.5)*(.47 if i%2 else 1),y+shift+r*sin(i*pi/5+.5)*(.37 if i%2 else .82))
              for i in range(10)],c)
    for a in range(5):
        for t in [.17,.38,.59]:
            dot(x+r*t*cos(2*pi*a/5+.5),y+r*t*.82*sin(2*pi*a/5+.5),r*.05,'ffebb2')

def underwater_arch(x,y,r):
    for j in range(2):
        a=x+r*(j-.5)*1.38
        box(a-.21*r,y,.42*r,r*1.86,'195a78')
        for k in range(3):
            box(a+r*(k*.12-.18),y,.081*r,r*1.85,'328398')
        box(a-.31*r,y-10,.62*r,.21*r,'459e9e')
        box(a-.35*r,y-17,.70*r,.12*r,'9dc490')
    for j in range(13):
        a=pi+j*pi/13
        b=a+pi/13-.018
        poly(arc(x,y,.86*r,.98*r,a,b)+arc(x,y,.57*r,.72*r,b,a),mix('23798a','79b38f',j%3*.29))
        line(arc(x,y,.86*r,.98*r,a,b),'a2d69c',3)

def ocean(m):
    surface,depth,sx=[
        ('91e1ec','20406f',284),('56bff4','153b84',386),('efb9c2','51318f',492),
        ('1aabc7','09264f',469),('27577f','10123a',212),('ad8ddf','222069',294),
        ('86fbd5','309bb5',542),('86dcdf','12406d',296),('52c5d9','114284',168),
        ('297890','0b1839',237),('16407e','070c2e',529),('64528e','142051',416),
        ('eb9f88','303276',368)][m-1]
    stops((0,surface),(176,mix(surface,depth,.42)),(450,depth))
    glow(sx,4,348,'fffecb',.4 if m in (5,10,11) else .88)
    def light():
        for i in range(14):
            x=sx+R(-185,185)
            u=sx+(x-sx)*(3.3 if m!=4 else 1.7)
            poly([(x,0),(x+R(5,36),0),(u+66,463),(u,463)],'c6fff6')
    wash(.052 if m in (5,10,11,12) else .122,light)
    if m in (2,3,7,8,9,13):
        for i in range(116):
            x=R(-10,730); y=R(0,67); w=R(5,47)
            dot(x,y,w,mix(surface,'fffecb',R(.16,.67)),w*.039)
    if m==4:
        for i,c in enumerate(['21849f','0f5579','0d3660','102047']):
            edge=[(x,64+.0034*(x-410)**2-i*22+13*sin(x/34+i)+R(-7,7)) for x in range(-5,734,8)]
            poly([(-9,0),(734,-7),(734,451)]+list(reversed(edge))+[(-7,431)],c)
            for j in range(11):
                x=R(0,720)
                if 240<x<514: continue
                y=64+.0034*(x-410)**2-i*22+R(-20,13)
                poly([(x-21,y-36),(x+19,y-42),(x-7,y+R(19,88))],c)
    if m in (1,11):
        c=['d3ffff','92e3e9','5ca8cb'] if m==1 else ['17427c','123166','0b2152']
        for i in range(12):
            x=i*72-24; y=65+.0011*(x-334)**2+R(-26,43)
            poly([(x-49,0),(x+47,0),(x+43,y*.7),(x,y),(x-28,y*.78)],c[1])
            poly([(x-51,0),(x+25,0),(x,y),(x-28,y*.78)],c[0])
            poly([(x+43,y*.7),(x,y),(x+9,y*.33)],c[2])
    for i in range(3):
        h=310+i*42
        edge=horizon(h,39-i*4,mix(surface,depth,.45+.225*i),m*.72+i,6)
        for j in range(6):
            x,v=pick(edge)
            kelp(x,v+31,R(40,98),mix(surface,depth,.52+.185*i))
    if m not in (5,9,10,11):
        for j in range(29):
            x=R(15,710); y=203+66*sin(x*.012+m)+R(-37,37)
            r=R(2.4,7.6)
            fish(x,y,r,pick(['196492','f69258','ffe484']),R(-.4,.4))
    if m==1:
        for x,y,w in [(-24,391,240),(652,432,169)]:
            poly([(x-w,y-32),(x+28,y-67),(x+w,y),(x+w*.47,466),(x-w,460)],'559bca')
            poly([(x-w,y-32),(x+28,y-67),(x+w,y),(x+w*.24,y-25)],'ddffff')
        for j in range(4): fish(169-j*37,212+j*24,18-j,'cbfff9',-.27)
    if m==2:
        whale(270,133,168,'195382','9cd3dc')
        whale(151,226,65,'2c6c98','bde3e6')
    if m==3:
        for i in range(27):
            x=R(-24,193) if i%2 else R(535,747)
            coral(x,R(356,480),R(34,98),pick(['ee6388','fd9161','ca3f70','f29194','a04f9f']))
        for x,y,r in [(210,149,32),(258,196,21),(142,115,18),(559,248,26)]:
            fish(x,y,r,'ff822f',-.13,True)
    if m==4:
        for j in range(25):
            fish(359+R(-116,135),111+R(-27,48),R(3,11),'acffe9',.15)
        glow(412,85,137,'dcfff4',.73)
    if m==5:
        for j in range(460):
            t=R(0,2*pi)
            x=345+cos(t)*R(223,270); y=199+sin(t*2)*R(75,137)
            r=R(1,4.5); tone=pick(['dcff86','88ffe5','adffdc'])
            if j%4==0: glow(x,y,22,tone,.65)
            dot(x,y,r,tone,r*.76)
        for x,y in [(109,182),(543,91),(601,223),(256,109)]: star(x,y,13)
    if m==6:
        for x,y,r in [(289,83,26),(478,119,36),(646,112,31),(51,186,29),(225,240,26),
                      (568,201,59),(137,156,69),(651,306,32),(65,326,37)]:
            jelly(x,y,r,pick(['ffd4e9','d5c7ff','beffed']))
    if m==7:
        bank([(-5,276),(154,327),(380,382),(611,273),(725,257)],'ffdfac','ffe8ba')
        for j in range(233):
            dot(R(-2,725),R(366,450),R(.72,3.2),pick(['eeb48d','ffedc3']),R(.3,1.5))
        for x,y,r,t in [(96,162,39,0),(166,209,29,.3),(528,158,23,0),(583,197,34,-.3)]:
            fish(x,y,r,'ff872e',t,True)
        for x,y,r in [(128,355,44),(547,394,34),(601,318,21)]: starfish(x,y,r)
        shell(234,421,53); shell(652,374,35)
    if m==8:
        underwater_arch(97,251,150)
        underwater_arch(607,276,82)
        for j in range(24):
            fish(R(95,550),110+32*sin(.5*j)+R(-21,21),R(4,10),'21496b',-.25)
    if m==9:
        for j in range(186):
            a=R(-3.35,1.24); r=R(.76,1.16)
            x=341+287*cos(a)*r; y=249+163*sin(a)*r
            fish(x,y,R(3,13),pick(['8eddee','cdf6f7','fcffdc']),a+pi/2)
    if m==10:
        # The whale fall is a garden of luminous life around a curved rib cage.
        line(curve((92,306),(158,272),(294,298),(468,312),(623,283)),'91abb1',10)
        for j in range(23):
            x=102+j*22; y=286+23*sin((x-256)/133)
            h=69+43*cos((x-184)/116)
            line(curve((x-8,y+h),(x-27,y+h*.42),(x-23,y),(x-7,y-18),(x+14,y),
                       (x+23,y+h*.57),(x+18,y+h)),mix('5b8e96','b4d1c2',.7-j*.018),5)
        for j in range(9):
            jelly(R(38,632),R(89,191),R(8,23),'9cfff0')
    if m==11:
        glow(171,127,132,'97ffff',.5)
        line(curve((92,241),(78,149),(122,88),(161,99),(171,127)),'5ed0e4',3)
        dot(171,127,16,'cffff3')
        glow(171,127,71,'d2fffd')
        fish(95,238,104,'182960',-.19)
        dot(138,213,12,'60c4e8')
        dot(141,213,8,'041638')
        line([(167,224),(198,217)],'7bbdee',3)
        for i in range(153): dot(R(0,715),R(0,417),R(.61,1.94),'67b1e0')
    if m==12:
        glow(485,124,192,'ffd7ba')
        dot(485,124,65,'fff7c1'); dot(504,103,63,'694d93')
        for i in range(60): star(R(7,644),R(24,312),R(1,5))
        for x,y,r in [(129,191,52),(75,89,22),(581,262,38)]: jelly(x,y,r,'dab9ff')
    if m==13:
        glow(365,171,246,'ffefbb')
        for i in range(13):
            t=i*pi/12
            x=361+245*cos(t); y=306-212*sin(t)
            dot(x,y,7,'fff0ad'); glow(x,y,37,'ffb85c')
        shell(360,304,206)
        dot(360,301,155,'b9457f',25)
        poly(arc(360,297,155,67,0,pi),'e87779')
        line(arc(360,297,155,29,0,pi),'ffe4a2',6)
        for i in range(8):
            a=.2+i*.38
            line([(360+155*cos(a),297+32*sin(a)),(360+155*cos(a+.16),297+60*sin(a+.16))],'ffba90',3)
        glow(360,184,176,'e7fff2')
        poly([(271,166),(299,118),(421,118),(449,166),(360,263)],'fff4ce')
        poly([(280,166),(303,124),(417,124),(440,166),(360,254)],'3dd6d7')
        poly([(280,166),(440,166),(360,254)],'244d9b')
        poly([(318,166),(360,124),(402,166),(360,254)],'affff4')
        star(314,143,31)
    for j in range(7 if m not in (1,7,9,11) else 2):
        x=R(-24,139) if j%2 else R(587,738)
        r=R(22,61)
        if m in (5,10,11,12): tone=pick(['a96ab7','1b86a0','3abaac'])
        elif m==1: tone='347992'
        else: tone=pick(['fb697e','ff9e67','8e63be','2cbea8','1b6688'])
        coral(x,R(392,469),r,tone)
    for x in [-1,34,691,740]:
        kelp(x,486,R(82,168),'166281' if m==7 else mix(depth,'081c40',.37))
    for i in range(61):
        x=R(0,720); y=R(0,437); r=R(1.1,6.4)
        d.ellipse(pt((x-r,y-r,x+r,y+r)),outline=col('84dded'),width=1)
        dot(x-r*.43,y-r*.48,.28*r,'fffadc')


# Brass, velvet and glass. Windows, shelves and towers are independent set pieces.
gold='ebaf59'
cream='fff1ad'

def stars(n=84):
    for i in range(n):
        x=R(0,720); y=R(0,362)
        if i%9: dot(x,y,R(.47,1.7),'ffefc8')
        else: star(x,y,R(4,10))

def moon(x,y,r,crescent=False):
    glow(x,y,r*2.5,'ffd88b',.75)
    dot(x,y,r,'fff7ca')
    if crescent: dot(x+r*.31,y-r*.28,r*.88,'3b3268')

def spire(x,y,w,h,tone='221936',snow=False):
    box(x-w*.5,y-h,w,h,tone)
    roof=[(x-w*.72,y-h),(x,y-h-1.43*w),(x+w*.72,y-h)]
    poly(roof,tone)
    poly([roof[0],roof[1],(x+w*.11,y-h)],'acc6ed' if snow else mix(tone,'a45f84',.35))
    line([roof[1],(x,y-h-1.74*w)],tone,1.4)
    dot(x,y-h-1.8*w,max(1,w*.054),gold)
    for i in range(int(h/(w*.55))):
        for u in [-.26,0,.26]:
            if R(0,1)<.34:continue
            a=x+w*u; b=y-h+(.19+i*.55)*w
            dot(a,b,w*.052,'ffd884')
            box(a-w*.052,b,w*.104,w*.14,'ffbd69')

def skyline(y,tone,snow=False):
    horizon(y,18,tone,.9)
    for j in range(20):
        x=R(-10,730); w=R(12,35)
        spire(x,y+26,w,R(47,125),tone,snow)

def shelf(x,y,w,rows):
    box(x,y,w,rows*77,'261735')
    for j in range(rows):
        base=y+77*j+66
        for i in range(int(w//16)):
            h=R(34,64); u=x+i*16
            c=pick(['ab494a','524b88','33807b','ac6247','663958'])
            box(u,base-h,14,h,c); box(u+1,base-h,2,h,mix(c,'ffeeae',.26))
            for a in [6,10,h-6]: box(u,base-h+a,14,1.5,gold)
            if i%3==0: star(u+7,base-h*.42,4)
        box(x-3,base,w+6,11,'794046'); box(x-3,base,w+6,3,'d89155')

def ledge(y,tone='69334a'):
    grad(tone,mix(tone,'131436',.58),y)
    for j in range(10):
        v=R(y+3,449)
        line([(0,v),(720,v)],mix(tone,gold,.18),1.3)
    box(0,y,720,4,gold)
    for j in range(13):
        x=R(-10,734)
        dot(x,R(y+9,450),R(12,61),mix(tone,'101332',.42),R(1,3))

def curtain(x,sign,tone):
    for j in range(7):
        w=192-19*j
        poly(curve((x,-7),(x+sign*w,-7),(x+sign*w*.72,128),(x+sign*w*.31,236),
                   (x+sign*w*.56,374),(x+sign*w*.68,455),(x,455)),mix(tone,'1e103a',.51*(j%2)))
    line([(x,216),(x+sign*73,242)],gold,8)
    line([(x+sign*71,239),(x+sign*91,302)],gold,3)
    dot(x+sign*91,304,7,'ffbd6d',17)

def crystal(x,y,r,tone):
    glow(x,y,1.86*r,tone,.64)
    poly([(x,y-r),(x+r*.43,y+.08*r),(x,y+r),(x-r*.43,y+.08*r)],tone)
    poly([(x,y-r),(x+r*.43,y+.08*r),(x,y-r*.19),(x-r*.43,y+.08*r)],'b3edff')
    poly([(x,y-r),(x+r*.15,y+.043*r),(x,y+r),(x-r*.16,y+.04*r)],'efffff')
    star(x-r*.2,y-r*.31,r*.17)

def candle(x,y,h,w):
    box(x-w,y-h,w*2,h,'fbb767'); box(x-w,y-h,w*.72,h,'ffe296')
    dot(x,y-h,w,'fff2a6',w*.35)
    glow(x,y-h-10,74,'ff8221')
    dot(x,y-h-1.57*w,w*.52,'fff3a8',w*1.17)
    dot(x,y-h-w,w*.28,'fffdea',w*.62)

def potion(x,y,r,tone):
    glow(x,y-r,r*2.4,tone,.46)
    box(x-r*.31,y-2.34*r,r*.62,r*1.12,'fdf5e1')
    dot(x,y-r,r,'fde5ef')
    box(x-r*.25,y-2.34*r,r*.50,r*.94,mix(tone,'ede3ff',.23))
    dot(x,y-r,r*.93,mix(tone,'efe2ff',.3))
    poly(arc(x,y-r,.91*r,.92*r,-.13,pi+.13),mix(tone,'710749',.45))
    dot(x,y-1.11*r,.90*r,tone,r*.19)
    dot(x-r*.41,y-r*1.49,.17*r,'fffaf3',.091*r)
    box(x-r*.33,y-r*2.62,.66*r,r*.35,'b26b3f')
    box(x-r*.39,y-r*2.35,.78*r,r*.15,gold)
    for i in range(3): dot(x+R(-.42,.42)*r,y-R(.51,.99)*r,r*.063,'fffad4')

def book(x,y,r,angle=0):
    def p(a,b): return x+r*(a*cos(angle)-b*sin(angle)),y+r*(a*sin(angle)+b*cos(angle))
    for side in [-1,1]:
        for margin,c in [(.085,'9d3d53'),(.05,'efb450'),(.032,'b97047'),(0,'ffeab5')]:
            poly(curve(p(0,0),p(.37*side,-.18),p((.99+margin)*side,-.12),p((.91+margin)*side,.44+margin),
                       p(.39*side,.45+margin),p(0,.59+margin)),c)
        for j in range(6):
            t=j*.067
            line(curve(p(side*.13,t+.043),p(side*.43,t-.07),p(side*R(.63,.82),t-.061)),'bd7251',r*.013)
    line([p(0,0),p(0,.59)],'d09d62',r*.032)

def wheel(x,y,r,stained=False):
    if stained: dot(x,y,r,'201b54')
    for j in range(12):
        angle=j*pi/6
        if stained:
            c=['7144ad','2c56a5','2b8baf','97468f'][j%4]
            p=arc(x,y,.91*r,.91*r,angle+.012,angle+pi/6-.012)
            poly(p+[(x,y)],c)
            a=angle+pi/12
            poly(arc(x+r*.63*cos(a),y+r*.63*sin(a),r*.251,r*.086,rot=a),mix(c,'f8c4f7',.53))
        dot(x+r*cos(angle),y+r*sin(angle),r*.022,cream)
    for j in [.32,.89,.94,1]:
        line(arc(x,y,r*j,r*j),gold,1.9)
    line([(x+.93*r*cos(i*5*pi/6),y+.93*r*sin(i*5*pi/6)) for i in range(13)],gold,1.3)
    if stained:
        for j in range(12):
            a=j*pi/6
            line(arc(x+r*.48*cos(a),y+r*.48*sin(a),r*.37,r*.114,rot=a),gold,2)
    for j in range(60):
        t=j*pi/30
        line([(x+a*r*cos(t),y+a*r*sin(t)) for a in (.955,1)],cream,1.1)

def starglass(x,y,r):
    glow(x,y,r*1.85,'8ab4ff',.74)
    dot(x,y,r,'beefff'); dot(x,y,r*.953,'6f52af')
    dot(x,y-r*.19,r*.77,'8c72d2')
    for j in range(64):
        a=R(-1,1)*pi; v=R(0,.91)*r
        dot(x+v*cos(a),y+v*sin(a),R(.55,1.66),'fff2c7')
    line(arc(x,y,r*.89,r*.89,3.51,4.5),'f2ffff',r*.038)
    dot(x-r*.48,y-r*.53,r*.128,'f9f3ff',r*.083)
    for j in [0,1,2]:
        w=r*(.44-j*.07)
        box(x-w,y+r*(.86+j*.075),w*2,r*.076,[gold,'8c584e','eec06d'][j])

def academy(m):
    sky='292356 173e51 632c47 29194d 8b3227 142249 3a2078 963f3d 422966 14434b 233963 141d47 2d1745'.split()[m-1]
    low='b590c6 62c1ba d08353 6952ab ff9345 557aba db6da8 edb458 ff8493 3d9591 b982b1 946ba8 9c537c'.split()[m-1]
    grad(sky,low,0,450)
    stars()
    if m==1:
        moon(364,127,57,True)
        skyline(356,'362356')
        for x in [3,242,476,715]:
            box(x-17,0,34,373,'322043')
            for u in [-14,10]: box(x+u,0,4,373,'956551')
            for y in [151,319]: box(x-23,y,46,9,gold)
            line(arc(x+119,150,117,112,pi,2*pi),'ae724f',11)
        ledge(348)
        for x,y,r in [(142,209,96),(579,225,75),(76,292,37),(643,285,41)]:
            crystal(x,y,r,'8066ed')
            dot(x,358,r*.64,'503654',r*.11)
            line(arc(x,351,r*.53,r*.12,0,pi),gold,3)
    if m==2:
        for j in range(2):
            y=64+j*138
            for k in range(8):
                potion(32+k*92+R(-9,9),y+61,R(16,37),pick(['83ffe5','ffa696','d692ff']))
            box(0,y+60,720,19,'64373e'); box(0,y+60,720,4,gold)
        ledge(341,'493047')
        for x,y,r,c in [(135,382,73,'91ffd7'),(39,398,35,'c6a7ff'),(198,407,44,'fc92af'),
                         (570,379,55,'ffb950'),(655,390,42,'a1c0ff')]: potion(x,y,r,c)
    if m==3:
        for x,w,n in [(0,160,6),(160,85,5),(475,86,5),(561,160,6)]:
            shelf(x,0,w,n)
        glow(358,165,162,'ffde88')
        ledge(341)
        for x,y,w,a in [(97,149,82,-.39),(246,192,67,.22),(559,112,91,.34),
                        (621,281,64,-.19),(146,316,123,-.11)]: book(x,y,w,a)
    if m==4:
        wheel(362,174,169,True)
        for x in [94,628]:
            wheel(x,168,79,True)
            for j in [-1,1]: box(x+j*79,166,4,191,'98557c')
        glow(362,170,85,'ffaebc')
        star(362,174,57)
        skyline(387,'221736')
        ledge(386)
        for x in [39,73,109,587,619,670]: candle(x,395,R(36,89),9)
    if m==5:
        curtain(0,1,'922443'); curtain(720,-1,'922443')
        for j in range(64):
            x=R(39,681); y=R(112,393)
            if 253<x<489 and y>170: continue
            candle(x,y,R(24,58),R(4,8))
        ledge(365)
        for x in [49,95,161,578,644,691]:
            candle(x,R(377,411),R(74,176),R(13,20))
    if m==6:
        for i in range(5):
            a=R(0,710); b=R(95,244)
            pts=[(a+R(-49,52),b+R(-54,51)) for j in range(4)]
            line(pts,'91ccea',1.1)
            for p in pts: star(*p,7)
        skyline(365,'211d42')
        ledge(379)
        wheel(193,195,138)
        for i in [-1,0,1]:
            line(arc(193,195,132,36,rot=i*1.04+.4),cream,3)
        glow(193,195,98,'ffd571')
        dot(193,195,27,cream)
        for w,y in [(28,334),(50,355),(86,372)]: box(193-w,y,w*2,21,gold)
        for j in range(3):
            x=587+j*35; y=109+j*49
            line([(x,0),(x,y)],gold,1.5)
            dot(x,y,16+j*4,['ffbb72','80dceb','f287ac'][j])
            line(arc(x,y,31,8,rot=-.42),cream,2)
    if m==7:
        for i in range(8):
            x=R(96,520); y=R(69,217)
            tail=[(x+t,y-t*.36-16*sin(t/100)) for t in range(0,320,6)]
            poly(tail+[(a,b+12*(1-j/len(tail))) for j,(a,b) in reversed(list(enumerate(tail)))],
                 pick(['ffb484','ffd9a4','88e5ff','d9b1ff']))
            glow(x,y,62,'ffdbc4'); star(x,y,16)
        horizon(298,46,'854d9f',2.5)
        skyline(391,'2a1d51')
        for x,y,w,h in [(53,424,78,191),(146,450,67,131),(658,450,94,221)]:
            spire(x,y,w,h)
    if m==8:
        shelf(0,0,720,2)
        ledge(164,'8b4337')
        for x,y,w,h in [(42,220,217,154),(153,96,261,150),(466,185,194,126)]:
            box(x,y,w,h,'ffde9f')
            for a in [x,x+w]:
                dot(a,y+h*.5,13,'c1754e',h*.54)
                box(a-7,y-4,12,h+6,'f8bd76')
                dot(a,y-3,10,'784142',5)
            for i in range(7):
                box(x+27,y+24+i*13,R(w*.24,w*.64),2,'b57556')
            dot(x+w-50,y+h-31,19,'b94339')
            star(x+w-50,y+h-31,13)
        dot(591,367,39,'271939',29)
        line(curve((588,349),(602,277),(660,183)),cream,3.4)
        poly(curve((598,294),(620,202),(689,135),(676,227),(598,294)),'eecce9')
        line([(599,293),(685,145)],'fff4e5',3)
    if m==9:
        moon(456,153,104)
        for i in range(7): cloud(R(26,677),R(188,260),R(43,111),'df8daa')
        skyline(351,'512e60')
        for x,w,h in [(63,46,192),(133,75,245),(214,53,186),(273,31,108),(594,37,161),(668,63,204)]:
            spire(x,416,w,h)
        for i in range(3): line(arc(393,399,153+i*8,132+i*9,pi,2*pi),'3c1e47',8)
        ledge(397)
    if m==10:
        shelf(516,0,202,5)
        for j in range(6): potion(514+j*34,301,R(16,26),'c5b2fc')
        ledge(346,'364351')
        for i in range(77):
            y=R(54,282); x=157+44*sin(y*.043)+R(-41,44)
            r=R(3,13)
            glow(x,y,r*2.9,'74ffb9',.67)
            dot(x,y,r,'6edfc7'); dot(x-r*.24,y-r*.32,r*.25,'ddfffc')
        glow(156,242,205,'8affad')
        dot(155,315,114,'211937',79)
        for x in [46,264]: line(arc(x,298,18,22),'1e1736',9)
        dot(155,261,112,'726384',24)
        dot(155,257,103,'88ff9e',17)
        for x in [118,154,182,198]: dot(x,272,R(7,11),'88ff9e',R(12,34))
        star(121,347,19)
        for x in [569,632,666]: potion(x,R(376,399),R(21,56),pick(['ff9ea2','88ffe3']))
    if m==11:
        curtain(0,1,'71346c')
        ledge(336)
        starglass(528,222,134)
        moon(561,183,35,True)
        for x,w,h in [(445,26,29),(475,41,68),(510,26,58),(545,34,33),(581,16,49)]:
            spire(x,296,w,h,'35265e')
        for x in [86,132,179]: candle(x,381,R(49,153),11)
        book(188,366,78,.034)
    if m==12:
        moon(395,128,58)
        skyline(337,'354675',True)
        for x,w,h in [(98,59,137),(486,45,101),(665,63,128)]: spire(x,361,w,h,'222949',True)
        for i in range(192): dot(R(0,720),R(14,321),R(.53,3.11),'fffffa')
        for x in [0,225,509,704]:
            box(x,0,16,344,'392040'); box(x,0,3,344,'e18a55')
        box(0,170,720,8,'52364f')
        ledge(337)
        for i in range(39):
            x=i*19; y=28+62*abs(sin(x*pi/240))
            glow(x,y,32,'ffbd71')
            dot(x,y,4,'ffefba')
        for x,r in [(119,234),(42,145),(669,153)]:
            pine(x,380,r,'24505a',True)
            star(x,380-r,18)
            for i in range(25):
                v=R(.19,.89)
                dot(x+R(-.24,.24)*v*r,380-r+r*v,3.5,pick(['ffcd5b','e85662']))
    if m==13:
        wheel(357,172,147)
        for j in range(43):
            x=R(15,710); y=R(80,348)
            star(x,y,R(3,15))
        glow(360,158,148,'ffbe7b')
        star(360,149,61)
        ledge(352)
        book(361,308,267)
        for x in [53,90,632,680]: candle(x,390,R(41,118),12)
    for i in range(36):
        x=R(0,720); y=R(29,442)
        if i%4: dot(x,y,R(.51,2.15),'ffeba2')
        else: star(x,y,R(4,9))


def paint(k,m):
    global img,d
    if k=='south':
        if __package__: from . import jiangnan
        else: import jiangnan
        for night in (False,True): jiangnan.paint(m,night)
        if m==13: jiangnan.thumbnails()
        return
    seed=1000*['south','north','abyss','arcana'].index(k)+m
    random.seed(seed)
    img=Image.new('RGB',(720*S,450*S))
    d=ImageDraw.Draw(img)
    if k=='abyss':ocean(m)
    elif k=='arcana':academy(m)
    else:northern_landscape(m)
    tex=np.array(img.resize((1080,675),Image.Resampling.LANCZOS),dtype=float)
    rng=np.random.default_rng(seed)
    tex+=rng.normal(0,3.6,(675,1080,1))
    result=Image.fromarray(np.clip(tex,0,255).astype('uint8'))
    result.save(out/f'{k}{m}.webp',quality=90)
if __name__=='__main__':
    for k in ['south','north','abyss','arcana']:
        for m in range(1,14):paint(k,m)
