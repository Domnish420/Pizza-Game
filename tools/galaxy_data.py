#!/usr/bin/env python3
"""Operation Pizza's ingredients, pizzas and trading posts, written into the game's data files.

The races and their gifts are in data/galaxy.json; this keeps the catalogue entries they need (alien ingredients in
data/ingredients.json, each race's pizza in data/pizzas.json, each race's trading post in data/suppliers.json) in one
place. Run it again after changing them: it replaces what it wrote before and leaves everything else alone.

    python3 tools/galaxy_data.py
"""
import json
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def item(name, race, kind, store, life, packs, grade_name, price, col, portion, piece, shape, **kw):
    it = {"name": name, "cat": "alien", "kind": kind, "store": store, "life": life, "unit": "g", "packs": packs,
          "grades": {"3": {"name": grade_name, "price": price}}, "col": col, "portion": portion, "piece": piece,
          "shape": shape, "litres": 1.3, "allergens": [], "race": race}
    it.update(kw)
    return it


INGREDIENTS = {
    "bogtruffle": item("Bog truffle", "glorbak", "top", "fridge", 10, [[200, "200 g"], [1000, "1 kg"]],
                       "Moss-Prime bog truffle", 60.0, "4a3b2a", 20, 3, "blob"),
    "lumenmoss": item("Lumen moss", "glorbak", "top", "fridge", 4, [[50, "50 g tuft"], [250, "250 g"]],
                      "Glowing lumen moss", 80.0, "7fe0ff", 4, 0.5, "leaf", after=True, ambient=True, litres=10.0),
    "magmapepper": item("Magma pepper", "krett", "top", "dry", 60, [[50, "50 g"], [250, "250 g"]],
                        "Cinder magma pepper", 120.0, "ff4a00", 3, 0.5, "dot", ambient=True),
    "embersalt": item("Ember salt", "krett", "top", "dry", 365, [[100, "100 g"], [500, "500 g"]],
                      "Smoked ember salt", 40.0, "ff8a50", 2, 0.2, "grain", after=True, ambient=True),
    "rimecheese": item("Rimecheese", "vessari", "cheese", "fridge", 30, [[1000, "1 kg"], [5000, "5 kg wheel"]],
                       "Hyrr rimecheese", 30.0, "dff3ff", 100, 3, "blob", melt=300),
    "glacierkelp": item("Glacier kelp", "vessari", "top", "fridge", 8, [[250, "250 g"], [1000, "1 kg"]],
                        "Hyrr glacier kelp", 25.0, "2f7f6a", 25, 3, "strip"),
    "floatfruit": item("Floatfruit", "pollin", "top", "fridge", 6, [[250, "250 g"], [1000, "1 kg"]],
                       "Aerion floatfruit", 35.0, "f7a8ff", 40, 6, "ring", foam=True),
    "aerionnectar": item("Aerion nectar", "pollin", "top", "dry", 90, [[250, "250 ml"], [1000, "1 l"]],
                         "Cloud-deck nectar", 30.0, "ffd36b", 15, 1.5, "dot", after=True, ambient=True),
    "ionolives": item("Ion olives", "mek", "top", "fridge", 30, [[500, "500 g"], [2000, "2 kg"]],
                      "Ring-cured ion olives", 22.0, "3a5cff", 30, 3, "ring", ambient=True),
    "chromepepper": item("Chrome pepper", "mek", "top", "fridge", 8, [[500, "500 g"], [2000, "2 kg"]],
                         "Foundry chrome pepper", 18.0, "c0c8d0", 30, 3, "strip"),
}

PIZZAS = [
    {"id": "swamp_royale", "name": "Swamp Royale", "base": "neapolitan", "price": 18, "sauce": "tomato", "cheese": "mozz",
     "tops": ["bogtruffle", "lumenmoss"], "spec": {"tomato": 60, "mozz": 90, "bogtruffle": 20, "lumenmoss": 4}, "race": "glorbak"},
    {"id": "eruption", "name": "Eruption", "base": "neapolitan", "price": 16, "sauce": "tomato", "cheese": "mozz",
     "tops": ["pepperoni", "magmapepper", "embersalt"], "spec": {"tomato": 60, "mozz": 100, "pepperoni": 40, "magmapepper": 3, "embersalt": 2}, "race": "krett"},
    {"id": "frostbite", "name": "Frostbite", "base": "neapolitan", "price": 19, "sauce": "", "cheese": "rimecheese",
     "tops": ["glacierkelp"], "spec": {"rimecheese": 110, "glacierkelp": 25}, "race": "vessari"},
    {"id": "skyline", "name": "Skyline", "base": "neapolitan", "price": 17, "sauce": "", "cheese": "mozz",
     "tops": ["floatfruit", "aerionnectar"], "spec": {"mozz": 80, "floatfruit": 40, "aerionnectar": 15}, "race": "pollin"},
    {"id": "circuit", "name": "Circuit", "base": "neapolitan", "price": 17, "sauce": "tomato", "cheese": "mozz",
     "tops": ["ionolives", "chromepepper"], "spec": {"tomato": 60, "mozz": 90, "ionolives": 30, "chromepepper": 30}, "race": "mek"},
]


