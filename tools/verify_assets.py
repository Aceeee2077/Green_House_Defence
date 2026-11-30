#!/usr/bin/env python3
"""Validate game data, asset references and SVG integrity.

Run from anywhere:

    python tools/verify_assets.py

Exits with status 1 when an error is found. Warnings do not fail the run.
"""
from __future__ import annotations

import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"

ACTION_TYPES = {"shot", "produce", "charge", "bomb", "melee", "aura", "heal", "rally"}
STATUS_TYPES = {"", "slow", "freeze", "root", "burn", "poison", "push"}
SHOT_COLORS = {"mint", "gold", "ice", "fire", "violet"}
ENEMY_MODES = {"walk", "armor", "rush", "shield", "jump", "ranged", "summon", "smash", "stealth", "boss",
               "corrode", "heal", "split", "blink", "fortify"}
REQUIRED_PLANT = {"id", "name", "role", "desc", "unlock", "cost", "hp", "cooldown", "damage", "interval", "color", "boost", "actions"}
REQUIRED_ENEMY = {"id", "name", "desc", "hp", "speed", "damage", "interval", "mode", "color"}
AUDIO = {"menu", "field", "frost", "plant", "collect", "fire", "hit", "death", "blast", "flag",
         "boost", "win", "loss", "ui", "link", "shatter"}
TOOL_ICONS = {"shovel", "pulse", "cart", "cart_dock"}
PICKUPS = {"sun_dew", "pulse_bean"}
FIXTURES = {"barrier", "root", "coil"}
UI_ICONS = {"star", "seal", "hourglass", "calendar", "shield"}

errors: list[str] = []
warnings: list[str] = []


def fail(message: str) -> None:
    errors.append(message)


def warn(message: str) -> None:
    warnings.append(message)


def read(name: str):
    try:
        return json.loads((ROOT / "data" / f"{name}.json").read_text(encoding="utf8"))
    except FileNotFoundError:
        fail(f"missing data/{name}.json")
    except json.JSONDecodeError as exc:
        fail(f"data/{name}.json is not valid JSON: {exc}")
    return []


def require_asset(relative: str) -> Path | None:
    path = ASSETS / relative
    if not path.exists():
        fail(f"missing asset: assets/{relative}")
        return None
    return path


def check_svg(relative: str) -> None:
    path = require_asset(relative)
    if path is None:
        return
    try:
        tree = ET.parse(path)
    except ET.ParseError as exc:
        fail(f"assets/{relative} is not valid SVG: {exc}")
        return
    root = tree.getroot()
    if not root.get("viewBox"):
        warn(f"assets/{relative} has no viewBox")


def check_plants(plants) -> None:
    seen = set()
    for plant in plants:
        missing = REQUIRED_PLANT - plant.keys()
        if missing:
            fail(f"plant {plant.get('id', '?')} missing fields: {sorted(missing)}")
            continue
        pid = plant["id"]
        if pid in seen:
            fail(f"duplicate plant id: {pid}")
        seen.add(pid)
        for action in plant.get("actions", []):
            kind = action.get("type")
            if kind not in ACTION_TYPES:
                fail(f"plant {pid} uses unknown action type: {kind}")
            if action.get("status", "") not in STATUS_TYPES:
                fail(f"plant {pid} uses unknown status: {action.get('status')}")
            if kind == "shot" and action.get("color", "mint") not in SHOT_COLORS:
                fail(f"plant {pid} shot uses unknown color: {action.get('color')}")
            if kind in {"produce", "charge", "heal", "rally"} and "value" not in action:
                fail(f"plant {pid} action {kind} needs a value")
            if kind in {"aura", "melee", "heal", "rally"} and "range" not in action:
                fail(f"plant {pid} action {kind} needs a range")
        check_svg(f"plants/{pid}.svg")


def check_enemies(enemies) -> list[str]:
    seen = set()
    for enemy in enemies:
        missing = REQUIRED_ENEMY - enemy.keys()
        if missing:
            fail(f"enemy {enemy.get('id', '?')} missing fields: {sorted(missing)}")
            continue
        eid = enemy["id"]
        if eid in seen:
            fail(f"duplicate enemy id: {eid}")
        seen.add(eid)
        if enemy["mode"] not in ENEMY_MODES:
            fail(f"enemy {eid} uses unknown mode: {enemy['mode']}")
        check_svg(f"enemies/{eid}.svg")
    return [enemy["id"] for enemy in enemies]


