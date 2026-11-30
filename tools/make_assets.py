"""Build original vector game assets and synthesized soundtrack using the standard library."""
import json
import math
import random
import wave
from array import array
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"

def data(name):
    return json.loads((ROOT / "data" / f"{name}.json").read_text(encoding="utf8"))

def save_svg(name, width, height, content, defs=""):
    path = ASSETS / f"{name}.svg"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}"><defs>{defs}</defs>{content}</svg>', encoding="utf8")

def path(d, color, edge="#183d3c", size=3):
    return f'<path d="{d}" fill="{color}" stroke="{edge}" stroke-width="{size}" stroke-linejoin="round" stroke-linecap="round"/>'

def ellipse(x, y, rx, ry, color, edge="none", size=2):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{edge}" stroke-width="{size}"/>'

def gradient(name, a, b):
    return f'<linearGradient id="{name}" x2=".24" y2="1"><stop stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'

def rotated(mark, angle, x, y):
    return f'<g transform="rotate({angle} {x} {y})">{mark}</g>'

def eyes(x, y, spacing=17):
    return (ellipse(x-5,y+5,6,2,"#e8a782") + ellipse(x+spacing+5,y+5,6,2,"#e8a782")
            + ellipse(x,y,3.1,5.2,"#143735") + ellipse(x+spacing,y-1,3.2,5.4,"#143735")
            + ellipse(x+1,y-2,1.1,1.4,"#fff7c9") + ellipse(x+spacing+1,y-3,1.1,1.4,"#fff7c9")
            + path(f"M{x+6} {y+7}q4 3 8 -1","none","#254646",1.7))

