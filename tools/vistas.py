"""Original illustrated panoramas. Rebuild with Pillow and NumPy."""
from pathlib import Path
import random, math
from math import sin, cos, pi, exp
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
def glow(x,y,r,c,power=1):
    mask=Image.new('L',img.size)
    painter=ImageDraw.Draw(mask)
    for j in range(int(r),0,-2):
        painter.ellipse(pt((x-j,y-j,x+j,y+j)),round(255*power*(1-j/r)**2))
    img.paste(col(c),(0,0,*img.size),mask)
def cloud(x,y,w,tone):
    for j in range(50):
        a=R(-1,1)
        dot(x+a*w,y-R(0,0.07)*w,w*R(.05,.25),tone,w*(1-a*a)*R(.03,.16))
def ridge(y,amp,tint,offset,rough=0):
    pts=[(x,y+amp*(sin(x/83+offset)+.4*sin(x/31+offset)+.18*cos(x/13))+R(-rough,rough)) for x in range(-2,726,3)]
    poly(pts+[(728,455),(-4,455)],tint)
def tree(x,y,h,tones,birch=False):
    trunk='7d5143' if not birch else 'fff0d6'
    for i in range(6):
        side=R(-.35,.35)*h
        b=R(.5,1)*h
        line([(x,y),(x+side*.2,y-h*.42),(x+side,y-b)],trunk,h*.028)
        for j in range(31):
            a=R(0,2*pi)
            r=R(0,.24)*h
            dot(x+side+r*cos(a),y-b+r*sin(a),R(.02,.133)*h,pick(tones),R(.03,.083)*h)
    if birch:
        line([(x,y),(x-1,y-h*.82)],trunk,h*.043)
        for j in range(6): line([(x-h*.02,y-j*h*.12),(x,y-j*h*.12-1)],'654833',1.4)
def house(x,y,s):
    box(x,y,44*s,25*s,'fff8df')
    box(x+6*s,y+3*s,10*s,22*s,'845655')
    for j in range(3):box(x+(21+j*7)*s,y+6*s,5*s,9*s,'394c56')
    for i in [0,1]:
        poly([(x+a*s,y+(b-i*4)*s) for a,b in [(-10,-5),(1,-6),(7,-17),(37,-17),(45,-5),(54,-6),(46,0),(-2,0)]],['273e4c','485e68'][i])
def bridge(x,y,s):
    for delta,c,w in [(0,'526369',18),(1,'b28a74',14),(-1,'f7dbb5',9)]:
        line([(x+s*j,y+s*(delta-58*math.sqrt(1-(j/87)**2))) for j in range(-87,88)],c,w*s)
    for j in range(-133,134):
        top=-79+j*j*.003
        base=-58*math.sqrt(1-(j/87)**2)-6 if abs(j)<=87 else 0
        if top<base:line([(x+s*j,y+s*top),(x+s*j,y+s*base)],'d8b496',s+1)
        if j%15==0:
            box(x+s*(j-2),y+s*(top-20),s*4,s*20,'f9eed7')
            dot(x+j*s,y+s*(top-20),s*3,'fff9e8')
    for i in [-16,-8,0,4]:line([(x+s*j,y+s*(-79+j*j*.003+i)) for j in range(-138,139,2)],'966556' if i==4 else 'fff4d7',3*s)
def grass(y,tones,winter=False):
    for i in range(2500):
        x=R(-10,730); a=R(y,455);h=(a-y)/(455-y)
        line([(x,a),(x+R(-4,8),a-h*R(2,16))],pick(tones),R(.3,2))
        if not winter and i%16==0:dot(x,a,h*R(1,3),pick(['ffdd74','fff9db','ffaf82']))
