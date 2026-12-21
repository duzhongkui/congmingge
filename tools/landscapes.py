"""Paint the ten landscapes offline. Run with Pillow and NumPy, no network."""
from pathlib import Path
from math import sin, cos, pi, exp
from PIL import Image, ImageDraw, ImageFilter, ImageColor, ImageFont
import numpy as np
import random

OUT = Path(__file__).resolve().parents[1]/'game/themes/art'
OUT.mkdir(exist_ok=True)
W,H = 1440,1000
Y,X = np.mgrid[0:H,0:W].astype('float32')
rng = random.Random()
rnd = rng.uniform
def rgb(hex):
    return np.array(ImageColor.getrgb('#'+hex),dtype='float32')
def cloud(w,h,amp):
    m = gen.normal(0,amp,(h,w)).astype('float32')
    return np.asarray(Image.fromarray(m).resize((W,H),Image.Resampling.BICUBIC))
def pix(a):
    return Image.fromarray(a.clip(0,255).astype('uint8'))
def blend(a,b,v):
    return rgb(a)+(rgb(b)-rgb(a))*np.clip(v,0,1)[:,:,None]
def init(a,b):
    global im,d
    im=pix(blend(a,b,(Y+0.07*X)/840))
    d=ImageDraw.Draw(im,'RGBA')
def poly(pts,c):
    d.polygon(pts,fill='#'+c)
def line(pts,c,w=2):
    d.line(pts,fill='#'+c,width=w,joint='curve')
def oval(x,y,a,b,c):
    d.ellipse((x-a,y-b,x+a,y+b),fill='#'+c)
def ring(x,y,r,c,w=2):
    d.ellipse((x-r,y-r,x+r,y+r),outline='#'+c,width=w)
def curve(pts):
    a,b,c,e=map(np.array,pts)
    return [tuple((1-t)**3*a+3*t*(1-t)**2*b+3*t*t*(1-t)*c+t**3*e) for t in np.linspace(0,1,64)]
def star(x,y,r,c):
    poly([(x+cos(j*pi/4)*r*(.23 if j%2 else 1),y+sin(j*pi/4)*r*(.23 if j%2 else 1)) for j in range(8)],c)
def stars(count=270):
    for _ in range(count):
        x,y=rnd(0,W),rnd(0,H)
        if 370<x<1060 and y<430: continue
        r=rnd(1,3)
        if rnd(0,1)<.07: star(x,y,r*4,'ffefc4')
        else: oval(x,y,r,r,rng.choice(['ffffff77','ebdcff','ffe4bc99']))
def hill(y,a,col,trees=0,rough=1):
    u=np.arange(W)
    p=rnd(0,7)
    m=y+a*(np.sin(u/204+p)*.56+np.cos(u/91+p)*.18-((u-720)/720)**2)
    for f in [55,28,11,5,2]:
        m+=np.interp(u,np.arange(0,W+f,f),gen.normal(0,f*.31*rough,len(np.arange(0,W+f,f))))
    poly([(i,m[i]) for i in range(W)]+[(W,H),(0,H)],col)
    if trees:
        for x in range(0,W,5):
            height = rnd(.28,1)*trees
            pine(x,m[x]+3,height,col)
    return m
def pine(x,y,h,c):
    line([(x,y),(x,y-h)],c,max(1,int(h/40)))
    for k in range(7):
        r=h*(.046+.017*k)
        ty=y-h+h*(k*.102)
        poly([(x,ty),(x+r*rnd(.8,1.3),ty+h*.28),(x,ty+h*.24),(x-r*rnd(.8,1.2),ty+h*.28)],c)
def birds(x,y,c):
    for i in range(5):
        u,v=x+i*48,y+rnd(-37,35)
        q=rnd(10,21)
        line(curve([(u-q,v-q*.4),(u-q*.5,v-q*.5),(u-2,v),(u,v+4)])+curve([(u,v+4),(u+3,v-6),(u+q*.5,v-q*.6),(u+q,v-q*.55)]),c,3)
def puffs(x,y,r,c):
    for _ in range(52):
        a=rnd(-1,1)
        size=rnd(.06,.4)*r*(1-a*a*.88)
        oval(x+a*r,y-size*.48,size*1.8,size,c)