PLANT_SHAPES = {
    "reed": ("M29 65Q25 48 42 27q12-16 32-16-4 17 9 26 18 10 21 29-29 16-75-1Z", "M47 49q30-4 42 8-19 26-50 13Z", "bell"),
    "glow": ("M32 61Q26 39 49 30q6-17 17-23 10 18 21 23 19 19 11 42-38 23-66-11Z", "M44 46q18-16 41 3l-1 19q-27 19-44-1Z", "lantern"),
    "bark": ("M23 85l-5-27 12-20 12 1 5-19 20-9 15 14 13 1 14 32-4 29-20 13-44-2Z", "M36 52l15-10 41 6 8 17-18 15-40-4Z", "bark"),
    "bud": ("M23 84l-6-21 14 2-4-25 17 12 12-22 15 18 14-16 3 23 20-9-5 29-15 15-45 6Z", "M37 61q26-16 57 1l-8 16-40 4Z", "bud"),
    "twin": ("M24 76q-11-29 6-39 11-19 4-25 30 1 33 27 16-24 35-22l-9 24q22 10 11 34-24 20-80 1Z", "M35 61q32-20 58 0-19 21-55 14Z", "twin"),
    "frost": ("M24 67l-8-15 23-6-3-24 21 9 12-24 15 26 24-4-10 23 14 14-22 18-46 3Z", "M39 61l15-17 27-2 14 14-10 22-35 1Z", "crystal"),
    "blast": ("M25 71q-3-25 20-39l7-13 9 7 10-13 14 14-1 7q24 16 19 43-30 22-72 10Z", "M37 52q27-18 53-5l4 22-22 15-28-11Z", "blast"),
    "ember": ("M30 82Q11 64 35 39q-1 20 13 9 8-11 7-36 24 10 25 30l13-15q25 24 10 52l-26 18-33-6Z", "M44 57q14 6 24-15 3 16 19 20l-7 18-29 1Z", "fire"),
    "spike": ("M17 67l22-5-8-18 19 6 5-25 12 13 19-20 0 23 24-3-10 18 16 4-22 24-52 6Z", "M42 58l33-20 17 14-8 26-37 5Z", "dart"),
    "rapid": ("M25 76q-11-27 7-37l17-5 2-14 28-5 20 15 10 42-17 20-45 3Z", "M33 62l12-20 44-7 13 16-8 20-43 11Z", "rapid"),
    "fang": ("M21 74q-8-17 1-36 21-11 30-3l4-17 18 14 15-17 7 20 18 5-8 15-17 11 15 7-15 18-48 3Z", "M34 43q32-15 68 1l-20 18 13 11-24 11-36-12Z", "fang"),
    "mist": ("M12 57q6-20 20-24 5-25 36-24 27 1 41 38 16 3 12 18-60 24-109-8Z", "M38 67q23 5 56-2l-5 22-17 12-26-9Z", "mist"),
    "heal": ("M25 77q-3-20 10-29l2-21 20 10 11-23 11 13 18-4 1 20 15 11-9 22-17 11-41 9Z", "M41 52q22-15 46-7l13 13-14 21-33 3Z", "heal"),
    "bind": ("M23 81q-9-26 7-39 13-10 23-2-1-20 19-27 33-3 31 21-1 13-17 19 31 5 23 21-16 21-61 20Z", "M40 62q27-19 49-7 11 7-2 20l-40 7Z", "vine"),
    "nova": ("M24 76l-11-20 22-3-3-28 22 14 12-29 15 28 24-15-5 28 20 9-12 19-36 19-36-8Z", "M35 60q10-21 34-21t31 22q-31 31-65-1Z", "nova"),
    "sol": ("M14 72l13-17-8-18 24 4 3-20 18 10 19-19 4 26 22-4-9 16 18 9-18 27-35 12-37-9Z", "M43 58l11-21 28 3 16 23-18 18-34 0Z", "sunwing"),
    "cryo": ("M19 78l12-30-11-12 28 6 2-25 20 19 12-26 12 29 21 5-10 18 13 13-30 16-42 6Z", "M43 57l22-22 22 11 11 22-18 12-30-1Z", "icewing"),
    "forge": ("M14 85l6-32 10-18 19 1 15-20 20 12 18-1 11 27 2 29-24 19-52-4Z", "M37 51l17-16 33 5 14 15-8 22-41 7Z", "forge"),
    "meteor": ("M20 80q-10-24 7-40l29-3 1-20 20 11 16-10 3 20 17 8 2 24-23 23-49 4Z", "M36 51q8-15 25-4 13-15 31-5l10 18-10 19-44 5Z", "meteor"),
    "bloom": ("M17 80l6-28 15-10 0-17 22 3 12-20 16 22 16 5 0 19 14 19-22 23-55 4Z", "M39 56l15-15 33 7 13 15-15 19-38-3Z", "bloom"),
    "snare": ("M14 65l10-18 14 2 3-23 14 6 17-20 15 14 1 17 19-6 9 18-14 12 13 15-32 12-46 0Z", "M34 56q15-20 37-18 22 0 27 20l-13 23-41-1Z", "net"),
    "lumen": ("M27 70q-9-25 12-36 5-16 16-22 9 16 22 21 19 13 9 33-27 18-59 4Z", "M42 56q16-17 41-2l2 17-35 12Z", "lumen"),
    "bramble": ("M20 78l-2-20 12-7-5-17 15 5 8-16 10 15 16-9-2 19 15 8-6 18-19 11-26 2Z", "M35 55q26-16 50 1l-10 17-32 3Z", "thorn"),
    "drift": ("M17 65q-4-24 19-31 8-19 28-17 22 2 30 21 19 7 13 28-37 20-90-1Z", "M38 58q20-14 47-1l-7 18-30 5Z", "drift"),
    "thornstone": ("M22 84l-6-30 14-12 1-20 18 7 12-16 14 17 15-4-1 20 14 13-9 27-29 12-33-4Z", "M38 55l24-19 32 10 6 18-19 14-35-2Z", "thorn"),
    "aurora": ("M18 73l12-20-7-17 22 5 8-20 15 18 19-11 2 20 16 11-9 21-23 15-34-4Z", "M40 57q16-18 38-9l9 15-14 15-27-2Z", "aurora"),
    "temper": ("M22 78l4-24 14-9 3-17 16 8 12-14 12 17 14-3 0 19 15 12-6 24-26 14-33-3Z", "M37 52q28-16 53 1l-10 18-33 3Z", "temper"),
    "choir": ("M30 70q-8-24 14-32 6-16 20-19 14 6 19 20 21 8 13 31-33 19-66 0Z", "M42 57q18-15 41 0l-6 17-31 4Z", "choir"),
    "anthem": ("M18 82l6-30 16-12 2-18 15 9 11-15 13 18 16-4-1 20 15 14-9 26-31 13-34-4Z", "M39 54l22-18 30 8 8 17-18 15-34-1Z", "anthem"),
}

