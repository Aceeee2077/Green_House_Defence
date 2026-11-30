"""Create the original floor atlas for each Godot TileMapLayer."""
from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

WIDTH, HEIGHT = 119, 101
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "terrain" / "tiles"
PALETTES = {
    "court": ((74, 103, 59), (103, 106, 72), (152, 169, 95), (40, 75, 53)),
    "wood": ((67, 66, 88), (103, 88, 103), (137, 124, 160), (44, 43, 65)),
    "yard": ((110, 99, 82), (126, 108, 87), (179, 148, 111), (65, 62, 57)),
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

def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for world_index, (world, palette) in enumerate(PALETTES.items()):
        atlas = Image.new("RGB", (WIDTH * 4, HEIGHT * 3))
        for style in range(3):
            for variant in range(4):
                key = 7723 + world_index * 919 + style * 121 + variant * 7
                atlas.paste(finish_tile(Random(key),palette,style,variant,world), (variant*WIDTH,style*HEIGHT))
        atlas.save(OUTPUT / f"{world}.png", optimize=True)

if __name__ == "__main__":
    main()
