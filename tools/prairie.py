"""Prairie Song. Layered, reproducible gouache landscapes in a 720 x 450 plane."""
from pathlib import Path
from math import sin, pi
import random
import sys
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "game/themes/art/journeys"
S = 2
W, H = 720*S, 450*S
Y, X = np.mgrid[:H, :W].astype('f') / S
R, pick = random.uniform, random.choice


def rgb(c):
    return tuple(bytes.fromhex(c)) if isinstance(c, str) else c


def mix(a, b, t):
    t = min(1, max(0, t))
    return tuple(round(x + (y-x)*t) for x, y in zip(rgb(a), rgb(b)))


def pt(x, y):
    return round(S*x), round(S*y)


def line(points, c, w=1):
    d.line([pt(*p) for p in points], rgb(c), max(1, round(w*S)), joint='curve')


def poly(points, c):
    d.polygon([pt(*p) for p in points], rgb(c))


def oval(x, y, w, h, c):
    d.ellipse([pt(x-w, y-h), pt(x+w, y+h)], rgb(c))


def field(x, y):
    a = Image.fromarray(rng.standard_normal((y, x), dtype='f'))
    return np.asarray(a.resize((W, H), Image.Resampling.BICUBIC))


def canvas(a):
    global img, d
    img = Image.fromarray(np.clip(a, 0, 255).astype('uint8'))
    d = ImageDraw.Draw(img, 'RGBA')


def halo(x, y, r, color, amount=.6):
    rad = int(S*r)
    stamp = Image.new('RGB', (2*rad, 2*rad), '#'+color)
    fade = Image.radial_gradient('L').point(lambda p: round(255*amount*(1-p/255)**2))
    img.paste(stamp, pt(x-r, y-r), fade.resize(stamp.size))


def sky():
    dusk = m in (8, 9, 11)
    colors = ('10203c','245582','edb283' if dusk else '73afbf') if night else (
        ('505890','ed897b','ffe6a6') if dusk else ('116093','56b9d0','fff3d0'))
    h = (Y + 7*noise)/235
    a = np.stack([np.interp(h,[0,.51,1],s) for s in zip(*map(rgb,colors))], axis=-1)
    if night:
        way = np.exp(-((X+Y*1.48-350+30*noise)/96)**2)
        a += (way * (27+19*noise))[...,None] * [1.1,1.0,1.35]
        if m in (1,2,12,13):
            aurora = Y-111-46*np.sin(X/147)-17*np.cos(X/54)
            a += (np.exp(-(aurora/36)**2)*(1+.2*field(183,2)))[...,None]*[6,68,49]
    else:
        # Swept cirrus, with shadows below the banks of cumulus.
        cloud = field(8,20)*.45 + field(14,52)*.19 + .23*noise + field(42,91)*.08
        sunlit = np.clip((cloud-.24)*2,0,1)[...,None]
        a = a*(1-sunlit*.67) + sunlit*.67*[255,232,203]
    canvas(a)
    if night:
        for _ in range(1290):
            x,y = R(0,720),R(0,213)
            r = R(.18,.68)
            oval(x,y,r,r,(240,248,255,random.randrange(60,241)))
        for _ in range(19):
            x,y=R(0,720),R(45,183)
            halo(x,y,8,'acdeff',.47)
            line([(x-1.5,y),(x+1.5,y)],'fff8d8',.6)
            line([(x,y-2.5),(x,y+2.5)],'fff8d8',.6)
    else:
        for x,y,w in [(R(-40,231),R(70,137),R(76,185)) for _ in range(2)]+[(R(397,738),R(85,162),R(95,173)) for _ in range(2)]:
            for i in range(45):
                u=R(-w,w)
                r=R(4,31)*(1-.68*abs(u)/w)
                v=y-r*.35+sin(u/30)*6
                tone = mix('ffd9a4' if dusk else 'fff6db','ffffff',R(.1,.8))
                oval(x+u,v,r*1.6,r,(*tone,138))
                oval(x+u,v+r*.53,r*1.74,r*.66,(*rgb('eb8c76' if dusk else 'a7cedb'),74))
    sy = 78+(m*13)%72 if night else (130+(m*11)%51 if dusk else 88+(m*17)%54)
    size = (17+m%4*4) if night else (39 if dusk else 10+m%4*4)
    if not night and m in (1,3,5,6,11,13): return
    halo(sx,sy,size*5,'c0f5ff' if night else 'fff2b8',.62)
    halo(sx,sy,size*2,'fffbd8',.57)
    oval(sx,sy,size,size,'fffde7')