def plant_art():
    leaves = (path("M61 104q-20-37-52-22 12 17 41 24-20 3-29 16 32 5 44-10 16 12 47 1-10-13-35-13 26-3 39-19-27-11-46 20Z","url(#leaf)")
              + path("M21 86q22 5 38 19m42-18q-21 5-36 18m-30 10q13-7 24-7m18-2 20 4","none","#b8d790",2))
    for d in data("plants"):
        body, face, ornament = PLANT_SHAPES[d["id"]]
        tint = d["color"]
        art = leaves + path("M59 104q-5-16-3-34l15-4q6 17 3 40Z","#398a65")
        art += path(body,"url(#coat)") + path(face,"url(#skin)","#346253",2.3)
        art += eyes(60,62) if d["id"] != "mist" else eyes(58,77)
        art += path("M33 47q6-11 15-14m51 22-4-8","none","#fff6cd",2.4)
        art += decor(ornament, tint)
        defs = gradient("coat",tint,"#3a5364") + gradient("skin","#f8f0b8",tint) + gradient("leaf","#a9d877","#275f56")
        save_svg("plants/" + d["id"],128,128,art,defs)

def decor(kind, tint):
    gold, cream, deep = "#ffd47b", "#fff6cb", "#315354"
    match kind:
        case "bell" | "twin" | "rapid" | "meteor":
            horns = [(93,48,16,9)] if kind == "bell" else [(92,49,15,8),(101,65,14,8)]
            if kind in ("rapid", "meteor"):
                horns.append((98,34,12,7))
            return "".join(ellipse(x,y,w,h,tint,deep,2.8)+ellipse(x+6,y,w*.47,h*.62,"#203b40",cream,1.2) for x,y,w,h in horns) + path("M48 38Q60 22 76 24","none",cream,2.4)
        case "lantern" | "nova" | "sunwing":
            halo = "".join(rotated(path("M64 15q-8 0-4-9l4-5 4 5q4 9-4 9Z",gold,deep,1.2),angle,64,48) for angle in (0,48,96,264,312))
            return halo + ellipse(64,31,8,8,gold,cream) + path("M53 90l11 11 11-11","none",gold,2)
        case "bark" | "forge" | "bloom":
            trim = "".join(path(f"M19 {y}q18-14 31-5l14 9 14-9q23-8 36 4l-13 14-17 2-20 10-21-11-17-2Z", "url(#coat)",deep,2.1) for y in (77,89))
            sigil = {"bark":gold,"forge":"#fb754b","bloom":"#ffc6d7"}[kind]
            return trim + path("M64 85l9 9-9 10-9-10Z",sigil,cream,1.6) + path("M40 34l15 6 10-11 12 12 13-5","none",sigil,2)
        case "crystal" | "icewing" | "dart":
            return path("M78 41l16-24 7 22 18 7-14 14-25-9Z",tint,deep,2.4)+path("M96 20l-3 27 18 1m-18-1-9 4","none",cream,2)+ellipse(44,38,4,3,cream)
        case "blast" | "fire":
            return path("M52 34q-9-9 4-17 5-5 6-13 15 12 9 22 8 0 12-9 6 17-14 25Z",gold,deep,2)+path("M59 33q-3-8 6-15 0 8 6 13l-5 7Z",cream,"none")
        case "mist":
            return "".join(ellipse(x,y,w,h,c,"#734f73",1.2) for x,y,w,h,c in [(40,37,8,6,cream),(64,24,11,8,tint),(84,39,7,5,cream),(103,54,4,4,tint),(61,50,5,3,cream)])
        case "heal":
            return path("M56 35h8v-8h10v8h8v10h-8v8H64v-8h-8Z","#fff2cc",deep,1.7)
        case "fang":
            return path("M85 50l6 11 5-12 5 4 8-13Z",cream,deep,1.3)+path("M32 48q9-4 18 0","none",deep,2)
        case "vine" | "net":
            return path("M37 58q-18-17 4-24 15-4 14 13m38 28q25 2 15-16-7-8-12 2m-49 24q13 2 16 14","none",tint,4) + path("M69 21l18 24-28 5 10-29m-10 29 24-14","none",cream,1.8)
        case "lumen":
            wire = path("M38 26q15-12 30-2 9 5 15 1","none","#dcb45f",1.9)
            pods = "".join(ellipse(x,y,w,h,gold,deep,1.7)+ellipse(x-w*.22,y-h*.25,w*.38,h*.34,"#fffbe0","none")
                           for x,y,w,h in [(34,32,7,8),(64,26,8,9),(91,34,6,7),(105,58,5,6)])
            return wire + pods + path("M64 35v9","none",deep,1.4)
        case "thorn":
            spikes = "".join(path(f"M{x} {y}l6-14 7 12Z", tint, deep, 1.6)
                            for x,y in [(24,58),(31,44),(88,40),(99,53),(74,26),(53,28)])
            return spikes + path("M36 47l6-10 6 9m29 2 7-12 6 11","none",cream,2)
        case "drift":
            curls = (path("M25 44q15-17 28-2 11-14 26-1","none",cream,2.2)
                     + path("M34 84q18-10 34 0","none",tint,2.8))
            motes = "".join(ellipse(x,y,2.6,2.6,cream) for x,y in [(48,28),(78,22),(101,31),(110,49)])
            return curls + motes
        case "aurora":
            bands = "".join(path(d,"none",c,3.4) for d,c in [
                ("M26 32q22-22 44-4t36-2", "#bdf7d7"),
                ("M20 45q26-20 52 0t38-4", tint),
                ("M30 58q22-14 44 0t36-2", "#ffd6ea")])
            return bands + ellipse(88,28,4,4,cream) + path("M64 66l8 8 8-8","none",gold,2)
        case "temper":
            blades = "".join(rotated(path("M0 0q6-16 0-30 12 9 10 30Z", gold, deep, 1.5), angle, 64, 48)
                            for angle in (36, 144, 252))
            return blades + "".join(ellipse(x,y,2.2,2.2,"#fff2c4") for x,y in [(50,26),(80,30),(96,44)])
        case "choir":
            rings = (path("M33 41q31-24 62 0","none",cream,2.2)
                     + path("M39 52q25-17 50 0","none",tint,2)
                     + path("M45 63q19-11 38 0","none",cream,1.7))
            return rings + ellipse(64,29,5,5,gold,deep,1.4) + path("M78 21l4 12 10 1-8 7 3 11-9-7-9 7 3-11-8-7 10-1Z", gold, deep, 1.1)
        case "anthem":
            return (path("M38 30q26-16 52 0","none",cream,2.4)
                    + path("M44 40q20-11 40 0","none",gold,2)
                    + path(star_path(64, 26, 10, 4.2), gold, deep, 1.2)
                    + path("M48 72l8-18m24 18-8-18","none",tint,3))
        case _:
            return path("M34 44l4 13 6-9 6 6 6-12m25 4 6 11 8-12","none",cream,2)

