"""Small, dirty textures on purpose. All of them repeat without a seam.

    blender --background --python tools/models/textures.py
"""
import os
import struct
import zlib

import numpy as np
from PIL import Image

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "art", "textures"))
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)
N = 128
Y, X = np.mgrid[0:N, 0:N]

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://art/textures/%s.png"

[params]

compress/mode=0
mipmaps/generate=true
detect_3d/compress_to=0
"""


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47
GREYS = ["metal", "plate", "cloth", "rubber", "wood", "plain"]


def eight(name, picture):
    """32 dots wide and seven colours, with the dots of old consoles between them.

    Scenery loses most of its colour, so that the neon and the people keep theirs.
    """
    wide = picture.shape[0] // 32
    small = picture[..., :3].reshape(32, wide, 32, wide, 3).mean(axis=(1, 3))
    small = small.mean(axis=(0, 1)) + (small - small.mean(axis=(0, 1))) * (2.3 if name in GREYS else 1.2)
    if name not in GREYS and name != "moss":
        grey = small.mean(axis=2, keepdims=True)
        small = (grey + (small - grey) * 0.42) * [0.60, 0.58, 0.70]
    small = np.clip(small + np.tile(BAYER, (8, 8))[..., None] * 15, 0, 255).astype(np.uint8)
    out = np.array(Image.fromarray(small).quantize(7, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    if picture.shape[2] == 4:
        solid = picture[..., 3].reshape(32, wide, 32, wide).mean(axis=(1, 3)) > 110
        out = np.dstack([out * solid[..., None], solid * 255])
    return out


def neon_sheet(name, line, fill, size=48, dot=2):
    """A sheet of dark glass in a neon tube, with two corners cut off."""
    n = size // dot
    y, x = np.mgrid[0:n, 0:n]
    cut = np.minimum(x + (n - 1 - y), (n - 1 - x) + y)
    edge = np.minimum(np.minimum(np.minimum(x, y), np.minimum(n - 1 - x, n - 1 - y)), cut - 5)
    out = np.zeros((n, n, 4))
    out[edge >= 0] = [*rgb(fill), 236]
    out[(edge >= 1) & (y % 2 == 0)] += [5, 5, 9, 0]
    out[edge == 1] = [*(rgb(line) * 0.35), 255]
    out[edge == 0] = [*rgb(line), 255]
    png(name, np.kron(out, np.ones((dot, dot, 1))))


def png(name, picture):
    picture = np.clip(picture if name.startswith("ui_") else eight(name, np.clip(picture, 0, 255)), 0, 255).astype(np.uint8)
    high, wide, deep = picture.shape
    raw = b"".join(b"\0" + picture[y].tobytes() for y in range(high))
    chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    with open(os.path.join(OUT, name + ".png"), "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", wide, high, 8, 6 if deep == 4 else 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    path = os.path.join(OUT, name + ".png.import")
    if not os.path.exists(path):
        with open(path, "w", newline="\n") as file:
            file.write(IMPORT % name)


def cloud(cells_x, cells_y=None, octaves=4, size=N):
    """Soft noise from 0 to 1 that repeats at the edges."""
    cells_y = cells_y or cells_x
    total, weight, most = np.zeros((size, size)), 1.0, 0.0
    yy, xx = np.mgrid[0:size, 0:size] / size
    for o in range(octaves):
        cx, cy = min(cells_x * 2 ** o, size), min(cells_y * 2 ** o, size)
        grid = rng.random((cy, cx))
        fx, fy = xx * cx, yy * cy
        x0, y0 = fx.astype(int), fy.astype(int)
        tx, ty = fx - x0, fy - y0
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        x1, y1 = (x0 + 1) % cx, (y0 + 1) % cy
        x0, y0 = x0 % cx, y0 % cy
        total += weight * ((grid[y0, x0] * (1 - tx) + grid[y0, x1] * tx) * (1 - ty) + (grid[y1, x0] * (1 - tx) + grid[y1, x1] * tx) * ty)
        most += weight
        weight *= 0.55
    total /= most
    return (total - total.min()) / (total.max() - total.min())


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(value, *colours):
    """Turns 0..1 into a gradient through the colours."""
    stops = np.array([rgb(c) for c in colours])
    place = np.clip(value, 0, 1) * (len(stops) - 1)
    low = np.minimum(place.astype(int), len(stops) - 2)
    part = (place - low)[..., None]
    return stops[low] * (1 - part) + stops[low + 1] * part


def rough(picture, strength=16, colours=20):
    """Speckle, then too few colours: the badly saved photo look."""
    noisy = picture + rng.normal(0, strength, picture.shape[:2])[..., None] + rng.normal(0, strength * 0.35, picture.shape)
    return np.round(noisy / (255 / colours)) * (255 / colours)


def mask(picture, where, colour, amount=1.0):
    where = (where * amount)[..., None] if where.dtype != bool else (where.astype(float) * amount)[..., None]
    return picture * (1 - where) + rgb(colour) * where


def lines(every_x=0, every_y=0, thick=2):
    hit = np.zeros((N, N), bool)
    if every_x:
        hit |= X % every_x < thick
    if every_y:
        hit |= Y % every_y < thick
    return hit


# --- Floors.
def octagons(name, tile_a, tile_b, gem, joint):
    s = 32
    cx, cy = (X % s) - s / 2 + 0.5, (Y % s) - s / 2 + 0.5
    diamond = np.abs(np.abs(cx) - s / 2) + np.abs(np.abs(cy) - s / 2) < 9
    edge = (np.abs(np.abs(cx) - s / 2) < 1) | (np.abs(np.abs(cy) - s / 2) < 1) | (np.abs(np.abs(np.abs(cx) - s / 2) + np.abs(np.abs(cy) - s / 2) - 9.5) < 1)
    which = rng.random((4, 4))[Y // s, X // s]
    base = ramp(np.clip(which * 0.8 + cloud(6) * 0.5 - 0.15, 0, 1), tile_a, tile_b)
    base = mask(base, edge, joint, 0.8)
    png(name, rough(mask(base, diamond & ~edge, gem), 13))


octagons("floor_octagon", "f4f0ff", "a98fd6", "1d1a72", "5a4f96")
octagons("floor_octagon_hot", "ffe9b8", "e2803c", "7a0f2e", "7d4a3a")
check = ((X // 32 + Y // 32) % 2).astype(bool)
veins = np.abs(cloud(3, octaves=5) - 0.5) < 0.025
floor = np.where(check[..., None], ramp(cloud(5), "0d3b3c", "1e6b63"), ramp(cloud(5), "d9e6cf", "9fc2a4"))
png("floor_marble", rough(mask(mask(floor, veins, "f3ffe6", 0.6), lines(32, 32, 1), "0a1f20"), 11))
wet = ramp(cloud(4, octaves=5), "26304a", "4d5f86", "7f8fb5")
png("floor_street", rough(mask(wet, lines(64, 64, 2), "161c30"), 15))
grate = ramp(cloud(6), "6a7486", "9aa6b4")
hole = ((X % 16 > 4) & (Y % 16 > 4))
png("floor_grate", rough(mask(grate, hole, "10141f"), 12))
swirl = np.sin((X + 14 * np.sin(Y * (2 * np.pi) / 64)) * (2 * np.pi) / 32) * np.sin((Y + 14 * np.sin(X * (2 * np.pi) / 64)) * (2 * np.pi) / 32)
png("floor_carpet", rough(mask(ramp(swirl * 0.5 + 0.5, "5a0b22", "a3172f", "e0a52c"), np.abs(swirl) < 0.08, "1d1a52"), 15))
plank = ramp(cloud(3, 24) * 0.7 + rng.random((8,))[Y // 16] * 0.3, "3b2114", "8a4f26", "c2803f")
png("floor_wood", rough(mask(plank, lines(0, 16, 1), "20100a"), 10))
png("sand", rough(ramp(cloud(4, 10) * 0.8 + 0.1 * np.sin(Y * (2 * np.pi) / 16 + 3 * np.sin(X * (2 * np.pi) / 128)) + 0.1, "7c6a4e", "c4ab78", "efdfa8"), 13))
png("rock", rough(ramp(cloud(5, octaves=6), "1c2838", "4b5a6e", "8c97a0"), 16))
png("moss", rough(ramp(cloud(9, octaves=5), "12340f", "2f7a1e", "a2d13c"), 22))

# --- Walls: stretched, streaky photographs with panel joints.
streak = cloud(2, 24, 4)
glow = 1 - Y / N
panel = ramp(np.clip(glow * 0.75 + streak * 0.35 - 0.1, 0, 1), "b06ec9", "e9b7d8", "fff3e2")
png("wall_lilac", rough(mask(panel, lines(64, 64, 1), "4d2f6b"), 8))
panel = ramp(np.clip(glow * 0.7 + streak * 0.4 - 0.1, 0, 1), "5d2310", "d5722b", "ffcf8a")
png("wall_orange", rough(mask(panel, lines(64, 64, 1), "3a140a"), 8))
panel = ramp(cloud(4, 5, 6), "0c2b2f", "1f5a58", "4f8d80")
png("wall_marble", rough(panel, 14))
brick_x = X + (Y // 16 % 2) * 16
brick = ramp(cloud(8) * 0.5 + rng.random((8, 9))[Y // 16, brick_x // 32 % 4] * 0.5, "45123f", "8f2a66", "d8588d")
png("wall_brick", rough(mask(brick, (Y % 16 < 2) | (brick_x % 32 < 2), "210a24"), 13))
tile = ramp(cloud(5) * 0.6 + rng.random((8, 8))[Y // 16, X // 16] * 0.4, "4f8f1d", "a9d92e", "eaff9a")
png("wall_lime", rough(mask(tile, lines(16, 16, 1), "254a12"), 10))
scale_x = (X + (Y // 16 % 2) * 8) % 16 - 7.5
scale = np.hypot(scale_x, (Y % 16) * 0.95) / 16
png("wall_scales", rough(ramp(np.clip(1.1 - scale, 0, 1) * 0.8 + cloud(3) * 0.25, "0e1c4c", "2a5fb0", "7be0d8"), 10))
flesh = ramp(cloud(4, octaves=5), "6e1420", "c24c4a", "f0a58c")
png("wall_flesh", rough(mask(flesh, np.abs(cloud(3, octaves=4) - 0.5) < 0.03, "3d1548", 0.8), 9))
shutter = ramp((Y % 16) / 16 * 0.7 + cloud(3, 12) * 0.3, "39435a", "8794a8", "d7dde2")
png("wall_shutter", rough(mask(shutter, lines(0, 16, 2), "1b2132"), 11))
png("wall_concrete", rough(mask(ramp(cloud(4, 6, 5), "4a4560", "7f7a92", "b9b2bd"), lines(64, 64, 1), "2f2b40"), 12))
png("ceiling", rough(mask(ramp(cloud(4), "3a3558", "6c6592"), lines(64, 64, 3), "e6d9ff"), 9))
stripes = np.where((X // 16 % 2)[..., None].astype(bool), rgb("f3ead2"), rgb("c81e3a"))
png("awning", rough(stripes * (0.75 + 0.3 * cloud(4))[..., None], 12))
png("awning_lime", rough(np.where((X // 16 % 2)[..., None].astype(bool), rgb("263a8f"), rgb("b7e332")) * (0.75 + 0.3 * cloud(4))[..., None], 12))

# --- Grey ones, which take their colour from the model.
grey = lambda value: np.repeat((np.clip(value, 0, 1) * 255)[..., None], 3, axis=2)
scratch = np.zeros((N, N))
for i in range(26):
    x, y, long, slope = rng.integers(0, N), rng.integers(0, N), rng.integers(8, 40), rng.uniform(-0.6, 0.6)
    for k in range(long):
        scratch[int(y + k * slope) % N, (x + k) % N] = 0.35
png("metal", rough(grey(0.62 + 0.36 * cloud(4, 14, 5) + scratch), 12, 24))
png("plate", rough(grey(0.74 + 0.28 * cloud(5, octaves=5) - (cloud(7) > 0.78) * 0.22 + scratch * 0.5), 9, 24))
weave = ((X + Y) % 4 < 2) * 0.10
png("cloth", rough(grey(0.60 + 0.38 * cloud(5, 7, 4) + weave), 12, 24))
png("rubber", rough(grey(0.66 + 0.30 * cloud(7, octaves=4)), 9, 24))
png("wood", rough(grey(0.55 + 0.45 * cloud(3, 26, 4)), 9, 24))
png("plain", rough(grey(0.76 + 0.24 * cloud(6, octaves=5) - (cloud(9) > 0.82) * 0.12), 8, 24))

# --- Menus.
neon_sheet("ui_panel", "ff2896", "080a16", 64, 2)
neon_sheet("ui_button", "2c3a66", "0c1024")
neon_sheet("ui_button_hot", "28e6ff", "10264a")
neon_sheet("ui_button_off", "1c2036", "090b16")
print("TEXTURES", len([f for f in os.listdir(OUT) if f.endswith(".png")]))