def branch(x,y,a,h,n,c,kind):
    ex,ey=x+cos(a)*h,y+sin(a)*h
    mid=(x+cos(a+.15)*h*.52,y+sin(a+.15)*h*.52)
    line([(x,y),mid,(ex,ey)],c,max(2,int(h*.105)))
    if n:
        for delta in [-.57,.19,.65] if n<4 else [-.39,.28]:
            branch(ex,ey,a+delta+rnd(-.26,.26),h*rnd(.5,.82),n-1,c,kind)
    if n<=1:
        for j in range(4 if not n else 2):
            u,v=ex+rnd(-30,30),ey+rnd(-19,19)
            if kind=='sakura':
                r=rnd(9,24)
                for k in range(5):
                    b=k*pi*.4
                    oval(u+r*cos(b),v+r*sin(b),r*.78,r*.78,rng.choice(['ffe6ec','f998b2','fff3e9','ffccd9','f6a8bb']))
                oval(u,v,r*.34,r*.34,'b84869')
                for k in range(5): oval(u+cos(k*1.26)*r*.5,v+sin(k*1.26)*r*.5,2,2,'ffc145')
            else:
                b=rnd(-1.2,1.9)
                r=rnd(30,100)
                col=rng.choice(['182c27','324841','445c50','52695b']) if kind=='ink' else rng.choice(['15594a','34775b','609c63','91b967','297952'])
                l=complex(u,v)
                e=r*complex(cos(b),sin(b))
                q=.12 if kind=='ink' else .26
                pts=[l,l+e*complex(.44,q),l+e,l+e*complex(.4,-q*.55)]
                poly([(z.real,z.imag) for z in pts],col)
                line([(u,v),(u+.7*e.real,v+.7*e.imag)],'ffffff45')
def lake(y,c,light):
    d.rectangle((0,y,W,H),fill='#'+c)
    for _ in range(300):
        x=rnd(0,W)
        z=rnd(y,H)
        line([(x,z),(x+rnd(10,130),z)],light,rng.randint(1,4))
def sail(x,y,r,c):
    poly([(x-r,y),(x+r,y),(x+.6*r,y+r*.24),(x-.55*r,y+r*.24)],c)
    poly([(x,y-r*2),(x-r*.8,y-r*.1),(x,y-r*.1)],'fff5d6')
    poly([(x+r*.08,y-r*1.7),(x+r*.8,y-r*.1),(x+r*.08,y-r*.1)],'ffc078')
def plane(x,y):
    pts=[(x-20,y+35),(x-72,y-2),(x+120,y-81),(x+49,y+46),(x+5,y+21),(x-20,y+63)]
    poly(pts,'eff9ff')
    poly([pts[0],pts[2],pts[5]],'579dea')
    poly([pts[2],pts[4],pts[5]],'1d5fb9')
    poly([pts[2],pts[3],pts[4]],'5d9bf9')
    line([pts[0],pts[1],pts[2],pts[3],pts[4]],'336bb6',3)
    path=curve([(x-47,y+52),(x-200,y+164),(x-302,y+53),(x-212,y+45)])+curve([(x-212,y+45),(x-129,y+45),(x-195,y+189),(x-563,y+111)])
    for i in range(0,len(path),4):line(path[i:i+3],'ffffffed',4)
def pagoda(x,y,h):
    for i in range(5):
        a=h*(.28-i*.03)
        b=y-h*(i+1)*.16
        poly([(x-a*.53,b),(x+a*.53,b),(x+a*.53,b+h*.18),(x-a*.53,b+h*.18)],'30413d')
        for j in [-1,0,1]:
            oval(x+j*a*.29,b+h*.11,h*.019,h*.038,'c7ab79')
        poly([(x-a,b),(x-a*.73,b+h*.015),(x,b-h*.13),(x+a*.73,b+h*.015),(x+a,b),(x+a*.64,b+h*.078),(x-a*.64,b+h*.078)],'192e2a')
    line([(x,y-h*1.08),(x,y-h*.8)],'1b3029',4)