ENEMY_SHAPES = {
    "skiff": ("M27 76l3-25 11-11 32-3 20 14 10 32-24 15-34-4Z","M43 43l1-15 13 5 7-10"),
    "plate": ("M18 83l8-37 21-10 12-17 29 6 24 21 4 39-24 15-55-1Z","M53 35l30-11 22 16-3 34-46 11"),
    "dart": ("M14 80l12-25 29-5 14-24 21 12 13 38-25 16-36 2Z","M71 44l41-20-12 20 19 3-26 19"),
    "ward": ("M30 78l6-29 21-15 34 4 17 18-1 30-20 14-33-2Z","M69 40l-4-16 8-7 12 5 5 17"),
    "vault": ("M24 81l7-27 37-10 17-21 14 10 1 17 15 29-24 15-46 0Z","M62 52l14-21 20-14 13 9-15 12"),
    "sling": ("M23 83l15-35 13-6 4-22 37 7 4 20 17 17-6 25-29 11-33-3Z","M55 40l-27 5-12-24 25-7 29 17"),
    "nest": ("M21 83l4-31 18-32 53-3 14 26 9 42-21 16-56-1Z","M70 38q-5-24 24-24l15 6 9 29"),
    "maul": ("M25 85l5-39 21-22 43 5 24 31-9 36-44 5-23-6Z","M49 59L20 30 7 35 12 59 41 77"),
    "veil": ("M19 86l15-31 14-11 7-19 14-12 18 13 4 19 19 15 7 27-49 17Z","M32 64l-9-20 18 6 7-10"),
    "boss": ("M12 87l14-48 18-10 1-16 17 7 9-18 11 20 23-13 1 23 15 17 2 36-28 20-48 1Z","M26 50l-18-17 16-14 20 12m51 6 17-21 14 14-10 27"),
    "corroder": ("M24 82l4-30 17-13 35 2 19 16 7 30-25 15-43-2Z","M46 40l2-18 20 6 6 12"),
    "moth": ("M20 76l8-26 17-12 8-19 14 13 20-9 11 22 8 26-22 17-42 3Z","M67 38q-4-24 22-26l16 8 4 20"),
    "splitter": ("M18 81l7-31 20-18 30 5 21 22 3 31-24 16-39-3Z","M58 34l10-16 18 7 5 14"),
    "shard": ("M32 78l4-22 16-12 18 4 14 16-2 18-18 10-25-3Z","M50 40l6-14 14 5 4 12"),
    "frostlord": ("M14 88l10-46 20-12 0-18 16 9 8-20 13 22 20-14 3 21 16 14 3 43-27 18-49 2Z","M28 48l-16-20 18-12 18 15m46 4 20-23 16 13-12 26"),
    "wisp": ("M30 74q-6-26 16-34 4-16 18-20 15 7 17 23 21 10 11 32-30 17-62-1Z","M70 36q-5-22 20-22l14 7 5 19"),
    "bastion": ("M16 84l6-36 22-18 36 3 24 24 2 33-26 15-42-2Z","M54 32l8-18 20 8 6 16"),
}

