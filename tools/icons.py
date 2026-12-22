"""Build Android launcher layers and the two icon mockups using Pillow and resvg-py."""
from io import BytesIO
from pathlib import Path
from PIL import Image, ImageDraw
from resvg_py import svg_to_bytes

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'game/launcher'
OUT.mkdir(exist_ok=True)
master = (ROOT / 'game/icon.svg').read_text(encoding='utf8')
alt = (ROOT / 'artwork/sunny-window.svg').read_text(encoding='utf8')
start = master.index('<rect id="base"')
end = master.index('<g id="motif"')
foreground = master[:start] + master[end:]
background = master[:end].replace('rx="122"', '') + '</svg>'


def render(svg, size):
    data = svg_to_bytes(svg_string=svg, width=size*3, height=size*3)
    return Image.open(BytesIO(data)).convert('RGBA').resize((size,size),Image.Resampling.LANCZOS)


def layer(svg):
    plane = Image.new('RGBA',(432,432))
    plane.alpha_composite(render(svg,254),(89,89))
    return plane


render(master,192).save(OUT/'legacy.png')
front = layer(foreground)
front.save(OUT/'foreground.png')
back = render(background,432)
back.save(OUT/'background.png')
mono = layer((ROOT/'artwork/mono.svg').read_text(encoding='utf8'))
mono.save(OUT/'mono.png')
preview = Image.new('RGB',(864,544),'#ffeccc')
pen = ImageDraw.Draw(preview)
pen.rectangle((0,272,864,544),fill='#132d46')
for row in range(2):
    for i,src in enumerate([master,alt]):
        x,y = 28+i*310,34+row*272
        preview.paste(render(src,144),(x,y),render(src,144))
        for j,size in enumerate([32,48,64]):
            icon = render(src,size)
            preview.paste(icon,(x+j*62,y+156+(64-size)//2),icon)
        mask = Image.new('L',(144,144))
        ImageDraw.Draw(mask).ellipse((0,0,143,143),fill=255)
        preview.paste(render(src.replace('rx="122"',''),144),(x+157,y),mask)
    app = Image.alpha_composite(back,front).crop((84,84,348,348)).resize((155,155))
    mask = Image.new('L',app.size)
    ImageDraw.Draw(mask).rounded_rectangle((0,0,154,154),radius=77 if row else 36,fill=255)
    preview.paste(app,(677,26+row*272),mask)
    mark = mono.crop((84,84,348,348)).resize((69,69))
    preview.paste('#ffffff' if row else '#20584B',(718,190+row*272,787,259+row*272),mark)
preview.save(ROOT/'docs/stories/launcher.png')