def waters(y):
    depth=450-y
    ref=ImageOps.flip(img.crop(pt((0,y-depth,720,y))))
    ref=ref.filter(ImageFilter.GaussianBlur(S*1.5))
    grad('9ed8c8','368996',y)
    img.paste(ref,pt((0,y)),Image.new('L',ref.size,90))
    for i in range(570):
        x=R(0,720); a=R(y+1,450)
        if i%3==0: x=R(200,420)
        dot(x,a,R(1,17),pick(['e0fae7','78b8b1','fff5cc','99d9c6']),R(.12,.96))
def lakeside(m):
    if m in (1,7,9,11,12):
        x=205 if m!=7 else 580
        for i in range(6):
            s=1.26-i*.105
            y=227-i*20
            house(x-22*s,y,s)
            for a in [-1,1]:line([(x+23*a*s,y),(x+23*a*s,y+17)],'aa513e',4)
        line([(x,111),(x,82)],'684545',3)
        dot(x,94,4,'fdc65f')
    if m in (2,4,10): bridge(228,267,1.14)
    if m in (3,5,8):
        for x in range(30,324,44):
            house(x,219+R(-7,5),R(1.3,1.8))
        bridge(333,264,.68)
    if m in (6,9):
        box(86,244,194,9,'854736')
        for a in range(8):
            box(89+26*a,227,4,37,'974432')
        for a in [0,32,88,120]: box(123+a,176,7,72,'b23d29')
        for j in [0,1]:
            w=99-j*28
            y=177-j*26
            poly([(186-w,y-15),(179-w*.5,y-20),(186,y-45),(193+w*.5,y-20),(186+w,y-15),(177+w,y),(195-w,y)],'354957')
            line([(186-w,y-15),(177-w,y),(177+w,y),(186+w,y-15)],'edbb70',3)
        for a in [114,255]:dot(a,188,6,'ff7450',10)
    if m==2:
        for y0 in (54,87):
            line([(x,y0+sin(x/178)*43) for x in range(-1,740,4)],'773537',2)
            for x in range(21 if y0==54 else 58,740,74):
                y=y0+sin(x/178)*43
                box(x-1,y,2,41,'e69234')
                glow(x,y+18,58,'ffd466')
                dot(x,y+18,13,'dd342b',16)
                dot(x,y+18,7,'fc692c',16)
                box(x-6,y,12,4,'804139')
                box(x-6,y+32,12,4,'fcc04b')

def steppe(m):
    if m in (3,9):
        for i in range(6):
            x=53+i*48
            depth=[8,11,6,10,12,7][i]
            for j in range(depth):
                a=x+R(-6,6)
                w=45+sin(j)*6
                poly([(a,257-j*12),(a+w,252-j*12),(a+w-4,240-j*12),(a+4,241-j*12)],'854434')
                box(a+4,240-j*12,w*.37,14,'d08958')
                line([(a,245-j*12),(a+w,240-j*12)],'f8c391',2)
    if m in (4,5,11):
        for i in range(4):
            x=R(36,260)
            tree(x,287,R(89,145),['ff9f86','ffe2d7','f48f5f'] if m==4 else (['d95536','ffb854','ef9539'] if m==11 else ['9fa439','bad050','c6d955']),True)
    if m==8:
        for i in range(12):
            x=128+31*i
            y=128+abs(6-i)*8
            line([(x-12,y-9),(x-3,y-5),(x,y),(x+7,y-6),(x+13,y-8)],'534756',2.5)
    if m==12:
        for i in range(42):
            x=R(40,384);y=R(250,291);s=R(.3,1.4)
            for j in range(4):
                w=(26-j*4)*s
                a=y-j*20*s
                poly([(x-w,a),(x,a-42*s),(x+w,a)],'25616b')
                poly([(x-w,a-6),(x,a-42*s),(x+w,a-6),(x+3,a-14)],'fffef3')