def enemy_art():
    for d in data("enemies"):
        body, detail = ENEMY_SHAPES[d["id"]]
        tint = d["color"]
        ink = "#172e3c"
        art = path(detail,"url(#metal)",ink,3.3) + path(body,"url(#metal)",ink,3.3)
        art += path("M28 61l12-13 31-3 12 11-6 17-44 3Z","#244753",ink,2.5)
        art += path("M35 60q22-10 42 0l-3 10-34 2Z","#1c2d37",ink,1.7)
        art += ellipse(43,64,5,4,tint) + ellipse(62,62,4,3.5,"#ffe1a2")
        art += path("M31 80l9 7 25 0 6-6m17-36 9 11m-9 30 12-8","none","#e2ceac",2)
        for x,y in [(34,56),(75,51),(86,78),(101,64),(48,92)]:
            art += ellipse(x,y,2.5,2.5,"#f2cf9a",ink,1)
        match d["mode"]:
            case "shield":
                art += path("M23 55l-16 4 1 29 17 14 10-17-1-26Z","#467e9c",ink,2.6)+path("M20 64l6 12-7 12-6-11Z","#adf6ff","#eaffff",1.3)
            case "summon":
                art += path("M90 50l16-5 7 11-2 22-22 4-6-14Z","#593949",ink,2.5)+ellipse(101,62,6,8,"#fbc7af",ink)
            case "ranged":
                art += ellipse(24,32,11,9,"#28313e",ink)+ellipse(24,32,7,5,"#f9be7b",ink)
            case "boss":
                art += path("M60 88l11-13 11 11-10 11Z","#ffb84d","#ffefb7",2)
                art += path("M44 34l9-8 12 5 9-13 9 14 16-7","none","#ffda84",3)
            case "corrode":
                art += path("M88 58q14-10 20 4 4 12-8 18l-16-1-5-12Z","#9bd45f",ink,2.4)
                art += path("M92 62q8 2 8 10","none","#e2ffb0",2)
                art += ellipse(77,40,3,3,"#d8ff9a",ink,1)
            case "heal":
                art += path("M94 42l7-14 9 4-4 15-8 6Z","#e7b7d9",ink,2)
                art += path("M84 28h8v-7h10v7h8v10h-8v7H92v-7h-8Z","#fff0f7",ink,1.5)
            case "split":
                art += path("M48 70l9-9 6 13-9 8m22-34 8 7-6 11m-30 22 9-7","none","#ffe2bd",2.2)
                art += path("M80 72l10-4 6 5-8 6Z",tint,ink,1.6)
            case "blink":
                art += path("M28 52q-14-3-19 5m23 8q-13 0-18 8","none","#e8dcff",2)
                art += ellipse(97,28,4,4,"#fff3c9","none") + ellipse(88,21,2.4,2.4,"#e9ddff","none")
            case "fortify":
                art += path("M22 46l-13 5 2 28 15 15 10-19-2-24Z","#a98763",ink,2.4)
                art += path("M20 56l6 11-7 12-5-11Z","#ffe0a8","#fff6df",1.2)
                for x,y in [(30,44),(46,35),(66,33),(86,38)]:
                    art += ellipse(x,y,2.4,2.4,"#f6d7a6",ink,1)
            case _:
                art += path("M83 61l17-6-3 17-13 4Z",tint,ink,2)
        save_svg("enemies/" + d["id"],128,128,art,gradient("metal",tint,"#3f4654"))

