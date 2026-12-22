"""Bake monthly landscape, LCD and star voyage textures. Run with Pillow and numpy."""
from math import pi, tau, sin, cos
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageOps, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "game/themes/art/seasons"
OUT.mkdir(exist_ok=True)
W, H = 960, 640
y, x = np.mgrid[:H, :W].astype("f")
ivory = "fff5ce"


def rgb(code):
    return np.array(ImageColor.getrgb("#" + code), dtype="f")


def noise(scale):
    table = rng.random((int(H / scale)+1, int(W / scale)+1), dtype="f")
    return np.asarray(Image.fromarray(table).resize((W, H), Image.Resampling.BICUBIC)) - .5


def color(code, alpha=255):
    return "#" + code + f"{int(alpha):02x}"


def dot(a, b, r, c, alpha=255, ry=None):
    s = r if ry is None else ry
    pen.ellipse((a-r, b-s, a+r, b+s), color(c, alpha))


def line(points, c, width=2, alpha=255):
    pen.line(points, color(c, alpha), width, joint="curve")


def polygon(points, c, alpha=255):
    pen.polygon(points, color(c, alpha))


def box(a, b, w, h, c):
    pen.rectangle((a,b,a+w,b+h), color(c))


def spark(a, b, r, c=ivory):
    for f, opacity in [(2,20),(1,55),(.5,100)]:
        dot(a,b,r*f,c,opacity)
    polygon([(a+r*cos(i*pi/4)*(1 if i%2==0 else .23),
              b+r*sin(i*pi/4)*(1 if i%2==0 else .23)) for i in range(8)],"fffce0")


def lantern(a,b,r):
    for f in range(5):
        dot(a,b,r*(1.6+f*.4),"ff9741",26-f*5)
    line([(a,b),(a,b+r*1.85)],"ffc851",max(1,int(.13*r)))
    box(a-r*.5,b-r*1.1,r,r*2.2,"ffe39c")
    for f,c in enumerate(["ce243d","ff4a36","ff8733","ffaf43","ffe37b"]):
        dot(a,b,r*(1-f*.19),c,255,r*(1-.03*f))


def gift(a,b,r):
    box(a-r,b-r,2*r,2*r,"dc384b")
    box(a-r*1.13,b-r,r*2.26,r*.45,"ff7951")
    box(a-r*.18,b-r,r*.36,r*2,"ffcc56")
    for i in [-1,1]:
        dot(a+i*r*.32,b-r*1.2,.32*r,ivory)
        dot(a+i*r*.32,b-r*1.2,.17*r,"f29548")


def pine(a,b,s,c,snow=False):
    box(a-s*.05,b-s*.25,s*.1,s*.29,c)
    for i in range(3):
        k = (.43-.08*i)*s
        top = b-(.73+.17*i)*s
        polygon([(a,top),(a+k,top+k*1.45),(a-k,top+k*1.45)],c)
        if snow:
            polygon([(a,top),(a+.67*k,top+k),(a,top+.81*k),(a-.7*k,top+k)],"c0eaff")


def stars(n):
    for i in range(n):
        a,b = rand.randrange(W),rand.randrange(H)
        if i%49: dot(a,b,rand.choice([.5,1,1,1.4]),"ffffff",rand.randint(70,230))
        else: spark(a,b,rand.uniform(2,8))