def terrain(k):
    global im,d
    if k=='sky':
        init('94ceff','fff8e2')
        for x,y,r in [(98,559,284),(91,651,350),(1275,500,263),(1410,360,182),(30,301,138),(820,685,339)]:
            puffs(x,y,r,'ffffffc2')
        hill(735,127,'9fcff5')
        hill(811,147,'70aee9')
        hill(893,134,'498bd7')
        plane(1150,471)
        birds(176,483,'427fb5')
    if k=='night':
        init('0e1933','42699a')
        stars()
        oval(206,395,94,94,'ffefc3')
        oval(242,360,91,91,'243f66')
        hill(712,152,'2c4978')
        hill(767,105,'192f54',23)
        lake(767,'345681','86b8f441')
        for _ in range(101):
            y=rnd(770,960)
            x=206+rnd(-70,70)
            line([(x,y),(x+rnd(12,72),y)],'ffeaac91',3)
        sail(888,840,43,'121d39')
        for x in list(range(0,170,16))+list(range(1010,1440,15)):
            pine(x,990,rnd(.5,1)*(x-670)**2*.0011,'101f39')
    if k=='forest':
        init('b2e3ce','fff1bb')
        oval(1052,540,93,93,'fffcda')
        for i,col in enumerate(['9ec6aa','69a88e','3e8c78','216c5b','114c45']):
            hill(666+i*74,121,col,18+i*14)
        for x in [35,103,154,223,1217,1264,1341,1414]:
            pine(x,941,rnd(260,519),'134a40')
        birds(620,534,'246356')
        branch(-115,142,.42,162,3,'285d40','forest')
        branch(1480,147,2.63,137,3,'275b41','forest')
    if k=='ink':
        init('eeede1','faf9ee')
        oval(1043,500,82,82,'c94432')
        for i,col in enumerate(['b3bfba','859994','5a746f','324a45']):
            hill(701+i*81,146,col,0,2.65)
            im=Image.fromarray((np.array(im)*(1-np.clip((Y-531-i*85)/246,0,.85)[:,:,None])+rgb('f7f6ed')*np.clip((Y-531-i*85)/246,0,.85)[:,:,None]).astype('uint8'))
            d=ImageDraw.Draw(im,'RGBA')
        pagoda(357,839,176)
        hill(945,86,'2e423c',45)
        branch(-40,175,.6,165,3,'35483c','ink')
        birds(693,552,'233430')
    if k=='sakura':
        init('ffe7ed','fff4dd')
        oval(801,629,97,97,'ffb6ac')
        poly([(114,856),(610,516),(705,518),(1353,849)],'c695ad')
        poly([(414,653),(610,516),(705,518),(916,630),(765,582),(809,621),(686,571),(620,635),(611,577)],'fff9ea')
        hill(849,112,'b47e95')
        hill(943,158,'864e65')
        branch(1610,147,2.4,223,4,'623b50','sakura')
        branch(-11,326,.61,127,3,'74445b','sakura')
        for _ in range(38):
            x,y=rnd(0,W),rnd(487,903)
            poly([(x,y),(x+9,y-13),(x+24,y-14),(x+15,y-2)],'fff3f6')
    if k=='galaxy':
        band=Y-746+.32*(X-720)
        nebula=cloud(5,6,1)+cloud(19,15,.51)+cloud(70,46,.3)+cloud(182,123,.15)
        v=np.exp(-(np.abs(band)/200)**1.3)
        im=pix(rgb('131331')+v[:,:,None]*(np.maximum(.14,1+nebula*.48)[:,:,None]*rgb('704aaa'))+np.exp(-(band/65)**2)[:,:,None]*rgb('3f4546'))
        d=ImageDraw.Draw(im,'RGBA')
        stars(1250)
        for x,y,r in [(275,599,123),(1157,394,42)]:
            ring(x,y,r+4,'efcbff78',3)
            for i in range(r,0,-1):
                oval(x+(r-i)*.46,y+(r-i)*.6,i,i,bytes((int(40+168*i/r),int(27+126*i/r),int(100+155*i/r))).hex())
            path=[(x+r*1.7*cos(a),y-r*.6*cos(a)+r*.19*sin(a)) for a in np.linspace(-.26,pi+.25,140)]
            line(path,'fee4ef',6)
        for i in range(7):
            x,y=rnd(570,1430),rnd(490,920)
            line([(x,y),(x+145,y-86)],'ffffff86')
            star(x,y,10,'ffffff')
    if k=='gold':
        init('141417','302921')
        for x in [0,W]:
            for i in range(15):
                r=460+i*19
                ring(x,1010,r,'cfa75f99' if i%4 else 'edc87c',3 if i%4==0 else 1)
        for a in np.linspace(pi,2*pi,121):
            x,y=cos(a),sin(a)
            line([(720+x*245,888+y*245),(720+x*402,888+y*402)],'e3c58c60',2)
        for r in (195,224,441): ring(720,888,r,'c59f61',3)
        for i in range(6):
            path=[(x,716+i*36+sin(x/129+i*.35)*48) for x in range(W)]
            poly(path+[(W,H),(0,H)],['574429','c19650','28241f','997542','3e3529','151516'][i])
            line(path,'f1d089',3)
        for x,y in [(451,381),(194,268),(1034,414),(1256,276),(1133,244),(720,451)]:
            star(x,y,17,'ffde98')
        poly([(595,524),(659,570),(720,478),(781,570),(845,524),(815,642),(625,642)],'e2b762')
        line([(626,655),(814,655)],'ffdd89',7)
    if k=='paper':
        init('e9cfa1','f7eac6')
        for i in range(10):
            line([(0,i*123),(W,i*123)],'97673533')
            line([(i*163,0),(i*163,H)],'97673533')
        for x,y,r in [(191,637,166),(1333,359,102)]:
            for R in [r,r-8,r*.7]:ring(x,y,R,'906437',2)
            for j in range(96):
                a=j*pi/48
                line([(x+cos(a)*r*.82,y+sin(a)*r*.82),(x+cos(a)*r*.91,y+sin(a)*r*.91)],'84532e',2)
            for j in range(8):
                a=j*pi/4+.19
                e=complex(x,y)
                tip=complex(cos(a),sin(a))*r
                for side in [-1,1]:
                    z=[e,e+tip*(1.25 if j%2==0 else .7),e+tip*complex(.18,.13*side)]
                    poly([(v.real,v.imag) for v in z],'805531' if side==1 else 'ae8352')
        for _ in range(38):
            x,y=rnd(836,1472),rnd(545,960)
            r=rnd(29,103)
            line([(x-r,y),(x-r*.3,y-r*.34),(x,y-r*.67),(x+r*.4,y-r*.25),(x+r,y)],'845833a6',3)
            for j in range(8):line([(x+j*r*.08,y-r*.62+j*r*.065),(x+j*r*.08-11,y-r*.42+j*r*.063)],'84583379',2)
        path=curve([(302,852),(566,831),(449,472),(936,677)])
        for j in range(0,60,4):line(path[j:j+3],'ad4829',5)
        line([(930,646),(992,712)],'aa4424',9)
        line([(988,646),(934,715)],'aa4424',9)
    if k=='chalk':
        init('184339','295a4a')
        for _ in range(60):
            x,y=rnd(0,W),rnd(70,930)
            line([(x,y),(x+rhs,y-35)] if (rhs:=rnd(100,560)) else [],'ffffff04',22)
        font=ImageFont.truetype(str(OUT.parent/'fonts/kalam.ttf'),82)
        for xy,txt in [((15,302),'x²'),((192,400),'π'),((495,714),'3 + 5 = 8'),((182,778),'a² + b²'),((1208,410),'√ 9'),((814,532),'6 × 2')]:
            d.text(xy,txt,font=font,fill='#fffadfb8')
        for i in range(3):
            line([(68+i,739),(298,541+i),(425+i,719),(68,739)],'ffd772ac',3)
            ring(1232+i,735,153,'fffadf85',3)
        line([(1107,827),(1232,582),(1374,792),(1107,827)],'ffce7b',4)
        for a in range(4): line([(300-a,615),(342,590-a)],'fffadf95',3)
        for x,y in [(74,505),(471,562),(1094,340),(999,810),(1358,226)]: star(x,y,29,'f9dc9b')
    if k=='wood':
        init('edc992','ffedc3')
        for i in range(22):
            ring(720,618,160+i*9,'ad5c2e50',3)
        for i,c in enumerate(['c18a56','a86431','774124','4b2819']):
            hill(706+i*91,122,c,i*21,.23)
        for x in [57,146,1196,1290,1366]:
            pine(x,917,rnd(272,421),'63331c')
        birds(238,489,'60341e')