def post(sid, name, race, only, desc):
    return {"id": sid, "name": name, "kind": "Trading post", "lvl": 1, "race": race, "only": only, "grades": [3, 3],
            "packs": [0, 1], "mult": 1.0, "vol": 0.3, "window": [9.0, 10.0], "late": [0, 0, 0, 0],
            "late_days": [0, 0, 0, 0, 0, 0, 0], "days": [0, 1, 2, 3, 4, 5, 6], "min": 0, "fee": 25, "free_over": 200,
            "terms": 0, "desc": desc}


SUPPLIERS = [
    post("bogpost", "Moss-Prime Trading Post", "glorbak", ["bogtruffle", "lumenmoss"],
         "The Glorbak's shuttle comes down every morning at nine, slowly. Bog truffles and lumen moss."),
    post("cinderforge", "Cinder Forge Exchange", "krett", ["magmapepper", "embersalt"],
         "Krett peppers and salt, dropped off at nine sharp. Gloves are not included."),
    post("hyrrcold", "Hyrr Cold Store", "vessari", ["rimecheese", "glacierkelp"],
         "Rimecheese and glacier kelp from the ice moon, packed in their own frost."),
    post("aerionair", "Aerion Air Freight", "pollin", ["floatfruit", "aerionnectar"],
         "Floatfruit in weighted nets and nectar by the jar, from the cloud decks of Aerion."),
    post("ringworks", "Ringworks Provisions", "mek", ["ionolives", "chromepepper"],
         "Measured to the milligram. Delivered at 09:00:00."),
]


def write_items(path):
    with open(path) as f:
        lines = f.read().split("\n")
    # drop what we wrote before (lines carrying "cat": "alien")
    lines = [ln for ln in lines if '"cat": "alien"' not in ln]
    text = "\n".join(lines)
    data = json.loads(re.sub(r",(\s*})", r"\1", text))
    if "alien" not in data["volatility"]:
        text = text.replace('"drink": 0.03}', '"drink": 0.03, "alien": 0.1}', 1)
    if ["alien", "From the stars"] not in data["categories"]:
        text = text.replace('["supply", "Supplies"]]', '["supply", "Supplies"], ["alien", "From the stars"]]')
    # insert ours before the items' closing brace
    end = text.rfind("\n", 0, text.rfind("}", 0, text.rfind("}"))) + 1
    body = text[:end].rstrip()
    if not body.endswith(","): body += ","
    add = ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in INGREDIENTS.items())
    text = body + "\n" + add + "\n" + text[end:]
    json.loads(text)
    with open(path, "w") as f:
        f.write(text)


def write_list(path, entries):
    with open(path) as f:
        lines = f.read().split("\n")
    lines = [ln for ln in lines if '"race": "' not in ln]
    text = "\n".join(lines)
    text = re.sub(r",(\s*\])", r"\1", text)
    end = text.rfind("\n", 0, text.rfind("]")) + 1      # the closing bracket's line, kept as it is
    body = text[:end].rstrip()
    add = ",\n".join("  " + json.dumps(e) for e in entries)
    text = body + ",\n" + add + "\n" + text[end:]
    json.loads(text)
    with open(path, "w") as f:
        f.write(text)


if __name__ == "__main__":
    write_items(os.path.join(ROOT, "data", "ingredients.json"))
    write_list(os.path.join(ROOT, "data", "pizzas.json"), PIZZAS)
    write_list(os.path.join(ROOT, "data", "suppliers.json"), SUPPLIERS)
    print("galaxy data: %d ingredients, %d pizzas, %d trading posts" % (len(INGREDIENTS), len(PIZZAS), len(SUPPLIERS)))
