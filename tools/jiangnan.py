"""Paint the Jiangnan scrolls offline. Python, Pillow and NumPy. Optional month numbers."""
import sys
from math import cos, sin, pi, sqrt, exp
from pathlib import Path
from functools import lru_cache
from random import Random
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'game/themes/art/journeys'
W, H, S = 1280, 800, 2
rng = Random()
u, pick = rng.uniform, rng.choice

@lru_cache(None)
def col(c):
    return tuple(bytes.fromhex(c)) if isinstance(c,str) else c

def mix(a,b,t):
    return tuple(int(x+(y-x)*t) for x,y in zip(col(a),col(b)))

def pigment(c,a):
    return (*col(c),int(a))

def poly(p,c,a=255):
    pen.polygon([(round(x*S), round(y*S)) for x,y in p],pigment(c,a))

def stroke(p,c,w=1,a=255):
    pen.line([(round(x*S),round(y*S)) for x,y in p],pigment(c,a),max(1,round(w*S)),joint='curve')

def dot(x,y,r,c,h=None,a=255):
    h=r if h is None else h
    pen.ellipse(((x-r)*S,(y-h)*S,(x+r)*S,(y+h)*S),pigment(c,a))

def box(x,y,w,h,c,a=255):
    pen.rectangle((x*S,y*S,(x+w)*S,(y+h)*S),pigment(c,a))

def shine(x,y,r,c,a=120):
    lights.append((x,y,r,c,a))

def bloom():
    for x,y,r,c,a in lights:
        for k in range(10,0,-1):
            dot(x,y,k*r*.1,c,a=a*(11-k)**1.6/110)
    lights.clear()

def grad(stops,height):
    Y=np.arange(height)/S
    layer=np.array([np.interp(Y,[p for p,c in stops],[col(c)[i] for p,c in stops]) for i in range(3)],dtype=np.uint8)
    return Image.fromarray(layer.T[:,None,:]).resize((W*S,height))

def noise(width,height,w,h):
    return np.asarray(Image.fromarray(npgen.standard_normal((h,w),dtype='f')).resize((width,height),Image.Resampling.BICUBIC))

def hills():
    for i in range(4):
        c=mix(horizon, '142945' if night else ('456577' if winter else '296162'), .18+i*.145)
        f=u(2,4)
        depth=.43 if m in (1,8,11) else .54 if m in (4,5,9) else 1
        y=water-int([194,155,97,56][i]*depth)
        x=np.arange(W)
        v=y+40*np.cos(f+x*.009)+19*np.cos(x*.022+i)+10*np.sin(x*.042)
        for k,s in ((14,19),(58,6),(250,2),(640,1.5)):
            v+=np.interp(x,np.linspace(0,W,k),npgen.standard_normal(k)*s)
        poly([(0,water+5),*zip(x,v),(W,water+5)],c)
        # Mist between mountain folds.
        for j in range(180):
            xx=u(0,W)
            yy=u(y,water)
            dot(xx,yy,u(12,160),horizon,u(.5,10),u(2,36))
        for yy in range(y,water,3):
            box(0,yy,W,3,horizon,130*((yy-y)/(water-y))**2)
        if i==1 and m in (2,9,13):
            tx={2:925,9:483,13:913}[m]
            ty=min(water-49,v[tx]+69)
            pagoda(tx,ty,.56 if not lake else .78,mix(c,ink,.13),7)
            poly([(tx-95,water),(tx-71,ty+36),(tx-27,ty-6),(tx+22,ty-7),(tx+79,ty+47),(tx+112,water)],c)
    for _ in range(140):
        dot(u(0,W),u(water-58,water),u(1,96),horizon,u(.6,9),u(7,41))

def lantern(x,y,r):
    stroke([(x,y-r*2.4),(x,y+r*1.8)],'633126',1.5)
    box(x-r*.46,y-r*1.13,r*.92,r*2.31,'af4723')
    dot(x,y,r,'b52a1d',r*1.06)
    dot(x,y,r*.78,'ff5026',r*.99)
    dot(x,y,r*.49,'ffad3d' if night else 'ff7d37',r*.97)
    dot(x-r*.13,y,r*.19,'ffe798',r*.67,190)
    for j in [-1,1]:
        box(x-r*.44,y+j*r,r*.88,r*.13,'ffd075')
    box(x-1,y+r*1.2,2,r*.85,'ed5325')
    if night:
        shine(x,y,r*4,'ff6721',128)

def roof(x,y,r,h,c,tile=True):
    # Concave tiled eaves and curled ridge ends.
    def top(t):
        return y-h*(1-abs(t)**.78)+h*.05*cos(t*6)-h*.39*t**10
    def edge(t):
        return y-h*(.055*t*t+.29*t**10)
    pts=[i/40 for i in range(-40,41)]
    poly([(x+r*t,top(t)) for t in pts]+[(x+r*t,edge(t)+h*.16) for t in reversed(pts)],ink)
    poly([(x+r*t,top(t)) for t in pts]+[(x+r*t,edge(t)) for t in reversed(pts)],c)
    rim='ffcb73' if night else '9eb1ac'
    if tile:
        for i in range(int(r/3)*2):
            t=u(-1,1)
            stroke([(x+r*t,edge(t)),(x+r*t*.74,top(t*.74))],pick([ink,rim]),u(.6,1.5),56)
    for dy,color,width in [(0,rim,1.5),(.09,'f7a554' if night else '4c5e5e',1.7)]:
        stroke([(x+r*t,edge(t)+h*dy) for t in pts],color,width)
    stroke([(x+r*t,top(t)) for t in pts], 'fff4e1' if winter else rim,4 if winter else 1.4)
    for j in (-1,1):
        stroke([(x+j*r,edge(1)+2),(x+j*(r+4),edge(1)-h*.2)],ink,2)

def pagoda(x,y,s,c,count):
    for i in range(count):
        r=s*(46-i*3.5)
        box(x-r*.48,y-26*s,r*.96,27*s,c)
        for j in range(-2,3):
            box(x+r*.16*j-1.4*s,y-13*s,3*s,9*s,'ffbf66' if night else horizon,210)
        roof(x,y-20*s,r,19*s,c,False)
        y-=23*s
    stroke([(x,y-39*s),(x,y)],c,2*s)
    for j in range(4): dot(x,y-(18+j*4)*s,3*s,c,s)

def foliage(x,y,r,clrs,density=1):
    shade,mid,hi=clrs
    for _ in range(22):
        b=u(0,2*pi)
        xx=x+cos(b)*r*u(.28,1)
        yy=y+sin(b)*r*u(.28,.65)
        dot(xx,yy,r*u(.13,.41),mix(shade,mid,u(0,.68)),r*u(.1,.28),u(138,232))
    for _ in range(int(85*density)):
        b=u(0,2*pi)
        d=u(.25,1.13)*r
        xx,yy=x+cos(b)*d,y+sin(b)*d*.72
        c=mix(mid,hi,u(.1,1)) if yy<y+u(-.17,.42)*r else mix(shade,mid,u(.1,.8))
        for j in range(5):
            d=r*u(.013,.095)
            dot(xx+u(-.13,.13)*r,yy+u(-.085,.085)*r,d,c,d*u(.5,1.25),u(131,250))

