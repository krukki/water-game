"""Paints what game/tests/sketch.gd wrote down: python tools/sketch.py <folder>. Needs Pillow."""
import json
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = str(pathlib.Path(__file__).parent.parent / "game/art/pixel.ttf")


def paint(file):
    page = json.loads(file.read_text(encoding="utf8"))
    size = tuple(int(n) for n in page["size"])
    image = Image.new("RGBA", size, (24, 40, 58, 255))
    for order in page["orders"]:
        sheet = Image.new("RGBA", size)
        pen = ImageDraw.Draw(sheet)
        colour = tuple(int(max(0, min(1, c)) * 255) for c in order["c"])
        if order["what"] == "shape":
            pen.polygon([tuple(p) for p in order["at"]], fill=colour)
        elif order["what"] == "line":
            pen.line([tuple(p) for p in order["at"]], fill=colour, width=max(1, round(order["wide"])))
        else:
            font = ImageFont.truetype(FONT, order["tall"])
            pen.text(tuple(order["at"]), order["words"], font=font, fill=colour, anchor="ls", stroke_width=order["wide"] // 2, stroke_fill=colour)
        image.alpha_composite(sheet)
    image.save(file.with_suffix(".png"))


for each in sorted(pathlib.Path(sys.argv[1]).glob("*.json")):
    paint(each)
    each.unlink()
