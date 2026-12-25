"""Split the editable pony at its joints, without changing its canvas origin."""
from io import BytesIO
from pathlib import Path
import xml.etree.ElementTree as ET
from PIL import Image
from resvg_py import svg_to_bytes

root = Path(__file__).resolve().parents[1] / "game/themes/art/journeys"
ET.register_namespace('', 'http://www.w3.org/2000/svg')
sheet = Image.new("RGBA", (1200, 960))
for i, name in enumerate(("tail","farfront","farback","body","back","front","head","bell","eyes")):
    svg = ET.parse(root / "north.svg").getroot()
    group = svg[1]
    head = group[6]
    eyes = next(child for child in head if child.get("id")=="eyes")
    head.remove(eyes)
    group[:] = [eyes if name=="eyes" else group[i]]
    png = svg_to_bytes(svg_string=ET.tostring(svg, encoding="unicode"), width=400, height=320)
    sheet.paste(Image.open(BytesIO(png)), (i%3*400, i//3*320))
sheet.save(root/"north_pony.webp", lossless=True)