def branch(x,y,dx,dy,r,depth,clrs):
    qx,qy=x+dx*.42+u(-.14,.14)*dy,y+dy*.46+u(-.14,.14)*dx
    stroke([(x,y),(qx,qy)],bark,r)
    stroke([(qx,qy),(x+dx,y+dy)],bark,r*.63)
    stroke([(x,y-r*.4),(qx,qy-r*.45),(x+dx,y+dy-r*.32)],'cf9e75',r*.095,180)
    if depth:
        for j in (-1,1):
            angle=u(.15,.85)*j
            w=u(.45,.82)
            branch(x+dx,y+dy,(dx*cos(angle)-dy*sin(angle))*w,(dx*sin(angle)+dy*cos(angle))*w,r*.6,depth-1,clrs)
    if depth<2:
        foliage(x+dx,y+dy,max(11,r*9)*u(.65,1.3),clrs,.65)

def willow(x,y,side,length):
    pts=[(x+side*(j*8),y+13*sin(j*.17)-j*1.7) for j in range(42)]
    stroke(pts,bark,11)
    for x,y in pts:
        h=u(.15,1)*length
        b=u(-2,2)
        color=pick(green)
        for j in range(0,int(h),4):
            t=j/h
            xx=x+side*20*(sin(t*3+b)-sin(b))
            stroke([(xx,y+j),(xx+2,y+j+6)],color,.9,180)
            dx=pick([-1,1])*u(2,8)
            poly([(xx,y+j),(xx+dx,y+j+5),(xx+dx*1.45,y+j+u(10,20)),(xx+dx*.2,y+j+8)],pick([color,color,green[1]]),u(142,252))

def person(x,y,h,umbrella=False):
    c=pick(['a93427','225658','80453b','ad6650','e6a044',ink])
    dot(x,y-h*.95,h*.085,ink,h*.108)
    stroke([(x-2,y),(x,y-h*.55),(x+3,y)],ink,h*.086)
    poly([(x-h*.09,y-h*.85),(x+h*.085,y-h*.85),(x+h*.165,y-h*.16),(x-h*.16,y-h*.2)],c)
    if umbrella:
        stroke([(x+4,y-h*.5),(x+4,y-h*1.41)],ink,1.5)
        color=pick(['dc4131','f28c44','efad49','ce6040'])
        for j in range(10):
            a,b=(j-5)*h*.11,(j-4)*h*.11
            poly([(x+4,y-1.36*h),(x+a,y-1.08*h-.15*abs(a)),(x+b,y-1.08*h-.15*abs(b))],mix(color,'ffea8d',u(0,.36)))
        dot(x+4,y-h*1.36,2,ink)

def bridge(x,y,r,lift,arch):
    # A stone ring with radial voussoirs. Use a low crown for the spring print.
    def top(t): return y-lift*(1-.92*t*t)
    def hole(t): return y-(lift-37)*sqrt(max(0,1-(t/arch)**2))
    ts=[i/120 for i in range(-120,121)]
    rock='485363' if night else ('b0654e' if m==4 else '888884')
    light='f8b16c' if night else 'ecdec4'
    dark='192537' if night else '40484a'
    shape=[(x+t*r,top(t)) for t in ts]+[(x+t*r,hole(t)) for t in reversed(ts)]
    poly([(xx+19,yy) for xx,yy in shape],dark)
    poly(shape,rock)
    for _ in range(int(r*3)):
        t=u(-1,1)
        z=u(top(t),y)
        if z<hole(t)-5:
            stroke([(x+t*r-4,z),(x+t*r+4,z)],pick([dark,light]),u(.6,3.2),u(21,95))
    for i in range(41):
        a,b=pi*i/41,pi*(i+1)/41
        def arc(t,sz): return x+cos(t)*(r*arch+sz), y-sin(t)*(lift-37+sz)
        pts=[arc(a,0),arc(b,0),arc(b,14),arc(a,14)]
        poly(pts,mix(rock,light,u(.1,.8)))
        stroke(pts,dark,1)
    for h,w,c in [(0,9,dark),(-5,4,light),(-19,4,rock),(-21,1.8,light)]:
        stroke([(x+r*t,top(t)+h) for t in ts],c,w)
    for i in range(-21,22):
        t=i/21
        z=top(t)
        xx=x+r*t
        box(xx-2,z-24,5,20,rock)
        dot(xx,z-24,3.7,light)
        if m in (2,13) and i%4==0:
            stroke([(xx,z-57),(xx,z)],dark,2.6)
            lantern(xx,z-51,7)
        if night: dot(xx,z-6,2.5,'ffe795')
    for _ in range(17 if m==2 else 9):
        t=u(-.83,.83)
        person(x+r*t,top(t)-7,u(21,29),m in (3,4,6) or u(0,1)<.25)
    if night:
        for j in range(53):
            b=pi*(j+.5)/53
            dot(x+r*arch*cos(b),y-(lift-37)*sin(b),2,'ffef98')
            if j%3==1: shine(x+r*arch*cos(b),y-(lift-37)*sin(b),22,'ffb242',110)

