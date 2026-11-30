"""Create the original floor atlas for each Godot TileMapLayer."""
from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFilter

WIDTH, HEIGHT = 119, 101
ASSETS = Path(__file__).resolve().parents[1] / "assets" / "terrain"
OUTPUT = ASSETS / "tiles"
PALETTES = {
    "court": ((74, 103, 59), (103, 106, 72), (152, 169, 95), (40, 75, 53)),
    "wood": ((67, 66, 88), (103, 88, 103), (137, 124, 160), (44, 43, 65)),
    "yard": ((110, 99, 82), (126, 108, 87), (179, 148, 111), (65, 62, 57)),
    "rime": ((86, 112, 134), (106, 118, 146), (205, 234, 240), (50, 68, 86)),
}

def blend(a, b, factor):
    return tuple(x + (y - x) * factor for x, y in zip(a, b))

def smooth(low, high, value):
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)

def noise_field(rng, grain):
    sample = Image.new("L", (grain, grain))
    sample.putdata([rng.randrange(36, 221) for _ in range(grain * grain)])
    return sample.resize((WIDTH, HEIGHT), Image.Resampling.BICUBIC).tobytes()

def finish_tile(rng, colors, style, variant, world):
    margin, soil, rim, shadow = colors
    large = noise_field(rng, 7)
    fine = noise_field(rng, 31)
    ground = Image.new("RGB", (WIDTH, HEIGHT))
    pixels = []
    for y in range(HEIGHT):
        for x in range(WIDTH):
            i = y * WIDTH + x
            wave = sin(2 * pi * x / (WIDTH - 1)) + 0.52 * cos(6 * pi * x / (WIDTH - 1))
            if style == 0:
                base = blend(margin, shadow, 0.09 + y * 0.001)
            else:
                top = 7.0 + wave * 2.8
                edge = smooth(top + 1, top + 10, y) * (1 - smooth(86 - wave * 2, 99 - wave * 2, y))
                ridgetone = blend(margin, rim, 0.20 + 0.21 * (1 - smooth(0, 15, y)))
                base = blend(ridgetone, soil if style == 1 else blend(soil, margin, 0.23), edge)
                base = blend(base, shadow, 0.22 * (1 - smooth(top + 8, top + 26, y)) * smooth(top - 2, top + 7, y))
            grain = (large[i] - 128) * .15 + (fine[i] - 128) * .08 + rng.uniform(-3.8, 3.8)
            # Fade the low-frequency patch at seams while keeping pixel-scale grain.
            patch = smooth(0, 17, x) * (1 - smooth(WIDTH - 18, WIDTH - 1, x))
            grade = grain * (.35 + .65 * patch) + (variant - 1.5) * 1.9 * patch
            pixels.append(tuple(round(max(0, min(255, v + grade))) for v in base))
    ground.putdata(pixels)
    marks = Image.new("RGBA", ground.size)
    draw = ImageDraw.Draw(marks)
    for _ in range(138 if style == 0 else 103):
        x, y = rng.randrange(2, WIDTH-3), rng.randrange(2, HEIGHT-3)
        is_edge = style == 0 or y < 17 or y > 85
        if is_edge and world != "yard" and rng.random() < .42:
            stem = rng.randrange(2, 7)
            draw.line((x, y, x-2, y-stem), fill=(*shadow, 118), width=1)
            draw.line((x, y-1, x+2, y-stem-1), fill=(*rim, 131), width=1)
        else:
            w = rng.choice((0, 1, 2, 3))
            tint = shadow if rng.random() < .60 else rim
            draw.ellipse((x, y, x+w, y+max(1, w // 2)), fill=(*tint, rng.randrange(32, 106)))
    for _ in range(8):
        x, y = rng.randrange(8, WIDTH-12), rng.randrange(20, 84)
        length = rng.randrange(4, 13)
        draw.line([(x, y), (x+length, y-1), (x+length+2, y-2)], fill=(*shadow, rng.randrange(38, 87)), width=1)
    if world == "yard" and style != 0:
        # Weathered rails sit along the lane shoulders rather than the editable cells.
        for y in (8, 91):
            draw.line([(0, y+2), (WIDTH, y+2)], fill=(*shadow, 159), width=3)
            draw.line([(0, y), (WIDTH, y)], fill=(*rim, 100), width=1)
            for x in (13, 48, 86, 113):
                draw.line([(x, y-4), (x-2, y+6)], fill=(*shadow, 126), width=3)
    return Image.alpha_composite(ground.convert("RGBA"), marks).convert("RGB")

def panorama():
    """Paint the procedural Frostmirror panorama (1600x900, original artwork)."""
    width, height = 1600, 900
    rng = Random(20261130)
    image = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(image)
    stops = ((18, 28, 52), (44, 80, 102), (176, 202, 201), (68, 88, 106))
    for y in range(height):
        t = y / (height - 1)
        if t < 0.42:
            base = blend(stops[0], stops[1], smooth(0, 0.42, t))
        elif t < 0.64:
            base = blend(stops[1], stops[2], smooth(0.42, 0.64, t))
        else:
            base = blend(stops[2], stops[3], smooth(0.64, 1, t))
        draw.line([(0, y), (width, y)], fill=tuple(round(v) for v in base))

    aura = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    aura_draw = ImageDraw.Draw(aura)
    ribbons = ((126, (118, 232, 192)), (196, (128, 198, 255)), (78, (196, 255, 224)))
    for index, (base_y, hue) in enumerate(ribbons):
        points = []
        for x in range(-120, width + 140, 20):
            wave = sin(x / 213 + index * 1.3) * 46 + sin(x / 77 + index) * 14
            points.append((x, base_y + wave))
        for thickness, alpha in ((76, 22), (34, 30), (13, 46)):
            aura_draw.line(points, fill=(*hue, alpha), width=thickness, joint="curve")
    aura = aura.filter(ImageFilter.GaussianBlur(22))
    image = Image.alpha_composite(image.convert("RGBA"), aura)
    draw = ImageDraw.Draw(image)

    for _ in range(170):
        x, y = rng.randrange(0, width), rng.randrange(0, 235)
        alpha = rng.randrange(26, 118)
        draw.ellipse((x, y, x + 1, y + 1), fill=(233, 246, 255, alpha))

    # Frosted glasshouse arches framed to the left and right of the quiet centre.
    frame = (34, 52, 68, 132)
    snow = (222, 242, 248, 196)
    for cluster, direction in ((range(0, 4), 1), (range(4, 7), -1)):
        for index in cluster:
            side = 1 if index < 4 else -1
            span = 190
            x = 60 + index * 138 if side > 0 else width - 60 - (index - 4) * 176
            top = 128 + (index % 3) * 26
            width_arch = span - index % 2 * 28
            draw.rounded_rectangle((x, top + 52, x + width_arch, 322), radius=16, fill=(*frame[:3], 92))
            for offset in range(26, width_arch - 12, 34):
                draw.line([(x + offset, top + 58), (x + offset, 318)], fill=(28, 44, 60, 108), width=2)
            draw.arc((x - 6, top - 4, x + width_arch + 6, top + 122), 180, 360, fill=(*frame[:3], 148), width=7)
            draw.arc((x - 10, top - 10, x + width_arch + 10, top + 130), 186, 244, fill=snow, width=4)
            draw.arc((x - 10, top - 10, x + width_arch + 10, top + 130), 296, 354, fill=snow, width=3)

    # Snow caps on the distant roofline.
    draw.polygon([(0, 300), (120, 250), (250, 296), (390, 236), (520, 300), (0, 330)], fill=(214, 235, 241, 150))
    draw.polygon([(width, 300), (width - 120, 250), (width - 250, 296), (width - 390, 236), (width - 520, 300), (width, 330)],
                 fill=(214, 235, 241, 150))

    # The muted central clearing that the engine covers with playable tiles.
    draw.rounded_rectangle((231, 259, 1335, 796), radius=27, fill=(16, 38, 48, 118))
    draw.rounded_rectangle((238, 266, 1328, 789), radius=23, fill=(126, 148, 160, 214),
                           outline=(206, 232, 238, 168), width=2)
    for _ in range(260):
        x, y = rng.randrange(252, 1314), rng.randrange(280, 776)
        tone = rng.choice(((110, 132, 146), (144, 162, 172), (186, 210, 218)))
        draw.ellipse((x, y, x + rng.randrange(1, 4), y + 1), fill=(*tone, rng.randrange(20, 58)))
    for _ in range(9):
        x, y = rng.randrange(280, 1280), rng.randrange(320, 728)
        draw.line([(x, y), (x + rng.randrange(16, 56), y - 2)], fill=(74, 98, 112, 40), width=1)

    # Icicles and snow drifts in the left and right gutters.
    for _ in range(26):
        side = rng.choice((0, 1))
        x = rng.randrange(8, 230) if side == 0 else rng.randrange(1370, 1592)
        y = rng.randrange(140, 300)
        length = rng.randrange(16, 52)
        draw.polygon([(x - 6, y), (x + 6, y), (x, y + length)], fill=(206, 236, 246, 176))
    draw.ellipse((-140, 690, 330, 1010), fill=(216, 236, 242, 206))
    draw.ellipse((1270, 690, 1740, 1010), fill=(216, 236, 242, 206))
    draw.ellipse((-100, 790, 470, 1060), fill=(236, 248, 252, 220))
    draw.ellipse((1130, 790, 1700, 1060), fill=(236, 248, 252, 220))

    # Frost crystal clusters and pipe rails live only in the side gutters.
    for _ in range(22):
        side = rng.choice((0, 1))
        x = rng.randrange(30, 215) if side == 0 else rng.randrange(1385, 1570)
        y = rng.randrange(390, 780)
        tall = rng.randrange(26, 74)
        lean = rng.randrange(-9, 10)
        draw.polygon([(x - 9, y), (x + 9, y), (x + lean, y - tall)], fill=(158, 224, 234, 150))
        draw.line([(x - 2, y), (x + lean, y - tall)], fill=(226, 250, 252, 160), width=2)
    for side_x in (208, 1392):
        draw.line([(side_x, 348), (side_x, 760)], fill=(58, 84, 96, 190), width=10)
        draw.line([(side_x - 2, 348), (side_x - 2, 760)], fill=(170, 202, 210, 150), width=2)

    # Vignette.
    shade = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    shade_draw = ImageDraw.Draw(shade)
    for i in range(60):
        alpha = round(3.4 * (60 - i) / 60)
        shade_draw.rectangle((i * 4, 0, width - i * 4, height), outline=(4, 12, 22, alpha), width=4)
    image = Image.alpha_composite(image, shade)
    image.convert("RGB").save(ASSETS / "rime.png", optimize=True)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for world_index, (world, palette) in enumerate(PALETTES.items()):
        atlas = Image.new("RGB", (WIDTH * 4, HEIGHT * 3))
        for style in range(3):
            for variant in range(4):
                key = 7723 + world_index * 919 + style * 121 + variant * 7
                atlas.paste(finish_tile(Random(key),palette,style,variant,world), (variant*WIDTH,style*HEIGHT))
        atlas.save(OUTPUT / f"{world}.png", optimize=True)
    panorama()

if __name__ == "__main__":
    main()