def ocean_detail(m):
    if m in (1,4,11):
        for i in range(15):
            x=R(0,733);a=R(46,188)
            if m==4: a*=abs(x-360)/325
            poly([(x-60,0),(x+36,0),(x+23,a*.72),(x-10,a),(x-37,a*.86)],'adf3f8' if m==1 else '134673')
            poly([(x-51,0),(x+9,0),(x-10,a),(x-37,a*.86)],'74ccd9' if m==1 else '12355a')
    if m in (2,7,10):
        x=319;y=152 if m!=10 else 287
        color='165482' if m!=10 else '74acb3'
        dot(x,y,143,color,41)
        poly([(x+58,y+31),(x+260,y-22),(x+69,y-34)],color)
        poly([(x+234,y-20),(x+262,y-64),(x+247,y-13),(x+291,y+11),(x+237,y+3)],color)
        poly([(x-35,y+27),(x+75,y+70),(x+5,y+26)],color)
        if m==10:
            for j in range(22):
                a=x-120+j*12
                line([(a,y-15),(a+4,y+18),(a+15,y+31)],'a9c7c1',3)
    if m in (5,9,13):
        for j in range(200):
            a=j*.1
            x=357+cos(a)*(12+j*.86)
            y=203+sin(a)*(12+j*.59)
            dot(x,y,2+j*.015,pick(['fdfd88','84ffff','fff2d6']),1+j*.007)
    if m in (8,13):
        for x in [115,186,511,583]:
            y=189+R(-27,27)
            box(x-25,y,50,173,'36798a')
            for j in range(3): box(x-23+j*15,y,10,170,'52a79b')
            box(x-34,y-14,68,15,'8ec4a3')
            box(x-37,y+149,74,16,'316275')
    if m==13:
        glow(360,177,182,'afffd9')
        poly([(285,154),(320,110),(400,110),(435,154),(360,225)],'fffce7')
        poly([(293,154),(324,115),(396,115),(427,154),(360,218)],'52eee4')
        poly([(293,154),(427,154),(360,218)],'208cbe')
        poly([(333,154),(360,116),(387,154),(360,218)],'a3fffb')

def magic_detail(m):
    gold='f4c06e'
    if m in (1,7,11):
        for x in [197,505]:
            glow(x,216,154,'91e9ff')
            if m==11:
                dot(x,206,53,'acf1fc')
                dot(x,209,49,'927ddb')
                dot(x-16,190,12,'fff4fb')
                box(x-33,258,66,12,gold)
            else:
                poly([(x,114),(x+41,205),(x,283),(x-42,205)],'8361ff')
                poly([(x,114),(x+41,205),(x,184),(x-42,205)],'a4e4ff')
                poly([(x,114),(x+13,198),(x,283),(x-16,201)],'ddfcff')
    if m in (3,8,13):
        for x,y,s in [(158,170,.91),(480,199,.74),(201,288,1.25),(512,268,.85)]:
            if m==8:
                box(x-8,y,116*s,49,'ffdb9d')
                for a in [-8,116*s-8]:
                    dot(x+a,y+25,9,'bc723c',38)
                for j in range(4):box(x+8,y+9+8*j,R(37,66),2,'a45751')
            else:
                for side in [-1,1]:
                    poly([(x,y),(x+side*34*s,y-18),(x+side*71*s,y-12),(x+side*64*s,y+34),(x+side*30*s,y+32),(x,y+45)],'ffe7ab')
                    for j in range(5): line([(x+side*7,y+7*j+3),(x+side*s*30,y+7*j-8),(x+side*s*53,y+7*j-5)],'c98e62',1)
    if m in (4,6,9,13):
        x=364;y=145
        for r in [73,80,106]:
            line([(x+r*cos(a*pi/120),y+r*sin(a*pi/120)) for a in range(241)],gold,2)
        for i in range(12):
            a=i*pi/6
            dot(x+94*cos(a),y+94*sin(a),4,gold)
        if m in (6,13):
            line([(x+94*cos(i*5*pi/6),y+94*sin(i*5*pi/6)) for i in range(13)],gold,1.6)
    if m==10:
        glow(184,246,130,'75e2a3')
        for i in range(7):dot(184+R(-28,28),R(155,258),R(6,12),'70e4c4')
        dot(184,314,76,'191632',55)
        dot(184,276,82,'746091',19)
        dot(184,276,71,'84ffbb',11)
        for x in [149,185,215]:dot(x,288,7,'84ffbb',R(12,31))
    if m==12:
        for i in range(90):dot(R(122,590),R(91,311),R(1,4),'faffff')