def mountains():
    for j in range(3):
        xx=np.arange(-2,723)
        z = np.zeros(len(xx))
        for k,amp in [(7,29),(14,16),(36,6),(130,3),(350,1.5)]:
            z += np.interp(xx,np.linspace(-2,722,k),rng.uniform(-amp,amp,k))
        z *= [.62,1.05,.55,.6,.46,.7,1.28,.41,.32,.57,.8,1.05,.87][m-1]
        z += 182+j*26 + 29*np.cos((xx-sx)*.009)
        if m in (2,3,13): z -= 11
        base = (['597897','385374','1c3c58'] if night else
                ['c58a85','a45d62','613e52'] if m in (8,9,11) else
                ['94adbc','698e9e','386574'])[j]
        poly(list(zip(xx,z))+[(723,450),(-2,450)],base)
        for x,y in zip(xx,z):
            lit = '86acbf' if night else 'ffe4bf'
            if j==0 and m in (1,2,3,6,7,10,12,13):
                lit = 'b9dbed' if night else 'fffcf0'
            slope = sin(x*.094+2*noise[int(y*S),max(0,min(W-1,x*S))])
            depth = R(1,8)+(slope+1)*(9 if m in (1,2,7,12) else 3.5)
            if m in (5,6,8,9): depth *= .36
            line([(x,y),(x-2,y+depth*.36),(x-6,y+depth)],(*rgb(lit),int(R(9,43)+max(0,slope)*39)),1.4)
        if j<2:
            for i in range(240):
                x,y=R(0,720),R(207,248)+j*24
                oval(x,y,R(16,95),R(1,5),(*rgb('aac4d4' if night else 'fff3d5'),16))


