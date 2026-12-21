"""Assemble actual Godot captures produced by tests/render_themes.gd."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
ids = "sky night forest paper ink sakura galaxy gold chalk wood".split()
titles = "Clear_Sky Midnight Forest Parchment Ink_Wash Sakura Galaxy Royal_Gold Chalkboard Woodcraft".split()
font = ImageFont.truetype(str(root/"game/themes/fonts/outfit.ttf"), 24)
for variant, name in [("cover", "themes-preview"), ("grid", "theme-boards")]:
    height = 640 if variant == "cover" else 360
    canvas = Image.new("RGB", (1920, 2*(height+72)+24), "#192131")
    draw = ImageDraw.Draw(canvas)
    for i, key in enumerate(ids):
        img = Image.open(root/"build"/f"{variant}-{key}.png")
        if variant == "grid":
            img = img.crop((0,157,720,877))
        x, y = 24+i%5*378, 24+i//5*(height+72)
        canvas.paste(img.resize((360,height),Image.Resampling.LANCZOS),(x,y))
        draw.text((x+180,y+height+27), titles[i].replace("_"," "), "#f1f4fd", font=font, anchor="mm")
    canvas.save(root/"docs"/f"{name}.jpg",quality=92,subsampling=0)