def house(x,y,w,h,side):
    # Perspective along the waterfront. Different depths per floor, overhanging balconies.
    def P(a,b): return x+a*side*w, y-b*h*(.83+.31*a)+a*.23*w
    def slab(a,b,c,d,color,alpha=255):
        poly([P(a,b),P(c,b),P(c,d),P(a,d)],color,alpha)
    plaster=pick(['e5decb','ffefcf','edf2e9','f4f2e4']) if not night else pick(['64768c','596380','8a7e72'])
    beams='542f2b' if night else '5a3930'
    tile='1f2a45' if night else '344957'
    # Give the nearest edge a visible side wall so every large house reads as a
    # building with depth. The narrow extrusion is kept in the same ink palette
    # and sits behind the facade, roof and tree layers.
    depth = .16
    side_tone = mix(ink, plaster, .48)
    poly([P(1,0),P(1,1),P(1+depth,1),P(1+depth,0)],side_tone,226)
    stroke([P(1,0),P(1+depth,0)],ink,3,200)
    for q in (.035,.085,.135):
        stroke([P(1+q,0.12),P(1+q,0.91)],beams,1.5,170)
    slab(0,0,1,1,plaster)
    slab(0,.03,1,.135,ink)
    slab(0,.83,1,1,ink,123)
    for i in range(48):
        a=u(0,1)
        slab(a,.11,a+u(.002,.028),u(.24,1),ink,u(3,35))
    floors=2 if h>w*.8 else 1
    for floor in range(floors):
        bottom=.14+floor*(.87/floors)
        top=bottom+.85/floors
        slab(0,top-.048,1,top,beams)
        slab(.07,bottom,.94,top-.05,ink)
        for i in range(9):
            a=i*.095+.08
            b=bottom+.031 if floor==0 else bottom+.07
            color=pick(['ffaf46','ffd98b','ff923a','ffdd94','be4f25']) if night or winter else pick(['436062','2b3936','74523b','f4a959','ddaf72'])
            slab(a,b,a+.08,top-.07,color)
            slab(a,b,a+.08,b+.07,beams,142)
            slab(a,top-.128,a+.08,top-.07,'e55928' if night else ink,120)
            if night: shine(*P(a,(top+b)/2),w*.2,'ff912c',40)
            for j in range(1,4):
                stroke([P(a+j*.02,b),P(a+j*.02,top-.06)],beams,1,215)
            for j in (.21,.63,.82,.92):
                slab(a,b+(top-b)*j,a+.08,b+(top-b)*j+.012,beams)
        for i in range(5):
            a=.03+i*.23
            slab(a,bottom,a+.024,top,beams)
            slab(a,bottom,a+.006,top,'ee974f')
        if floor:
            slab(-.04,bottom-.03,1.05,bottom+.013,ink)
            slab(-.04,bottom+.1,1.05,bottom+.117,beams)
            for i in range(26):
                slab(i/25,bottom,i/25+.01,bottom+.1,beams)
    for level in ([.59,1.0] if floors==2 else [1.0]):
        d=.165 if level==1 else .055
        def T(a): return P(a,level+.15*(a-.5)**4)
        def R(a): return P(a,level+d+.04*(a-.5)**2)
        aa=[i/40-.12 for i in range(51)]
        poly([T(a) for a in aa]+[R(a) for a in aa[::-1]],tile)
        for a in aa:
            stroke([T(a),R(a)],pick(['adc3c1',ink,ink]),u(1,3),111)
        for dy,c,width in [(5,ink,8),(0,'f6cc8d' if night else '8b9f9f',2)]:
            stroke([(xx,yy+dy) for xx,yy in [T(a) for a in aa]],c,width)
        stroke([R(a) for a in aa],'fff4dd' if winter else '959e98',6 if winter else 2)
        for i in [0,1]:
            lantern(*P(.08+i*.87,level-.12),w*.065)
    if u(0,1)<.69:
        # Horse-head gable.
        poly([P(0,0),P(-.23,.13),P(-.23,1.02),P(-.12,1.29),P(0,1.14)],mix(plaster,ink,.26))
        pts=[P(-.26,1.06),P(-.207,1.06),P(-.207,1.16),P(-.14,1.16),P(-.14,1.3),P(.017,1.25),P(.017,1.14)]
        stroke(pts,ink,6)
        stroke([(px,py-4) for px,py in pts],'fff7e6' if winter else 'a5b8ae',2)
        dot(*P(-.113,.81),.048*w,ink)
    for i in range(2):
        a=u(0,1)
        person(*P(a,.036),w*u(.21,.33),m in (3,6) or u(0,1)>.6)

def bank(x,side,stop):
    s=46
    while (x-stop)*side<0:
        s*=u(1.23,1.61)
        h=s*u(.71,1.51)
        z=shore(x)-s*.10
        if rng.random()<.48 and s>98:
            branch(x,z-h*.81,s*-.37*side,-s*.43,s*.062,3,leaves)
        house(x,z,s,h,side)
        for i in range(5):
            yy=z+2+i*.024*s
            stroke([(x,yy),(x+side*s,yy+s*.23)],pick(['536067','242f38','797972','c5b59f']),s*.028)
        for j in range(7):
            a=u(0,1)
            dot(x+a*side*s,z+a*.23*s+s*.12,s*.045,green[0],s*.018)
        if s>132:
            # Mooring posts and stone landing at the waterline.
            for i in range(5):
                a=.18+.15*i
                px=x+side*s*a
                py=z+s*(.12+a*.23)
                box(px-4,py-23,8,21,'3d2d27')
                dot(px,py-23,5,'b19775',2)
                if i: stroke([(px,py-14),(px-side*s*.07,py-12),(px-side*s*.15,py-16-s*.034)],ink,1.7)
        x+=s*side

def pavilion(x,y,w):
    for a in [-.53,-.36,-.2,.2,.36,.53]:
        box(x+a*w-5,y-.64*w,10,w*.64,'802f25')
        box(x+a*w-4,y-.64*w,2,w*.64,'f59946')
    box(x-.6*w,y-.095*w,w*1.2,.05*w,ink)
    for i in range(23):
        box(x-.55*w+i*.05*w,y-.21*w,.018*w,.12*w,'973a25')
    box(x-.58*w,y-.21*w,w*1.16,.025*w,'c96332')
    for j in (-.47,-.27,.27,.47):
        lantern(x+j*w,y-.41*w,w*.055)
    roof(x,y-.57*w,.83*w,.34*w,ink)
    box(x-.22*w,y-1.02*w,w*.44,w*.32,'822b1e')
    for i in range(-3,4): box(x+i*w*.06,y-.97*w,w*.035,w*.14,'ffd571')
    roof(x,y-.91*w,.52*w,.32*w,ink)
    dot(x,y-w*1.26,w*.033,'bd7830')

def reflection():
    global canvas,pen
    bloom()
    # Downsample before displacement. Ripples stretch towards the eye.
    src=np.array(canvas.resize((W,H)))
    yy,xx=np.mgrid[:H,:W]
    z=shore(xx)
    d=np.clip((yy-z)/(H-water),0,1)
    ripple=noise(W,H,13,158)+.6*noise(W,H,31,293)+.33*noise(W,H,77,508)
    y=np.clip((z*2-yy+ripple*(2+d*13)+d*17*noise(W,H,22,41)),0,H-1).astype(int)
    x=np.clip(xx+ripple*(1+8*d),0,W-1).astype(int)
    top,bottom=('386589','092337') if night else (('e99068','673858') if m==8 else ('9fbfbc','165c65'))
    if night:
        top,bottom={
            1:('4b6085','283d64'),2:('884238','171c44'),3:('439997','122e46'),
            4:('ac547c','31224a'),5:('6d6392','101c39'),6:('637689','1a2b3c'),
            7:('297e79','052e35'),8:('ba5667','291647'),9:('437597','081a35'),
            10:('99443c','301b33'),11:('8b634c','21263f'),12:('3b557b','191827'),
            13:('814634','1e154b')}[m]
    elif m in (1,12): top,bottom='aac5d6','3e5b7f'
    elif m==7: top,bottom='94d7b5','105d59'
    jade=np.array(col(top))+(np.array(col(bottom),dtype=float)-np.array(col(top)))*d[:,:,None]
    mirror=src[y,x].astype(float)
    fac=(.8-.56*d+.08*ripple)[:,:,None]
    if night:
        fac+=.38*(mirror[:,:,0:1]>156)
    sea=mirror*fac+jade*(1-fac)+ripple[:,:,None]*(5+6*d[:,:,None])
    src=np.where((yy>=z)[:,:,None],np.clip(sea,0,255),src).astype('uint8')
    canvas=Image.fromarray(src).resize((W*S,H*S))
    pen=ImageDraw.Draw(canvas,'RGBA')
    for _ in range(1150):
        x=u(0,W)
        y=u(shore(x),H)
        d=(y-water)/(H-water)
        r=u(2,13)*(d+.7)
        c=pick(['ffefbd','c8efe6','94ccbf',ink,ink])
        if m==9 and abs(x-mx)<u(0,110*(1+d)): c='ffe89c'
        dot(x,y,r,c,u(.25,1.35),u(13,116))
    if m==9 or (m==8 and not night):
        for _ in range(180):
            y=u(water+3,H)
            x=rng.gauss(mx,16+(y-water)*.19)
            if y>shore(x): dot(x,y,u(1,14),'ffe4a2',u(.35,1.8),u(58,237))