def check_fusions(recipes, plant_ids: set[str], fusion_ids: set[str]) -> None:
    seen = set()
    for recipe in recipes:
        missing = {"a", "b", "id"} - recipe.keys()
        if missing:
            fail(f"fusion {recipe.get('id', '?')} missing fields: {sorted(missing)}")
            continue
        for key in ("a", "b", "id"):
            if recipe[key] not in plant_ids:
                fail(f"fusion {recipe.get('id')} references unknown plant: {recipe[key]}")
        if recipe["a"] == recipe["b"]:
            warn(f"fusion {recipe['id']} combines a plant with itself")
        if recipe["id"] in seen:
            fail(f"duplicate fusion result id: {recipe['id']}")
        seen.add(recipe["id"])
        if recipe["id"] not in fusion_ids:
            fail(f"fusion result {recipe['id']} is not marked role=融合")
    for fid in fusion_ids - seen:
        fail(f"fusion plant {fid} has no recipe in fusions.json")


def check_campaign(campaign, enemy_ids: list[str]) -> None:
    worlds = campaign.get("worlds", [])
    levels = campaign.get("levels", [])
    if not worlds:
        fail("campaign has no worlds")
    if len(levels) > len(worlds) * 5:
        fail(f"{len(levels)} levels exceed {len(worlds)} worlds × 5 slots")
    for index, record in enumerate(levels):
        if len(record) < 5:
            fail(f"level {index} needs 5 fields, found {len(record)}")
            continue
        name, brief, waves, sun, blocked = record[:5]
        if not isinstance(sun, int) or sun < 0:
            fail(f"level {index} has invalid starting sun: {sun}")
        for pair in blocked:
            if len(pair) != 2 or not (0 <= pair[0] < 5 and 0 <= pair[1] < 9):
                fail(f"level {index} blocked tile out of range: {pair}")
        for group in str(waves).split("|"):
            for token in group.split(" "):
                match = re.fullmatch(r"([a-z])([0-4])", token)
                if not match:
                    fail(f"level {index} bad spawn token: {token!r}")
                    continue
                letter, row = match.groups()
                if ord(letter) - 97 >= len(enemy_ids):
                    fail(f"level {index} spawn {token} references missing enemy #{ord(letter) - 97}")
    for world in worlds:
        for key in ("id", "name", "subtitle", "color", "notes"):
            if key not in world:
                fail(f"world {world.get('id', '?')} missing field: {key}")
        if "id" in world:
            check_svg(f"terrain/{world['id']}.svg")
            require_asset(f"terrain/{world['id']}.png")
            require_asset(f"terrain/tiles/{world['id']}.png")
            check_svg(f"terrain/props/{world['id']}.svg")
            check_svg(f"terrain/props/{world['id']}_low.svg")


def check_shared_assets() -> None:
    require_asset("title.png")
    check_svg("emblem.svg")
    for icon in TOOL_ICONS:
        check_svg(f"tools/{icon}.svg")
    for item in PICKUPS:
        check_svg(f"pickups/{item}.svg")
    for fixture in FIXTURES:
        check_svg(f"terrain/props/{fixture}.svg")
    for icon in UI_ICONS:
        check_svg(f"ui/{icon}.svg")
    for audio in AUDIO:
        require_asset(f"audio/{audio}.wav")
    for license_file in ("Godot-LICENSE.txt", "Godot-COPYRIGHT.txt"):
        if not (ROOT / "licenses" / license_file).exists():
            fail(f"missing licenses/{license_file}")


def main() -> int:
    plants = read("plants")
    enemies = read("enemies")
    recipes = read("fusions")
    campaign = read("campaign")

    check_plants(plants)
    enemy_ids = check_enemies(enemies)
    plant_ids = {plant["id"] for plant in plants if "id" in plant}
    fusion_ids = {plant["id"] for plant in plants if plant.get("role") == "融合"}
    check_fusions(recipes, plant_ids, fusion_ids)
    check_campaign(campaign, enemy_ids)
    check_shared_assets()

    for line in warnings:
        print(f"WARN  {line}")
    for line in errors:
        print(f"ERROR {line}")

    print(
        f"\n{len(plants)} plants · {len(enemies)} enemies · {len(recipes)} fusions · "
        f"{len(campaign.get('levels', []))} levels · {len(campaign.get('worlds', []))} worlds"
    )
    if errors:
        print(f"{len(errors)} error(s), {len(warnings)} warning(s)")
        return 1
    print(f"OK · {len(warnings)} warning(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