def landscape(north,m):
    season=(m%12)//3
    snowy=season==0
    sunset=m in (2,7,10,13)
    grad('f69973' if sunset else '72c4ed' if north else '99d5d0','fff4cd',0,246)
    grad('fff4cd','fae0b4',246)
    for _ in range(16):
        cloud(R(-60,780),R(32,188),R(48,131),pick(['fff6de','fffbee','ffebd7' if sunset else 'd6edea']))
    sx=R(224,501)
    glow(sx,135,173,'ffedb4')
    dot(sx,135,34,'fff9ce')
    for i,c in enumerate(['b4cfcc','92b9bf','6296a4','39697a']):
        ridge(190+18*i,24-i,c,1.8*i+.66*m,2 if north else 1)
    if north:
        field=['e0f3ff','a6c866','8fba52','f3b247'][season]
        grad(mix(field,'ffe6a2',.4),field,239)
        for i in range(4):
            pts=[(x,250+46*i+29*sin(x/166+i*2.7+m*.6)+4*sin(x/59)) for x in range(-1,726,5)]
            poly(pts+[(728,460),(-3,460)],mix(field,'124856',.12*i))
            line(pts,mix(field,'fff2b6',.55),2)
        if m in (2,6,8,13):
            dot(320,277,427,'8dc6cb',26)
            for j in range(58): dot(R(0,700),R(269,290),R(2,32),'fff6bf',.65)
        if m in (3,9):
            for i in range(7):
                x=491+27*i
                for j in range(9-i%4):
                    a=x+R(-5,5)
                    box(a,240-j*12,33,13,'995f45')
                    box(a,240-j*12,14,12,'cb9472')
                    box(a,239-j*12,32,2,'efbe7a')
        steppe(m)
        for j in range(3 if m in (1,6,7,10) else 0):
            x=72+94*j; y=267+22*sin(j+m);s=R(.48,.92)
            dot(x+10,y+30*s,62*s,'506d5c',8*s)
            box(x-38*s,y,76*s,29*s,'f2dbbe')
            dot(x,y,39*s,'fff8db',17*s)
            for a in [3,22]:box(x-38*s,y+a*s,76*s,3*s,'c2523f')
            box(x-7*s,y+6*s,14*s,23*s,'72413c')
            box(x-8*s,y-18*s,16*s,5*s,'b94736')
        tones=['f1fcfc b8cad7 ebdfd2','ef978e ffc7b7 fff5d5','71952b b0bf45 e1d65a','f18620 ffc63b ffdf62'][season].split()
        for i in range(31): tree(570+R(-70,175),R(250,306),R(24,93),tones,True)
        for i in range(14):
            x=R(20,300);y=R(311,345)
            dot(x+2,y+3,7,'58704d',2)
            dot(x,y,5,'fff8e5',3)
            dot(x+5,y-1,1.6,'574a3a')
        grass(320,[mix(field,'0c453d',t) for t in [.1,.22,.51,.61]],snowy)
        for x in (4,697,739):tree(x,407,260,tones,True)
    else:
        tones=['fffafb fabbad ef7181','f796a1 ffcecb ffe7e2','4e9577 9dcf77 e7df88','e45e29 ee943a f8ce68'][season].split()
        for x in range(-6,755,19):tree(x,267,R(33,76),['467469','558877','9ab875'])
        for x in range(387,715,43):house(x,R(219,239),R(.82,1.4))
        for x in range(375,711,61):tree(x,263,R(30,86),tones)
        lakeside(m)
        waters(264)
        for x in [62,496,649]:tree(x,269,R(66,108),tones)
        dot(653,410,226,'276b68',51)
        for i in range(200):
            x=R(455,731)
            dot(x,425-(x-450)*.22+R(-15,39),R(1,11),pick(['769d59','44785b','326453','b1c275']),R(1,5))
        if m==3:
            for x in range(3,224,8):
                length=R(132,296)*(1-x/340)
                for j in range(1,int(length),4):
                    a=x+17*sin(j*.02)
                    dot(a,j,2,pick(['81a032','aed75e','607934']),4)
        if m==7:
            for i in range(438):
                x=R(0,720);y=R(0,450)
                line([(x,y),(x-5,y+16)],'c9ece0',.65)
        if season==2:
            for i in range(60):
                x=R(-9,730);y=R(353,459)
                dot(x,y,R(15,38),pick(['346f60','539464','80b278']),7)
                if i%5==0:
                    for a in [-1,0,1]:dot(x+a*5,y-8,4,'ffa3af' if a else 'ffe5db',9)
        for j in range(2):
            branch=[(-30,186),(36,97),(117,59),(225,48),(281,14)] if j==0 else [(735,70),(623,48),(543,18)]
            line(branch,'623f40',14)
            for x,y in branch:
                for i in range(13):
                    a=x+R(-64,43);b=y+R(-36,48)
                    line([(x,y),(a,b)],'8e5356',R(1,4))
                    for _ in range(50):
                        dot(a+R(-32,32),b+R(-18,18),R(1,8),pick(tones))
    if snowy:
        for j in range(270):dot(R(0,720),R(0,450),R(.4,2.6),'fffffa')