def riverside_village(sx,ex,level,count,scale=1):
    # A strip of low waterside houses, leaving negative space between islands.
    for i in range(count):
        x=u(sx,ex)
        r=u(17,42)*scale
        foliage(x+u(-1,1)*r,level-r*.23,r,green,.21)
        if i%2==0:
            plaster='4e5d73' if night else 'e2ded0'
            box(x-r*.72,level-r*.64,r*1.44,r*.67,plaster)
            # Small side return and stone footing keep distant houses from
            # reading as flat white cards behind the trees.
            direction = 1 if x < W*.5 else -1
            edge = x+direction*r*.72
            depth = r*.22
            poly([(edge,level-r*.64),(edge,level+.03),
                  (edge+direction*depth,level+.03+depth*.16),
                  (edge+direction*depth,level-r*.64+depth*.16)],
                 mix(plaster,ink,.28),230)
            stroke([(x-r*.72,level+.03),(x+r*.72,level+.03)],ink,2,150)
            roof(x,level-r*.61,r,.42*r,ink,False)
            for n in (-1,0,1):
                c='ffc066' if night and u(0,1)<.64 else ink
                box(x+n*r*.37-r*.095,level-r*.31,r*.19,r*.26,c)
                if c=='ffc066': shine(x+n*r*.37,level-r*.2,r*.7,c,44)
    for i in range(22):
        dot(u(sx,ex),level-u(5,39),u(25,196),horizon,u(3,16),u(15,49))

def snowy_roofs():
    # From the upper storey one sees broad snowy roof slopes on both banks.
    # The rows converge around a bend rather than the centre of the print.
    for side,origin in [(-1,725),(1,771)]:
        for i in range(7):
            distance=52*1.47**i
            x=origin+side*distance
            w=distance*.73
            y=shore(x)
            h=w*.56+28
            def point(a,b):
                return x+side*w*a,y+w*.32*a-h*b*(1+a*.27)
            def face(verts,c):
                poly([point(*p) for p in verts],c)
            plaster=pick(['babec5','b2bbc1','e5ddd6']) if not night else pick(['54647e','3e5373','516279'])
            face([(0,0),(1,0),(1,.98),(0,.98)],plaster)
            for k in range(7):
                a=.06+k*.13
                face([(a,.19),(a+.105,.19),(a+.105,.63),(a,.63)],ink)
                c=pick(['ffbf69','ec914c',ink]) if night else pick(['bc8250',ink,ink])
                for q in range(3):
                    b=a+.007+.032*q
                    face([(b,.22),(b+.026,.22),(b+.026,.59),(b,.59)],c)
            for k in (0,.07,.69):
                stroke([point(0,k),point(1,k)],ink,max(2,.024*w))
            # Stepped gable and the snow between parallel tile ridges.
            face([(0,0),(-.14,.17),(-.14,.82),(-.41,1.12),(-.26,1.41),(.16,1.17),(0,.74)],mix(plaster,ink,.36))
            pts=[point(*p) for p in [(-.44,1.12),(-.32,1.12),(-.32,1.26),(-.18,1.26),(-.18,1.46),(.21,1.32)]]
            stroke(pts,ink,w*.042)
            stroke([(x,y-w*.022) for x,y in pts],'daeaff',w*.014)
            snow='a8c9eb' if night else 'fffae9'
            def ridge(t): return point(t-.29,1.37+.12*t)
            def edge(t): return point(t,.78+.29*(t-.5)**2)
            face([(-.37,1.45),(.80,1.57),(1.12,.71),(-.08,.71)],ink)
            poly([ridge(-.08),ridge(1.09),edge(1.09),edge(-.08)],mix(snow,'aec9df',.16))
            for q in range(39):
                a=q*.03-.06
                stroke([ridge(a),edge(a)],pick([snow,ink]),max(1,w*.01),u(25,115))
            for line in [ridge,edge]:
                stroke([line(-.08),line(1.09)],ink,w*.026)
                stroke([(xx,yy-w*.012) for xx,yy in (line(-.08),line(1.09))],snow,w*.018)
            for k in range(7):
                a=.06+k*.13
                for dy in (.25,.38,.55):
                    stroke([point(a,dy),point(a+.105,dy)],bark,w*.007)
                stroke([point(a+.05,.22),point(a+.05,.60)],bark,w*.008)
            if i>2: lantern(*point(.12,.57),max(6,w*.052))

def granite_steps(x,level,dx,dy,width,count):
    # Coordinates are the top centre, step run, rise and top tread width.
    for i in range(count):
        q=i/count
        w=width*(1+.36*q)
        cx=x+dx*i
        y=level+dy*i
        c=mix('899091' if not night else '364863',ink,u(.15,.45))
        box(cx-w/2,y,w,dy+1,c)
        poly([(cx-w/2,y),(cx-w/2-dx,y-dy*.34),(cx+w/2-dx,y-dy*.34),(cx+w/2,y)],mix(c,horizon,.55))
        stroke([(cx-w/2,y),(cx+w/2,y)],'c2d2db',1.7,148)
        for _ in range(15):
            px=cx+u(-.49,.49)*w
            py=y+dy*u(.2,.7)
            stroke([(px,py),(px+w*u(.01,.07),py)],ink,1,144)
        for j in range(3):
            a=cx+w*(j*.27-.39+u(-.1,.1))
            stroke([(a,y),(a,y+dy)],ink,1.4,140)
        if i%4==1:
            for sign in (-1,1):
                dot(cx+w*.49*sign,y+4,dy*.63,green[1],dy*.17)

def ferry():
    for x in (48,1115):
        foliage(x,water-13,117,green,1.5)
    pavilion(181,water-22,169)
    for i in range(8):
        x=41+i*31
        y=water-3
        box(x-7,y-34,14,41,bark)
        stroke([(x-4,y-31),(x-4,y)],'dba377',2)
        dot(x,y-34,7,'dfbe90',2)
        if i: stroke([(x-31,y-26),(x-16,y-18),(x,y-26)],ink,2)
    person(255,water-22,54,True)

def jetty():
    # The ferry nose extends just past the roof above it.
    for j in range(9):
        y=water+j*8
        w=253+j*15
        box(-4,y,w,9,mix('9d6344',ink,u(.23,.7)))
        stroke([(0,y),(w-5,y)],'dbb482',1.3)
        for i in range(6):
            x=u(0,w-47)
            stroke([(x,y+u(1,5)),(x+u(5,40),y+4)],bark,u(.5,2))
    box(-2,y+6,w,15,bark)
    for i in range(6):
        x=34+i*61
        box(x-7,y-17,15,53,ink)
        dot(x,y-17,7,'cda579',3)
        stroke([(x-4,y-12),(x-4,y+26)],'7e5540',3)
    stroke([(339,water+34),(337,water-71)],ink,6)
    lantern(337,water-54,20)
    bloom()