def terrain_art():
    palettes = {
        "court": ("#338273","#416451","#c5e398","#244e43"),
        "wood": ("#666a9a","#3d495f","#b7aff1","#363853"),
        "yard": ("#907756","#65544e","#edd1a0","#52434c"),
        "rime": ("#3f6274","#4a5a78","#cfe9ee","#2b4352"),
    }
    for index, (key, colors) in enumerate(palettes.items()):
        soil,tile,trim,foliage = colors
        rng = random.Random(824 + index)
        scene = '<rect x="231" y="259" width="1104" height="537" rx="27" fill="#122c30" opacity=".45"/>'
        scene += f'<rect x="238" y="266" width="1090" height="523" rx="23" fill="{soil}" fill-opacity=".22" stroke="{trim}" stroke-opacity=".82" stroke-width="2"/>'
        for row in range(5):
            for col in range(9):
                x,y = 247+col*119,275+row*101
                tone = soil if (row+col)%2 else tile
                scene += f'<rect x="{x+2}" y="{y+2}" width="115" height="97" rx="8" fill="{tone}" fill-opacity=".34" stroke="{trim}" stroke-opacity=".62"/>'
                scene += f'<rect x="{x+6}" y="{y+7}" width="107" height="86" rx="6" fill="url(#panel)"/>'
                for _ in range(8):
                    dx,dy=rng.randint(7,111),rng.randint(9,88)
                    scene += ellipse(x+dx,y+dy,rng.randint(1,4),1.2,trim if rng.random()>.5 else foliage)
                scene += path(f"M{x+11} {y+84}l9-3m80-62 8-4","none",trim,1.4)
        defs = '<linearGradient id="panel" x2=".24" y2="1"><stop stop-color="#ffffff" stop-opacity=".1"/><stop offset="1" stop-color="#172e34" stop-opacity=".14"/></linearGradient>'
        save_svg("terrain/" + key,1600,900,scene,defs)