def tent(x,y,r):
    def shape(ps,c):
        poly([(x+a*r,y+b*r) for a,b in ps],c)
    body = '667994' if night else 'fff4d6'
    edge = '512e33' if not night else '252e4c'
    oval(x+r*.25,y,r*1.35,r*.18,(*rgb(edge),86))
    shape([(-1,-.58),(-.31,-.96),(.31,-.96),(1,-.58),(1,-.07),(0,.01),(-1,-.07)],body)
    for i in range(100):
        u = i/50-1
        tint = mix(body,edge,(u+1)**2*.144)
        line([(x+r*u,y-r*.59),(x+r*u,y-r*.08*u*u)],tint,r*.022)
    shape([(-1.08,-.56),(-.28,-.99),(.28,-.99),(1.07,-.56),(.58,-.5),(-.5,-.5)],body)
    for i in range(9):
        u= i/4-1
        line([(x+r*u*.28,y-.96*r),(x+r*u,y+r*(-.53-.04*u*u))],(*rgb(edge),119),r*.018)
    for a in [-.55,-.46,-.12]:
        line([(x+r*u/5,y+r*(a-.065*(u/5)**2)) for u in range(-5,6)],'9b4934' if not night else '4b3041',r*.045)
    oval(x,y-.98*r,.29*r,.05*r,edge)
    shape([(-.31,-.52),(.09,-.52),(.09,0),(-.31,0)],edge)
    shape([(-.26,-.47),(.04,-.47),(.04,0),(-.26,0)],'ffc06a' if night else 'b15638')
    line([(x-r*.11,y-r*.51),(x-r*.11,y)],edge,.032*r)
    if night:
        halo(x-r*.12,y-r*.21,r*1.15,'ff9241',.75)
        halo(x-r*.12,y-r*.26,r*.42,'ffe393',.72)
    for i in range(60):
        oval(x+i*.64+3*sin(i/8),y-r-i*r*.024,1+i*.14,1+i*.05,(253,240,219,max(3,36-i//2)))


def tree(x,y,height,birch=False):
    lean = R(-.18,.18)
    trunk = '172839' if night else '543139'
    line([(x,y),(x+lean*height*.28,y-height*.64),(x+lean*height,y-height)],trunk,height*.039)
    if birch:
        line([(x-1,y),(x+lean*height*.28-1,y-height*.64),(x+lean*height-1,y-height)],'7996a5' if night else 'fff1dc',height*.029)
        for _ in range(23):
            a=R(.02,.61)
            u=x+lean*height*a*.44
            line([(u-height*.015,y-height*a),(u+R(0,.014)*height,y-height*a-1)],trunk,R(.4,1.6))
    colors = ('3d4261','69516a','bc7884','f0b7a8') if night else ('912e3d','e97376','ffa69a','fff2de')
    if birch: colors = ('442f45','955339','bf7941','ffbb58') if night else ('a33319','db5318','ffa315','ffdf52')
    for i in range(20):
        a=R(.45,1)
        u=R(-1,1)*height*(.19 if birch else .43)*(1.28-a*.62)
        xx,yy=x+lean*height*a+u,y-a*height
        line([(x+lean*height*a*.24,y-height*(a-.26)),(xx-u*.44,yy+height*.15),(xx,yy)],trunk,height*.013)
        r=height*R(.056,.109)
        for j in range(88):
            b,c=R(-r,r),R(-r,r)
            if b*b+c*c>r*r: continue
            f=int(np.clip(1.65-c/r*1.52+R(-1,1),0,3))
            oval(xx+b,yy+c,r*R(.06,.25),r*R(.04,.18),(*rgb(colors[f]),201))


def pine(x,y,h):
    for k in range(23):
        r = (.05+k/23)*h*.23
        v = y-h+k*h/25
        for sign in (-1,1):
            for i in range(6):
                a = sign*r*R(.5,1.15)
                line([(x,v),(x+a,v+r*R(.2,.72))],'122d40' if night else '214954',h*.025)
                if i>2 and m in (1,12): line([(x,v-2),(x+a,v-2+r*.36)],'7192ab' if night else 'fff8f1',h*.013)


def animal(x,y,r,kind):
    color = '232635' if night else '472e32'
    def stroke(ps,w):
        line([(x+a*r,y+b*r) for a,b in ps],color,w*r)
    if kind=='bird':
        stroke([(-1,-.29),(-.6,-.43),(-.18,-.23),(0,0),(.53,-.38),(1,-.32)],.112)
        return
    for u in (-.55,.53):
        for sign in [-1,1]:
            foot = R(.2,.8)*sign
            stroke([(u,-.92),(u+foot*.48,-.46),(u+foot,0)],.11)
    oval(x,y-r,r,r*.39,color)
    if kind=='camel':
        for u in (-.31,.4): oval(x+r*u,y-r*1.3,r*.36,r*.46,color)
    stroke([(-.75,-.94),(-1.2,-1.83),(-1.6,-1.57)],.29)
    stroke([(-1.15,-1.68),(-1.15,-2.06)],.12)
    stroke([(.81,-1.14),(1.28,-1.26),(1.88,-.96)],.14)

def ground():
    snow = m in (1,2,12)
    gold = m==10
    palette = ('b4dbed','fff6dd','7fa3c3') if snow else ('83ae70','c0d970','175552')
    if gold: palette=('c08747','ffbf4c','813c29')
    if night: palette=('345272','82a8bf','203753') if snow else ('245067','528378','122b40')
    for j in range(5):
        base=246+j*35
        wave=base+np.sin(X/(103+j*6)+m+j*2.25)*27+np.cos(X/46+j)*7+noise*1.6
        t=np.clip((Y-wave)/57,0,1)
        a,b,c=map(lambda p: np.array(rgb(p),dtype='f'),palette)
        color=a+(b-a)*(1-t[...,None])**3+(c-a)*j/5*t[...,None]
        color += (noise[...,None]*7 + np.sin(X[...,None]/57)*6)
        rear=np.asarray(img)
        canvas(np.where((Y>=wave)[...,None],color,rear))
    if m==2:
        water=216
        a,b=map(lambda c: np.array(rgb(c),dtype='f'),
                ('72b5c2','123854') if night else ('afe2e5','287c9d'))
        t=np.clip((Y-water)/165,0,1)
        shimmer=field(58,650)
        lit=np.exp(-((X-sx+shimmer*28)/(22+85*t))**2)
        tone=a+(b-a)*t[...,None]+((lit*(61+47*shimmer)+12*shimmer)[...,None])
        back=np.asarray(img)
        mask=(Y>water)&(Y<349+19*np.sin(X/119)+noise*6)
        canvas(np.where(mask[...,None],tone,back))
        for _ in range(980):
            x,y=R(0,720),R(water,328)
            line([(x,y),(x+R(1,17),y+.4)],(255,244,186,random.randint(20,130)),R(.25,1.18))
        if m==2:
            for i in range(9):
                x=R(0,720)
                path=[]
                for y in range(324,226,-12):
                    path.append((x,y))
                    x+=R(-36,32)
                line(path,(226,250,255,178),1.3)
    elif m in (4,7):
        for j in range(165):
            t=j/165
            x=360+sin(t*9-m*.8)*(36+113*t)-t*151
            y=238+152*t
            r=2+t*t*65
            line([(x-r,y),(x+r,y)],mix('568998' if night else 'fff0bc','173c5b' if night else '41a3b2',t),2)
            line([(x+R(-r,0),y),(x+R(0,r),y)],(255,244,192,random.randint(0,113)),1)
    if m==12:
        for x,y,h in [(55,289,141),(89,293,118),(651,292,158),(589,288,72),(620,295,109)]:
            pine(x,y,h)
        for arg in [(376,264,18),(317,271,28),(183,307,56)]: tent(*arg)
        for i in range(18):
            x=202+150*sin(i*.16)+(-1)**i*6
            y=311+i*4+i*i*.35
            oval(x,y,i*.25+1,i*.11+.6,'385779' if night else '83a2bc')
    if m==7:
        for x,y,r in [(526,266,14),(603,272,24),(564,279,19)]: tent(x,y,r)
        for i in range(7):
            x,y=57+i*31,286+sin(i*.77)*9+R(-6,5)
            animal(x,y,R(6,12),'horse')
    if m in (4,10):
        for side in [-1,1]:
            for i in range(10):
                t=i/9
                x=360+side*(79+251*t+R(-22,22))
                tree(x,265+115*t,54+t*R(225,375),m!=4)
    if m in (4,7):
        for i in range(5):
            animal(125+i*22+R(-5,5),165-5*i+R(-8,8),R(3,9),'bird')
    if m==1:
        for _ in range(80):
            x=R(0,720)
            if abs(x-390)<79: continue
            y=297+42*sin(x/126)+R(-15,25)
            pine(x,y,R(40,112))
        for x,y,h in [(7,395,374),(58,411,293),(127,398,205),(678,353,254),(739,400,381)]:
            pine(x,y,h)
        for i in range(23):
            oval(340+91*sin(i*.12)+(-1)**i*7,288+3*i+i*i*.21,2+i*.19,1+i*.11,'385779' if night else '83a2bc')
    if snow: return
    # Directional dry brush strokes, seed heads and scattered meadow flowers.
    for _ in range(10900):
        x=R(0,720)
        y=R(312,466)
        if m in (4,7) and y<391 and 45<x<403: continue
        f=(y-289)/164
        r=R(1,24)*f**2
        tone=mix(pick(palette),pick(palette),R(0,1))
        u=r*(.35+.5*sin(x*.032+y*.08))+R(-2,3)
        line([(x,y),(x+u*.32,y-r*.6),(x+u,y-r)],(*tone,174),R(.4,1.2))
        if r>7 and random.random()<.125:
            line([(x+u,y-r),(x+u*1.42,y-r*1.34)],(*rgb('e8c884' if gold else 'fdedaf'),146),1.4)
    if m in (4,7,10):
        for i in range(49):
            u,v=R(0,720),R(387,467)
            color=pick(('ffe589','fff9e1','fc8362','ffd053','ddd7ff')) if m!=10 else pick(('ffb126','ffde55','da5732'))
            for _ in range(18):
                x,y=u+R(-24,24),v+R(-9,9)
                r=R(.55,2.6)
                oval(x,y,r,r*.74,(*rgb(color),101 if night else 228))


def hearth():
    for sign in (-1,1):
        def edge(points, c, w=1):
            line([(360+sign*x,y) for x,y in points],c,w)
        for i in range(104):
            x=277+i+sin(i/14)*5
            edge([(x+29,0),(x-9,117),(x,310),(x-15,450)],mix('4b1e24','c65b30',.46+.3*sin(i/8)),2)
        for a in (273,279,308,313):
            edge([(a+29,0),(a-9,117),(a,310),(a-15,450)],'efb466',2)
        for i in range(14):
            y=98+i*25
            u=284+(y-117)*.049-max(0,y-310)*.144
            edge([(u,y),(u+9,y+10),(u,y+21),(u-9,y+10),(u,y)],'ffc272',1.7)
            oval(360+sign*u,y+10,2,2,'ffebae')
    for i in range(62):
        line([(0,i),(360,i-23),(720,i)],mix('341d23','ae502e',i/62),2)
    for y in range(402,450):
        line([(0,y),(720,y)],mix('54272a','a75232',R(.1,.81)),1)
    # Cast iron stove with a glowing grate, kettle and small bowl.
    oval(125,422,93,14,'2a1820')
    poly([(57,363),(192,363),(177,435),(73,435)],'301d24')
    oval(125,363,68,13,'542e29')
    for y in (376,426): line([(72,y),(176,y)],'d3873d',3)
    for x in range(91,166,12):
        line([(x,392),(x,413)],'ffad42',6)
    halo(125,404,125,'ff8427',.88)
    line([(81,325),(76,282),(123,267),(159,284),(158,323)],'472c29',4)
    poly([(93,320),(65,322),(40,294),(29,295),(55,342),(88,350)],'994529')
    for i in range(39,0,-1):
        oval(123-(39-i)*.35,331-(39-i)*.17,1.36*i,i,mix('76321f','fca953',1-i/39))
    oval(122,296,33,6,'6b3026')
    oval(122,293,28,4,'e39445')
    oval(122,286,7,6,'763223')
    oval(233,409,29,18,'9e4527')
    oval(233,404,31,9,'ffdd9b')
    oval(233,405,25,6,'ca743a')
    for i in range(82):
        oval(234+5*sin(i*.11),397-i*.85,1+i*.12,1.7,(255,252,228,37))


def ridge(points, base, light, rough=7, depth=100):
    # Eroded rock faces with fractured ledges. Points describe the skyline.
    x=np.arange(721)
    y=np.interp(x,*zip(*points))+np.interp(x,np.linspace(0,720,201),rng.normal(0,rough,201))
    poly(list(zip(x,y))+[(720,460),(0,460)],base)
    for u,v in zip(x,y):
        n=sin(u*.06)+sin(u*.13)*.38+sin(u*.43)*.18
        k=mix(base,light,R(.09,.36)+n*.31)
        z=depth*R(.35,1.2)
        line([(u,v),(u+2,v+z*.18),(u-8,v+.66*z),(u-12,v+z)],k,2)
        line([(u,v),(u+1,v+R(1,depth*.24))],(*rgb(light),random.randint(28,146)),1)


def wall():
    # Each receding bend is painted over the preceding ridge.
    rock_color,light=('243149','7090a2') if night else ('557883','b7cdbf')
    for j in range(3):
        ridge([(i*40,138+j*25+R(-26,27)+25*sin(i*.79+j)) for i in range(19)],
              mix(light,rock_color,.33+.28*j),light,2.3,82)
    paths = [[(0,182),(115,137),(239,202),(344,181),(410,205),(536,151),(746,222)],
             [(742,167),(571,204),(442,256),(321,224),(195,290),(74,254),(-15,269)],
             [(-8,290),(86,272),(188,341),(328,296),(414,361),(532,394),(752,307)]]
    for j,ps in enumerate(paths):
        # A rounded, continuous trail with small variations in altitude.
        xs=np.arange(721)
        ys=np.interp(xs,*zip(*sorted(ps)))+3*np.sin(xs*.052+j)
        ys=np.convolve(np.pad(ys,10,mode='edge'),np.ones(21)/21,'valid')
        low=['426474','253e56','14293f'] if night else ['679087','395f51','213e3b']
        high=['618398','396074','215265'] if night else ['9db576','7c9841','678035']
        slope=Y-ys[np.clip(X.astype(int),0,720)]
        tex=np.clip(.61+.24*noise+.16*field(117,150)-slope/134+.18*np.sin(X/23),0,1)
        a,b=map(lambda v:np.array(rgb(v)),(low[j],high[j]))
        canvas(np.where((slope>-noise*3)[...,None],a+(b-a)*tex[...,None],np.asarray(img)))
        for _ in range(6200):
            x=random.randrange(721)
            y=ys[x]+R(1,129)
            r=R(1,4)*(1+j*.4)
            oval(x,y,r*1.25,r,(*mix(low[j],high[j],R(.03,1)),116))
            oval(x+r*.45,y-r*.51,r*.61,r*.5,(*rgb(high[j]),115))
        stone,top,face=('232435','859bb0','485575') if night else ('573e36','fff0c9','bba17c')
        for x in range(721):
            r=(4+5*j+j*j*2)*(1+.23*sin(x/95+j))
            y=ys[x]
            line([(x,y-r),(x,y+r*.43)],mix(stone,face,R(.21,.58)),1.5)
            for h in range(4):
                line([(x,y+r*(h*.19-.3)),(x+1,y+r*(h*.19-.3))],(*rgb(stone),113),.65)
            line([(x,y-r),(x,y-r*.39)],face,1.4)
            k=1 if (x//(3+j*2))%2 else 0
            for dy in [-1,-.34]:
                line([(x,y+dy*r),(x,y+(dy-.08-k*.19)*r)],top,1.3)
        for x in [int(x) for x,y in ps[1:-1:2]]:
            r=(6+7*j+j*j*2)*(1+.16*sin(x))
            y=ys[x]+r*.4
            poly([(x-r,y),(x-r*.85,y-r*1.76),(x+r*.85,y-r*1.76),(x+r,y)],face)
            poly([(x-r,y),(x-r*.85,y-r*1.76),(x-r*.45,y-r*1.76),(x-r*.49,y)],mix(stone,face,.25))
            for k in range(10):
                line([(x-r*.84,y-k*r*.16),(x+r*.86,y-k*r*.16)],(*rgb(stone),77),.7)
            line([(x-r*.93,y-1.62*r),(x+r*.93,y-1.62*r)],top,r*.12)
            for k in range(6):
                u=x+r*(k*.33-.82)
                line([(u,y-1.66*r),(u,y-1.97*r)],face,r*.23)
            for k in [-.68,-.18,.22,.61]:
                u=x+r*k
                line([(u,y-1.24*r),(u,y-.71*r)],'ffe287' if night else stone,r*.2)
                if night: halo(u,y-r,r*.64,'ffab42',.77)
        if j==2:
            for _ in range(2000):
                x=R(0,720)
                y=397+18*sin(.013*x)+R(0,87)
                oval(x,y,R(2,7),R(1,3),pick([low[2],high[2],'926335' if not night else '3e5465']))


def waterline(y, near, far):
    t=np.clip((Y-y)/(450-y),0,1)
    w=np.array(rgb(far))+t[...,None]*(np.array(rgb(near))-np.array(rgb(far)))
    rough=field(80,760)
    shine=np.exp(-((X-sx+22*rough)/(24+105*t))**2)
    canvas(np.where((Y>=y)[...,None],w+(rough*13+shine*(80+39*rough))[...,None],np.asarray(img)))


def canyon():
    for j in range(4):
        base=mix('c5a284' if not night else '5684a0','85442d' if not night else '182337',j*.25)
        ridge([(i*60,144+25*j+R(-34,24)) for i in range(13)],base,'db955b' if not night else '7093a1',3)
    waterline(242,'854236' if not night else '2d4564','ffd878' if not night else '629bba')
    dark,lit=('132846','798294') if night else ('7d3024','ffbd60')
    for a in (0,558):
        ridge([(0,142 if a==0 else 475),(74,191 if a==0 else 474),(143,238 if a==0 else 470),
               (149,480),(554,470),(570,211 if a else 480),(630,174 if a else 480),(720,126 if a else 480)],dark,lit,4,235)
    # River wraps around the isolated mesa.
    edge=[(0,460),(155,458),(175,326),(220,282),(270,264),(390,262),(442,284),(470,313),(482,357),(720,409)]
    ridge(edge,dark,lit,3,123)
    for j in range(19):
        y=272+j*4
        left=247-j*4
        line([(left,y),(291,y-10),(417+j*2,y+4)],(*rgb(lit),94),R(.5,2))
    for i in range(1500):
        x=R(0,720)
        y=404+31*sin(.011*x)+R(-8,126)
        oval(x,y,R(1,6),R(1,3),pick([dark,lit,'2e3946' if night else 'bc6332']))


def crater():
    ridge([(0,169),(62,142),(135,167),(169,91),(215,133),(244,105),(313,168),(415,164),
           (478,139),(542,161),(618,99),(683,143),(720,128)],
          '2b4765' if night else '416576','b5d7de' if night else 'fffbef',5,146)
    waterline(209,'14355b' if night else '194e71','488fb6' if night else '39d8d2')
    for side in (False,True):
        ps=[(491,452),(506,354),(604,310),(526,267),(642,210),(720,176)] if side else [(0,156),(63,195),(143,228),(209,250),(112,283),(82,355)]
        ridge(([(0,500)] if side else [])+sorted(ps)+([] if side else [(216,415),(720,500)]),
              '1b3346' if night else '254548','638ea0' if night else 'b1b752',3,177)
    for i in range(300):
        x=R(0,720)
        y=371+26*sin(x/180)+R(-16,47)
        pine(x,y,R(11,48))
    for y in range(368,460):
        for i in range(24):
            x=R(0,720)
            oval(x,y+R(18,52),R(5,18),R(3,8),pick(['1b2c41','244753','21424a'] if night else ['488044','89ad51','627e34']))
    for i in range(170):
        x=R(0,720)
        y=R(396,458)
        oval(x,y,2,1.7,pick(['ffc740','ffab64','fff1b6']))


def dunes():
    palette = ('855960','231e38','d68468') if night else ('f79d48','982f26','ffdf85')
    for i in range(6):
        wave=184+i*43+(40+i*6)*np.sin(X/(91+i*12)+i*1.94)+noise*2.4
        dY=Y-wave
        v=np.clip(dY/87,0,1)[...,None]
        base,a,b=[np.array(rgb(c)) for c in palette]
        color=a+(base-a)*v**.45+(b-base)*np.maximum(0,np.cos(X[...,None]/112+2*i))*(1-v)
        color+=np.sin(dY[...,None]*(.46+i*.08))*3
        canvas(np.where((dY>=0)[...,None],color,np.asarray(img)))
    for j in range(83):
        f=j/83
        width=175*(1-f*f)**.5
        yy=264+j*.7
        line([(323-width,yy),(323+width,yy)],mix('236d81','9deae3',R(.2,.9) if not night else R(0,.44)),1.6)
    for i in range(96):
        f=i/96
        width=204*(1-f*f)**.5
        line([(278-width,253+i*.54),(278+width,253+i*.54)],mix(palette[0],palette[2],f),1.6)
    for i in range(7):
        animal(58+i*38,328+sin(i*.51)*12,10-i*.52,'camel')


def falls():
    ridge([(i*60,150+R(-24,20)) for i in range(13)],'333247' if night else '944538','c77f45',4)
    waterline(193,'193353' if night else 'a94621','6795a4' if night else 'f9b64c')
    for i in range(800):
        x,y=R(0,720),R(193,269)
        line([(x,y),(x+R(7,52),y+R(1,5))],(255,253,216,89),R(.3,1.9))
    for i in range(1660):
        x=R(89,636)
        y=231+sin(x*.012)*19+noise[403,int(x*2)]*6
        a=R(-10,10)
        tone=mix('ae5824' if not night else '325278','fff1c2' if not night else '9abbe2',R(.05,1))
        line([(x,y-9),(x+a,y),(x+a-12,y+22),(x+R(-60,1),y+R(98,182))],(*tone,188),R(.5,4))
    for ps in [[(0,142),(62,212),(189,241),(237,406),(260,490),(720,490)],
               [(0,490),(513,468),(531,317),(572,261),(659,193),(720,159)]]:
        ridge(ps,'281d32' if night else '4b2221','7f6f78' if night else 'da7234',4,260)
    for _ in range(1400):
        x,y=random.gauss(359,96),random.gauss(387,31)
        oval(x,y,R(2,23),R(2,18),(*rgb('c8e3e7' if night else 'fff1ce'),random.randint(8,59)))
    for i in range(20):
        x=R(0,720)
        line([(x,395),(x+R(-13,24),382)],(255,255,212,148),.6)
    ridge([(0,327),(129,367),(262,409),(430,396),(588,353),(720,330)],'111f31' if night else '442729','876657' if night else 'c86233',6,97)


def delta():
    # Bird's-eye view of long reed islands and branching water.
    waterline(197,'22425e' if night else '824c63','5483ab' if night else 'ffd787')
    for j in range(95):
        y=R(204,364)
        x=R(-95,820)
        t=(y-200)/156
        if abs(x-370-131*sin(7*t))<96 or (j%4 and abs(x-sx)<30): continue
        length=R(29,138)
        for i in range(180):
            f=R(-1,1)
            h=(1-f*f)*R(.25,1)*(8+t*15)
            u,v=x+f*length,y+11*sin(f*2)
            line([(u,v),(u+2,v-h)],mix('173347' if night else '782b28','518095' if night else 'f67437',R(0,1)),2)
    for i in range(15):
        animal(47+i*24,112+abs(i-8)*7+R(-7,7),R(5,12),'bird')
    for i in range(5400):
        x=R(0,720)
        y=391+32*sin(x/135)+R(-5,109)
        line([(x,y),(x+7,y-R(4,30))],pick(['612c42','414358','1f213a'] if night else ['a33226','e74c2b','ff922f','6c252c']),2)


def summit():
    ridge([(0,184),(82,111),(176,188),(246,142),(305,168),(406,94),(531,172),(680,131),(720,138)],
          '244362' if night else '576883','b5c9cc' if night else 'fbebc8',6,219)
    for i in range(590):
        x,y=R(0,720),R(214,394)
        oval(x,y,R(18,80),R(6,26),(*rgb('78a6c9' if night else 'fff4dc'),57))
    ridge([(0,287),(65,212),(124,221),(139,297),(236,277),(279,225),(353,212),(411,346),(535,343),(569,247),(720,214)],
          '1d2d42' if night else '2d4250','ab936e',5,170)
    for j in range(6):
        x,y,r=315,231-19*j,39-j*3
        poly([(x-r*.6,y),(x-r*.6,y-26),(x+r*.6,y-26),(x+r*.6,y)],'823a29')
        for u in [-.42,-.13,.16,.45]:
            line([(x+r*u,y-7),(x+r*u,y-16)],'ffb64f' if night else '442634',r*.17)
        poly([(x-r,y-25),(x-r*.66,y-20),(x,y-36),(x+r*.66,y-20),(x+r,y-25),(x+r*.77,y-15),(x-r*.77,y-15)],'242b36')
        if night: halo(x,y-8,25,'ffb553',.43)
    line([(315,106),(315,85)],'47323a',2)
    for i in range(30):
        pine(R(0,164),R(334,467),R(59,180))
    for i in range(3200):
        x=R(0,720)
        y=401+24*sin(x/130)+R(0,95)
        oval(x,y,R(2,9),R(1,6),pick(['252c43','20283d','394752'] if night else ['6a372c','9a492a','384e41','dc852b']))
    for x,y,h in [(87,417,301),(662,395,197),(715,436,351)]: tree(x,y,h,True)


def paint(month, dark):
    global m, night, rng, noise, sx
    m,night=month,dark
    random.seed(8194+m)
    rng=np.random.default_rng(8194+m)
    noise=sum(field(w,h)*a for w,h,a in [(12,8,.58),(28,23,.29),(84,48,.21),(185,138,.12),(425,220,.1)])
    sx=[474,347,396,425,538,482,503,494,468,399,226,459,398][m-1]
    sky()
    random.seed(2107+m)
    rng=np.random.default_rng(2107+m)
    special={3:canyon,5:wall,6:crater,8:delta,9:dunes,11:falls,13:summit}
    if m in special:
        special[m]()
    else:
        mountains()
        ground()
    if m==12: hearth()
    if m in (1,12):
        for _ in range(377):
            x,y=R(0,720),R(0,450)
            if m==12 and (x<96 or x>620 or y>401 or y<60): continue
            r=R(.3,1.65)
            oval(x,y,r,r,(252,252,241,165))
    # Paper grain, broken pigment edges, small variations in the wash.
    a=np.asarray(img)
    xx=np.clip(np.rint(X*S+field(470,320)*.89),0,W-1).astype(int)
    yy=np.clip(np.rint(Y*S+field(470,320)*.79),0,H-1).astype(int)
    grain=noise*4.3+field(420,780)*2.4+rng.normal(0,4.8,(H,W))
    canvas(a*.42+a[yy,xx]*.58+grain[...,None])
    img.resize((1080,675),Image.Resampling.LANCZOS).save(OUT/f"north{m}{'_night' if night else ''}.webp",quality=92)


def thumbnails():
    for suffix in ('','_night'):
        sheet=Image.new('RGB',(1080,900))
        for i in range(12):
            with Image.open(OUT/f'north{i+1}{suffix}.webp') as art:
                sheet.paste(art.resize((360,225),Image.Resampling.LANCZOS),(360*(i%3),225*(i//3)))
        sheet.save(OUT/f'north_mini{suffix}.webp',quality=91)


if __name__=='__main__':
    for month in list(map(int,sys.argv[1:])) or range(1,14):
        for dark in [False,True]:
            paint(month,dark)
    thumbnails()