def long_walk():
    # Vanishing point on the left. Radial voussoirs follow the tilted span.
    def p(t,h=0):
        x=187+t*808
        return x,shore(x)-h*(.63+t*.81)
    def top(t): return 37+103*sin(pi*t)**1.35
    def inner(t): return 96*sqrt(max(0,1-((t-.50)/.29)**2))
    ts=[i/140 for i in range(141)]
    rock='674d65' if night else 'aa6d61'
    shape=[p(t,top(t)) for t in ts]+[p(t,inner(t)) for t in reversed(ts)]
    poly([(x-34,y-11) for x,y in shape],mix(rock,ink,.63))
    poly(shape,rock)
    for _ in range(1032):
        t=u(.01,.99)
        x,y=p(t,u(inner(t),top(t)))
        stroke([(x-5,y-1),(x+5,y+1)],pick([ink,'fbcdb0']),u(.5,3),u(38,105))
    for i in range(44):
        def arc(j,r):
            a=pi*j/44
            return p(.5+(.29+.019*r)*cos(a),(96+13*r)*sin(a))
        pts=[arc(i,0),arc(i,1),arc(i+1,1),arc(i+1,0)]
        poly(pts,mix(rock,'ffe5cb',u(.12,.76)))
        stroke(pts,ink,1.2)
    for dy,w,c in [(0,10,ink),(5,5,'f9dabc'),(24,4,'a2493a'),(26,1.5,'ffdcc2')]:
        stroke([p(t,top(t)+dy) for t in ts],c,w)
    for i in range(34):
        t=i/33
        x,y=p(t,top(t)+30)
        stroke([(x,y),p(t,top(t))],'974738',3+t*4)
        dot(x,y,3+t*2.6,'ffd69f')
        if night and i%3==1:
            lantern(x,y-9,6+t*4)
    for t in [.14,.17,.34,.49,.51,.60,.68,.72,.77]:
        person(*p(t,top(t)+7),17+22*t,True)
    for i in range(16):
        x=pick([u(0,285),u(914,W)])
        foliage(x,shore(x)-40,u(48,159),leaves,1.4)

def sailboat(x,y,s):
    def at(a,b): return x+a*s,y+b*s
    for a,b,c in [(0,0,ink),(-1,-3,'ba7251')]:
        stroke([at(-56+a,-13+b),at(22,-11+b),at(55,-18+b)],c,4*s)
    poly([at(-56,-13),at(55,-18),at(36,-1),at(-34,-1)],ink)
    box(x-26*s,y-29*s,48*s,11*s,'663929')
    for i in range(4):
        box(x-(23-12*i)*s,y-27*s,7*s,8*s,'ffbb5a')
    for j in [-1,1]:
        a=17*s*j+x
        h=s*(138 if j==-1 else 94)
        stroke([(a,y-h*1.15),(a,y)],ink,2*s)
        stroke([(a,y-h*1.10),at(54*j,-16)],ink,.7*s)
        poly([(a,y-h*1.13),(a+16*s,y-h*1.10),(a,y-h*1.06)],'c24527')
        for z in range(9):
            def side(t):
                width=sin(pi*t)*.49+.57
                return [(a-width*18*s,y-h*(.19+.094*t*9)),(a+width*28*s,y-h*(.22+.094*t*9))]
            pts=side(z/9)+side((z+1)/9)[::-1]
            c=mix('a0696a' if night else 'f49f53','fff4ba',u(.24,.91))
            poly(pts,c)
            stroke(pts[:2],'84484a',1.2*s)
        stroke([(a,y-h),(a,y-h*.2)],ink,1.4*s,136)
    if night: shine(x,y-25*s,52*s,'ffab4a',134)

def autumn_path():
    # A wooded slope descends diagonally into the near right bank.
    poly([(513,water),(615,351),(854,294),(1114,258),(1279,104),(W,water+140)],ink)
    for j in range(25):
        x=u(564,W)
        y=394-(x-622)*.27+u(-45,45)
        foliage(x,y,u(49,106),leaves,.87)
    pagoda(953,318,1.74,ink,5)
    for i in range(5):
        y=300-i*40.02
        r=33-i*2.4
        box(953-r,y,2*r,4,'b94a27')
        for sign in [-1,1]: lantern(953+sign*r,y+1,4)
    granite_steps(950,316,-8.0,5.3,100,28)
    for _ in range(56):
        x=u(530,W)
        y=u(330,shore(x))
        if x<950-(y-316)*1.5-105 or x>950-(y-316)*1.5+96:
            foliage(x,min(y,shore(x)-13),u(32,74),leaves,.42)
    for i in range(2,27,4):
        x=950-8*i-56-i*.7
        y=316+i*5.3
        box(x-3,y-19,6,22,ink)
        lantern(x,y-20,6)
    for i in range(112):
        y=u(327,water)
        x=950-(y-316)*1.49+u(-47,46)
        dot(x,y,u(1,4),pick(leaves),1,188)
    for x,y in [(913,330),(836,407),(787,434)]:
        person(x,y,23,False)

def courtyard():
    # A round opening in a limewashed wall. Paint the left and right strips
    # individually so the garden view inside the moon gate stays untouched.
    # Low rear wings sit behind the wall so the courtyard reads as a residence,
    # with the tree growing inside it rather than behind a single flat facade.
    rear = '526176' if night else 'd8d4bd'
    roof_tone = '202d43' if night else '33464d'
    for bx,bw in [(42,246),(996,236)]:
        box(bx,water-365,bw,193,rear,238)
        box(bx-18,water-376,bw+36,16,roof_tone,245)
        stroke([(bx-7,water-356),(bx+bw+7,water-356)],'a8a38e' if not night else '53647a',2,180)
        for wx in range(bx+25,bx+bw-18,49):
            box(wx,water-314,24,66,'243c47' if not night else '182536',220)
            box(wx+4,water-308,16,53,'d99145' if night else 'b4c3b5',170)
    x,y,r=411,water-116,133
    c='66758f' if night else 'fff0cc'
    for n in range(water-302,water):
        run=sqrt(max(0,r*r-(n-y)**2))
        color=mix(c,ink,.21*((n-water+134)/164)**2)
        box(0,n,x-run,1,color)
        box(x+run,n,W-x-run,1,color)
    for size,w,c in [(r+3,13,ink),(r+11,3,'bea677'),(r+18,1,ink)]:
        pen.ellipse(((x-size)*S,(y-size)*S,(x+size)*S,(y+size)*S),outline=pigment(c,255),width=w*S)
    def ytop(i): return water-305-22*cos(i/250)
    for i in range(0,W,4):
        box(i,ytop(i)-24,5,34,ink)
        stroke([(i,ytop(i)-24),(i+3,ytop(i)+7)],pick(['a8b7bf',ink]),1.6,200)
    stroke([(i,ytop(i)+9) for i in range(W)],'96775f',4)
    for xx in (98,729,1142):
        box(xx-73,y-42,146,90,ink)
        box(xx-64,y-34,128,74,'ffb85c' if night else '745035')
        for t in range(-6,7):
            for h in [-1,1]:
                u0=xx+t*18
                a=max(-63,u0-xx-17)
                b=min(63,u0-xx+17)
                if b>a: stroke([(xx+a,y+h*(xx+a-u0)*2),(xx+b,y+h*(xx+b-u0)*2)],ink,3)
        if night: shine(xx,y,122,'ffad38',90)
    box(0,water-25,W,25,ink)
    granite_steps(x,water-41,0,6,180,7)
    for xx in [220,617]:
        lantern(xx,water-218,22)
    stroke([(960,water),(935,317),(990,217),(975,102)],bark,48)
    for q in range(7):
        branch(971,286-q*14,u(-265,186),u(-158,-69),u(10,19),3,leaves)
    for q in range(13):
        xx=pick([u(-48,220),u(691,1346)])
        foliage(xx,water-u(12,31),u(22,79),leaves,.64)
    person(x-29,water-37,64,True)
    person(x-57,water-37,51)