def star_path(cx, cy, outer, inner, points=5, rotation=-90.0):
    coords = []
    for index in range(points * 2):
        radius = outer if index % 2 == 0 else inner
        angle = math.radians(rotation + index * 180.0 / points)
        coords.append(f"{cx + radius * math.cos(angle):.2f} {cy + radius * math.sin(angle):.2f}")
    return "M" + "L".join(coords) + "Z"

def ui_art():
    deep, gold, cream = "#183d3c", "#ffd47b", "#fff6cb"
    defs = gradient("gold", "#ffeaa8", "#efa93f") + gradient("seal", "#cfeaa6", "#5da982")
    star = path(star_path(48, 50, 37, 15.5), "url(#gold)", "#6a4c1f", 2.8)
    sparkle = path("M48 6l3.4 9.6 9.6 3.4-9.6 3.4L48 32l-3.4-9.6L35 19l9.6-3.4Z", cream, "#6a4c1f", 1.4)
    save_svg("ui/star", 96, 96, star + sparkle, defs)

    wreath = (path("M29 78Q12 58 20 33", "none", "#5da982", 5)
              + path("M67 78Q84 58 76 33", "none", "#5da982", 5))
    leaves = ""
    for side in (-1, 1):
        for index in range(4):
            x = 48 + side * (17 + index * 2.0)
            y = 66 - index * 9.0
            angle = side * (34 - index * 5)
            rot = rotated(path("M0 0q-8-10 0-17 9 7 5 17Z", "url(#seal)", "#3d6e57", 1.5), angle, x, y)
            leaves += rot
    save_svg("ui/seal", 96, 96, wreath + leaves + path(star_path(48, 48, 17, 7.5), "url(#gold)", "#6a4c1f", 2), defs)

    glass = path("M28 12h40v11l-14 25 14 25v11H28V73l14-25-14-25Z", "#9fe0d2", "#2c5b55", 2.6)
    sand = path("M35 22h26l-9 16h-8Z", gold, "#6a4c1f", 1.4) + path("M35 74h26L48 58Z", gold, "#6a4c1f", 1.4)
    save_svg("ui/hourglass", 96, 96, glass + sand + path("M28 12h40M28 84h40", "none", deep, 4), defs)

    cal = (f'<rect x="14" y="20" width="68" height="62" rx="9" fill="url(#seal)" stroke="#2c5b55" stroke-width="2.6"/>'
           f'<rect x="14" y="20" width="68" height="16" rx="8" fill="#3f7a63"/>'
           + path("M30 12v16m36-16v16", "none", cream, 4)
           + path("M31 52l10 11 22-24", "none", cream, 5.5)
           + ellipse(70, 38, 3, 3, cream))
    save_svg("ui/calendar", 96, 96, cal, defs)

    shield = (path("M48 8l31 11v27q0 26-31 41Q17 72 17 46V19Z", "url(#seal)", "#2c5b55", 2.8)
              + path("M31 44l11 12 23-25", "none", cream, 5.5)
              + path("M48 8l31 11v27", "none", "#a9d877", 2))
    save_svg("ui/shield", 96, 96, shield, defs)

def prop_art():
    defs = (gradient("ice", "#e4f8ff", "#4d7e96")
            + gradient("stone", "#c2dbe4", "#4a6271")
            + gradient("snow", "#ffffff", "#b7d3de"))
    pot = path("M30 98h122l-13 40H43Z", "url(#stone)", "#2c4654", 2.4)
    dome = ('<path d="M36 98Q36 40 91 24q55 16 55 74Z" fill="url(#ice)" fill-opacity=".62" '
            'stroke="#2c4654" stroke-width="2.4"/>')
    trunk = path("M91 90V52m0 18-14-12m14 8 13-15", "none", "#eafcff", 3.2)
    snowcap = path("M52 98q12-16 39-16t39 16Z", "url(#snow)", "none")
    icicles = "".join(path(f"M{x} 98l4 12 5-12Z", "#dff6fd", "#7fa8b8", 1) for x in (52, 68, 112, 128))
    save_svg("terrain/props/rime", 182, 146, pot + trunk + dome + snowcap + icicles, defs)

    mound = ellipse(91, 116, 72, 22, "url(#snow)", "#7fa8b8", 1.6)
    shards = "".join(path(d, "url(#ice)", "#2c4654", 2.1) for d in [
        "M56 116l10-42 12 42Z", "M82 118l13-54 14 54Z", "M108 116l10-36 12 36Z"])
    veins = path("M84 108l8-30m8 22 7-24", "none", "#f2fdff", 1.6)
    save_svg("terrain/props/rime_low", 182, 146, mound + shards + veins, defs)