def ocean(m):
    surface='9ddfff 408cca e9b4bf 5eaff5 136b86 b899fd 93f3ce 55bbd4 69b7c5 357590 344da0 49e6d1 ffcd78'.split()[m-1]
    grad(surface,'191242' if m in (5,6,10,11,13) else '10296c')
    glow(305,3,370,'fffecc',.84)
    beams=img.copy()
    for i in range(21):
        x=R(80,660)
        poly([(x,0),(x+R(3,55),0),(x*1.9-355,440)],'adfff2')
    img.paste(Image.blend(beams,img,.105))
    for i in range(3):ridge(345+i*37,32,'2286a2 165182 172858'.split()[i],i+m,9)
    for j in range(90):
        x=R(50,680);y=R(102,308);r=R(2,9)
        if sin(x/70+m)>0:continue
        c=pick(['197595','ffab5c','ffe99a'])
        dot(x,y,r,c,r*.55)
        poly([(x-r,y),(x-r*1.8,y-r*.6),(x-r*1.8,y+r*.6)],c)
    ocean_detail(m)
    for i in range({6:13,12:5,11:2}.get(m,0)):
        x=R(130,596);y=R(100,286);r=R(13,38)
        c=pick(['ffc7f4','c6dcff','afffee'])
        glow(x,y,3*r,c,.55)
        for j in range(7):
            line([(x+(j-3)*r*.22+sin(k*.25+j)*4,y+k*r*.05) for k in range(35)],c,1)
        dot(x,y,r,c,.72*r)
        dot(x,y+.26*r,r*.89,mix(c,'a3329f',.22),.41*r)
        dot(x-.26*r,y-.31*r,r*.29,'fff3f3',.16*r)
    def twig(x,y,length,a,c):
        b=x+length*cos(a);e=y+length*sin(a)
        line([(x,y),(b,e)],c,length*.19)
        if length>8:
            for j in [-.53,.53]:twig(b,e,length*.7,a+j+R(-.45,.45),c)
        else:dot(b,e,2,'fff1aa')
    for i in range(63 if m in (3,7,12) else 12):
        x=R(-15,152) if i%2 else R(581,735)
        twig(x,R(325,475),R(21,72),R(-1.8,-1.3),pick(['e66183','ff916c','a46dd7','2cc5b4','17528d']))
    for i in range(84):
        x=R(0,720);y=R(0,440);r=R(1,7)
        d.ellipse(pt((x-r,y-r,x+r,y+r)),outline=col('84dded'),width=1)
        dot(x-r*.43,y-r*.48,.28*r,'fffadc')