def eave():
    # Low viewpoint under the tiled roof. Weather on the far side is veiled.
    def edge(x): return 48+135*(1-x/W)**2
    pts=[(x,edge(x)) for x in range(0,W+1,4)]
    poly([(0,0),(W,0),*reversed(pts)],ink)
    for z,c,w in [(-45,'884c38',17),(-34,'442e2b',4),(-22,'a96e42',4),(-8,'172f36',14)]:
        stroke([(x,y+z) for x,y in pts],c,w)
    for x in range(7,W,29):
        y=edge(x)
        dot(x,y-11,15,'13283a',17)
        dot(x,y-9,12,'435866',13)
        dot(x,y-8,10,ink)
        for j in range(6):
            dot(x+5*sin(j*pi/3),y-9+5*cos(j*pi/3),1.7,'627779')
        if x<420 or x>844:
            h=u(18,158)
            stroke([(x-3,y+5),(x-8,y+h)],'ecffff',u(.6,2),119)
            dot(x-8,y+h+6,2,'d2fffc',4,182)
    for x in [3,39]:
        box(x-19,0,38,H,'563633')
        box(x-13,0,6,H,'97694b')
    stroke([(189,129),(189,266)],ink,4)
    lantern(189,249,63)
    for j in range(7): stroke([(182+2*j,328),(178+3.6*j,391)],'d52e21',2)
    bloom()

def tea_room():
    # Timber sash and paper lattice, with open water visible through its centre.
    for side in [-1,1]:
        x=0 if side==-1 else W-112
        box(x,0,112,H,'442222')
        for i in range(3):
            y=i*267
            box(x+13,y+7,86,246,'d99350' if night else 'ffd99b')
            for dx in range(11,107,22):
                box(x+dx,y+6,6,252,'69302a')
            for dy in range(5,267,44):
                box(x+13,y+dy,87,5,'69302a')
            for dy in range(7,247,44):
                for dx in [14,58]:
                    stroke([(x+dx,y+dy+20),(x+dx+22,y+dy),(x+dx+44,y+dy+20),(x+dx+22,y+dy+39),(x+dx,y+dy+20)],'69302a',3)
        for dx in (0,105): box(x+dx,0,3,H,'b57340')
    box(102,0,W-204,36,'562427')
    for x in range(104,W-94,23):
        h=24+13*cos(x*.009)
        box(x,34,23,h,'85472e')
        box(x+4,34,15,h-4,'b27842')
    for q in range(3):
        pts=[(111+q*8,213),(156+q*8,213),(156+q*8,169),(211+q*8,169),(211+q*8,127),(268+q*8,127),(268+q*8,59)]
        for path in [pts,[(W-x,y) for x,y in pts]]:
            stroke(path,'502625' if q!=1 else 'c28346',8)
    for x,y,r in [(296,735,50),(418,756,32)]:
        dot(x,y+6,r*1.37,'2d2122',r*.31)
        dot(x,y+3,r*1.18,'f4cc89',r*.23)
        poly([(x-r,y-r*.79),(x+r,y-r*.79),(x+r*.51,y+6),(x-r*.54,y+5)],'b3c9c0')
        dot(x,y-r*.75,r,'fff5c8',r*.22)
        dot(x,y-r*.73,r*.86,'a45a23',r*.16)
    # Bamboo kettle handle and a clay pot, lit by a copper brazier.
    x,y=192,602
    for i in range(8):
        stroke([(x+74*cos(k*pi/80),y-159*sin(k*pi/80)+i) for k in range(81)],'542421' if i<6 else 'b17344',9)
    poly([(x+62,y-1),(x+102,y-14),(x+132,y-51),(x+157,y-53),(x+121,y+8),(x+77,y+31)],'994322')
    dot(x,y+58,103,'331b1a',15)
    dot(x,y-2,97,'6b291d',61)
    dot(x+10,y-13,84,'ad491f',42)
    dot(x,y-58,71,'642619',12)
    dot(x,y-66,56,'a3431d',13)
    dot(x,y-79,18,'da7935',10)
    for j in (-1,1): dot(x,y-7+j*9,91,'efa745',2,104)
    dot(x,y-69,51,'ffb057',3,147)
    x,y=59,707
    dot(x,y,98,'692b20',51)
    dot(x,y-25,111,'efa647',26)
    dot(x,y-26,98,'412224',22)
    for j in range(41):
        dot(x+u(-85,83),y+u(-42,-22),u(6,14),pick(['ff8331','ffce64','bd4220','571b1b']),u(4,11))
    for j in range(4): stroke([(x-69+42*j,y-49),(x-58+42*j,y)],ink,5)
    shine(x+17,y-41,170,'ff7a2a',158)
    bloom()

def tea():
    poly([(0,556),(424,716),(602,H),(0,H)],'572929')
    for j in range(25):
        y=562+j*10
        stroke([(0,y),(535,y+185)],pick(['b36730','e89040','301324']),u(1,3),79)
    tea_room()