def wav_file(name, seconds, synth):
    rate = 22050
    frames = array("h")
    for frame in range(round(seconds * rate)):
        t = frame / rate
        value = max(-1.0, min(1.0, synth(t)))
        frames.append(int(value * 32760))
    dest = ASSETS / "audio" / f"{name}.wav"
    dest.parent.mkdir(exist_ok=True)
    with wave.open(str(dest),"wb") as stream:
        stream.setparams((1,2,rate,0,"NONE","not compressed"))
        stream.writeframes(frames.tobytes())

def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)

def pluck(t, note, decay=4.8):
    if t < 0:
        return 0
    phase = math.tau * hz(note) * t
    return (math.sin(phase) + .32 * math.sin(2 * phase) + .12 * math.sin(3 * phase)) * min(t*170,1) * math.exp(-t * decay)

def soundtrack():
    motifs = {
        "menu": (0.49, [69,72,76,74,72,69,67,64, 65,69,72,76,74,72,69,67, 67,71,74,77,76,74,71,67, 64,67,71,72,71,67,64,67]),
        "field": (0.36, [67,70,74,77,74,70,65,70, 63,67,70,75,72,70,67,65, 62,65,69,74,69,65,62,65, 64,67,72,76,74,72,67,64]),
        "frost": (0.44, [62,65,69,74,72,69,65,62, 60,64,67,72,71,67,64,60, 58,62,65,70,69,65,62,58, 60,63,67,72,70,67,63,60]),
    }
    for name,(beat,sequence) in motifs.items():
        def song(t):
            index = int(t / beat)
            part = t - index * beat
            note = sequence[index % len(sequence)]
            prev = sequence[(index - 1) % len(sequence)]
            bass = sequence[(index // 8 * 8) % len(sequence)] - 24
            bass_t = t % (beat * 4)
            down = math.sin(math.tau*54*part)*math.exp(-part*28)*min(1,part*120) if index % 4 == 0 else 0
            return .16 * pluck(part,note) + .05 * pluck(part+beat,prev) + .13 * pluck(bass_t,bass,2.2) + .11*down
        wav_file(name,beat*len(sequence),song)
    sounds = {
        "plant":(.23,[45,60,65]), "collect":(.28,[76,81,86]), "fire":(.12,[65,55]),
        "hit":(.13,[47,39]), "death":(.27,[61,51,42]), "blast":(.55,[43,36,29]),
        "flag":(.82,[58,58,65,71]), "boost":(.70,[64,69,76,81]),
        "win":(1.42,[64,69,73,76,81]), "loss":(1.14,[66,64,59,54]), "ui":(.13,[66,73]),
        "link":(.34,[72,79,84]), "shatter":(.46,[57,49,41]),
    }
    for name,(duration,notes) in sounds.items():
        def effect(t):
            step = duration / (len(notes)+1.2)
            result = 0.0
            for i,note in enumerate(notes):
                result += .23*pluck(t-i*step,note,9.7 if duration < .4 else 5.7)
            if name in ("blast","hit","death","plant"):
                result += .22*math.sin(870*t+6*math.sin(12923*t))*math.exp(-t*13)*min(1,t*140)
            return result*min(1,(duration-t)*21)
        wav_file(name,duration,effect)

if __name__ == "__main__":
    plant_art()
    enemy_art()
    ui_art()
    prop_art()
    terrain_art()
    soundtrack()