def grain(k):
    fine=gen.normal(0,1,(H,W))
    if k=='wood':
        t=Y+cloud(3,5,9)+cloud(5,35,1.1)+np.sin(X/54)*2
        return fine*4+np.sin(t*.63)*5+np.sin(t*.13)*4+np.sin(t*.033)*5+cloud(3,480,6)
    if k=='chalk': return fine*8+cloud(9,7,6)+cloud(15,146,2)
    if k in ['paper','ink']:
        return fine*6+cloud(12,9,4)+cloud(180,210,3)+cloud(84,570,2)
    return fine*2+cloud(22,19,1.5)

if __name__=='__main__':
    all_ids=['sky','night','forest','paper','ink','sakura','galaxy','gold','chalk','wood']
    sheet=Image.new('RGB',(1200,5*417))
    for i,k in enumerate(all_ids):
        gen=np.random.default_rng(905+i)
        rng.seed(108+i)
        terrain(k)
        texture=grain(k)
        img=pix(np.array(im)+texture[:,:,None])
        img=img.resize((1080,750),Image.Resampling.LANCZOS)
        img.save(OUT/(k+'.webp'),quality=90)
        img.resize((360,250)).save(OUT/(k+'_sm.webp'),quality=86)
        sheet.paste(img.resize((600,417)),(600*(i%2),417*(i//2)))
        if k in ['wood','chalk','paper','ink']:
            base={'wood':'f1ca98','chalk':'204d42','paper':'f7edd5','ink':'f9f8ef'}[k]
            pix(rgb(base)+texture[:900,:900,None]*.84).save(OUT/(k+'_grain.webp'),quality=87)
    sheet.resize((840,1460)).save(OUT.parents[2]/'build/scenes.jpg',quality=90)