def lotus():
    # Close leaves are supported on sinuous stems. Blooms grow progressively
    # larger towards the foreground. The central channel is open for the turtle.
    for _ in range(70):
        x=pick([u(-40,344),u(1149,1360)])
        y=u(470,817)
        r=u(14,58)
        dot(x,y+4,r*1.1,ink,r*.28,151)
        dot(x,y,r,green[0],r*.32)
        dot(x+3,y-4,r,green[1],r*.31)
        for j in range(8):
            a=j*pi/4
            stroke([(x,y-4),(x+cos(a)*r*.9,y-4+sin(a)*r*.28)],green[2],1.4,166)
    for x,y,r in [(25,413,159),(1160,507,64),(316,512,103),(71,647,157),(1240,651,133)]:
        stroke([(x+18*sin(i*.026),y+i) for i in range(247)],green[1],5)
        def leaf(t,f=1):
            rr=r*f*(1+.047*sin(t*11))
            return x+rr*cos(t),y+rr*(.35*sin(t)-.091*cos(t)-.11+.12*sin(t*3))
        pts=[i*pi/180 for i in range(44,381)]
        poly([(x,y),*[leaf(t) for t in pts]],green[0])
        for j in range(20):
            ts=pts[16*j:16*j+21]
            poly([(x,y),*[leaf(t) for t in ts]],mix(green[1],green[2],u(.02,.44)))
            stroke([(x,y),leaf(ts[0],.91)],green[2],1.8,206)
        stroke([leaf(t) for t in pts],'abda83',3)
        for i in range(6):
            xx,yy=leaf(u(3.2,6.1),u(.3,.96))
            dot(xx,yy,3,'e7fbff',1.7,220)
    for x,y,r in [(205,466,67),(339,408,26),(1130,474,38),(1251,637,54),(138,592,36)]:
        stroke([(x,y),(x+8,y+165)],green[1],5)
        for j in range(3):
            for i in range(-4,5):
                a=i*.29+u(-.08,.08)
                b=r*(1-j*.22)*u(.96,1.12)
                tx=x+sin(a)*b
                ty=y-cos(a)*b-j*.01*r
                c=mix('b6386a' if night else 'd9487b','fff4ef',.21+j*.27+u(-.09,.11))
                poly([(x,y+8),((x+tx)/2-b*.24,(y+ty)/2),(tx,ty),((x+tx)/2+b*.24,(y+ty)/2)],c)
                stroke([(x,y+6),(tx,ty)],'ffc6dd',1.6,180)
        dot(x,y-r*.14,r*.26,'ffd057',r*.1)
        if night: shine(x,y-r*.19,1.72*r,'ffc194',81)
    if night:
        for _ in range(72):
            x=u(0,399) if u(0,1)>.38 else u(1085,W)
            y=u(201,711)
            dot(x,y,u(1,3),'feff9c')
            shine(x,y,u(11,39),'d4ff58',138)
        bloom()

def festival():
    for side in (-1,1):
        pts=[(640+side*(238+i*11),105+72*sin(i*.102)-i*2) for i in range(39)]
        stroke(pts,bark,2)
        for i in range(0,39,4): lantern(pts[i][0],pts[i][1]+24,u(10,19))
    for j in range(25):
        x=u(305,982)
        y=u(19,212)
        r=u(1.8,6)
        box(x-r,y-r,r*2,r*2.4,'ff7d36')
        dot(x,y+r*.88,r*.85,'fff5b5',r*.44)
        shine(x,y,r*4,'ff7e2d',119)

def foreground():
    if m==3:
        jetty()
        willow(W,64,-1,419)
        willow(W-142,24,-1,279)
        willow(0,12,1,242)
    if m==6:
        granite_steps(74,water-61,6,12,289,12)
        for i in range(6):
            x=208+i*19
            y=water-60+i*24
            box(x-5,y-24,11,35,ink)
            dot(x,y-24,6,'cfba9a',2)
            if i: stroke([(x-19,y-44),(x-11,y-25),(x,y-18)],bark,2)
        person(249,water+39,56,True)
        for i in range(6):
            stroke([(62,water+92+i*3),(u(170,320),water+92+i*3)],ink,2,120)
        for i in range(39):
            dot(u(164,221),u(497,704),u(3,19),'ffc47e' if night else 'ffeead',u(.4,1.9),u(31,152))
        eave()
    if m==7: lotus()
    if m==9:
        for i in range(6):
            x=227+61*i
            y=water+71+i*23
            dot(x,y,17,ink,3)
            poly([(x-17,y-8),(x+15,y-8),(x+8,y),(x-10,y)],'df6346')
            dot(x,y-13,4,'fff0a4',8)
            shine(x,y-11,38,'ff9529',138)
    if m==2:
        for x,y,r in [(67,174,59),(188,87,41),(1226,138,54)]:
            stroke([(x,0),(x,y)],bark,4)
            lantern(x,y,r)
    if m==5:
        for i in range(81):
            xx=pick([u(0,359),u(810,W)])
            length=u(41,259)
            stroke([(xx,0),(xx,length)],bark,1.7)
            for k in range(0,int(length),6):
                dot(xx+u(-10,10),k,u(3,10)*(1-.5*k/length),pick(leaves),9,231)
    for side in {1:[-1],4:[-1],5:[],9:[-1],10:[-1],11:[1],13:[-1,1]}.get(m,[]):
        x=0 if side<0 else W
        for z in range(5):
            branch(x+side*41,176-z*104,-side*u(104,187),u(-121,4),u(18,32),4,leaves)
    if m in (1,4,5,10,11,12,13):
        for _ in range(242):
            x,y=u(0,W),u(0,H)
            r=u(.7,4.7)
            c='fffaf2' if winter else pick(leaves[1:])
            dot(x,y,r,c,r*(.39 if y>water else u(.38,1.08)),u(80,216))
    if m in (3,6):
        for _ in range(825 if m==6 else 96):
            x,y=u(0,W),u(0,H)
            h=u(5,28)
            stroke([(x,y),(x-.17*h,y+h)],'efffff',1,u(23,80))
            if y>shore(x) and y>480 and x>60 and u(0,1)<.3: pen.ellipse(((x-14)*S,y*S,(x+14)*S,(y+5)*S),outline=(220,255,252,114),width=2)
    if m==12: tea()
    bloom()

def waterfront():
    if m==1:
        riverside_village(0,W,water,48,.94)
        snowy_roofs()
    elif m==2:
        riverside_village(0,W,water,38)
        bridge(647,water,322,174,.49)
        bank(420,-1,0)
        bank(875,1,W)
        festival()
    elif m==3:
        riverside_village(74,515,water,16)
        riverside_village(927,W,water,16,.82)
        ferry()
    elif m==4:
        riverside_village(310,955,water,23,.78)
        long_walk()
    elif m==5:
        riverside_village(489,746,water,10,.76)
        bank(528,-1,0)
        bank(679,1,W)
    elif m==6:
        riverside_village(0,W,water,45,1.16)
        for i in range(22): foliage(u(906,W),water-29,u(47,97),green,.7)
        pavilion(1045,water,155)
        for i in range(64):
            dot(u(0,W),water-u(0,168),u(94,320),horizon,u(2,24),u(6,42))
    elif m==7:
        riverside_village(-5,400,water,21,.85)
        riverside_village(790,W,water,20,.82)
        for i in range(16):
            x=pick([u(0,254),u(1070,W)])
            foliage(x,water-u(11,30),u(70,108),green,.83)
    elif m==8:
        riverside_village(0,240,water,16,.71)
        for x,s in [(311,.42),(608,.31),(717,.34),(856,.71),(1002,1.69),(1154,.94)]:
            sailboat(x,water+2,s)
    elif m==9:
        riverside_village(0,442,water,24)
        for j in range(9): foliage(u(-10,245),water-u(16,36),u(60,129),green)
        pavilion(257,water,214)
    elif m==10:
        riverside_village(0,487,water,19)
        autumn_path()
    elif m==11:
        riverside_village(92,679,water,37,.93)
        courtyard()
    elif m==12:
        riverside_village(0,W,water,42,1)
        for j in range(14):
            x=pick([u(0,230),u(874,W)])
            foliage(x,water-u(14,47),u(59,109),leaves,.55)
        box(887,water-27,220,64,ink)
        house(887,water-16,220,143,1)
        pavilion(396,water,132)
    else:
        riverside_village(0,W,water,47)
        for i in range(12):
            x=pick([u(0,205),u(1080,W)])
            foliage(x,water-u(14,47),u(62,138),leaves)
        pavilion(224,water,171)
        bridge(762,water,411,173,.47)
        festival()