def academy(m):
    sky='37365c 163f4c 994d57 54438f a25027 1e435d 61439a ab6447 93437b 265253 3e537f 211748 4f324c'.split()[m-1]
    grad(sky,'b3617e')
    for x in (153,366,578):
        dot(x,144,85,'b67648')
        box(x-85,144,170,196,'b67648')
        pane=mix(sky,'0a123f',.52)
        dot(x,144,79,pane)
        box(x-79,144,158,196,pane)
        for i in range(70):dot(x+R(-68,68),R(115,271),R(.4,1.6),'fbeaca')
        for j in [-1,1]:box(x+j*31,94,4,260,'744063')
        box(x-79,174,158,4,'874f59')
    glow(365,129,130,'ffbf94')
    dot(365,129,41,'fff8c7')
    if m not in (4,9,12,13):dot(382,117,37,pane)
    for side in (0,1):
        x=598*side
        box(x,0,122,416,'35203d')
        for y in range(67,400,76):
            for i in range(8):
                h=R(39,68)
                box(x+i*15,y-h,13,h,pick(['874555','454074','247174','a35c48']))
                for j in [6,11,h-6]:box(x+i*15,y-h+j,13,2,'eca955')
            box(x,y,128,10,'70413b');box(x,y,128,3,'d88d58')
    box(0,337,720,113,'592841')
    for j in range(17):
        y=R(340,450)
        line([(0,y),(720,y)],'87433e',2)
    magic_detail(m)
    for j in range({5:32,12:16,9:9}.get(m,3)):
        x=R(85,293) if j%2 else R(522,653); y=R(49,370);h=R(20,56)
        box(x-6,y,12,h,'feca80')
        box(x-6,y,4,h,'fbecaa')
        glow(x,y-7,73,'ff8c23')
        dot(x,y-8,4,'fff3a4',10)
    for i in range({2:12,12:5,7:3}.get(m,0)):
        x=R(140,279) if i%2 else R(511,622);y=R(196 if m==2 else 293,379)
        c=pick(['fb8292','99f6d6','a09eff'])
        box(x-9,y-32,18,32,c)
        dot(x,y,27,c)
        dot(x,y+3,24,mix(c,'750050',.52),18)
        dot(x-12,y-9,5,'fffcea')
        box(x-10,y-35,20,8,'b76d3c')
    for i in range(93):dot(R(0,720),R(0,450),R(.4,2),'ffdb83')
def paint(k,m):
    global img,d
    seed=1000*['south','north','abyss','arcana'].index(k)+m
    random.seed(seed)
    img=Image.new('RGB',(720*S,450*S))
    d=ImageDraw.Draw(img)
    if k=='abyss':ocean(m)
    elif k=='arcana':academy(m)
    else:landscape(k=='north',m)
    tex=np.array(img.resize((1080,675),Image.Resampling.LANCZOS),dtype=float)
    rng=np.random.default_rng(seed)
    tex+=rng.normal(0,3.6,(675,1080,1))
    result=Image.fromarray(np.clip(tex,0,255).astype('uint8'))
    if m==13 and k in ['north','south']:
        for i,month in enumerate([4,6,10,1]):
            with Image.open(out/f'{k}{month}.webp') as tile:
                result.paste(tile.crop((270*i,0,270*i+270,675)),(270*i,0))
    result.save(out/f'{k}{m}.webp',quality=90)
if __name__=='__main__':
    for k in ['south','north','abyss','arcana']:
        for m in range(1,14):paint(k,m)