def save(name, lcd=False):
    out = np.asarray(image).astype("f")+noise(1)[:,:,None]*7
    final = Image.fromarray(np.clip(out,0,255).astype("uint8"))
    final.save(OUT/f"{name}{month:02}.webp",quality=90)
    if lcd:
        thumb = ImageOps.autocontrast(final.convert("L").resize((180,120)),cutoff=2)
        colors = [tuple(rgb(c).astype(int)) for c in ["183e35","35604b","78a368","b6d589","e5eeaa"]]
        panel = Image.fromarray(np.asarray(colors,dtype="uint8")[np.minimum(4,np.asarray(thumb)//52)])
        panel.save(OUT/f"lcd{month:02}.webp",lossless=True)


def space(m):
    global image, pen
    hue = ["57ddff","f94b66","36fcb3","ffa4d2","b1f778","249afc","fd6429",
           "7699ff","b3aeff","de71ff","ffb532","5ee7c6","ffca60"][m-1]
    a,b = [(730,294),(310,340),(635,288),(655,299),(268,309),(719,322),(812,312),
           (547,350),(320,335),(671,284),(275,317),(655,302),(480,300)][m-1]
    r = [186,91,65,127,150,238,257,42,98,92,58,147,146][m-1]
    dx,dy = x-a,y-b
    radius = np.hypot(dx,dy)
    angle = np.arctan2(dy,dx)
    clouds = noise(170)+.6*noise(80)+.43*noise(32)+.24*noise(13)+.12*noise(4)
    cloud = np.exp(-((y-416+x*.18+clouds*179)/143)**2)*(.39+clouds*.42)
    if m==3:
        cloud += np.maximum(0,np.cos(angle*3-radius*.038+clouds*3))**2*np.exp(-radius/330)
    glow = np.exp(-(radius/(r*1.6+88))**2)
    data = rgb("090e30")+rgb(hue)*(cloud*.62+glow*.42)[:,:,None]
    data += rgb("6d52fe")*(.37*cloud+.32*np.exp(-((y-350-x*.15)/112)**2))[:,:,None]
    if m in [7,10]:
        flare = np.exp(-abs(radius-r)/(26+np.maximum(0,clouds)*72))
        data += rgb(hue)*(flare*1.75)[:,:,None]
    image = Image.fromarray(np.clip(data,0,255).astype("uint8"))
    pen = ImageDraw.Draw(image,"RGBA")
    stars(1350)

    def ring(rad, tilt, start, end, c, width, alpha):
        line([(a+rad*(cos(t)*cos(tilt)-.24*sin(t)*sin(tilt)),
               b+rad*(cos(t)*sin(tilt)+.24*sin(t)*cos(tilt)))
              for t in np.linspace(start,end,121)],c,width,alpha)

    if m in [4,10,13]:
        for j in range(24):
            ring(r*(1.32+j*.05),-.24,pi,tau,hue if j%5 else ivory,rand.randrange(1,6),175)
    if m in [1,2,3,4,5,6,7,9,10,12,13]:
        z = np.sqrt(np.clip(1-(radius/r)**2,0,1))
        lighting = (.55*z-.72*dx/r-.46*dy/r)
        if m==6: clouds = (clouds>.07)*.32+np.sin(dy*.12+clouds*9)*.12
        mask = (lighting+.4+clouds*.5+.13*np.sin(dy*.085+clouds*4)).clip(0,1.25)
        planet = rgb("16153f")+mask[:,:,None]*rgb(hue)*.87
        planet += rgb("cffbff")*((1-z)**4)[:,:,None]
        if m==7: planet = rgb("ff7515")+rgb("ffdc4f")*(clouds+.8)[:,:,None]
        if m==10: planet = rgb("09071e")+rgb("ffc8e7")*((1-z)**6)[:,:,None]
        image.paste(Image.fromarray(np.clip(planet,0,255).astype("uint8")),(0,0),Image.fromarray((radius<=r).astype("uint8")*255))
    if m in [4,10,13]:
        for j in range(23):
            ring(r*(1.32+j*.05),-.24,0,pi,hue if j%4 else ivory,3,180)
    if m==1:
        for i in range(26):
            px=rand.randrange(20,940)
            py=rand.randrange(330,575)
            d=rand.randrange(28,146)
            polygon([(px-d*.21,py),(px+d*.2,py),(px+d*.2,py-d)],"7be9ff",180)
            polygon([(px-d*.21,py),(px-d*.08,py-d*.62),(px+d*.2,py-d)],"efffff",200)
            spark(px+d*.2,py-d,5)
    if m==2:
        for i in range(30):
            lantern(rand.randrange(25,940),rand.randrange(135,502),rand.randrange(8,44))
    if m==4:
        for i in range(96):
            px,py=rand.randrange(W),rand.randrange(180,490)
            dot(px,py,rand.randrange(3,10),"ffd4ea",200,3)
    if m==5:
        # Glass garden in orbit.
        dot(a,b,175,"8fffe5",67)
        for i in range(1,5):
            pen.ellipse((a-i*44,b-175,a+i*44,b+175),outline="#c7ffdc",width=2)
        for i in range(25):
            px,py=a+rand.randrange(-126,127),b+rand.randrange(-90,38)
            line([(px,py),(a+(px-a)*.8,b+74)],"488960",5)
            for k in range(6): dot(px+cos(k)*11,py+sin(k)*11,10,rand.choice(["ffcb64","ff8db5",ivory]))
            dot(px,py,7,"ff8045")
        dot(a,b+91,177,"326467",255,32)
        dot(a,b+84,177,"cdffac",255,21)
    if m==6:
        for i in range(54):
            px,py,rad=rand.randrange(30,920),rand.randrange(140,546),rand.randrange(4,27)
            pen.ellipse((px-rad,py-rad,px+rad,py+rad),outline="#a9ffff99",width=2)
            dot(px-rad*.4,py-rad*.5,rad*.18,"ffffff",200)
    if m==7:
        for i in range(16):
            t=rand.random()*tau
            px,py=a+cos(t)*r,b+sin(t)*r
            line([(px+cos(k+t)*54,py+sin(k+t)*44) for k in np.linspace(-pi/2,pi/2,45)],"ffc156",4,177)
    if m==8:
        for i in range(28):
            px,py=rand.randrange(-60,830),rand.randrange(96,576)
            length=rand.randrange(55,327)
            for j in range(30):
                line([(px+length*j/30,py-length*j/49),(px+length*(j+1)/30,py-length*(j+1)/49)],"b8faff",1+int(length/62*(1-j/30)),240-8*j)
            spark(px,py,length/24)
    if m==9:
        dot(418,1179,796,"8585b0")
        dot(418,1165,796,"cecee9")
        for i in range(30): dot(rand.randrange(900),rand.randrange(434,630),rand.randrange(12,56),"8986ad",145,11)
        for k in range(3):
            px=480+116*k
            dot(px,396,66,"434675")
            dot(px-6,389,58,"dbfaff")
            box(px-59,374,118,32,"323a6d")
            for j in range(5): box(px-49+22*j,383,13,14,"ffcb6b")
        line([(766,410),(766,204)],"e4ecff",6)
        pen.pieslice((698,140,834,267),25,205,fill="#e6e9ee")
        spark(766,184,9)
    if m==11:
        for i in range(200):
            px=rand.randrange(W)
            py=rand.gauss(463-px*.32,51)
            rad=rand.choice([2,5,9,rand.randrange(12,45)])
            polygon([(px+cos(k)*rad,py+sin(k)*rad*rand.uniform(.72,1.2)) for k in range(7)],"ffcf65")
            polygon([(px-rad,py),(px+rad,py-rad*.34),(px+rad*.42,py+rad*.87),(px-rad*.4,py+rad*.82)],"ad5325")
    if m==12:
        pine(a,b+94,192,"166957",True)
        spark(a,b-126,23)
        for i in range(11):
            gift(rand.randrange(24,904),rand.randrange(168,501),rand.randrange(12,29))
    if m==13:
        for k in range(12):
            t=tau*k/12
            spark(a+cos(t)*218,b+sin(t)*209,15)
        for k in range(3):
            line([(a+cos(t)*103,b+sin(t)*103) for t in np.linspace(0,tau,80)],ivory,3)
            polygon([(a+cos(t)*s,b+sin(t)*s) for t,s in [(i*pi/8+k*.52,87 if i%2==0 else 27) for i in range(16)]],ivory,140)
    save("orbit")


def valley(m):
    global image, pen
    sky, horizon, dark, light = [
        "3c598e ffbca3 193667 b3dff4", "28225e fb7975 381d54 a4384b",
        "58aed2 fff1dc b75580 fda2b5", "5396e2 fffed4 368b66 a1d954",
        "15877e fff6be 125660 73bd54", "224e80 b7e4ef 245872 649dba",
        "167ede ffefd9 087583 37daca", "111740 b566a3 26204f 4a5294",
        "5e579b ffb468 572c44 b56440", "3e2867 e99057 391c46 8c4560",
        "bb4649 ffdf80 632340 da552a", "124371 70c9d4 15365c 319194",
        "151338 55d4dc 151c46 5260ad"][m-1].split()
    k = np.clip(y/436+noise(103)*.07+noise(24)*.035,0,1)
    data = rgb(sky)+(rgb(horizon)-rgb(sky))*k[:,:,None]
    if m==13:
        data += rgb("44fba9")*np.exp(-((y-210-73*np.cos(x*.009)-noise(34)*16)/75)**2)[:,:,None]
    image = Image.fromarray(np.clip(data,0,255).astype("uint8"))
    pen = ImageDraw.Draw(image,"RGBA")
    if m in (1,2,8,10,12,13): stars(499)
    sun = (254 if m in (2,5,9,10,12) else 663,252)
    for j in range(6): dot(*sun,88+j*19,"ffefa5",20-j*3)
    dot(*sun,89,ivory)
    for j in range(3):
        pts = [(i,314+j*53+sin(.011*i+j*2+m)*49+cos(.026*i+j*3)*23) for i in range(-2,970,4)]
        polygon(pts+[(W,H),(0,H)],light if j==0 else dark,120+j*60)
    if m in (1,12,13):
        for i in range(32):
            pine(rand.randrange(W),rand.randrange(382,533),rand.randrange(68,202),dark,True)
        dot(482,677,800,"d2edff",255,228)
    if m in (1,9,12):
        a=268 if m==1 else 667
        box(a-110,323,220,130,"8b4330")
        box(a+54,239,34,85,"5b2a41")
        for j in range(6):
            dot(a+67+13*j,213-j*25,14+j*3,"ffeedc",131-j*16)
        for j in range(6): line([(a-110,334+j*22),(a+110,334+j*22)],"723339",4)
        polygon([(a-151,335),(a,198),(a+151,335)],"452440")
        line([(a-148,325),(a,191),(a+148,325)],"fff3db",23)
        dot(a,267,22,"ffd663")
        box(a-27,359,54,93,"4f2635")
        for px in [a-76,a+76]:
            box(px-19,360,38,56,"ffdc78")
            line([(px,360),(px,416)],"83423a",5)
            line([(px-19,388),(px+19,388)],"83423a",4)
    if m==2:
        for b in [182,287]:
            line([(i,b+sin(i*.009)*49) for i in range(965)],dark,4)
            for i in range(34,960,114):
                py=b+sin(i*.009)*49
                line([(i,py),(i,py+40)],dark,3)
                lantern(i,py+58,30)
        for i in range(18): lantern(rand.randrange(W),rand.randrange(403,495),rand.randrange(6,21))
    if m==5:
        for j in range(6):
            a=rand.randrange(50,930)
            b=rand.randrange(285,425)
            line([(a,b),(a+75,560)],dark,12)
            for side in [-1,1]:
                polygon([(a+40,b+88),(a+side*94,b+57),(a+side*159,b-58),(a+side*42,b-13)],"32804c")
                line([(a+40,b+88),(a+side*140,b-38)],"b6ee62",5)
        for i in range(28):
            spark(rand.randrange(W),rand.randrange(240,527),rand.randrange(4,13))
    if m in (3,11):
        for side in [0,1]:
            a=49 if side==0 else 885
            sign=1-side*2
            line([(a,537),(a+sign*38,286),(a+sign*215,189),(a+sign*342,175)],"452944",47)
            for i in range(65):
                px=a+sign*rand.randrange(-125,387)
                py=rand.randint(65,218)+89*sin(px*.006+m)
                dot(px,py,rand.randrange(36,89),rand.choice([light,dark,light]))
                dot(px+12,py-26,rand.randrange(18,50),ivory,70)
        for i in range(200):
            dot(rand.randrange(W),rand.randrange(472,641),rand.randrange(13,44),rand.choice([light,dark]))
        for i in range(95):
            px,py = rand.randrange(W),rand.randrange(152,523)
            line([(px,py),(px+8,py-5)],"ffe7f0" if m==3 else ivory,5,172)
    if m==11:
        for a in [233,612]:
            box(a,236,28,285,"702330")
        box(178,205,520,40,"9b2a2e")
        box(214,274,462,20,"9b2a2e")
        polygon([(143,164),(431,183),(720,164),(684,214),(179,214)],"362133")
        for k in range(7):
            polygon([(407-21*k,350+23*k),(481+18*k,350+23*k),(503+21*k,369+23*k),(386-24*k,369+23*k)],"ffbf75")
    if m==4:
        for a in [241,518]:
            polygon([(a-54,422),(a+54,422),(a+27,268),(a-27,268)],ivory)
            polygon([(a-48,277),(a,216),(a+48,277)],"c94e35")
            for i in range(4):
                t=i*pi/2+a
                line([(a,280),(a+cos(t)*98,280+sin(t)*98)],"903649",15)
            dot(a,280,15,"ffa441")
        for i in range(520):
            px,py=rand.randrange(W),rand.randrange(416,627)
            dot(px,py,rand.randrange(5,14),rand.choice([ivory,"ffac35","ff7378","eb82a9"]))
    if m in (6,7,8):
        box(0,392,W,250,light)
        for i in range(450):
            px,py=rand.randrange(W),rand.randrange(392,640)
            line([(px,py),(px+rand.randrange(4,79),py)],ivory,2,100)
    if m==6:
        for i in range(375):
            px,py=rand.randrange(W),rand.randrange(H)
            line([(px,py),(px-9,py+22)],ivory,2,128)
        for a,b,r in [(614,334,116),(368,378,78)]:
            line([(a,b),(a,b+118),(a-14,b+137),(a-30,b+116)],dark,9)
            pen.pieslice((a-r,b-r,a+r,b+r),180,360,fill="#ffbd37")
            pen.pieslice((a-r*.5,b-r,a+r*.5,b+r),180,360,fill="#ff7437")
    if m==7:
        dot(235,476,192,"ffdd83",255,39)
        line([(201,457),(207,339),(261,233)],"94552f",29)
        for i in range(7):
            t=4*i
            polygon([(260,233),(260+87*cos(t),160+61*sin(t)),(260+159*cos(t),227+111*sin(t))],"15965d")
        polygon([(595,433),(739,433),(691,465),(618,465)],dark)
        polygon([(656,301),(656,424),(577,424)],"ffffff")
        polygon([(664,278),(664,424),(733,424)],"ff7549")
    if m==8:
        for a,b,r,c in [(202,278,134,"ffe17e"),(481,172,90,"ff9ca6"),(717,293,145,"82faff")]:
            for i in range(42):
                t=tau*i/42
                for j in range(6):
                    k=r*(.37+.118*j)
                    dot(a+k*cos(t),b+k*sin(t)+j*j,4,c,255-18*j)
            spark(a,b,14)
    if m==9:
        for i in range(9):
            box(70+i*51,368-i*13,46,168,rand.choice(["e68136","aa3e35","52948b","9a4d56"]))
            box(70+i*51,397-i*13,46,8,ivory)
            box(70+i*51,471,46,5,ivory)
    if m==10:
        for i in range(6):
            a=rand.randrange(W)
            box(a,307,95,116,dark)
            polygon([(a-24,324),(a+16,218),(a+119,324)],dark)
            box(a+16,348,25,36,"ffda60")
        for a,b,r in [(207,406,61),(701,399,107),(486,441,54)]:
            line([(a,b),(a+9,b-r-27)],"529366",17)
            for j in range(-2,3): dot(a+j*r*.36,b,r*.64,"ff8d19" if j%2==0 else "dd531f",255,r)
            for j in [-1,1]: polygon([(a+j*r*.26,b),(a+j*r*.8,b),(a+j*r*.49,b-r*.5)],dark)
            pen.pieslice((a-r*.56,b-r*.21,a+r*.56,b+r*.58),0,180,fill=color(dark))
    if m==12:
        pine(359,483,345,"12624e",True)
        for i in range(20):
            t=rand.randrange(35,288)
            spark(359+t*rand.uniform(-.39,.39),145+t,rand.randrange(4,13))
        spark(359,110,24)
        for i in range(6): gift(145+77*i,456,rand.randrange(19,43))
    if m==13:
        for i in range(7):
            a=261+76*i
            roof=280-94*(i%2)-54*(i==3)
            box(a-34,roof,68,452-roof,"5463ae")
            polygon([(a-56,roof),(a,roof-102),(a+56,roof)],"283572")
            for k in range(3): box(a-9,roof+16+35*k,18,22,ivory)
            spark(a,roof-107,12)
    save("land",True)


if __name__ == "__main__":
    cat = Image.open(OUT.parent / "catnap.webp")
    mask = Image.new("L",cat.size)
    contour = [(0,300),(142,300),(160,280),(27,291),(21,256),(42,250),(18,225),(45,204),
               (97,192),(154,200),(165,233),(179,242),(191,188),(201,186),(213,121),
               (201,85),(206,37),(253,49),(276,69),(328,61),(363,74),(417,54),(420,80),
               (473,74),(536,86),(579,116),(600,160),(636,184),(650,221),(643,252),
               (611,280),(595,282),(608,312),(631,315),(635,361),(720,363),(720,400),(0,400)]
    ImageDraw.Draw(mask).polygon([(2*a,2*b) for a,b in contour],255)
    mask = Image.fromarray(np.maximum(np.asarray(mask),np.linspace(-1500,560,800).clip(0,255).astype("uint8")[:,None]))
    cat.putalpha(mask.filter(ImageFilter.GaussianBlur(5)))
    cat.save(OUT/"nap.webp",quality=94)
    for month in range(1,14):
        rand = Random(month)
        rng = np.random.default_rng(month)
        space(month)
        valley(month)