def paint(month,dark):
    global canvas,pen,npgen,lights,m,night,lake,winter,water,mx,shore,ink,leaves,bark,horizon,green
    m,night=month,dark
    lake=m in (4,7,8,9,10,11,13)
    winter=m in (1,12)
    water=[0,253,420,390,305,309,388,365,383,409,459,461,405,410][m]
    rng.seed(711+m)
    npgen=np.random.default_rng(935+m)
    ink='10223a' if night else '243c47'
    bark='182536' if night else '42383a'
    green=('13413e','297260','89b550')
    leaves={1:('782836','d53f47','ffd3bb'),2:('552338','bb3332','ff9354'),4:('a15073','f591a7','fff8ec'),
            5:('513969','976cbe','ece4ff'),10:('841b22','d43919','ffab26'),11:('ac5314','f6a611','ffee65'),
            12:('3b5266','7e97ae','fffffb'),13:('7b2930','de4c3a','ffad56')}.get(m,green)
    if night:
        green=('0b2832','145458','6f986f')
        leaves=tuple(mix('17203c',a,k) for a,k in zip(leaves,(.24,.52,.85)))
    sky,mid,horizon={
        1:('7296b8','eadbd7','fff3cd'),2:('5eacc7','fcb28b','ffca83'),
        3:('7cb5b9','e1ecd9','fffbdd'),4:('75b7d1','ffdfdc','fff4d3'),5:('76c3cd','f1f5da','ffe8a6'),
        6:('718da4','b9d3d5','ebefde'),7:('37aebd','ffe3ba','fff9d5'),8:('745a9b','ff9083','ffc653'),
        9:('58869d','f8b991','ffe8aa'),10:('81b4c3','ffcb8a','ffefbe'),11:('64a3b3','ffdeb2','fff9e0'),
        12:('637997','edd3c1','ffe3ad'),13:('418d9a','ffa789','ffd274')}[m]
    if night:
        # Coloured silhouettes differ at dusk, in rain and under lantern light.
        sky,mid,horizon={
            1:('122d4f','527497','a4c9dd'),2:('250f37','632550','e18452'),
            3:('123c4c','3a5f74','7facac'),4:('261c4a','875377','ef9991'),
            5:('191539','3e4180','ffa879'),6:('0d1e32','344664','688495'),
            7:('071a38','094549','64a784'),8:('1f1943','553176','e46663'),
            9:('0c1c40','215385','c1bd98'),10:('211931','5a3454','db7351'),
            11:('201d36','2b4658','c57859'),12:('112844','445c87','b9b1b4'),
            13:('1f112c','552c60','db8250')}[m]
    canvas=grad([(0,sky),(water*.61,mid),(water,horizon)],H*S)
    pen=ImageDraw.Draw(canvas,'RGBA')
    lights=[]
    mx=[0,858,718,341,838,635,188,1158,488,810,426,688,934,801][m]
    if night and m not in (1,3,6,12):
        for i in range(146): dot(u(0,W),u(0,water*.56),u(.5,2),'fefff1',a=u(50,240))
    if m==9 or (not night and m in (1,2,4,8,10,13)):
        my,mr={1:(116,25),2:(153,35),4:(142,38),8:(218,57),
            9:(189,104),10:(182,52),13:(148,39)}[m]
        shine(mx,my,mr*3,'ffe9a8',157)
        bloom()
        dot(mx,my,mr,'ffefc0')
        for j in range(55):
            t=u(0,6.28)
            r=u(0,mr*.84)
            dot(mx+cos(t)*r,my+sin(t)*r,u(1,.13*mr),'fdbe7f',a=29)
    for j in range(46):
        x=u(-140,W)
        y=u(45,water*.78)
        for i in range(12):
            dot(x+u(-95,95),y+u(-6,6),u(20,153),horizon,u(1,8),u(3,21))
    hills()
    if not night and m in (1,3,4,8,10):
        for j in range(8):
            x=(484 if mx>650 else 636)+j*23
            y=148+sin(j*.46)*26+u(-8,8)
            stroke([(x-9,y-4),(x,y),(x+8,y-6)],ink,u(.9,2.3),190)
    # Also used by reflection() for displacement. Each painting leaves an
    # unobstructed water lane; coordinate with RiverScene.channel in game.
    def shore(x):
        if m==1: return water+.32*np.abs(x-742)
        if m==2: return water+.23*np.maximum(0,np.abs(x-647)-215)
        if m==4: return water+.136*x
        if m==5: return water+.255*np.maximum(0,np.abs(x-611)-51)
        if m==10: return water+.09*np.maximum(0,x-803)
        if m==12: return water+.13*np.maximum(0,x-864)
        return water+0*x
    waterfront()
    reflection()
    foreground()
    # A soft wash between hard edges, then paper tooth.
    small=canvas.resize((1080,675),Image.Resampling.LANCZOS)
    glow=np.asarray(small.filter(ImageFilter.GaussianBlur(8)),dtype='f')
    tex=np.asarray(small,dtype='f')*.92+glow*.08
    tex+=(noise(1080,675,100,61)*1.55+noise(1080,675,858,543)*3.88)[:,:,None]
    dest=OUT/f"south{m}{'_night' if dark else ''}.webp"
    Image.fromarray(np.clip(tex,0,255).astype('uint8')).save(dest,quality=92)
    print(dest.name,flush=True)

def thumbnails():
    for night in ("","_night"):
        atlas=Image.new("RGB",(3*360,4*225))
        for i in range(12):
            with Image.open(OUT/f"south{i+1}{night}.webp") as art:
                atlas.paste(art.resize((360,225),Image.Resampling.LANCZOS),(i%3*360,i//3*225))
        atlas.save(OUT/f"south_mini{night}.webp",quality=89)

def wordmark(font_path):
    # Ma Shan Zheng is distributed under the SIL Open Font License.
    title=Image.new("RGBA",(928,264))
    for i,glyph in enumerate("晴格漫游"):
        face=ImageFont.truetype(str(font_path),[240,205,237,216][i])
        x,y,x2,y2=face.getbbox(glyph)
        stamp=Image.new("RGBA",(260,260))
        ImageDraw.Draw(stamp).text(((260-x2-x)/2,(260-y2-y)/2),glyph,fill="white",font=face)
        stamp=stamp.rotate([-5,3,-3,5][i],Image.Resampling.BICUBIC)
        title.alpha_composite(stamp,(i*218,[2,-4,2,3][i]))
    title.crop(title.getbbox()).save(OUT/"calligraphy.webp",lossless=True)

if __name__=='__main__':
    source=Path(__file__).resolve().parents[1]/"build/mashanzheng.ttf"
    if source.exists(): wordmark(source)
    for month in list(map(int,sys.argv[1:])) or range(1,14):
        for dark in (False,True):
            paint(month,dark)
    thumbnails()
