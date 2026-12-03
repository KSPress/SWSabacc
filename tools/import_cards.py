#!/usr/bin/env python3
"""SWU Sabacc card importer.

Reads the raw SWU-DB dump (swu_data/cards_all.json), keeps one entry per unique
printed card (VariantType == "Normal"), normalises it to the game schema
(build spec section 7.1) and compiles card text into the effect DSL that the
Godot rules engine (game/engine/effects.gd) executes.

Outputs (all IP-bearing, git-ignored):
  game/ip/data/cards.json        normalised card database
  docs/coverage_report.md        what the DSL can / cannot express yet

Usage:  python -I tools/import_cards.py [--src swu_data/cards_all.json]
Stdlib only, so it runs anywhere Python 3.9+ exists.
"""
from __future__ import annotations

import argparse
import collections
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SRC = ROOT / "swu_data" / "cards_all.json"
OUT = ROOT / "game" / "ip" / "data" / "cards.json"
REPORT = ROOT / "docs" / "coverage_report.md"

TYPE_MAP = {
    "Unit": "unit", "Event": "event", "Upgrade": "upgrade", "Leader": "leader", "Base": "base",
    "Token Unit": "token_unit", "Token Upgrade": "token_upgrade",
    "Force Token": "force_token", "Credit Token": "credit_token",
}
# Keywords the engine implements natively (no DSL needed).
NATIVE_KEYWORDS = {"sentinel", "shielded", "grit", "saboteur", "ambush", "overwhelm", "raid",
                   "restore", "hidden", "smuggle", "exploit", "coordinate", "piloting",
                   "bounty", "support", "plot", "fortify"}
VALUE_KEYWORDS = {"raid", "restore", "exploit"}
NUM_WORDS = {"a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6}
PLANET_TRAITS = "tatooine|naboo|endor|kashyyyk"

# Printed upgrade modifiers from the standard Jump to Lightspeed cards.
# The source dump supplies only the unit's power and HP.
PILOT_STATS = {
    "034": (2, 3), "035": (2, 2), "036": (3, 3), "045": (2, 3), "046": (2, 2), "048": (1, 3),
    "049": (3, 3), "057": (1, 3), "058": (1, 2), "066": (1, 2), "084": (1, 1), "086": (1, 1),
    "093": (1, 2), "094": (3, 2), "098": (2, 2), "100": (2, 3), "103": (3, 3), "108": (2, 2),
    "109": (2, 2), "139": (1, 2), "141": (0, 3), "142": (3, 3), "145": (1, 2), "148": (2, 2),
    "150": (2, 1), "159": (3, 1), "187": (2, 2), "189": (2, 2), "196": (2, 1), "197": (2, 2),
    "203": (2, 3), "210": (3, 1), "211": (1, 1), "215": (1, 2), "236": (1, 2), "245": (1, 1),
    "246": (1, 3), "255": (1, 1),
}

# ---------------------------------------------------------------------------
# helpers


def card_id(set_code: str, number: str) -> str:
    """SET_NNN, tokens SET_T01. Matches art filenames (tokens: SET_001T.png)."""
    number = number.strip()
    if number.upper().startswith("T"):
        return f"{set_code}_T{int(number[1:]):02d}"
    if number.isdigit():
        return f"{set_code}_{int(number):03d}"
    return f"{set_code}_{number}"


def art_name(cid: str) -> str:
    s, n = cid.split("_", 1)
    if n.startswith("T"):
        return f"{s}_{int(n[1:]):03d}T"
    return cid


def to_int(v, default=None):
    try:
        return int(str(v).strip())
    except (TypeError, ValueError):
        return default


def num(word: str) -> int:
    word = word.lower().strip()
    if word.isdigit():
        return int(word)
    return NUM_WORDS.get(word, 1)


def strip_reminders(text: str) -> str:
    return re.sub(r"\s*\([^()]*\)", "", text)


def norm_text(text: str) -> str:
    text = text.replace("–", "-").replace("—", "-").replace("’", "'")
    text = text.replace("“", '"').replace("”", '"').replace("{", "").replace("}", "")
    return text


def split_joined_keyword_lines(text: str) -> str:
    # Some card faces in the source export join printed keyword lines after reminder text.
    def split_line(line: str) -> str:
        printed = strip_reminders(line).strip()
        if re.fullmatch(r"Ambush Raid \d+", printed):
            return printed.replace(" Raid ", "\nRaid ")
        if re.fullmatch(r"Restore \d+ Each friendly damaged unit gets [+-]\d+/[+-]\d+\.", printed):
            return printed.replace(" Each ", "\nEach ", 1)
        return line

    return "\n".join(split_line(line) for line in text.split("\n"))


# ---------------------------------------------------------------------------
# target phrase -> target selector

STOPWORDS = {"a", "an", "the", "that", "with", "shares", "aspect", "of", "to", "and", "or", "for", "each",
              "this", "it", "its", "you", "your", "their", "in", "on", "from", "is", "was", "who", "which",
              "attacking", "defending", "played", "control", "controls", "named", "card", "cards", "token"}
MULTIWORD_TRAITS = ("bounty hunter", "capital ship", "first order", "new republic")


def trait_words(phrase: str) -> list[str]:
    return re.findall(rf"(?:{'|'.join(MULTIWORD_TRAITS)})(?=\s|$)|\S+", phrase)


def parse_target(phrase: str) -> dict | None:
    """Turn 'an enemy non-leader ground unit with 3 or less remaining HP' into a selector."""
    p = phrase.strip().rstrip(".").lower()
    if p.startswith("each of up to "):
        p = p.removeprefix("each of ")
    p = re.sub(r"^(?:to|from|on) ", "", p)
    simple = {
        "a unit or base": {"s": "choose", "kind": "unit_or_base", "side": "any"},
        "a ground unit or a base": {"s": "choose", "kind": "unit_or_base", "side": "any",
                                    "ground_or_base": True, "printed_arena_in_one_lane": True},
        "another unit or base": {"s": "choose", "kind": "unit_or_base", "side": "any", "other": True},
        "this leader": {"s": "self"},
        "the played unit": {"s": "subject"},
        "this unit": {"s": "self"}, "this upgrade": {"s": "self"}, "this base": {"s": "self"},
        "it": {"s": "it"}, "him": {"s": "self"}, "her": {"s": "self"},
        "your base": {"s": "own_base"}, "the defender": {"s": "defender"},
        "the defending unit": {"s": "defender"}, "attached unit": {"s": "attached"},
        "an enemy base": {"s": "enemy_base"}, "each enemy base": {"s": "enemy_base"},
        "the defending player's base": {"s": "enemy_base"}, "a base": {"s": "choose", "kind": "base", "side": "any"},
        "each base": {"s": "each", "kind": "base", "side": "any"},
        "this leader": {"s": "self"},
    }
    if p in simple:
        return dict(simple[p])
    if p == "a non-unit leader":
        return {"s": "choose", "kind": "leader", "side": "any"}
    if p == "each unit that isn't upgraded":
        return {"s": "each", "kind": "unit", "not_upgraded": True}
    if p == "an upgrade on a base":
        return {"s": "choose", "kind": "upgrade", "host_kind": "base"}
    if m := re.fullmatch(r"up to (\d+) units that each cost (\d+) or less", p):
        return {"s": "choose", "kind": "unit", "count": int(m[1]), "upto": True, "max_cost": int(m[2])}
    if m := re.fullmatch(r"(?:each of )?any number of (non-unique units|units|bases)", p):
        t = {"s": "choose", "kind": "base" if m[1] == "bases" else "unit", "upto": True, "all_available": True}
        if m[1] == "non-unique units":
            t["unique"] = False
        return t
    t: dict = {"s": "choose", "kind": "unit", "side": "any"}
    m = re.match(r"^(each|all|a|an|another|up to (\w+)|(\w+)) ", p)
    if not m:
        return None
    lead = m.group(1)
    rest = p[m.end():]
    if lead in ("each", "all"):
        t["s"] = "each"
    elif lead == "another":
        t["other"] = True
    elif lead.startswith("up to"):
        t["count"] = num(m.group(2)); t["upto"] = True
    elif lead not in ("a", "an"):
        if m.group(3) and m.group(3) in NUM_WORDS:
            t["count"] = num(m.group(3))
        else:
            return None
    # words before "unit"
    m2 = re.match(r"^((?:other |enemy |friendly |non-leader |damaged |exhausted |ready |non-unique |unique |"
                  r"ground |space |non-vehicle |vehicle |twi'lek |[a-z]+ )*)(units? or bases?|units?|bases?|upgrades?)(.*)$", rest)
    if not m2:
        return None
    adjs, noun, tail = trait_words(m2.group(1)), m2.group(2), m2.group(3).strip()
    # "creature or spectre unit" -> any of these traits
    if "or" in adjs and adjs.index("or") > 0 and adjs.index("or") < len(adjs) - 1:
        i = adjs.index("or")
        t["traits_any"] = [adjs[i - 1], adjs[i + 1]]
        adjs = adjs[:i - 1] + adjs[i + 2:]
    if "token" in adjs:
        t["token"] = True
        adjs = [a for a in adjs if a != "token"]
    if "different" in adjs:
        t["different"] = True
        adjs = [a for a in adjs if a != "different"]
    if any(a in STOPWORDS for a in adjs):
        return None
    if noun.startswith("base"):
        t["kind"] = "base"
    elif noun.startswith("upgrade"):
        t["kind"] = "upgrade"
    elif "or base" in noun:
        t["kind"] = "unit_or_base"
    for a in adjs:
        if a == "other": t["other"] = True
        elif a == "enemy": t["side"] = "enemy"
        elif a == "friendly": t["side"] = "friendly"
        elif a == "non-leader": t["nonleader"] = True
        elif a == "leader": t["leader"] = True
        elif a == "damaged": t["damaged"] = True
        elif a == "undamaged": t["undamaged"] = True
        elif a == "exhausted": t["exhausted"] = True
        elif a == "ready": t["ready"] = True
        elif a in ("ground", "space"):
            t["arena"] = a
            t["printed_arena_in_one_lane"] = True
        elif a == "unique": t["unique"] = True
        elif a == "non-unique": t["unique"] = False
        elif a == "non-vehicle": t["not_trait"] = "vehicle"
        elif a == "random": t["random"] = True
        elif a == "upgraded": t["upgraded"] = True
        elif a in ("vehicle",): t["trait"] = "vehicle"
        elif a in ("heroism", "villainy", "vigilance", "command", "aggression", "cunning"): t["aspect"] = a
        else: t["trait"] = a  # e.g. "rebel", "trooper", "tusken", "force"
    if True:
        mmin = re.fullmatch(r"with (\d+) or more (remaining hp|hp|power|cost)", tail) or \
            re.fullmatch(r"that costs (\d+) or more()", tail)
        mwo = re.match(r"^without an? (experience|shield) token on it$", tail)
        if mmin:
            field = {"remaining hp": "min_hp", "hp": "min_hp", "power": "min_power", "cost": "min_cost", "": "min_cost"}[mmin[2]]
            t[field] = int(mmin[1])
            tail = ""
        elif mwo:
            t["without_token"] = mwo.group(1)
            tail = ""
        m3 = re.match(r"^with (\d+) or less (remaining hp|hp|power|cost)$", tail) or \
             re.match(r"^that costs (\d+) or less()$", tail)
        m4 = re.match(r"^in (?:this|the) (ground|space) arena$", tail)
        if m3:
            key = {"remaining hp": "max_hp", "hp": "max_hp", "power": "max_power", "cost": "max_cost", "": "max_cost"}[m3.group(2)]
            t[key] = int(m3.group(1))
        elif m4:
            t["arena"] = m4.group(1)
            t.pop("printed_arena_in_one_lane", None)
        elif tail in ("in this arena", "in the same arena"):
            t["same_arena"] = True
        elif tail == "you control":
            t["side"] = "friendly"
        elif tail == "an opponent controls":
            t["side"] = "enemy"
        elif (keyword := re.fullmatch(r"with (sentinel|hidden|overwhelm|saboteur|grit|ambush)", tail)):
            t["keyword"] = keyword[1]
        elif tail in ("with shielded", "with a bounty"):
            t["keyword"] = "shielded" if tail == "with shielded" else "bounty"
        elif tail == "with one or more keywords":
            t["has_keyword"] = True
        elif tail == "with no abilities":
            t["no_abilities"] = True
        elif keyword_count := re.fullmatch(r"with (\d+) or more different keywords", tail):
            t["min_keyword_count"] = int(keyword_count[1])
        elif exact_power := re.fullmatch(r"with (\d+) power", tail):
            t["min_power"] = t["max_power"] = int(exact_power[1])
        elif tail == "":
            pass
        else:
            return None
    return t


TOKEN_NAMES = {"battle droid": "battle_droid", "clone trooper": "clone_trooper", "tie fighter": "tie_fighter",
               "x-wing": "x_wing", "spy": "spy", "mandalorian": "mandalorian", "credit": "credit",
               "beast": "beast"}

# ---------------------------------------------------------------------------
# sentence -> effect


def compile_sentence(s: str) -> list | None:
    s = s.strip().rstrip(".").strip()
    if not s:
        return []
    low = s.lower()
    opt = False
    if low.startswith("you may "):
        opt = True
        s = s[8:]
        low = low[8:]

    def wrap(eff):
        if opt:
            eff["optional"] = True
            if "t" in eff and eff["t"].get("s") == "choose":
                eff["t"]["opt"] = True
        return [eff]

    if m := re.fullmatch(r"(ready|exhaust) (a|\d+) (?:(ready) )?(?:(friendly|enemy) )?resources?", low):
        if m[1] == "exhaust" or m[4] == "friendly":
            return wrap({"op": "choose_resources", "exhaust": m[1] == "exhaust",
                         "side": m[4] or "any", "n": num(m[2])})
    if low == "discard your hand":
        return wrap({"op": "discard", "keep": 0})
    if low == "discard a card":
        return wrap({"op": "discard", "n": 1})
    if low == "defeat an enemy credit token":
        return wrap({"op": "defeat_credit", "if": {"enemy_credit": True}})
    if low == "take control of an enemy credit token":
        return wrap({"op": "defeat_credit", "transfer": True, "if": {"enemy_credit": True}})
    if low == "each enemy unit loses the force trait for this phase":
        return wrap({"op": "lose_trait", "trait": "force", "dur": "phase", "t": parse_target("each enemy unit")})
    if m := re.fullmatch(r"(an opponent|each player) creates? (a|\d+) (beast|battle droid|credit) tokens?", low):
        effect = {"op": "token", "name": TOKEN_NAMES[m[3]], "n": num(m[2]), "who": "opponent"}
        return [dict(effect, who="self"), effect] if m[1] == "each player" else wrap(effect)
    if low == "each player resources the top card of their deck":
        return [{"op": "resource_top"}, {"op": "resource_top", "who": "opponent"}]
    if low == "each opponent may ready a unit":
        return [{"op": "ready", "t": {**parse_target("a unit"), "opt": True}, "chooser": "opponent"}]
    if low == "an opponent may give an experience token to a unit":
        return [{"op": "experience", "t": {**parse_target("a unit"), "opt": True}, "chooser": "opponent"}]
    if low == "an opponent heals 1 damage from their base":
        return wrap({"op": "heal", "n": 1, "t": {"s": "enemy_base"}})
    if disclosure := re.fullmatch(r"disclose ((?:(?:vigilance|command|aggression|cunning|heroism|villainy) ?)+)", low):
        return [{"op": "disclose", "aspects": disclosure[1].split(), "optional": opt}]
    if low == "reveal an event from your hand":
        return [{"op": "disclose", "kind": "event", "optional": opt}]
    if low == "ready a unit that didn't attack or enter play this phase":
        return wrap({"op": "ready", "t": {**parse_target("a unit"), "idle_this_phase": True}})
    if low == "you and an opponent each draw 2 cards":
        return [{"op": "draw", "n": 2, "who": "all"}]
    if entry := re.fullmatch(r"the next unit you play this phase(?: with (\d+) or less (?:printed )?power)? enters play ready", low):
        effect = {"op": "modify_next_unit", "ready": True}
        if entry[1]:
            effect["max_power"] = int(entry[1])
        return wrap(effect)
    if entry := re.fullmatch(r"the next unit you play this phase gains (ambush|hidden|shielded)(?: for this phase)?", low):
        return wrap({"op": "modify_next_unit", "keyword": entry[1]})
    if low == "bases can't be healed for this phase":
        return wrap({"op": "prevent_base_heal"})
    if low == "an opponent deals 1 damage to a unit":
        return [{"op": "damage", "n": 1, "chooser": "opponent", "t": parse_target("a unit")}]
    if low == "create 2 beast tokens and ready 1 of them":
        return [{"op": "token", "name": "beast", "n": 2, "ready_count": 1}]
    if low == "give 2 experience tokens to a battle droid token":
        return [{"op": "experience", "n": 2, "t": {"s": "choose", "kind": "unit", "name": "battle droid", "token": True}}]
    if low == "attack with a unit, even if it's exhausted. it can't attack bases for this attack":
        return [{"op": "attack_with", "t": {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True,
                                             "allow_exhausted": True, "units_only": True}}]
    if low == "defeat an enemy unit with a shield token on it":
        return [{"op": "defeat", "t": {**parse_target("an enemy unit"), "has_shield_token": True}}]
    if low in ("this unit captures a non-leader unit", "a friendly unit captures a non-leader unit"):
        return [{"op": "capture", "source_captures": low.startswith("this"), "same_arena": False, "allow_friendly": True}]
    if arena := re.fullmatch(r"give each (ground|space) unit sentinel and overwhelm for this phase", low):
        target = {"s": "each", "kind": "unit", "arena": arena[1]}
        return [{"op": "gain_kw", "kw": kw, "dur": "phase", "t": target} for kw in ("sentinel", "overwhelm")]
    if ready := re.fullmatch(r"ready up to (\d+) resources", low):
        return [{"op": "choose_ready_resources", "n": int(ready[1])}]
    if low == "each opponent may ready a resource":
        return [{"op": "choose_ready_resources", "n": 1, "who": "opponent"}]
    if low == "that unit can't ready while this unit is in play":
        return [{"op": "prevent_ready", "while_source": True, "t": {"s": "it"}}]
    if low == "that unit can't ready during this regroup phase":
        return [{"op": "prevent_ready", "dur": "regroup", "t": {"s": "it"}}]
    if movement := re.fullmatch(r"move (this unit|a (?:ground|space) unit) to the (ground|space) arena", low):
        return wrap({"op": "move_arena", "arena": movement[2], "t": parse_target(movement[1])})
    discount = re.fullmatch(r"(?:the next|each of the next (\d+)) (.+?) you play this phase costs? (\d+) less", low)
    if discount:
        selector = compile_play_filter(discount.group(2))
        if selector is not None:
            return wrap({"op": "discount_next", "filter": selector, "n": int(discount.group(3)),
                         "uses": int(discount.group(1) or 1)})

    if low in ("attack with attached unit", "attack with this unit"):
        return wrap({"op": "attack_with", "t": {"s": "attached" if "attached" in low else "self"}})
    if low == "put a non-vehicle unit from your discard pile on top of your deck":
        return wrap({"op": "recover", "kind": "unit", "not_trait": "vehicle", "destination": "deck"})
    if low == "play it again from your discard pile for free":
        return wrap({"op": "play_from_hand", "kind": "event", "source_zone": "discard", "only_selected": True, "free": True})
    if low == "put a card from your hand on top of your deck":
        return wrap({"op": "_bottom_from_hand", "top": True})
    phase_targets = {
        "ready a unit that was damaged this phase": ("ready", "damaged_this_phase"),
        "defeat a unit that dealt damage to a base this phase": ("defeat", "damaged_a_base"),
    }
    if low in phase_targets:
        op, qualification = phase_targets[low]
        return wrap({"op": op, "t": {**parse_target("a unit"), qualification: True}})
    if low in ("put this card into play as a resource", "put this unit into play as a resource"):
        return wrap({"op": "resource_self"})
    if low == "defeat a friendly resource":
        return wrap({"op": "_choose_defeat_resource"})
    if low in ("return a resource you control to its owner's hand", "return a friendly resource to its owner's hand"):
        return wrap({"op": "_return_resource"})
    if bottom := re.fullmatch(r"put a (?:(clone) unit|(aggression) card|(card)) from your discard pile on the bottom of your deck", low):
        effect = {"op": "recover", "destination": "deck", "bottom": True}
        if bottom[1]:
            effect.update(kind="unit", trait=bottom[1])
        if bottom[2]:
            effect["aspect"] = bottom[2]
        return wrap(effect)
    if recover := re.fullmatch(r"return (.+) from (your discard pile|a discard pile) to (?:your|its owner's) hand", low):
        description = recover[1]
        was_defeated = description.endswith((" that was defeated this phase", " that were defeated this phase"))
        description = re.sub(r" that (?:was|were) defeated this phase$", "", description)
        target = {"kind": "event"} if description == "an event" else parse_target(description)
        if target and target["kind"] in {"unit", "upgrade", "event"}:
            effect = {"op": "recover", "kind": target["kind"], "other_discard": recover[2] == "a discard pile"}
            if was_defeated:
                effect["defeated_this_phase"] = True
            if target.get("s") == "each":
                effect["count"] = 999
            for key in ("trait", "not_trait", "max_cost", "count", "upto", "unique"):
                if key in target:
                    effect[key] = target[key]
            return wrap(effect)
    if low in ("it doesn't ready during the next regroup phase", "this unit doesn't ready during the next regroup phase"):
        return wrap({"op": "skip_regroup_ready", "t": {"s": "it" if low.startswith("it ") else "self"}})
    if low == "heal all damage from him and give a shield token to him":
        return [{"op": "heal", "all_damage": True, "t": {"s": "attached"}},
                {"op": "shield", "t": {"s": "attached"}}]
    if low == "reveal the top card of your deck":
        return wrap({"op": "reveal_top"})
    if low == "discard a card from the defending player's deck":
        return wrap({"op": "mill", "n": 1, "who": "defending_player"})
    if low == "exhaust a resource that player controls":
        return wrap({"op": "exhaust_defender_resource"})
    if low == "search your deck for a card and draw it":
        return [{"op": "search", "whole_deck": True, "reveal_selected": False}]
    search = compile_deck_draw_search(low)
    if search is not None:
        return wrap(search)
    search = compile_deck_play_search(low)
    if search is not None:
        return wrap(search)
    if low == "defeat this upgrade":
        return wrap({"op": "defeat", "t": {"s": "self"}})
    if low == "while this unit is in play, the chosen unit gets +1/+0 and gains saboteur":
        return [{"op": "linked_bonus", "t": {"s": "it"}, "p": 1, "kw": "saboteur"}]
    if low == "play a non-villainy unit that costs less than the returned unit from your hand for free":
        return [{"op": "play_from_hand", "kind": "unit", "cheaper_than_returned": True, "free": True,
                 "exclude_aspect": "villainy", "if_did": True}]
    m = re.fullmatch(r"choose (.+)", low)
    if m and (target := parse_target(m[1])):
        return wrap({"op": "select", "t": target})
    m = re.fullmatch(r"heal up to (\d+) damage from (.+)", low)
    if m and (target := parse_target(m[2])):
        return [{"op": "heal_up_to", "n": int(m[1]), "t": target}]
    if low in ("an opponent takes control of this unit", "have an opponent take control of this unit"):
        return wrap({"op": "take_control", "who": "opponent", "t": {"s": "self"}})
    if low == "an opponent takes control of it":
        return wrap({"op": "take_control", "who": "opponent", "t": {"s": "it"}, "if_did": True})
    m = re.fullmatch(r"take control of (.+?)( and ready it)?", low)
    if m:
        phrase = m[1].removesuffix(" with a weakness token on it")
        target = parse_target(phrase)
        if target and target.get("kind") == "unit" and (target.get("nonleader") or target.get("token")):
            if phrase != m[1]:
                target["with_token"] = "weakness"
            return wrap({"op": "take_control", "t": target, "ready": bool(m[2])})
    if low in ("at the start of the regroup phase, its owner takes control of it",
               "at the start of the regroup phase, that token unit's owner takes control of it",
               "at the start of the next regroup phase, its owner takes control of it"):
        return [{"op": "_mod_control_return"}]
    if low in ("exhaust this unit", "exhaust this leader"):
        return wrap({"op": "exhaust", "t": {"s": "self"}})
    if low in ("a friendly unit captures an enemy non-leader unit", "a friendly unit captures an enemy non-leader unit in the same arena"):
        return wrap({"op": "capture", "same_arena": low.endswith("in the same arena")})
    m = re.fullmatch(r"pay (\d+)", low)
    if m:
        return wrap({"op": "pay_resources", "n": int(m.group(1))})
    m = re.fullmatch(r"deal (\d+) indirect damage to (a player|(?:each|an) opponent|the defending player)", low)
    if m:
        return wrap({"op": "indirect_damage", "n": int(m.group(1)),
                     "player": {"a player": "choose", "the defending player": "defender"}.get(m.group(2), "opponent")})
    if low == "deal indirect damage equal to this unit's power to the defending player":
        return wrap({"op": "indirect_damage", "amount": "source_power", "player": "defender"})
    if low == "deal indirect damage to a player equal to the number of vehicle units you control":
        return wrap({"op": "indirect_damage", "amount": "friendly_vehicles", "player": "choose"})
    if low == "exhaust each unit damaged this way":
        return wrap({"op": "exhaust", "t": {"s": "indirect_units"}})

    m = re.fullmatch(r"return (?:a|an) (?:(\w+) )?(unit|event|upgrade|card) from your discard pile to your hand", low)
    if m:
        return wrap({"op": "recover", "kind": m.group(2), "trait": m.group(1) or ""})
    if low in ("put this event into play as a resource", "resource this card"):
        return wrap({"op": "resource_self"})
    if low in ("resource this unit", "resource this unit from its owner's discard pile",
               "put this unit into play as a resource", "put this unit into play as a resource and ready it"):
        return wrap({"op": "resource_self", "ready": low.endswith("and ready it")})
    if low in ("resource the top card of your deck", "put the top card of your deck into play as a resource",
               "put the top card of your deck into play as a resource and ready it"):
        return wrap({"op": "resource_top", "ready": low.endswith("and ready it")})
    if low == "look at an opponent's hand":
        return wrap({"op": "reveal_hand", "who": "opponent"})
    if low == "an opponent chooses a unit they control. defeat that unit":
        return wrap({"op": "opponent_defeat"})

    if low == "defeat all units":
        return wrap({"op": "defeat", "t": {"s": "each", "kind": "unit"}})
    if low == "that unit can't ready this round":
        return [{"op": "prevent_ready", "t": {"s": "it"}}]
    if low == "that unit's controller draws a card":
        return [{"op": "draw", "who": "selected_controller", "if_did": True}]
    if low == "that player discards a card from their hand":
        return [{"op": "discard", "who": "selected_player"}]
    if low == "choose a player":
        return [{"op": "choose_player"}]
    m = re.fullmatch(r"they draw (a|an|one|two|three|\d+) cards?", low)
    if m:
        return [{"op": "draw", "n": num(m[1]), "who": "selected_player"}]
    m = re.fullmatch(r"look at an opponent's hand and discard (a card|a non-unit card|an event|a unit) from it", low)
    if m:
        kinds = {"a card": "card", "a non-unit card": "non-unit", "an event": "event", "a unit": "unit"}
        return [{"op": "discard", "who": "opponent", "chooser": "self", "kind": kinds[m[1]], "look_at_hand": True}]

    m = re.match(r"^deal (\d+) damage to (.+)$", low)
    if m and parse_target(m.group(2)):
        return wrap({"op": "damage", "n": int(m.group(1)), "t": parse_target(m.group(2))})
    m = re.fullmatch(r"(an?(?:other)? friendly (?:[a-z ]+ )?unit) deals damage equal to its power to (.+)", low)
    if m and (source := parse_target(m[1])) and (target := parse_target(m[2])):
        return [{"op": "select", "t": source}, {"op": "damage_from_it", "if_did": True, "t": target}]
    if low == "a friendly unit deals damage to an enemy unit equal to the amount of damage on the friendly unit plus 1":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "damage_from_it", "amount": "damage_plus_one", "if_did": True,
                 "t": parse_target("an enemy unit")}]
    if low == "that unit deals damage equal to its power to an enemy unit in the same arena":
        return [{"op": "damage_from_it", "if_did": True,
                 "t": {**parse_target("an enemy unit"), "arena_of_it": True}}]
    m = re.match(r"^deal (\d+) damage to (.+) and (\d+) damage to (.+)$", low)
    if m:
        t1, t2 = parse_target(m.group(2)), parse_target(m.group(4))
        if t1 and t2:
            if m.group(4).startswith("another "):
                t2.pop("other", None)
                t2["not_it"] = True
            first = wrap({"op": "damage", "n": int(m.group(1)), "t": t1})
            second = {"op": "damage", "n": int(m.group(3)), "t": t2}
            if opt:
                second["if_did"] = True
            return first + [second]
    m = re.match(r"^heal (\d+) damage from (.+)$", low)
    if m:
        t = parse_target(m.group(2))
        return wrap({"op": "heal", "n": int(m.group(1)), "t": t}) if t else None
    m = re.match(r"^heal all damage from (.+)$", low)
    if m:
        t = parse_target(m.group(1))
        return wrap({"op": "heal", "n": 999, "t": t}) if t else None
    m = re.match(r"^draw (a|an|one|two|three|\d+) cards?$", low)
    if m:
        return wrap({"op": "draw", "n": num(m.group(1))})
    if low == "each player draws a card":
        return wrap({"op": "draw", "n": 1, "who": "all"})
    m = re.match(r"^discard (a|one|two|\d+) cards? from your deck$", low)
    if m:
        return wrap({"op": "mill", "n": num(m.group(1))})
    m = re.fullmatch(r"discard (a|one|two|\d+) cards? from an opponent's deck", low)
    if m:
        return wrap({"op": "mill", "n": num(m.group(1)), "who": "opponent"})
    if low == "an opponent discards a random card from their hand":
        return wrap({"op": "discard", "n": 1, "who": "opponent", "random": True})
    m = re.match(r"^discard (a|one|two|\d+) cards? from your hand$", low)
    if m:
        return wrap({"op": "discard", "n": num(m.group(1)), "who": "self"})
    m = re.match(r"^each opponent discards (a|one|two|\d+) cards? from their hand$", low) or \
        re.match(r"^an opponent discards (a|one|two|\d+) cards? from their hand$", low)
    if m:
        return wrap({"op": "discard", "n": num(m.group(1)), "who": "opponent"})
    m = re.match(r"^give (a|an|one|two|three|\d+) (shield|experience|advantage|weakness) tokens? to (.+)$", low)
    if m:
        t = parse_target(m.group(3))
        return wrap({"op": m.group(2), "n": num(m.group(1)), "t": t}) if t else None
    if dual := re.fullmatch(r"give (?:a|an) (shield|experience|advantage|weakness) token and (?:a|an) (shield|experience|advantage|weakness) token to (.+)", low):
        target = parse_target(dual[3])
        if target and target.get("count", 1) == 1:
            return [{"op": "give_pair", "tokens": [dual[1], dual[2]], "t": {**target, **({"opt": True} if opt else {})}}]
    m = re.match(r"^give (.+?) (a|an|one|two|three|\d+) (shield|experience|advantage|weakness) tokens?$", low)
    if m:
        t = parse_target(m.group(1))
        return wrap({"op": m.group(3), "n": num(m.group(2)), "t": t}) if t else None
    m = re.match(r"^(exhaust|ready|defeat) (.+)$", low)
    if m and not m.group(2).startswith(("a resource", "this leader", "your")):
        t = parse_target(m.group(2))
        return wrap({"op": m.group(1), "t": t}) if t else None
    m = re.match(r"^ready (a|one|two|\d+) (?:friendly )?resources?$", low)
    if m:
        return wrap({"op": "ready_resource", "n": num(m.group(1))})
    m = re.match(r"^return (.+?) to (?:its|their) owner's hand$", low)
    if m:
        t = parse_target(m.group(1))
        return wrap({"op": "bounce", "t": t}) if t else None
    m = re.match(r"^(.+?) gets? ([+-]\d+)/([+-]\d+) for this (phase|attack)$", low) or \
        re.match(r"^give (.+?) ([+-]\d+)/([+-]\d+) for this (phase|attack)$", low)
    if m:
        t = parse_target(m.group(1))
        return wrap({"op": "buff", "p": int(m.group(2)), "h": int(m.group(3)), "dur": m.group(4), "t": t}) if t else None
    m = re.match(r"^(.+?) gains? (sentinel|saboteur|overwhelm|grit|ambush|hidden|raid \d+|restore \d+) (?:for )?this (phase|attack)$", low) or \
        re.match(r"^give (.+?) (sentinel|saboteur|overwhelm|grit|ambush|hidden|raid \d+|restore \d+) (?:for )?this (phase|attack)$", low)
    if m:
        t = parse_target(m.group(1))
        kw = m.group(2).split()
        eff = {"op": "gain_kw", "kw": kw[0], "dur": m.group(3), "t": t}
        if len(kw) > 1:
            eff["v"] = int(kw[1])
        return wrap(eff) if t else None
    m = re.match(r"^(.+?) loses (sentinel) for this phase$", low)
    if m:
        t = parse_target(m.group(1))
        return wrap({"op": "lose_kw", "kw": m.group(2), "dur": "phase", "t": t}) if t else None
    m = re.fullmatch(r"create (a|an|one|two|three|\d+) (battle droid|clone trooper|tie fighter|x-wing|spy|mandalorian|credit|beast) tokens?( and ready (?:it|them))?", low)
    if m:
        effect = {"op": "token", "name": TOKEN_NAMES[m[2]], "n": num(m[1])}
        if m[3]:
            if effect["name"] == "credit":
                return None
            effect["ready"] = True
        return wrap(effect)
    if m := re.fullmatch(r"create another (battle droid|clone trooper|tie fighter|x-wing|spy|mandalorian|beast) token", low):
        return wrap({"op": "token", "name": TOKEN_NAMES[m[1]]})
    # "Play a [Trait] unit|event|card from your hand [(paying its cost)]"
    m = re.match(r"^play (a|an|2) ((?:[a-z-]+ )*?)(unit|event|card|upgrade|non-unit card)s?( that costs (\d+) or less)?( with (\d+) or less power)? from your hand(.*)$", low)
    if m:
        words = trait_words(m.group(2))
        eff = {"op": "play_from_hand", "kind": m.group(3).removesuffix(" card"), "count": 2 if m.group(1) == "2" else 1}
        aspects = {"heroism", "villainy", "vigilance", "command", "aggression", "cunning"}
        for w in words:
            if w in aspects:
                eff["aspect"] = w
            elif w == "non-unit":
                eff["kind"] = "non-unit"
            else:
                eff.setdefault("traits_any", []).append(w.rstrip(","))
        if "or" in eff.get("traits_any", []):
            eff["traits_any"] = [w for w in eff["traits_any"] if w != "or"]
        if m.group(5):
            eff["max_cost"] = int(m.group(5))
        if m.group(7):
            eff["max_power"] = int(m.group(7))
        rest = m.group(8)
        if "ignoring its aspect penalties" in rest or "ignoring its" in rest:
            eff["ignore_aspects"] = True
        mm = re.search(r"it costs (\d+) less", rest)
        if mm:
            eff["discount"] = int(mm.group(1))
        if "enters play ready" in rest:
            eff["ready"] = True
        if "give it ambush" in rest:
            eff["gain_kw"] = "ambush"
        leftover = re.sub(r"\(paying (?:its|their) costs?\)|, ignoring its aspect penalties|ignoring its aspect penalties|"
                          r"\. it costs \d+ less|it costs \d+ less|\. it enters play ready|and give it ambush for this phase|"
                          r"(?:one at a time, )|[ .,]", "", rest)
        if leftover:
            return None
        return wrap(eff)
    m = re.match(r"^it costs (\d+) less$", low)
    if m:
        return [{"op": "_mod_last_play", "discount": int(m.group(1))}]
    m = re.match(r"^it enters play ready$", low)
    if m:
        return [{"op": "_mod_last_play", "ready": True}]
    if re.match(r"^attack with (?:a|an|another) ", low):
        t = parse_target(low.removeprefix("attack with "))
        if t and t.get("kind") == "unit" and t.get("side") != "enemy" and t.get("s") == "choose":
            t.update(side="friendly", ready=True, can_attack=True)
            return wrap({"op": "attack_with", "t": t})
    m = re.match(r"^either (.+?),? or (.+)$", low)
    if m:
        opts = []
        for part in (m.group(1), m.group(2)):
            c = compile_sentence(part[0].upper() + part[1:])
            if c is None:
                return None
            opts.append({"label": part[0].upper() + part[1:], "effects": c})
        return [{"op": "choose_one", "options": opts, "who": "self", "optional": opt}]
    m = re.match(r"^use the force$", low)
    if m:
        return wrap({"op": "use_force"})
    m = re.match(r"^the force is with you$", low)
    if m:
        return wrap({"op": "force_token"})
    return None


SPLIT_SENT = re.compile(r"(?<=[.!])\s+(?=[A-Z])")


def compile_condition(phrase: str) -> dict | None:
    p = phrase.lower().strip()
    if exhausted := re.fullmatch(r"you control (\d+) or more exhausted units", p):
        return {"exhausted_units_min": int(exhausted[1])}
    if p == "the force is with you":
        return {"force_token": True}
    if m := re.fullmatch(rf"you control an? ({PLANET_TRAITS}) base", p):
        return {"base_trait": m[1]}
    if m := re.fullmatch(rf"you control (another \w+ unit) or an? ({PLANET_TRAITS}) base", p):
        return {"any": [compile_condition("you control " + m[1]), {"base_trait": m[2]}]}
    if p == "you control an upgraded base":
        return {"base_upgraded": True}
    if leave := re.fullmatch(r"an? (?:(friendly|enemy) )?unit left play this phase", p):
        return {"units_left_play": leave[1] or "any"}
    if p == "it's the first round of the game":
        return {"round_is": 1}
    if p == "a leader unit has been defeated this phase":
        return {"leader_defeated_this_phase": True}
    if p == "this unit is attacking an exhausted unit that didn't enter play this round":
        return {"exhausted_older_defender": True}
    if p in ("you've attacked with a token unit this phase", "you attacked with a token unit this phase"):
        return {"attacked_trait": "", "attacked_token": True}
    if match := re.fullmatch(r"(?:you've|you) dealt (?:(\d+) or more )?damage to an enemy base this phase", p):
        return {"enemy_base_damage_dealt": int(match[1] or 1)}
    if p == "an enemy unit has attacked your base this phase":
        return {"your_base_attacked": True}
    if p == "an opponent controls more space units than you":
        return {"fewer_units_in": "space"}
    if p == "you control more space units than an opponent":
        return {"more_units_in": "space"}
    if p == "another friendly unit entered play this phase":
        return {"other_friendly_unit_entered": True}
    if p == "you control a unique separatist card":
        return {"unique_trait_card": "separatist"}
    if p == "an opponent controls an endor, kashyyyk, naboo, or tatooine base":
        return {"enemy_base_traits": ["endor", "kashyyyk", "naboo", "tatooine"]}
    if cards := re.fullmatch(r"an opponent played (\d+) or more cards this phase", p):
        return {"enemy_cards_played_min": int(cards[1])}
    if p == "you control no other fighter units":
        return {"not": {"control": parse_target("another friendly fighter unit")}}
    if p == "you control another resistance card":
        return {"any": [{"control": {"kind": kind, "side": "friendly", "trait": "resistance", "other": True}}
                        for kind in ("unit", "upgrade", "leader", "base")]}
    if p in ("you control a ground unit and a space unit", "you control a unit in each arena"):
        return {"both_arenas": True}
    if p == "you control no token units":
        return {"not": {"control": parse_target("a friendly token unit")}}
    if p in ("this unit is upgraded", "this unit has a pilot on it"):
        return {"upgraded": True} if p.endswith("upgraded") else {"piloted": True}
    if m := re.fullmatch(r"this unit has (\d+) or more power", p):
        return {"source_min_power": int(m[1])}
    if m := re.fullmatch(r"this unit has (\d+) or more remaining hp", p):
        return {"source_min_hp": int(m[1])}
    if p == "it's a clone":
        return {"selected_trait": "clone"}
    if p in ("you control more units than an opponent", "you control fewer units than an opponent"):
        return {"compare_units": "more" if " more " in p else "fewer"}
    if p == "each resource you control is exhausted":
        return {"all_resources_exhausted": True}
    if m := re.fullmatch(r"you have (\d+) or more cards in your hand", p):
        return {"hand_min": int(m[1])}
    if p == "you have more cards in hand than an opponent":
        return {"more_hand_cards": True}
    if p == "there are at least 3 aspects among other friendly units":
        return {"other_unit_aspects_min": 3}
    if m := re.fullmatch(r"a base has (\d+) or more damage on it", p):
        return {"any_base_damage_min": int(m[1])}
    if m := re.fullmatch(r"your base has (\d+) or more damage on it", p):
        return {"own_base_damage_min": int(m[1])}
    if p == "your base has more damage on it than an enemy base":
        return {"own_base_more_damaged": True}
    if p == "an opponent controls no ground units":
        return {"not": {"control": parse_target("an enemy ground unit")}}
    if p == "an enemy unit has a bounty":
        return {"control": {**parse_target("an enemy unit"), "keyword": "bounty"}}
    if p == "you control poe dameron":
        return {"any": [{"control": {"kind": kind, "side": "friendly", "name": "poe dameron"}}
                        for kind in ("unit", "leader")]}
    if p == "you played this unit from your hand":
        return {"played_from_hand": True}
    if m := re.fullmatch(r"it has (\d+) or more damage on it", p):
        return {"selected_min_damage": int(m[1])}
    if m := re.fullmatch(r"an enemy unit is (damaged|exhausted|upgraded)", p):
        return {"control": parse_target(f"an enemy {m[1]} unit")}
    if m := re.fullmatch(r"(?:you control|an opponent controls) (\d+) or more (.+ units?|units)", p):
        if t := parse_target("a " + m[2].removesuffix("s")):
            t.update(side="friendly" if p.startswith("you ") else "enemy", s="count")
            return {"control": t, "min": int(m[1])}
    if m := re.fullmatch(r"an opponent controls (.+ unit)", p):
        if t := parse_target(m[1]):
            t.update(side="enemy", s="count")
            return {"control": t}
    if p in ("you control a force unit or upgrade", "you control a force unit or a force upgrade"):
        return {"any": [compile_condition("you control a force unit"), compile_condition("you control a force upgrade")]}
    if p == "you control a force leader":
        return {"leader_trait": "force"}
    if p in ("you control jabba the hutt", "you control emperor palpatine", "you control padm� amidala", "you control padmé amidala"):
        return {"controls_name": p.removeprefix("you control ").replace("padm�", "padmé")}
    if p == "you control boba fett or jango fett":
        return {"any": [{"controls_name": name} for name in ("Boba Fett", "Jango Fett")]}
    if p in ("attached unit is luke skywalker", "attached unit is darth vader"):
        return {"attached_name": p.removeprefix("attached unit is ")}
    if p == "you control grand moff tarkin":
        return {"controls_name": "Grand Moff Tarkin"}
    if p == "it's aggression":
        return {"revealed_aspect": "aggression"}
    if p == "it's not a unit":
        return {"revealed_kind_not": "unit"}
    if p in ("it's an event", "you discarded an upgrade this way"):
        return {"discarded_kind": "event" if p.startswith("it's") else "upgrade"}
    m = re.match(r"^you attacked with an? ((?:[a-z-]+ )*?)unit this phase$", p)
    if m:
        return {"attacked_trait": m.group(1).strip().replace("non-token ", "")}
    m = re.match(r"^you played an? ((?:[a-z-]+ )*?)card this phase$", p)
    if m:
        traits = m.group(1).strip().split(" or ")
        return {"played_trait": traits[0]} if len(traits) == 1 else {"any": [{"played_trait": trait} for trait in traits]}
    m = re.match(r"^an? friendly ((?:[a-z-]+ )*?)unit was defeated this phase$", p)
    if m:
        return {"friendly_defeated_trait": m.group(1).strip()}
    m = re.match(r"^(\d+|two) or more friendly units were defeated this phase$", p)
    if m:
        return {"friendly_defeated_min": 2 if m.group(1) == "two" else int(m.group(1))}
    m = re.match(r"^you control (.+)$", p)
    if m:
        t = parse_target(m.group(1))
        if t and t.get("kind") in {"unit", "upgrade"}:
            t["side"] = "friendly"
            t["s"] = "count"
            return {"control": t, "min": t.pop("count", 1)}
    m = re.match(r"^you control (\d+|two|three|four) or more (.+)$", p)
    if m:
        t = parse_target("a " + m.group(2).rstrip("s"))
        if t:
            t["side"] = "friendly"; t["s"] = "count"
            return {"control": t, "min": num(m.group(1))}
    m = re.fullmatch(r"an enemy unit (?:was|has been) defeated this phase", p)
    if m:
        return {"enemy_defeated_this_phase": True}
    m = re.match(r"^(?:you have|you control) the initiative$", p)
    if m:
        return {"has_initiative": True}
    if p in ("you control fewer resources than an opponent", "an opponent controls more resources than you"):
        return {"fewer_resources": True}
    if p == "a base is damaged this way":
        return {"indirect_base_hit": True}
    if p == "you have fewer cards in hand than an opponent":
        return {"fewer_hand_cards": True}
    m = re.match(r"^it's damaged$|^this unit is damaged$", p)
    if m:
        return {"selected_damaged": True} if p == "it's damaged" else {"self_damaged": True}
    m = re.fullmatch(r"it's an? ([a-z]+) unit", p)
    if m:
        return {"selected_unique": True} if m[1] == "unique" else {"selected_trait": m[1]}
    return None


def compile_deck_draw_search(text: str) -> dict | None:
    if text == "search the top 8 cards of your deck for a card and resource it":
        return {"op": "search", "n": 8, "destination": "resource"}
    ordered = re.fullmatch(r"search the top (\d+) cards of your deck for up to (\d+) (.+? units), reveal them, and put them on top of your deck in any order", text)
    if ordered and (selector := parse_target("a " + ordered[3])):
        return {"op": "search", "n": int(ordered[1]), "count": int(ordered[2]),
                "filter": selector, "destination": "deck_top"}
    search = re.fullmatch(r"search (?:the top (\w+) cards of )?your deck for (a|an|(?:up to )?(?:\d+|one|two|three|four|five)) (.+?)"
                          r"(, reveal (?:it|them),?)? and draw (?:it|them)", text)
    if not search:
        return None
    scope, amount, what, reveal = search.groups()
    filters = {
        "vigilance, aggression, or cunning unit": {"kind": "unit", "aspects_any": ["vigilance", "aggression", "cunning"]},
        "bounty hunter, item, or transport card": {"traits_any": ["bounty hunter", "item", "transport"]},
        "mandalorian and/or upgrade cards": {"any_of": [{"trait": "mandalorian"}, {"kind": "upgrade"}]},
        "unit that shares an aspect with a friendly unit": {"kind": "unit", "shared_aspect": True},
        "card that shares a trait with a unit you control": {"shared_trait": True},
        "non-unit cards": {"kind": "non-unit"},
    }.get(what)
    if filters is None:
        if what.endswith(("card", "cards")):
            qualifier = re.sub(r"(?:^| )cards?$", "", what)
            if qualifier and not (re.fullmatch(r"[a-z]+", qualifier) or qualifier in MULTIWORD_TRAITS):
                return None
            filters = compile_play_filter(qualifier + " card") if qualifier else {}
        elif event := re.fullmatch(r"([a-z]+) event", what):
            filters = compile_play_filter(event[0])
        else:
            filters = parse_target("a " + what)
        if filters is None:
            return None
    effect = {"op": "search", "filter": filters, "reveal_selected": bool(reveal),
              "count": 1 if amount in {"a", "an"} else num(amount.split()[-1])}
    if scope:
        effect["n"] = num(scope)
    else:
        effect["whole_deck"] = True
    return effect


def compile_special(sent: str) -> list | None:
    low = sent.lower().rstrip(".")
    if low.startswith("search "):
        return compile_sentence(sent)
    if low == "look at the top card of your deck":
        return [{"op": "scry", "n": 1}]
    if low == "you may put it on the bottom of your deck":
        return []  # folded into scry
    return None


def compile_deck_play_search(text: str) -> dict | None:
    if text == ("search the top 7 cards of your deck for a vehicle and play it. it costs 5 less and enters play ready. "
                "return it to its owner's hand at the end of the phase"):
        return {"op": "search", "n": 7, "filter": {"trait": "vehicle"},
                "play": {"discount": 5, "ready": True, "return_at_phase_end": True}}
    if text == ("search the top 5 cards of your deck for an underworld unit and play it. it costs 4 less and enters play ready. "
                "at the start of the regroup phase, put that unit on the bottom of your deck"):
        return {"op": "search", "n": 5, "filter": {"kind": "unit", "trait": "underworld"},
                "play": {"discount": 4, "ready": True, "bottom_at_regroup": True}}
    if text == ("search the top 5 cards of your deck, or 10 cards instead if this unit is unique, "
                "for a unit that costs 3 or less and play it for free"):
        return {"op": "search", "n": 5, "n_if_unique": 10, "filter": {"kind": "unit", "max_cost": 3},
                "play": {"free": True}}
    multiple = re.fullmatch(r"search the top (\d+) cards of your deck for (any number of|up to \d+) "
                            r"((?:.+? )?units) with combined cost (\d+) or less,? and play each of them for free", text)
    if multiple:
        scope, quantity, units, limit = multiple.groups()
        selector = parse_target("a " + units)
        if selector is not None and selector.get("kind") == "unit":
            return {"op": "search", "n": int(scope), "filter": selector, "play": {"free": True},
                    "count": int(scope) if quantity == "any number of" else int(quantity.split()[-1]),
                    "combined_cost": int(limit)}
    single = re.fullmatch(r"search the top (\d+) cards of your deck for (a (?:.+? )?unit), reveal it, and play it\. it costs (\d+) less", text)
    if single and (selector := parse_target(single[2])):
        return {"op": "search", "n": int(single[1]), "filter": selector, "play": {"discount": int(single[3])}}
    source_power = re.fullmatch(r"search the top (\d+) cards of your deck for a unit that costs the same as or less than this unit's power\. "
                                r"play it for free\. it enters play ready", text)
    if source_power:
        return {"op": "search", "n": int(source_power[1]), "filter": {"kind": "unit"},
                "max_from_source_power": True, "play": {"free": True, "ready": True}}
    damage = re.fullmatch(r"search the top (\d+) cards of your deck for up to (\d+) units that each cost (\d+) or less, "
                          r"play them for free, and deal (\d+) damage to each of them", text)
    if damage:
        return {"op": "search", "n": int(damage[1]), "count": int(damage[2]),
                "filter": {"kind": "unit", "max_cost": int(damage[3])}, "play": {"free": True}, "damage_played": int(damage[4])}
    return None


def inert(effects: list, ok: bool) -> bool:
    if ok or not effects:
        return False
    if any(e["op"] in {"resource_top", "resource_self", "mill", "take_control"} for e in effects):
        return True  # these effects depend on their printed follow-up rules
    first = effects[0]
    if first["op"] == "defeat" and first.get("t", {}).get("s") == "self":
        return True  # keep self-sacrifice with its printed payoff
    return bool(first.get("if_did") or first.get("t", {}).get("s") == "it" or first.get("op", "").startswith("_"))


def compile_body(body: str) -> tuple[list, bool]:
    printed = body.strip().lower().rstrip(".,")
    if printed == "name a trait. enemy cards, including those not in play, lose that trait for this phase":
        return [{"op": "name_enemy_trait"}], True
    if printed == "if you control an endor base, each opponent chooses one: you deal 3 damage to a unit or base they control. ‖ they discard a card from their hand and defeat a resource they control":
        return [{"op": "choose_one", "who": "opponent", "if": {"base_trait": "endor"}, "options": [
            {"label": "Take 3 damage", "effects": [{"op": "damage", "n": 3,
                "t": {**parse_target("a unit or base"), "side": "enemy"}}]},
            {"label": "Discard a card and defeat a resource", "effects": [
                {"op": "discard", "who": "opponent"}, {"op": "defeat_owned_resource", "who": "opponent"}]},
        ]}], True
    if printed == "you may exhaust this leader. if you do, an opponent chooses a unit they control. deal 1 damage to it":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "t": parse_target("an enemy unit"), "chooser": "opponent", "if_did": True}], True
    if printed == "you may choose an opponent. they choose a unit they control. deal 2 damage to it":
        return [{"op": "player_may", "who": "self", "label": "Choose the opponent", "optional": True},
                {"op": "damage", "n": 2, "t": parse_target("an enemy unit"), "chooser": "opponent", "if_did": True}], True
    if printed == "discard a card that costs 3 or more from your hand. if you do, draw a card":
        return [{"op": "discard", "min_cost": 3}, {"op": "draw", "if_did": True}], True
    if printed == "defeat an upgrade on a friendly unit. if you do, search the top 8 cards of your deck for an upgrade that can attach to that unit, reveal it, and play it on that unit. it costs 4 less":
        return [{"op": "defeat", "t": {"s": "choose", "kind": "upgrade", "host_kind": "unit", "host_side": "friendly"},
                 "remember_host": True, "must_defeat": True},
                {"op": "search", "n": 8, "filter": {"kind": "upgrade"}, "play": {"discount": 4},
                 "host_from": "defeated_upgrade_host", "if_did": True}], True
    if printed == "choose a number, then search the top 5 cards of your deck for a card, reveal it, and draw it. if its cost is the chosen number, you may give 3 advantage tokens to a force unit":
        return [{"op": "choose_cost"}, {"op": "search", "n": 5},
                {"op": "advantage", "n": 3, "t": {**parse_target("a force unit"), "opt": True},
                 "if": {"matched_chosen_cost": True}}], True
    if printed == "each friendly unit deals 1 damage to a different enemy unit":
        return [{"op": "assign_unit_damage"}], True
    if printed == "create an x-wing token. you may give a shield token to another unit":
        return [{"op": "token", "name": "x_wing"},
                {"op": "shield", "optional": True, "t": {**parse_target("a unit"), "opt": True, "not_it": True}}], True
    if printed == "give a friendly unit +3/+3 for this phase. give each other friendly unit +1/+1 for this phase":
        return [{"op": "buff", "p": 3, "h": 3, "dur": "phase", "t": parse_target("a friendly unit")},
                {"op": "buff", "p": 1, "h": 1, "dur": "phase",
                 "t": {"s": "each", "kind": "unit", "side": "friendly", "not_it": True}}], True
    if printed == "choose a base. heal 3 damage from each other base":
        return [{"op": "select", "t": parse_target("a base")},
                {"op": "heal", "n": 3, "t": {"s": "each", "kind": "base", "not_it": True}, "if_did": True}], True
    if printed == "return up to 2 friendly resources to their owners' hands":
        return [{"op": "return_resources"}], True
    if printed == "deal 2 damage to a unit. then, deal 2 damage to a base or another unit in the same arena":
        return [{"op": "damage", "n": 2, "t": parse_target("a unit")},
                {"op": "damage", "n": 2, "t": {"s": "choose", "kind": "unit_or_base", "not_it": True, "arena_of_it": True,
                                               "any_base_arena": True}}], True
    if printed == "deal 2 damage to a unit. you may deal 1 damage to another unit in the same arena":
        return [{"op": "damage", "n": 2, "t": parse_target("a unit")},
                {"op": "damage", "n": 1, "optional": True,
                 "t": {**parse_target("a unit"), "opt": True, "not_it": True, "arena_of_it": True}}], True
    if printed == "you may discard a card from your deck. if it's not a unit, deal 2 damage to a ground unit":
        return [{"op": "mill", "n": 1, "optional": True},
                {"op": "damage", "n": 2, "t": parse_target("a ground unit"),
                 "if_did": True, "if": {"not": {"discarded_kind": "unit"}}}], True
    if printed == "discard a card from your deck. if it's aggression, you may deal 1 damage to a ground unit":
        return [{"op": "mill", "n": 1},
                {"op": "damage", "n": 1, "t": {**parse_target("a ground unit"), "opt": True},
                 "optional": True, "if_did": True, "if": {"discarded_aspect": "aggression"}}], True
    if printed == "return a non-leader unit that costs 6 or less to its owner's hand. exhaust each other enemy unit in the same arena":
        return [{"op": "bounce", "t": {**parse_target("a non-leader unit"), "max_cost": 6}},
                {"op": "exhaust", "t": {"s": "each", "kind": "unit", "side": "enemy", "arena_of_it": True}, "if_did": True}], True
    if printed == "choose a base. the next time damage would be dealt to it this phase, prevent that damage":
        return [{"op": "grant_damage_reduction", "n": -1, "once": True, "t": parse_target("a base")}], True
    if printed == "play a force unit from your hand. it gains ambush for this phase. the next time it would be dealt damage this phase, prevent 2 of that damage":
        return [{"op": "play_from_hand", "kind": "unit", "trait": "force", "gain_kw": "ambush", "damage_guard": 2}], True
    if printed == "choose a unique unit. for this phase, if damage would be dealt to that unit, prevent 1 of that damage":
        return [{"op": "grant_damage_reduction", "n": 1, "t": {**parse_target("a unit"), "unique": True}}], True
    if printed == "you may choose another friendly underworld unit. if you do, all damage that would be dealt to this unit during this attack is dealt to the chosen unit instead":
        return [{"op": "redirect_incoming_damage", "t": {**parse_target("another friendly underworld unit"), "opt": True}}], True
    if printed == "you may pay the cost of an upgrade attached to another non-vehicle unit. if you do, take control of that upgrade and attach it to this unit, if able. if it can't attach to this unit, defeat it instead":
        return [{"op": "buy_attached_upgrade", "t": {"s": "choose", "kind": "upgrade", "host_kind": "unit",
                 "other_non_vehicle_host": True, "affordable_printed_cost": True, "opt": True}}], True
    if printed == 'search the top 3 cards of your deck for a ground unit and discard it. then, you may attack with this unit. for this attack, this unit gains the discarded unit\'s abilities':
        return [{"op": "search", "n": 3, "filter": {"kind": "unit", "arena": "ground"}, "destination": "discard"},
                {"op": "attack_with", "t": {"s": "self"}, "optional": True, "copy_searched_unit": True}], True
    if printed == "look at 3 enemy resources. you may defeat 1 of them. if you do, its controller puts the top card of their deck into play as a resource and readies it":
        return [{"op": "inspect_enemy_resources", "n": 3}], True
    if printed == "reveal any number of resources you control. play each unit revealed this way for free":
        return [{"op": "reveal_and_play_resources"}], True
    if printed == 'use any number of "when played" abilities on friendly spectre units':
        return [{"op": "choose_friendly_abilities", "trait": "spectre", "trigger": "when_played"}], True
    if printed == "for each unit you exploited while playing this card, you may deal damage to an enemy unit equal to the power of the exploited unit":
        return [{"op": "damage_from_exploited_units"}], True
    if printed in ("play a separatist card from your hand. it gains exploit 1",
                   "play a separatist card from your hand. it gains exploit 1 for this phase"):
        return [{"op": "play_from_hand", "kind": "card", "trait": "separatist", "grant_exploit": 1}], True
    if printed == "the next separatist card you play this phase gains exploit 3":
        return [{"op": "grant_next_exploit", "n": 3, "trait": "separatist"}], True
    if printed == "play an underworld unit from your hand. if you defeated a credit while paying its cost, that unit gains ambush for this phase":
        return [{"op": "play_from_hand", "kind": "unit", "trait": "underworld", "ambush_if_credit": True}], True
    if printed == "if a friendly heroism unit was defeated this phase, draw a card, heal 2 damage from your base, then flip this leader":
        guard = {"friendly_defeated_aspect": "heroism"}
        return [{"op": "draw", "if": guard}, {"op": "heal", "n": 2, "t": {"s": "own_base"}, "if": guard},
                {"op": "flip_leader_face", "if": guard}], True
    if printed == "if you played a villainy card this phase, create a clone trooper token, deal 2 damage to each enemy base, then flip this leader":
        guard = {"played_aspect": "villainy"}
        return [{"op": "token", "name": "clone_trooper", "if": guard},
                {"op": "damage", "n": 2, "t": {"s": "enemy_base"}, "if": guard},
                {"op": "flip_leader_face", "if": guard}], True
    if printed == "reveal the top card of a deck, then choose a player. they may play the revealed card for free. if they do, a different player creates credit tokens equal to that card's cost":
        return [{"op": "inspect_deck_top", "deck": "choose", "resolution": "reveal"},
                {"op": "offer_revealed_play", "if_did": True}], True
    if printed == "discard up to 3 cards from your hand. for each card discarded this way, choose a different option: deal 2 damage to a unit or base. ‖ defeat an upgrade. ‖ an opponent discards a card from their hand":
        return [{"op": "discard", "n": 3, "allow_decline": True},
                {"op": "choose_one", "count_from_discard": True, "if_did": True, "options": [
                    {"label": "Deal 2 damage to a unit or base", "effects": [{"op": "damage", "n": 2, "t": parse_target("a unit or base")}]},
                    {"label": "Defeat an upgrade", "effects": [{"op": "defeat", "t": parse_target("an upgrade")}]},
                    {"label": "Opponent discards a card", "effects": [{"op": "discard", "who": "opponent"}]},
                ]}], True
    if printed == "deal 1 damage to an enemy unit. its controller's next action this phase must be an attack action with that unit, if able. it must attack a unit, if able":
        return [{"op": "damage", "t": parse_target("an enemy unit")},
                {"op": "force_next_attack", "t": {"s": "it"}, "if_did": True}], True
    if printed == "return a friendly space unit and any number of non-leader upgrades on it to their owners' hands. the next time you play a copy of that unit this phase, you may play it for free":
        return [{"op": "select", "t": parse_target("a friendly space unit")},
                {"op": "return_unit_and_upgrades", "grant_free_copy": True, "if_did": True}], True
    if printed == "defeat any number of friendly tokens. deal damage to a unit equal to the number of tokens defeated this way":
        return [{"op": "defeat_friendly_credits", "any": True},
                {"op": "defeat", "t": {"s": "choose", "side": "friendly", "kind": "token", "all_available": True, "upto": True}, "track_defeats": True},
                {"op": "damage", "count_from": "effect_defeated_tokens", "t": parse_target("a unit"), "if": {"defeated_tokens": True}}], True
    if printed == "you may defeat a non-unique upgrade on it":
        return [{"op": "defeat", "t": {**parse_target("an upgrade"), "unique": False, "attached_to_subject": True, "opt": True}}], True
    if printed == "choose an enemy non-leader unit that attacked your base this phase. a friendly unit in the same arena captures that unit":
        return [{"op": "select", "t": {**parse_target("an enemy non-leader unit"), "attacked_your_base": True}},
                {"op": "capture_selected", "t": {**parse_target("a friendly unit"), "arena_of_it": True}, "if_did": True}], True
    if printed == "you may have this unit capture that unit from your discard pile":
        return [{"op": "capture_defeated_subject", "optional": True}], True
    if printed == "you may defeat an enemy unit. if you do, search its controller's deck and hand for each card with that unit's name and discard them":
        return [{"op": "defeat", "t": {**parse_target("an enemy unit"), "opt": True}, "must_defeat": True},
                {"op": "purge_defeated_namesakes", "if_did": True}], True
    if printed == "if you control a aggression leader or base, you may reveal this card from your hand. if you do, deal 2 damage to a unit and 2 damage to a base":
        return [{"op": "reveal_own_hand_card", "source_only": True, "optional": True, "if": {"leader_or_base_aspect": "aggression"}},
                {"op": "damage", "n": 2, "t": parse_target("a unit"), "if_did": True},
                {"op": "damage", "n": 2, "t": parse_target("a base"), "if": {"hand_card_revealed": True}}], True
    if printed == "a friendly damaged unit deals 1 damage to an enemy unit. if the friendly unit has 3 or more damage on it, it deals 2 damage instead":
        return [{"op": "select", "t": {**parse_target("a friendly unit"), "damaged": True}},
                {"op": "damage_from_it", "amount": "jabba_action", "t": parse_target("an enemy unit"), "if_did": True}], True
    if printed == "you may have that unit deal that much damage to an enemy unit":
        return [{"op": "damage_from_it", "dealer": "subject", "amount": "trigger_amount",
                 "t": {**parse_target("an enemy unit"), "opt": True}}], True
    if printed == "that unit deals that much damage to an enemy ground unit":
        return [{"op": "damage_from_it", "dealer": "subject", "amount": "trigger_amount",
                 "t": parse_target("an enemy ground unit")}], True
    if printed == "choose up to 2 non-leader units. an opponent chooses 1 of those units. return that unit to its owner's hand and put the other on the bottom of its owner's deck":
        return [{"op": "select", "record_targets": True, "t": {**parse_target("a non-leader unit"), "count": 2, "upto": True}},
                {"op": "split_return_units", "if_did": True}], True
    if printed == "choose a ready non-leader unit controlled by each player. if you do, each player takes control of the chosen unit controlled by the player to their right. at the start of the regroup phase, each player takes control of each unit they own that was chosen for this ability":
        return [{"op": "select_unit_pair", "require_both": True, "selectors": [
            parse_target("a ready friendly non-leader unit"), parse_target("a ready enemy non-leader unit")],
            "effect": {"op": "exchange", "until_regroup": True}}], True
    if printed == "defeat a friendly space unit and deal damage equal to its power to an enemy space unit. if you do, deal indirect damage equal to the enemy unit's power to its controller":
        return [{"op": "defeat", "must_defeat": True, "t": parse_target("a friendly space unit")},
                {"op": "damage", "amount": "defeated_power", "track_applied": True, "t": parse_target("an enemy space unit"), "if_did": True},
                {"op": "indirect_damage", "amount": "selected_power", "player": "selected_controller", "if": {"effect_damaged": True}}], True
    if printed == "you may exhaust a non-leader unit the defending player controls. if you do, deal indirect damage equal to its power to that player":
        return [{"op": "exhaust", "t": {**parse_target("a ready non-leader unit"), "defending_player_only": True, "opt": True}},
                {"op": "indirect_damage", "amount": "selected_power", "player": "defender", "if_did": True}], True
    if printed == 'choose a unit. for this phase, it gains: "bounty - heal 5 damage from a base."':
        bounty = compile_text("Bounty - Heal 5 damage from a base.", [])[0][0]
        return [{"op": "grant_temporary_ability", "ability": bounty, "t": parse_target("a unit")}], True
    if printed == "choose a friendly unit. for each of its \"on attack\" abilities, deal 2 damage to a different enemy unit. then, attack with the chosen unit":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "remember_target", "key": "hotshot_attacker", "t": {"s": "it"}, "if_did": True},
                {"op": "damage", "n": 2, "if_did": True, "t": {**parse_target("an enemy unit"), "count_on_attack": True}},
                {"op": "attack_with", "t": {"s": "remembered", "key": "hotshot_attacker"}}], True
    if printed == "you may disclose aggression aggression villainy. if you do, choose a unit. deal 2 damage to that unit unless its controller discards a card from their hand":
        return [{"op": "disclose", "aspects": ["aggression", "aggression", "villainy"], "optional": True},
                {"op": "select", "t": parse_target("a unit"), "if_did": True},
                {"op": "remember_target", "key": "discard_or_damage_target", "t": {"s": "it"}, "if_did": True},
                {"op": "discard", "who": "selected_controller", "allow_decline": True, "if_did": True},
                {"op": "damage", "n": 2, "t": {"s": "remembered", "key": "discard_or_damage_target"}, "if_not_did": True}], True
    if printed == "if an opponent attacked your base during their previous action this phase, play a unit from your hand. give it ambush for this phase":
        return [{"op": "play_from_hand", "kind": "unit", "gain_kw": "ambush", "if": {"enemy_last_action_attack": True}}], True
    if printed == "you may disclose heroism and/or villainy. if you disclosed heroism, this unit gets +2/+0 for this attack. if you disclosed villainy, give the defender -4/-0 for this attack":
        return [{"op": "disclose", "aspects": ["heroism", "villainy"], "any_aspect": True, "optional": True},
                {"op": "buff", "p": 2, "dur": "attack", "t": {"s": "self"}, "if": {"disclosed_aspect": "heroism"}},
                {"op": "buff", "p": -4, "dur": "attack", "t": {"s": "defender"}, "if": {"disclosed_aspect": "villainy"}}], True
    if printed in (
        "disclose vigilance, command, aggression, cunning, or heroism. if you do, give an experience token to a unit that doesn't share an aspect with the disclosed card",
        "you may disclose vigilance, command, aggression, cunning, or heroism. if you do, give an experience token to a unit that doesn't share an aspect with the disclosed card",
    ):
        return [{"op": "disclose", "aspects": ["vigilance", "command", "aggression", "cunning", "heroism"],
                 "any_aspect": True, "max_cards": 1, "optional": printed.startswith("you may")},
                {"op": "experience", "t": {**parse_target("a unit"), "no_shared_aspect_disclosed": True}, "if_did": True}], True
    if printed == "exhaust an enemy unit. if you do, look at its controller's hand and discard a card from it that shares an aspect with that unit":
        return [{"op": "exhaust", "t": parse_target("an enemy unit")},
                {"op": "discard", "who": "selected_controller", "chooser": "self", "look_at_hand": True,
                 "shares_aspect_with_selected": True, "if_did": True}], True
    if printed == "defeat any number of friendly units. for each friendly unit defeated this way, exhaust 2 enemy units":
        return [{"op": "defeat", "t": {**parse_target("a friendly unit"), "all_available": True, "upto": True}, "track_defeats": True},
                {"op": "exhaust", "t": {**parse_target("an enemy unit"), "count_from_effect_defeats": 2}}], True
    if printed == "choose any number of friendly units. you may play a unit from your hand if its cost is less than or equal to the combined power of the chosen units for free. then, defeat the chosen units":
        return [{"op": "select", "record_targets": True,
                 "t": {**parse_target("a friendly unit"), "all_available": True, "upto": True}},
                {"op": "play_from_hand", "kind": "unit", "cap_at_group_power": True, "free": True, "optional": True},
                {"op": "defeat", "t": {"s": "selected_group"}}], True
    if printed == "exhaust any number of units with a combined power of 4 or less. if you control a force unit, those units lose all abilities and can't gain abilities for this phase":
        return [{"op": "exhaust", "record_all_targets": True, "combined_power": 4,
                 "t": {**parse_target("a unit"), "all_available": True, "upto": True}},
                {"op": "blank_abilities", "dur": "phase", "t": {"s": "selected_group"},
                 "if": {"control": parse_target("a friendly force unit")}}], True
    if printed == "if you control a naboo base, you may defeat any number of ground units with combined power equal to or less than this unit's power. deal damage to this unit equal to the combined power of the defeated units":
        return [{"op": "defeat", "track_defeated_power": True, "combined_power_from_source": True,
                 "t": {**parse_target("a ground unit"), "all_available": True, "upto": True}, "if": {"base_trait": "naboo"}},
                {"op": "damage", "count_from": "combined_defeated_power", "t": {"s": "self"}}], True
    if printed == "ready an enemy unit. if you do, it can't attack your base or units you control for this phase. give a shield token to a friendly unit":
        return [{"op": "ready", "track_ready": True, "t": parse_target("an enemy unit")},
                {"op": "attack_protect_controller", "t": {"s": "it"}, "if_did": True},
                {"op": "shield", "t": parse_target("a friendly unit")}], True
    if printed == "each player reveals their hand":
        return [{"op": "show_hand_to_other"}, {"op": "show_hand_to_other", "who": "opponent"}], True
    if printed == "in player order, each player discards a card from the hand of the player to their right. then, each player draws a card":
        return [{"op": "each_discards_from_right"}, {"op": "draw", "who": "all"}], True
    if printed == "choose grit, restore 1, sentinel, or shielded. while this unit is in play, each friendly vehicle unit gains the chosen keyword":
        return [{"op": "choose_one", "options": [
            {"label": label, "effects": [{"op": "grant_temporary_ability", "dur": "play", "t": {"s": "self"},
                 "ability": {"trigger": "continuous", "target": "friendly", "trait": "vehicle", "kw": keyword, "v": 1}}]}
            for label, keyword in (("Grit", "grit"), ("Restore 1", "restore"), ("Sentinel", "sentinel"), ("Shielded", "shielded"))]}], True
    if printed == "take control of an enemy non-leader vehicle unit. when this unit leaves play, that unit's owner takes control of that unit":
        return [{"op": "take_control", "until_source_leaves": True, "t": parse_target("an enemy non-leader vehicle unit")}], True
    if printed == "if this unit dealt combat damage to a player's base, you may take control of a non-leader unit that player controls. when this unit leaves play, that unit's owner takes control of that unit":
        return [{"op": "take_control", "until_source_leaves": True, "t": {**parse_target("an enemy non-leader unit"), "opt": True},
                 "if": {"attack_combat_base_damage": True, "source_in_play": True}}], True
    if printed in ("take control of an enemy resource. when this unit leaves play, that resource's owner takes contol of it",
                   "take control of an enemy resource. when this unit leaves play, that resource's owner takes control of it"):
        return [{"op": "take_enemy_resource", "until_source_leaves": True}], True
    if printed == "you may attach this unit as an upgrade to an enemy vehicle unit without a pilot on it":
        return [{"op": "transfer_upgrade", "move_source": True, "allow_unit": True,
                 "enemy_pilot_destination": True, "optional": True}], True
    if printed == "you may pay 3. if you do, attach this unit as an upgrade to a fighter or transport unit without a pilot on it. take control of that unit":
        return [{"op": "transfer_upgrade", "move_source": True, "allow_unit": True, "optional": True,
                 "either_pilot_destination": True, "destination_traits": ["fighter", "transport"],
                 "payment": 3, "take_host_control": True}], True
    if printed == "play a villainy unit from your resources, ignoring its villainy aspect penalties. if you do, you may resource a card from your hand" or \
            printed == "if a friendly heroism unit was defeated this phase, play a villainy unit from your resources, ignoring its villainy aspect penalties. if you do, you may resource a card from your hand":
        play = {"op": "play_from_hand", "source_zone": "resource", "kind": "unit", "aspect": "villainy",
                "ignore_aspect": "villainy"}
        if printed.startswith("if"):
            play["if"] = {"friendly_defeated_trait": "heroism"}
        return [play, {"op": "_resource_hand", "optional": True, "if_did": True}], True
    if printed == "look at all of an opponent's resources. you may play 1 of those cards for free. if you do, that opponent resources the top card of their deck":
        return [{"op": "play_from_hand", "source_zone": "enemy_resources", "kind": "card", "free": True, "optional": True},
                {"op": "resource_top", "who": "opponent", "if_did": True}], True
    if printed == "choose a captured card guarded by a unit you control. you may play it for free under your control":
        return [{"op": "play_from_hand", "source_zone": "friendly_captives", "kind": "unit", "free": True, "optional": True}], True
    if printed == "play any number of upgrades from your discard pile on this unit":
        return [{"op": "play_from_hand", "source_zone": "discard", "kind": "upgrade", "attach_to_source": True,
                 "optional": True, "repeat_optional": True}], True
    if printed == "choose an arena. for this phase, each unit in that arena gains: \"on attack: deal 2 damage to this unit.\"":
        return [{"op": "choose_one", "options": [
            {"label": arena.capitalize(), "arena": arena, "effects": [
                {"op": "grant_temporary_ability", "t": parse_target("each " + arena + " unit"),
                 "ability": {"trigger": "on_attack", "effects": [{"op": "damage", "n": 2, "t": {"s": "self"}}]}}]}
            for arena in ("ground", "space")]}], True
    if printed == "if a friendly unit left play this phase, distribute 3 advantage tokens among friendly units. if a friendly leader unit left play this phase, distribute 5 advantage tokens instead":
        return [{"op": "split_unit_damage", "token": "advantage", "target": parse_target("each friendly unit"),
                 "n": 3, "n_if": {"friendly_leader_left": True}, "alternate_n": 5, "required": True,
                 "if": {"units_left_play": "friendly"}}], True
    if printed == "distribute up to 5 advantage tokens among other friendly units. then, an opponent searches twice that many cards from the top of their deck for an event, reveals it, and draws it":
        return [{"op": "split_unit_damage", "token": "advantage", "target": parse_target("each other friendly unit"), "n": 5},
                {"op": "search", "n": 2, "search_count_from_allocated": True, "who": "opponent",
                 "filter": {"kind": "event"}, "reveal_selected": True}], True
    if printed == "look at the top 2 cards of your deck. put any number of them on the bottom of your deck and the rest on top in any order":
        return [{"op": "arrange_top_cards", "n": 2, "mode": "bottom"}], True
    if printed == "look at the top 3 cards of your deck. you may discard 1 of them. put the rest back on top in any order":
        return [{"op": "arrange_top_cards", "n": 3, "mode": "discard", "max_discard": 1}], True
    if printed == "reveal the top 4 cards of your deck. for each heroism card revealed this way, deal 1 damage to an enemy base. you may discard any of the revealed cards and put the rest back on top of your deck in any order":
        return [{"op": "arrange_top_cards", "n": 4, "mode": "discard", "damage_aspect": "heroism"}], True
    if printed == "reveal the top 4 cards of your deck. an opponent discards 2 of them. draw 1 of the remaining cards and discard the other":
        return [{"op": "arrange_top_cards", "n": 4, "mode": "split"}], True
    if printed == "look at cards from the top of your deck equal to the number of units that were defeated this phase. draw 1 and put the others on the bottom of your deck in a random order":
        return [{"op": "search", "n": 1, "search_count_from_defeats": True, "required": True, "reveal_selected": False}], True
    if printed == "search the top 10 cards of your deck for 2 heroism non-unit cards and discard them. for this phase, you may play the discarded cards, and they each cost 2 less":
        return [{"op": "search", "n": 10, "count": 2, "filter": {"kind": "non-unit", "aspect": "heroism"},
                 "destination": "discard"}, {"op": "grant_discard_play", "cards": "searched", "discount": 2, "if_did": True}], True
    if printed == "choose a friendly unit and give 2 experience tokens to it. if you control a force unit, also give a shield token to the chosen unit. you may attack with the chosen unit":
        return [{"op": "experience", "n": 2, "t": parse_target("a friendly unit")},
                {"op": "shield", "t": {"s": "it"}, "if": {"control": parse_target("a friendly force unit")}},
                {"op": "attack_with", "t": {"s": "it"}, "optional": True}], True
    if printed == "choose an arena. a friendly space unit deals damage equal to its power to each enemy unit in that arena":
        return [{"op": "choose_one", "options": [
            {"label": arena.capitalize(), "arena": arena, "effects": [
                {"op": "select", "t": parse_target("a friendly space unit")},
                {"op": "damage_from_it", "amount": "power", "t": parse_target("each enemy " + arena + " unit"), "if_did": True}]}
            for arena in ("ground", "space")]}], True
    if printed == "choose a unit. each friendly vehicle unit in the same arena deals damage equal to its power to that unit":
        return [{"op": "vehicle_salvo", "t": parse_target("a unit")}], True
    if printed == "choose 2 enemy units in the same arena. each of those units deals damage equal to its power to the other":
        return [{"op": "select_unit_pair", "selectors": [
            parse_target("an enemy unit"), {**parse_target("an enemy unit"), "arena_of_it": True, "not_it": True}],
            "require_both": True, "effect": {"op": "exchange_damage"}}], True
    if printed == "deal 6 damage to each jedi unit. for each unit defeated this way, its controller creates a clone trooper token":
        return [{"op": "damage", "n": 6, "t": parse_target("each jedi unit"), "defeated_clone": True, "resolve_defeat": True}], True
    if printed == "you may discard 1 card from the defending player's deck for each friendly spectre unit. heal 1 damage from your base for each different aspect among the discarded cards":
        return [{"op": "mill", "count_targets": parse_target("each friendly spectre unit"), "who": "defending_player", "optional": True},
                {"op": "heal", "count_from": "milled_distinct_aspects", "t": {"s": "own_base"}, "if_did": True}], True
    if printed == "if that opponent paid less than the card's cost to play it, ready or exhaust a unit":
        return [{"op": "choose_one", "if": {"opponent_paid_less": True}, "options": [
            {"label": label, "effects": [{"op": op, "t": parse_target("a unit")}]}
            for label, op in (("Ready a unit", "ready"), ("Exhaust a unit", "exhaust"))]}], True
    if printed == "you may exhaust that unit":
        return [{"op": "exhaust", "t": {"s": "subject"}, "optional": True}], True
    if printed == "you may exhaust this leader. if you do, exhaust that enemy unit":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "exhaust", "t": {"s": "subject"}, "if_did": True}], True
    if printed == "at the start of the next action phase, for each enemy unit, its controller must pay 1 or exhaust that unit":
        return [{"op": "schedule_action_start", "effects": [
            {"op": "exhaust_group_unless_paid", "n": 1, "t": parse_target("each enemy unit")}]}], True
    if printed in (
        "attack with up to 3 units. they can't attack bases for these attacks. each bounty hunter that attacks this way gets +2/+0 for its attack",
        "attack with up to 2 unique units. prevent all combat damage that would be dealt to each of them for these attacks",
        "you may attack with any number of other units, even if those units are exhausted. they can't attack bases for these attacks",
    ):
        target = parse_target("a friendly unit")
        target.update(upto=True, can_attack=True)
        effect = {"op": "attack_group", "t": target}
        if printed.startswith("attack with up to 3"):
            target.update(count=3, units_only=True)
            effect["bounty_hunter_bonus"] = 2
        elif printed.startswith("attack with up to 2"):
            target.update(count=2, unique=True)
            effect["prevent_combat"] = True
        else:
            target.update(all_available=True, other=True, allow_exhausted=True, units_only=True)
        return [effect], True
    if printed in ("each friendly unit captures an enemy non-leader unit in the same arena",
                   "choose any number of friendly units. each of those units captures an enemy non-leader unit in the same arena"):
        target = parse_target("each friendly unit")
        if printed.startswith("choose"):
            target.update(s="choose", all_available=True, upto=True)
        return [{"op": "capture_group", "t": target}], True
    if printed == "choose 2 friendly unique sith units. if you do, give 2 shield tokens and 2 experience tokens to each chosen unit. defeat all other friendly units":
        return [{"op": "shield", "n": 2, "record_targets": True,
                 "t": {**parse_target("a friendly unique sith unit"), "count": 2, "require_count": True}},
                {"op": "experience", "n": 2, "t": {"s": "selected_group"}, "if_did": True},
                {"op": "defeat", "t": {**parse_target("each friendly unit"), "exclude_selected_group": True}, "if_did": True}], True
    if printed == "attack with a unit. it gets +2/+0 and gains overwhelm for this attack. after completing this attack, if that unit damaged a base, defeat that unit":
        return [{"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True},
                 "pre": [{"op": "buff", "p": 2}, {"op": "gain_kw", "kw": "overwhelm"}],
                 "grant_attack_ability": {"trigger": "attack_complete", "effects": [
                     {"op": "defeat", "t": {"s": "self"}, "if": {"attacker_damaged_base": True}}]}}], True
    if printed == "attack with a unit. for this attack, it gets +1/+0 and gains: \"when attack ends: if this unit dealt combat damage to an opponent's base, that opponent discards a card.\"":
        return [{"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True},
                 "pre": [{"op": "buff", "p": 1}],
                 "grant_attack_ability": {"trigger": "attack_end", "effects": [
                     {"op": "discard", "who": "opponent", "if": {"attack_combat_base_damage": True}}]}}], True
    if printed == "you may deal 1 damage to it. if you do, ready this unit":
        return [{"op": "damage", "t": {"s": "subject"}, "optional": True},
                {"op": "ready", "t": {"s": "self"}, "if_did": True}], True
    if printed == "you may deal 1 damage to that unit":
        return [{"op": "damage", "t": {"s": "subject"}, "optional": True}], True
    if printed == "you may deal damage equal to that card's cost to their base or a ground unit they control":
        return [{"op": "damage", "count_from": "subject_cost", "t": {
            **parse_target("a unit or base"), "side": "enemy", "ground_or_base": True, "opt": True}}], True
    if printed == "return an enemy non-leader unit to its owner's hand. collect that unit's bounties":
        return [{"op": "bounce", "t": parse_target("an enemy non-leader unit"), "collect_bounties": True}], True
    if printed == "reveal the top card of your deck. an opponent may pay 1. if they don't, draw that card":
        return [{"op": "reveal_top"}, {"op": "opponent_may_pay", "n": 1, "if_did": True},
                {"op": "draw_revealed", "if_not_did": True}], True
    if printed == "you may give this unit +4/+0 for this attack. if you do, defeat this unit after completing this attack":
        return [{"op": "buff", "p": 4, "dur": "attack", "t": {"s": "self"}, "optional": True},
                {"op": "grant_temporary_ability", "dur": "attack", "t": {"s": "self"}, "if_did": True,
                 "ability": {"trigger": "attack_complete", "effects": [{"op": "defeat", "t": {"s": "self"}}]}}], True
    if printed == "if this unit is attacking a unit, you may give this unit +4/+0 for this attack. if you do, defeat this unit after completing this attack":
        effects, _ = compile_body(printed.split(", ", 1)[1])
        effects[0]["unit_defender"] = True
        return effects, True
    if printed == "deal 1 damage to any number of bases":
        return [{"op": "damage", "t": parse_target("any number of bases")}], True
    if printed == "you may deal 1 damage to an enemy unit with 2 or less remaining hp":
        return [{"op": "damage", "t": {**parse_target("an enemy unit"), "max_hp": 2, "opt": True}}], True
    if printed == "if an enemy base was damaged this phase, give an advantage token to a unit. if a friendly upgrade was defeated this phase, you may exhaust a unit":
        return [{"op": "advantage", "t": parse_target("a unit"), "if": {"enemy_base_damage_dealt": 1}},
                {"op": "exhaust", "t": {**parse_target("a unit"), "opt": True}, "if": {"friendly_upgrade_defeated": True}}], True
    if printed in ("if you gave a token upgrade to a unit this phase, deal 1 damage to a unit and heal 1 damage from a base",
                   "if you gave a token upgrade to a unit this phase, you may deal 1 damage to a unit and heal 1 damage from a base"):
        return [{"op": "damage", "t": {**parse_target("a unit"), "opt": "may" in printed}, "if": {"gave_token_upgrade": True}},
                {"op": "heal", "t": parse_target("a base"), "if": {"gave_token_upgrade": True}, "if_did": "may" in printed}], True
    if printed == "you may choose a token upgrade attached to another unit. give another one of those tokens to that unit":
        return [{"op": "duplicate_token_upgrade", "t": {"s": "choose", "kind": "upgrade", "token": True,
                 "host_kind": "unit", "not_attached_to_source": True, "opt": True}}], True
    if printed == "choose 2 players. they each heal 1 damage from their base and create a battle droid token":
        return [{"op": "heal", "t": parse_target("each base")},
                {"op": "token", "name": "battle_droid"}, {"op": "token", "name": "battle_droid", "who": "opponent"}], True
    if printed == "choose an opponent. for every 2 resources they control, create an x-wing token and give it sentinel for this phase":
        return [{"op": "token", "name": "x_wing", "count_from": "enemy_resources", "count_divisor": 2,
                 "grant_keyword": "sentinel"}], True
    if printed == "choose a non-leader unit that costs 3 or less. return it and each enemy non-leader unit with the same name as it to their owners' hands":
        return [{"op": "bounce", "include_enemy_namesakes": True, "t": {**parse_target("a non-leader unit"), "max_cost": 3}}], True
    if printed == "give a shield token to attached unit. at the start of the regroup phase, defeat that token":
        return [{"op": "shield", "t": {"s": "attached"}, "defeat_created_at_regroup": True}], True
    if printed == "attach this upgrade to a friendly battle droid token":
        return [{"op": "reattach_source", "t": {**parse_target("a friendly unit"), "token_name": "battle droid"}}], True
    if printed == "a player chooses a non-leader unit they control. you may defeat that unit. if you do, that player creates a beast token":
        return [{"op": "choose_player"}, {"op": "select", "chooser": "selected_player",
                 "t": {**parse_target("a non-leader unit"), "controlled_by_selected_player": True}},
                {"op": "defeat", "optional": True, "must_defeat": True, "t": {"s": "it"}, "if_did": True},
                {"op": "token", "name": "beast", "who": "selected_player", "if_did": True}], True
    if printed == "you may return another friendly non-leader underworld unit to its owner's hand. if you do, exhaust an enemy unit or resource":
        return [{"op": "bounce", "t": {**parse_target("another friendly non-leader underworld unit"), "opt": True}},
                {"op": "choose_one", "if_did": True, "options": [
                    {"label": "Exhaust an enemy unit", "if": {"control": parse_target("an enemy unit")},
                     "effects": [{"op": "exhaust", "t": parse_target("an enemy unit")}]},
                    {"label": "Exhaust an enemy resource", "if": {"enemy_has_resources": True},
                     "effects": [{"op": "choose_resources", "exhaust": True, "side": "enemy"}]},
                ]}], True
    if printed == "a friendly unit captures an enemy non-leader, non-vehicle unit. if the enemy unit costs less than the friendly unit, create 2 battle droid tokens":
        return [{"op": "capture", "same_arena": False, "not_vehicle": True},
                {"op": "token", "name": "battle_droid", "n": 2, "if_did": True, "if": {"captive_cheaper": True}}], True
    if printed == "choose an opponent. if you control more units than that opponent, they can't play events for this phase":
        return [{"op": "ban_events_phase", "if": {"compare_units": "more"}}], True
    if printed == "look at the top card of your deck. you may use the force. if you do, play that card. it costs 4 less":
        return [{"op": "inspect_deck_top", "deck": "self", "resolution": "inspect"},
                {"op": "use_force", "optional": True},
                {"op": "play_from_hand", "source_zone": "deck_top", "kind": "card", "only_revealed": True, "discount": 4, "if_did": True}], True
    if printed == "if you control moff gideon, play a villainy unit that costs 3 or less from your hand or discard pile for free":
        return [{"op": "play_from_hand", "kind": "unit", "aspect": "villainy", "max_cost": 3,
                 "source_zone": "own_hand_or_discard", "free": True, "if": {"controls_name": "moff gideon"}}], True
    if printed == "give a resistance unit or a unit with a resistance upgrade on it +2/+2 for this phase" or \
            printed == "you may give another resistance unit or a unit with a resistance upgrade on it +2/+2 for this phase":
        return [{"op": "buff", "p": 2, "h": 2,
                 "t": {**parse_target("a unit"), "trait_or_upgrade_trait": "resistance",
                       "other": printed.startswith("you may"), "opt": printed.startswith("you may")}}], True
    if printed == "you may return a non-leader unit that costs 2 or less or an exhausted non-leader unit that costs 4 or less to its owner's hand":
        return [{"op": "bounce", "t": {**parse_target("a non-leader unit"), "max_cost": 2, "max_if_exhausted": 4, "opt": True}}], True
    if printed == "if no player has taken the initiative this phase, you may ready an enemy unit. if you do, ready a friendly unit in the same arena":
        return [{"op": "ready", "track_ready": True, "if": {"initiative_unclaimed": True},
                 "t": {**parse_target("an enemy unit"), "opt": True}},
                {"op": "ready", "t": {**parse_target("a friendly unit"), "arena_of_it": True}, "if_did": True}], True
    if printed == "give an experience token to the unit with the most power among friendly villainy units":
        return [{"op": "experience", "t": {**parse_target("a friendly villainy unit"),
                 "highest_power_from": parse_target("each friendly villainy unit")}}], True
    if printed == "deal 3 damage to the unit with the least remaining hp among other units.. if it's a non-vehicle unit, give an experience token to this unit":
        return [{"op": "damage", "n": 3, "t": {**parse_target("another unit"), "lowest_hp_from": parse_target("each other unit")}},
                {"op": "experience", "t": {"s": "self"}, "if_did": True,
                 "if": {"not": {"selected_trait": "vehicle"}}}], True
    if printed == "you may exhaust a unit that costs the same as or less than the played unit" or \
            printed == "you may exhaust a unit that costs the same as or less than the card you played":
        return [{"op": "exhaust", "t": {**parse_target("a unit"), "opt": True, "max_cost_from_subject": True}}], True
    if printed == "you may exhaust this leader. if you do, deal 1 damage to an enemy unit that costs the same as the played unit":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "t": {**parse_target("an enemy unit"), "same_cost_as_subject": True}, "if_did": True}], True
    if printed == "you may deal 1 damage to an enemy unit that costs the same as or less than the played unit":
        return [{"op": "damage", "t": {**parse_target("an enemy unit"), "max_cost_from_subject": True, "opt": True}}], True
    if printed == "if this unit has 4 or more lightsaber upgrades attached to him, defeat 4 enemy units":
        return [{"op": "defeat", "t": {**parse_target("an enemy unit"), "count": 4},
                 "if": {"source_min_upgrades_trait": ["lightsaber", 4]}}], True
    if printed == "if 2 or more friendly units entered play this phase, give a shield token to 1 of them":
        return [{"op": "shield", "if": {"friendly_entries_min": 2},
                 "t": {**parse_target("a friendly unit"), "entered_this_phase": True}}], True
    if printed == "give a shield token to another friendly unit that entered play this phase":
        return [{"op": "shield", "t": {**parse_target("another friendly unit"), "entered_this_phase": True}}], True
    if printed == "if 2 or more friendly units entered play this phase, attack with 1 of them, even if it's exhausted. it can't attack bases for this attack":
        return [{"op": "attack_with", "if": {"friendly_entries_min": 2},
                 "t": {**parse_target("a friendly unit"), "entered_this_phase": True, "can_attack": True,
                       "allow_exhausted": True, "units_only": True}}], True
    if printed == "you may attack with another friendly unit that entered play this phase, even if it's exhausted. it can't attack bases for this attack":
        return [{"op": "attack_with", "t": {**parse_target("another friendly unit"), "entered_this_phase": True, "can_attack": True,
                                          "allow_exhausted": True, "units_only": True, "opt": True}}], True
    if printed == "defeat a unit with power and remaining hp both equal to the number of ready resources you control":
        return [{"op": "defeat", "t": {**parse_target("a unit"), "stats_equal_ready_resources": True}}], True
    if printed == "choose up to 1 republic unit and up to 1 separatist unit. give each chosen unit +2/+2 and saboteur for this phase":
        return [{"op": "select_unit_pair", "selectors": [
            {**parse_target("a republic unit"), "opt": True}, {**parse_target("a separatist unit"), "opt": True, "not_it": True}],
            "effect": {"op": "buff_group", "p": 2, "h": 2, "kw": "saboteur"}}], True
    upgrade_transfers = {
        "you may take control of a non-pilot upgrade on a unit and attach it to a different eligible unit":
            {"take_control": True, "exclude_pilot": True, "different": True, "optional": True},
        "you may take control of a token upgrade on a unit and attach it to a different eligible unit":
            {"take_control": True, "token": True, "different": True, "optional": True},
        "take control of an upgrade that costs 3 or less and attach it to an eligible unit of your choice":
            {"take_control": True, "max_cost": 3},
        "you may attach a friendly upgrade on a friendly unit to a different eligible unit":
            {"friendly_upgrade": True, "friendly_host": True, "different": True, "optional": True},
        "you may attach an upgrade on a unit to another eligible unit controlled by the same player":
            {"same_host_controller": True, "different": True, "optional": True},
        "you may attach an upgrade on this unit to another eligible friendly vehicle unit":
            {"source_host": True, "target_vehicle": True, "friendly_destination": True, "different": True, "optional": True},
        "you may attach a friendly pilot unit or upgrade to this unit":
            {"pilot": True, "allow_unit": True, "friendly_upgrade": True, "source_destination": True, "different": True, "optional": True},
    }
    if printed in upgrade_transfers:
        return [{"op": "transfer_upgrade", **upgrade_transfers[printed]}], True
    if printed == "detach a pilot upgrade, move it to the ground arena as a unit, and exhaust it. draw a card":
        return [{"op": "pilot_to_ground", "t": {"s": "choose", "kind": "upgrade", "pilot_upgrade": True}},
                {"op": "draw"}], True
    if printed == "if this card is a unit, attach it as an upgrade to the ghost":
        return [{"op": "transfer_upgrade", "move_source": True, "allow_unit": True,
                 "destination_name": "the ghost"}], True
    if printed == "an opponent chooses a ready unit they control. exhaust that unit":
        return [{"op": "exhaust", "t": parse_target("a ready enemy unit"), "chooser": "opponent"}], True
    if printed == "you may deal 2 damage to a unit. if you do, that unit's controller may deal 3 damage to a unit. if they do, that unit's controller may deal 4 damage to a unit":
        return [{"op": "damage", "n": 2, "t": {**parse_target("a unit"), "opt": True}},
                *[{"op": "damage", "n": amount, "t": {**parse_target("a unit"), "opt": True},
                   "chooser": "selected_controller", "if_did": True} for amount in (3, 4)]], True
    if printed == "choose an enemy unit. its controller may deal 2 damage to it. if they don't, draw a card":
        return [{"op": "select", "t": parse_target("an enemy unit")},
                {"op": "player_may", "who": "selected_controller", "label": "Deal 2 damage to the chosen unit", "if_did": True},
                {"op": "damage", "n": 2, "t": {"s": "it"}, "if_did": True},
                {"op": "draw", "if_not_did": True, "if": {"selected_enemy_unit": True}}], True
    if printed == "an opponent may discard a card from their hand. if they do, give a non-vehicle unit -8/-8 for this phase":
        return [{"op": "discard", "who": "opponent", "allow_decline": True},
                {"op": "buff", "p": -8, "h": -8, "t": parse_target("a non-vehicle unit"), "if_did": True}], True
    if printed == "choose an opponent. they may discard a random card from their hand. if they don't, create 2 battle droid tokens":
        return [{"op": "player_may", "who": "opponent", "label": "Discard a random card", "if": {"opponent_has_hand": True}},
                {"op": "discard", "who": "opponent", "random": True, "if_did": True},
                {"op": "token", "name": "battle_droid", "n": 2, "if_not_did": True}], True
    if printed == "you may reveal a unit from your hand. if you do, deal 3 damage to a unit with the same cost as the revealed unit":
        return [{"op": "reveal_own_hand_card", "kind": "unit", "optional": True},
                {"op": "damage", "n": 3, "t": {**parse_target("a unit"), "cost_matches_revealed": True}, "if_did": True}], True
    if printed == "choose a unit in your discard pile that costs 7 or less. either put that card on the bottom of your deck and heal 3 damage from your base or return it to your hand":
        choose = {"op": "recover", "kind": "unit", "max_cost": 7, "select_only": True}
        return [choose, {"op": "choose_one", "if_did": True, "options": [
            {"label": "Put on deck bottom and heal", "effects": [
                 {"op": "recover", "only_selected": True, "all": True, "destination": "deck", "bottom": True},
                 {"op": "heal", "n": 3, "t": {"s": "own_base"}, "if_did": True}]},
            {"label": "Return to hand", "effects": [{"op": "recover", "only_selected": True, "all": True}]},
        ]}], True
    if printed == "an opponent discards a card from their hand. you may deal damage equal to its cost divided as you choose among any number of units":
        return [{"op": "discard", "who": "opponent"}, {"op": "split_unit_damage", "amount_from_discard": True,
                 "all_if_started": True, "if_did": True}], True
    if printed == "deal up to 5 damage to a friendly non-vehicle unit. if it survives, heal damage from your base equal to the damage dealt this way":
        return [{"op": "select", "t": parse_target("a friendly non-vehicle unit")},
                {"op": "choose_damage_amount", "n": 5, "if_did": True},
                {"op": "damage", "amount": "chosen_damage", "track_applied": True, "resolve_defeat": True, "t": {"s": "it"}},
                {"op": "heal", "count_from": "damage_dealt", "t": {"s": "own_base"}, "if": {"selected_in_play": True}}], True
    if printed == "give a shield token to each of up to 2 non-vehicle units. if you give a shield to an enemy unit this way, draw a card":
        return [{"op": "shield", "t": parse_target("up to 2 non-vehicle units"), "track_enemy_shield": True},
                {"op": "draw", "if": {"context_true": ["gave_enemy_shield"]}, "if_did": True}], True
    if printed == "deal 1 damage to each of up to 4 other ground units. if no friendly units were damaged by this ability, deal 2 damage to your base":
        return [{"op": "damage", "track_friendly_applied": True,
                 "t": {**parse_target("up to 4 ground units"), "other": True}},
                {"op": "damage", "n": 2, "t": {"s": "own_base"},
                 "if": {"not": {"context_true": ["damaged_friendly"]}}}], True
    if printed == "in player order, each opponent may heal 5 damage from their base. for each player that does, give 2 experience tokens to a unit":
        return [{"op": "player_may", "who": "opponent", "label": "Heal 5 damage from your base"},
                {"op": "heal", "n": 5, "track_applied": True, "t": {"s": "enemy_base"}, "if_did": True},
                {"op": "experience", "n": 2, "t": parse_target("a unit"), "if_did": True}], True
    if printed == "for each opponent, you may exhaust a unit that player controls":
        return [{"op": "exhaust", "t": {**parse_target("an enemy unit"), "opt": True}}], True
    if printed == "for each opponent, you may exhaust a resource that player controls":
        return [{"op": "choose_resources", "exhaust": True, "side": "enemy", "optional": True}], True
    if printed == "each player defeats a resource they control and discards 2 cards from their hand. deal 4 damage to each ground unit":
        return [{"op": "defeat_owned_resource"}, {"op": "discard", "n": 2},
                {"op": "defeat_owned_resource", "who": "opponent"}, {"op": "discard", "n": 2, "who": "opponent"},
                {"op": "damage", "n": 4, "t": parse_target("each ground unit")}], True
    if printed == "exhaust any number of friendly separatist units. deal 1 damage to the defending player's base for each unit exhausted this way":
        return [{"op": "exhaust", "t": {**parse_target("each friendly separatist unit"), "s": "choose", "all_available": True, "upto": True}},
                {"op": "damage", "count_from": "exhausted_count", "t": {"s": "defending_base"}, "if_did": True}], True
    if printed == "a friendly unit captures each enemy non-leader unit that attacked your base this phase":
        return [{"op": "capture", "same_arena": False, "capture_all": True,
                 "target_filter": {"attacked_your_base": True}}], True
    if printed == "choose a friendly unit. it captures an enemy non-leader unit that costs the same as or less than it. if the friendly unit is a bounty hunter, give a shield token to it":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "remember_target", "key": "chosen_captor", "t": {"s": "it"}, "if_did": True},
                {"op": "capture", "host_is_it": True, "same_arena": False, "target_filter": {"cost_at_most_it": True}},
                {"op": "shield", "t": {"s": "remembered", "key": "chosen_captor"},
                 "if": {"remembered_trait": ["chosen_captor", "bounty hunter"]}}], True
    if printed == "this unit captures an enemy non-leader ground unit with cost equal to or less than the number of resources paid to play this unit":
        return [{"op": "capture", "source_captures": True, "same_arena": False,
                 "target_filter": {"arena": "ground", "cost_at_most_paid": True}}], True
    if printed == "choose an enemy unit and a non-leader friendly unit. the enemy unit captures the friendly unit":
        return [{"op": "select", "t": parse_target("an enemy unit")}, {"op": "remember_target", "key": "capture_guard", "t": {"s": "it"}, "if_did": True},
                {"op": "capture_for_enemy", "t": parse_target("a friendly non-leader unit"), "if_did": True}], True
    if printed == "you may choose an enemy unit and another friendly non-leader unit. if you do, heal 6 damage from your base and the enemy unit captures the friendly unit":
        friendly = parse_target("another friendly non-leader unit")
        return [{"op": "select", "t": {**parse_target("an enemy unit"), "opt": True},
                 "if": {"control": {**friendly, "s": "count"}, "min": 1}},
                {"op": "remember_target", "key": "capture_guard", "t": {"s": "it"}, "if_did": True},
                {"op": "select", "t": friendly, "if_did": True},
                {"op": "heal", "n": 6, "t": {"s": "own_base"}, "if_did": True, "preserve_it": True},
                {"op": "capture_for_enemy", "t": {"s": "it"}, "if_did": True}], True
    if printed == "an opponent may choose a non-leader unit they control. if they do, this unit captures that unit. if they don't, ready this unit":
        return [{"op": "capture", "source_captures": True, "optional_capture": True, "target_chooser": "opponent", "same_arena": False},
                {"op": "ready", "t": {"s": "self"}, "if_not_did": True}], True
    if printed == "exhaust a friendly unit and an enemy unit. if you do, give 2 advantage tokens to a friendly unit":
        return [{"op": "exhaust", "t": parse_target("a friendly unit"), "save_success": "exhausted_friend"},
                {"op": "exhaust", "t": parse_target("an enemy unit"), "save_success": "exhausted_enemy"},
                {"op": "advantage", "n": 2, "t": parse_target("a friendly unit"),
                 "if": {"context_true": ["exhausted_friend", "exhausted_enemy"]}}], True
    if printed == "deal 5 damage to your base. then, deal 5 damage to an enemy ground unit. then, deal 5 damage to the same unit":
        return [{"op": "damage", "n": 5, "t": {"s": "own_base"}},
                {"op": "damage", "n": 5, "t": parse_target("an enemy ground unit"), "resolve_defeat": True},
                {"op": "damage", "n": 5, "t": {"s": "it"}, "if_did": True}], True
    if printed == "you may deal 1 damage to a base for every 5 damage on your base":
        return [{"op": "damage", "count_from": "own_base_damage", "count_divisor": 5,
                 "t": {**parse_target("a base"), "opt": True}}], True
    if printed == "you may pay any number of resources. for every 3 resources paid this way, deal damage equal to this unit's power to an enemy unit":
        return [{"op": "choose_payment"}, {"op": "repeat_power_damage", "if_did": True}], True
    if printed == "exhaust a unit and give it -2/-0 for this phase. then, if it has 0 power and isn't a leader, you may return it to its owner's hand":
        return [{"op": "exhaust", "t": parse_target("a unit")},
                {"op": "buff", "p": -2, "t": {"s": "it"}},
                {"op": "bounce", "t": {"s": "it"}, "optional": True, "if": {"selected_zero_nonleader": True}}], True
    if printed == "exhaust a friendly unit. if you do, for each different aspect it has, exhaust an enemy unit in the same arena":
        return [{"op": "exhaust", "t": parse_target("a friendly unit")},
                {"op": "exhaust", "t": {**parse_target("an enemy unit"), "arena_of_it": True,
                 "count_from_selected_aspects": True}, "if_did": True}], True
    if printed == "discard any number of cards from your hand. deal damage to a unit or base equal to the number of cards discarded this way":
        return [{"op": "discard", "chooser": "self", "any_number": True},
                {"op": "damage", "count_from": "hand_discard_count", "t": parse_target("a unit or base"), "if_did": True}], True
    if printed == "discard 3 cards from an opponent's deck and 3 cards from your deck. deal damage to a unit equal to the number of cards with an odd cost discarded this way":
        return [{"op": "mill", "n": 3, "who": "opponent"}, {"op": "mill", "n": 3, "append_discards": True},
                {"op": "damage", "count_from": "milled_odd", "t": parse_target("a unit")}], True
    if printed == "give a shield token or an experience token to this unit. then, she deals damage equal to her power to an enemy ground unit":
        return [{"op": "choose_one", "options": [
            {"label": label, "effects": [{"op": op, "t": {"s": "self"}}]}
            for label, op in (("Give Shield", "shield"), ("Give Experience", "experience"))
        ]}, {"op": "damage", "count_from": "source_power", "t": parse_target("an enemy ground unit")}], True
    if printed == "defeat all units. for each enemy unit defeated this way, deal 1 damage to its controller's base":
        return [{"op": "defeat", "t": parse_target("all units"), "track_enemy_defeats": True},
                {"op": "damage", "count_from": "effect_enemy_defeats", "t": {"s": "enemy_base"}}], True
    if printed == "each player chooses a non-leader unit they control. defeat those units":
        return [{"op": "select_unit_pair", "selectors": [parse_target("a friendly non-leader unit"),
                 parse_target("an enemy non-leader unit")], "each_player": True, "effect": {"op": "defeat"}}], True
    if printed == "each player may return a non-leader unit to its owner's hand. then, defeat all non-leader units":
        return [{"op": "bounce", "t": {**parse_target("a friendly non-leader unit"), "opt": True}},
                {"op": "bounce", "t": {**parse_target("an enemy non-leader unit"), "opt": True}, "chooser": "opponent"},
                {"op": "defeat", "t": parse_target("all non-leader units")}], True
    if printed == "defeat a friendly creature unit. if you do, play a creature unit that costs up to 3 more than the defeated unit from your hand for free":
        return [{"op": "defeat", "t": parse_target("a friendly creature unit"), "must_defeat": True},
                {"op": "play_from_hand", "kind": "unit", "trait": "creature", "cost_above_selected_by": 3,
                 "free": True, "if_did": True}], True
    if printed == "each player chooses a unit they control. deal 3 damage to each unit not chosen this way":
        return [{"op": "select_unit_pair", "selectors": [parse_target("a friendly unit"), parse_target("an enemy unit")],
                 "each_player": True, "effect": {"op": "damage_others", "n": 3}}], True
    if printed == "choose a friendly non-leader unit and an enemy non-leader unit. exchange control of those units":
        return [{"op": "select_unit_pair", "selectors": [parse_target("a friendly non-leader unit"),
                 parse_target("an enemy non-leader unit")], "require_both": True, "effect": {"op": "exchange"}}], True
    if printed == "choose a friendly non-leader unit and an enemy non-leader unit. exchange control of those units. the player who takes control of the lower-cost unit creates credit tokens equal to the difference between those units' costs":
        effects, _ = compile_body(printed.split(". the player", 1)[0])
        effects[0]["effect"]["difference_credits"] = True
        return effects, True
    if printed == "deal 4 damage to a unit, 3 damage to a second unit, 2 damage to a third unit, and 1 damage to a fourth unit":
        return [{"op": "damage", "n": amount, "remember_damaged": True,
                 "t": {**parse_target("a unit"), "exclude_prior_damage_targets": True}} for amount in (4, 3, 2, 1)], True
    if printed == "choose a unit. it loses all abilities for this phase. then, if you control a force unit, pay any number of resources and deal 2 damage to the chosen unit for each resource paid this way":
        return [{"op": "blank_abilities", "dur": "phase", "t": parse_target("a unit")},
                {"op": "choose_payment", "if": {"control": parse_target("a friendly force unit")}, "if_did": True},
                {"op": "damage", "n": 2, "count_from": "resources_paid_now", "t": {"s": "it"}, "if_did": True}], True
    if printed == "deal 1 damage to each enemy base. heal 1 damage from your base for each damage dealt this way":
        return [{"op": "damage", "t": {"s": "enemy_base"}, "track_applied": True},
                {"op": "heal", "count_from": "damage_dealt", "t": {"s": "own_base"}}], True
    if printed == "heal all damage from each unit. then, deal damage to each unit equal to half its remaining hp, rounded down":
        return [{"op": "heal", "n": 9999, "t": parse_target("each unit")},
                {"op": "damage", "amount": "half_target_hp", "t": parse_target("each unit")}], True
    if printed == "choose a unit. for this phase, it gains: \"bounty - heal 5 damage from a base.\"":
        return [{"op": "grant_temporary_ability", "t": parse_target("a unit"),
                 "ability": {"trigger": "bounty", "effects": [{"op": "heal", "n": 5, "t": parse_target("a base")}]}}], True
    if printed == "choose a unit. for this phase it gains: \"bounty - the next unit you play this phase costs 1 less.\"" or \
            printed == "choose a unit. for this phase, it gains \"bounty - the next unit you play this phase costs 2 less.\"":
        amount = 1 if "1 less" in printed else 2
        return [{"op": "grant_temporary_ability", "t": parse_target("a unit"),
                 "ability": {"trigger": "bounty", "effects": [{"op": "discount_next", "n": amount, "filter": {"kind": "unit"}}]}}], True
    if printed == "another friendly unit captures an enemy non-leader unit":
        return [{"op": "capture", "same_arena": False, "exclude_source_host": True}], True
    if printed == "you may double this unit's power for this attack. if you do, this unit doesn't ready during the next regroup phase":
        return [{"op": "buff", "p": 1, "count_from": "source_power", "t": {"s": "self"}, "dur": "attack", "optional": True},
                {"op": "skip_regroup_ready", "t": {"s": "self"}, "if_did": True}], True
    if printed == "if attached unit is darth maul, you may attack with him. for this attack, he gains overwhelm and can't attack bases":
        return [{"op": "attack_with", "t": {"s": "attached", "units_only": True},
                 "pre": [{"op": "gain_kw", "kw": "overwhelm"}],
                 "optional": True, "if": {"attached_name": "darth maul"}}], True
    if printed == "take control of a non-leader vehicle unit that costs 6 or less without a pilot on it. if you do, ready it. at the start of the next regroup phase, return that unit to its owner's hand":
        return [{"op": "take_control", "t": {**parse_target("a non-leader vehicle unit"), "max_cost": 6, "without_pilot": True}},
                {"op": "ready", "t": {"s": "it"}, "if_did": True},
                {"op": "schedule_selected_regroup", "effect": "bounce", "if_did": True}], True
    if printed == "you may discard a card from your deck. if you do, defeat an enemy non-leader unit that costs the same as or less than the discarded card":
        return [{"op": "mill", "n": 1, "optional": True},
                {"op": "defeat", "t": {**parse_target("an enemy non-leader unit"), "cost_at_most_discarded": True}, "if_did": True}], True
    if printed == "if a unit left play this phase, draw a card, then put a card from your hand on the top or bottom of your deck":
        return [{"op": "draw", "if": {"units_left_play": "any"}},
                {"op": "hand_to_deck_end", "if_did": True}], True
    if printed == "heal 1 damage from a damaged enemy unit and give a weakness token to it":
        return [{"op": "heal", "t": parse_target("a damaged enemy unit")},
                {"op": "weakness", "t": {"s": "it"}, "if_did": True}], True
    if printed == "you may deal 2 damage to a unit with a token upgrade on it":
        return [{"op": "damage", "n": 2, "t": {**parse_target("a unit"), "has_token_upgrade": True, "opt": True}}], True
    if printed == "choose a unit. if it has more different keywords than it has experience tokens on it, give an experience token to it and deal 1 damage to it":
        return [{"op": "select", "t": parse_target("a unit")}, {"op": "experience", "t": {"s": "it"},
                 "if": {"selected_keywords_exceed_experience": True}, "if_did": True},
                {"op": "damage", "t": {"s": "it"}, "if_did": True}], True
    if printed == "if there are 4 or more different keywords among friendly units, ready attached unit":
        return [{"op": "ready", "t": {"s": "attached"}, "if": {"friendly_keywords_min": 4}}], True
    if printed == "each unit that opponent plays this phase costs 1 more":
        return [{"op": "discount_next", "filter": {"kind": "unit"}, "surcharge": 1, "unlimited": True, "who": "subject_player"}], True
    if printed == "choose a player. they discard a card from their hand. then, if they have more cards in their hand than you, they discard a card from their hand":
        return [{"op": "choose_player"}, {"op": "discard", "who": "selected_player"},
                {"op": "discard", "who": "selected_player", "if": {"selected_player_more_hand": True}}], True
    if printed == "give a unit -2/-2 for this phase. then, if you control fewer units than that unit's controller, give another unit -2/-2 for this phase":
        return [{"op": "buff", "p": -2, "h": -2, "t": parse_target("a unit")},
                {"op": "buff", "p": -2, "h": -2, "t": {**parse_target("a unit"), "not_it": True},
                 "if": {"selected_player_more_units": True}, "if_did": True}], True
    if printed == "deal 2 damage to an enemy unit and each other enemy unit with the same name as that unit":
        return [{"op": "damage", "n": 2, "include_enemy_namesakes": True, "t": parse_target("an enemy unit")}], True
    if printed == "you may give an experience token to that unit":
        return [{"op": "experience", "t": {"s": "subject"}, "optional": True}], True
    if printed == "you may deal 2 damage to another unique unit":
        return [{"op": "damage", "n": 2, "t": {**parse_target("another unique unit"), "opt": True}}], True
    if printed == "you may deal 1 damage to an enemy unit":
        return [{"op": "damage", "t": {**parse_target("an enemy unit"), "opt": True}}], True
    if printed == "you may exhaust this leader. if you do, deal 1 damage to a different unit or base":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "t": {**parse_target("a unit or base"), "not_subject": True}, "if_did": True}], True
    if printed == "you may deal 1 damage to a different unit or base":
        return [{"op": "damage", "t": {**parse_target("a unit or base"), "not_subject": True, "opt": True}}], True
    if printed == "you may exhaust this leader. if you do, deal 1 damage to an enemy unit or base":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "t": {**parse_target("a unit or base"), "side": "enemy"}, "if_did": True}], True
    if printed == "you may deal 1 damage to an enemy unit or base":
        return [{"op": "damage", "t": {**parse_target("a unit or base"), "side": "enemy", "opt": True}}], True
    if printed == "you may exhaust this leader. if you do, deal 1 damage to a unit or base":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "t": parse_target("a unit or base"), "if_did": True}], True
    if printed == "you may defeat this unit. if you do, deal 3 damage to that base":
        return [{"op": "defeat", "t": {"s": "self"}, "optional": True},
                {"op": "damage", "n": 3, "t": {"s": "subject_base"}, "if_did": True}], True
    if printed == "if a friendly unit was defeated while attacking this phase, draw 3 cards":
        return [{"op": "draw", "n": 3, "if": {"friendly_attacker_defeated": True}}], True
    if printed == "if a base was healed this phase, give an experience token to another separatist unit":
        return [{"op": "experience", "t": parse_target("another separatist unit"), "if": {"base_healed": True}}], True
    if printed == "choose a friendly unit. for this phase, it can't be defeated by having no remaining hp":
        return [{"op": "grant_temporary_ability", "t": parse_target("a friendly unit"),
                 "ability": {"trigger": "constant", "flag": "survive_zero_hp"}}], True
    if printed == "you may deal 1 damage to another friendly unit and attack with it":
        return [{"op": "damage", "t": {**parse_target("another friendly unit"), "opt": True}},
                {"op": "attack_with", "t": {"s": "it"}, "if_did": True}], True
    if printed == "attack with a unit. then, you may attack with another unit that costs less than it":
        return [{"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True}},
                {"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True,
                 "not_it": True, "cost_below_it": True, "opt": True}, "if_did": True}], True
    if printed == "move a space unit to the ground unit. if you do, you may attack with a ground unit. it gets +2/+0 for this attack":
        return [{"op": "move_arena", "arena": "ground", "t": parse_target("a space unit")},
                {"op": "attack_with", "t": {**parse_target("a friendly ground unit"), "can_attack": True, "opt": True},
                 "pre": [{"op": "buff", "p": 2}], "if_did": True}], True
    if printed == "you may use the force. if you do, return a non-leader unit that costs 4 or less to its owner's hand. then, its owner may play it for free":
        return [{"op": "use_force", "optional": True},
                {"op": "bounce", "t": {**parse_target("a non-leader unit"), "max_cost": 4}, "if_did": True},
                {"op": "play_from_hand", "kind": "unit", "only_selected": True, "free": True, "optional": True,
                 "who": "selected_owner", "if_did": True}], True
    if printed == "return a non-leader unit that costs 6 or less to its owner's hand. then, its owner may play it for free":
        return [{"op": "bounce", "t": {**parse_target("a non-leader unit"), "max_cost": 6}},
                {"op": "play_from_hand", "kind": "unit", "only_selected": True, "free": True, "optional": True,
                 "who": "selected_owner", "if_did": True}], True
    if printed == "you may return a non-leader unit that costs 3 or less to its owner's hand. then, its owner may play it for free. it gains shielded for this phase":
        return [{"op": "bounce", "t": {**parse_target("a non-leader unit"), "max_cost": 3, "opt": True}},
                {"op": "play_from_hand", "kind": "unit", "only_selected": True, "free": True, "optional": True,
                 "who": "selected_owner", "gain_kw": "shielded", "if_did": True}], True
    if printed == "you may either exhaust a friendly unit or use the force. if you do either, exhaust an enemy unit and draw a card":
        payoff = [{"op": "exhaust", "t": parse_target("an enemy unit")}, {"op": "draw"}]
        ready = parse_target("a friendly ready unit")
        return [{"op": "choose_one", "optional": True, "options": [
            {"label": "Exhaust a friendly unit", "if": {"control": ready}, "effects": [
                {"op": "exhaust", "t": ready}, {"op": "sequence_if_paid", "effects": payoff, "if_did": True}]},
            {"label": "Use the Force", "if": {"force_token": True}, "effects": [
                {"op": "use_force"}, {"op": "sequence_if_paid", "effects": payoff, "if_did": True}]},
        ]}], True
    if printed == "return a non-leader unit to its owner's hand. you may use the force. if you do, that player discards a random card from their hand":
        return [{"op": "bounce", "t": parse_target("a non-leader unit")}, {"op": "use_force", "optional": True, "if_did": True},
                {"op": "discard", "who": "selected_owner", "random": True, "if_did": True}], True
    if printed in ("play a unit that costs 4 or less from your hand give it ambush for this phase",
                   "play a unit that costs 4 or less from your hand. give it ambush for this phase"):
        return [{"op": "play_from_hand", "kind": "unit", "max_cost": 4, "gain_kw": "ambush"}], True
    if printed == "if an enemy unit was defeated this phase, play this upgrade from your discard pile":
        return [{"op": "select", "t": {"s": "source_card"}, "if": {"enemy_defeated_min": 1}},
                {"op": "play_from_hand", "kind": "upgrade", "source_zone": "discard", "only_selected": True, "if_did": True}], True
    if printed == "if this unit was discarded from your hand or deck this phase, play it from your discard pile":
        return [{"op": "select", "t": {"s": "source_card"}, "if": {"source_discarded_this_phase": True}},
                {"op": "play_from_hand", "kind": "unit", "source_zone": "discard", "only_selected": True, "if_did": True}], True
    if printed == "you may rescue a captured card. if you don't, give a shield token to this unit":
        return [{"op": "choose_captive", "optional": True, "any_guard": True},
                {"op": "shield", "t": {"s": "self"}, "if_not_did": True}], True
    if printed == "if attached unit is the mandalorian, he captures an exhausted enemy non-leader unit":
        return [{"op": "capture", "attached_host_captures": True, "same_arena": False, "target_filter": {"exhausted": True},
                 "if": {"attached_name": "the mandalorian"}}], True
    if printed == "this unit captures an enemy non-leader unit that costs 3 or less":
        return [{"op": "capture", "source_captures": True, "same_arena": False, "max_cost": 3}], True
    if printed == "attached unit captures an enemy non-leader unit with less power than it":
        return [{"op": "capture", "attached_host_captures": True, "same_arena": False, "target_filter": {"power_below_it": True}}], True
    if printed == "if you played another card this phase, each opponent draws a card then discards a random card from their hand":
        return [{"op": "draw", "who": "opponent", "if": {"played_trait": "", "played_other_than_source": True}},
                {"op": "discard", "who": "opponent", "random": True, "if_did": True}], True
    if printed == "if you attacked with another mandalorian unit this phase, you may deal 1 damage to a unit":
        return [{"op": "damage", "t": {**parse_target("a unit"), "opt": True},
                 "if": {"attacked_trait": "mandalorian", "attack_other_than_source": True}}], True
    if printed == "you may deal 1 damage to a unit. if you attacked with another mandalorian unit this phase, you may deal 1 damage to a unit":
        return [{"op": "damage", "t": {**parse_target("a unit"), "opt": True}},
                *compile_body(printed.split(". ", 1)[1])[0]], True
    if printed == "choose an aspect. give each enemy unit with that aspect -2/-2 for this phase":
        return [{"op": "choose_aspect"}, {"op": "buff", "p": -2, "h": -2,
                 "t": {**parse_target("each enemy unit"), "named_aspect": True}}], True
    if printed == "choose a unit. for this phase, it gains sentinel and: \"when this unit is attacked: create a spy token.\"":
        return [{"op": "gain_kw", "kw": "sentinel", "t": parse_target("a unit")},
                {"op": "grant_temporary_ability", "t": {"s": "it"}, "if_did": True,
                 "ability": {"trigger": "when_attacked", "effects": [{"op": "token", "name": "spy"}]}}], True
    if printed == "for this phase, each friendly republic unit gains restore 2 and: \"when defeated: create a clone trooper token.\"":
        target = parse_target("each friendly republic unit")
        return [{"op": "gain_kw", "kw": "restore", "v": 2, "t": target},
                {"op": "grant_temporary_ability", "t": target,
                 "ability": {"trigger": "when_defeated", "effects": [{"op": "token", "name": "clone_trooper"}]}}], True
    if printed == "choose up to 4 cards in a discard pile. put them on the bottom of their owner's deck in a random order":
        return [{"op": "choose_one", "options": [
            {"label": "Your discard pile", "effects": [{"op": "recover", "count": 4, "upto": True, "destination": "deck", "bottom": True, "random_order": True}]},
            {"label": "Opponent discard pile", "effects": [{"op": "recover", "count": 4, "upto": True, "only_enemy_discard": True,
                                                             "destination": "deck", "bottom": True, "random_order": True}]},
        ]}], True
    if printed == "choose up to 4 units in your discard pile. put them on the bottom of your deck in a random order and create that many battle droid tokens":
        return [{"op": "recover", "count": 4, "upto": True, "kind": "unit", "destination": "deck", "bottom": True, "random_order": True},
                {"op": "token", "name": "battle_droid", "count_from": "discard_selected_count", "if_did": True}], True
    if printed == "choose an opponent. they shuffle their discard pile and put it on the bottom of their deck":
        return [{"op": "recover", "all": True, "only_enemy_discard": True, "destination": "deck", "bottom": True, "random_order": True}], True
    if printed == "pay any number of resources. create that many clone trooper tokens. each opponent creates that many battle droid tokens":
        return [{"op": "choose_payment"}, {"op": "token", "name": "clone_trooper", "count_from": "resources_paid_now"},
                {"op": "token", "name": "battle_droid", "who": "opponent", "count_from": "resources_paid_now"}], True
    if printed == "if you control a leader unit, create 2 spy tokens and give those tokens sentinel for this phase":
        return [{"op": "token", "name": "spy", "n": 2, "grant_keyword": "sentinel",
                 "if": {"control": parse_target("a friendly leader unit")}}], True
    if printed == "for each republic leader you control, create a clone trooper token and give an experience token to it":
        return [{"op": "token", "name": "clone_trooper", "count_from": "republic_leaders", "give_experience": True}], True
    if printed == "you may deal 2 damage to a base. if you do, that base's controller draws a card":
        return [{"op": "damage", "n": 2, "t": {**parse_target("a base"), "opt": True}},
                {"op": "draw", "who": "selected_controller", "if_did": True}], True
    if printed == "for each player, deal 1 damage to a unit that player controls":
        return [{"op": "damage", "t": parse_target("a friendly unit")}, {"op": "damage", "t": parse_target("an enemy unit")}], True
    if printed == "you may discard 2 cards from your deck. for each force card discarded this way, ready a resouce":
        return [{"op": "mill", "n": 2, "optional": True}, {"op": "choose_resources", "count_from": "milled_force", "side": "friendly", "exhaust": False,
                 "if_did": True}], True
    if printed == "if there is a heroism card in your discard pile, you may give a unit -3/-3 for this phase" or \
            printed == "if there is a villainy card in your discard pile, you may give a unit -3/-3 for this phase":
        return [{"op": "buff", "p": -3, "h": -3, "t": {**parse_target("a unit"), "opt": True},
                 "if": {"discard_has_aspect": printed.split()[4]}}], True
    if printed == "you may choose an opponent and disclose aggression aggression heroism. if you do, that opponent discards 2 cards from their hand":
        return [{"op": "disclose", "aspects": ["aggression", "aggression", "heroism"], "optional": True},
                {"op": "discard", "who": "opponent", "n": 2, "if_did": True}], True
    if printed == "look at an opponent's hand. then, choose a non-leader unit that opponent controls that costs 6 or less and return it to its owner's hand":
        return [{"op": "reveal_hand", "who": "opponent"},
                {"op": "bounce", "t": {**parse_target("an enemy non-leader unit"), "max_cost": 6}}], True
    if printed == "you may defeat a shield token on a friendly unit. if you do, give 2 experience tokens to that unit":
        return [{"op": "defeat", "t": {"s": "choose", "kind": "upgrade", "token_name": "shield", "host_side": "friendly", "opt": True},
                 "remember_host": True}, {"op": "experience", "n": 2, "t": {"s": "remembered", "key": "defeated_upgrade_host"}, "if_did": True}], True
    if printed == "you may defeat an experience token on a friendly unit. if you do, give an experience token to a friendly unit":
        return [{"op": "defeat", "t": {"s": "choose", "kind": "upgrade", "token_name": "experience", "host_side": "friendly", "opt": True}},
                {"op": "experience", "t": parse_target("a friendly unit"), "if_did": True}], True
    if printed == "defeat a friendly upgrade on a unit. if you do, give a shield token to that unit" or \
            printed == "you may defeat a friendly upgrade on a unit. if you do, give a shield token to that unit":
        return [{"op": "defeat", "t": {"s": "choose", "kind": "upgrade", "side": "friendly", "host_kind": "unit",
                                      "opt": printed.startswith("you may")}, "remember_host": True},
                {"op": "shield", "t": {"s": "remembered", "key": "defeated_upgrade_host"}, "if_did": True}], True
    if printed == "you may heal 2 damage from a unit. if it's a non-heroism unit, give a shield token to it":
        return [{"op": "heal", "n": 2, "t": {**parse_target("a unit"), "opt": True}},
                {"op": "shield", "t": {"s": "it"}, "if": {"not": {"selected_aspect": "heroism"}}, "if_did": True}], True
    if printed == "give a unit +2/+0 for this phase. if it's a non-villainy unit, also give an experience token to it":
        return [{"op": "buff", "p": 2, "t": parse_target("a unit")},
                {"op": "experience", "t": {"s": "it"}, "if": {"not": {"selected_aspect": "villainy"}}, "if_did": True}], True
    if printed == "you may discard a card from your hand. give 2 experience tokens to a unit in play with the same name as the discarded card":
        return [{"op": "discard", "chooser": "self", "optional": True},
                {"op": "experience", "n": 2, "t": {**parse_target("a unit"), "matches_discarded_name": True}, "if_did": True}], True
    if printed == "you may ready another unit with power equal to or less than the number of upgrades on enemy units":
        return [{"op": "ready", "t": {**parse_target("another unit"), "opt": True, "power_at_most_enemy_upgrades": True}}], True
    if printed == "defeat a non-leader unit that costs 3 or less. for each upgrade that was on that unit, give an experience token to a friendly unit":
        return [{"op": "defeat", "t": {**parse_target("a non-leader unit"), "max_cost": 3}, "remember_upgrade_count": True},
                {"op": "experience", "count_from": "defeated_upgrade_count", "t": parse_target("a friendly unit"),
                 "if": {"defeated_unit_had_upgrades": True}}], True
    if printed == "if you have no cards in your hand, you may deal 3 damage to a ground unit":
        return [{"op": "damage", "n": 3, "if": {"not": {"hand_min": 1}},
                 "t": {**parse_target("a ground unit"), "opt": True}}], True
    if printed == "if there are 5 or more cards in your discard pile, heal 3 damage from your base":
        return [{"op": "heal", "n": 3, "if": {"discard_min": 5}, "t": {"s": "own_base"}}], True
    if printed == "if a friendly unit attacked this phase, create a clone trooper token":
        return [{"op": "token", "name": "clone_trooper", "if": {"attacked_trait": ""}}], True
    if printed == "deal damage to a unit equal to the number of cards you've drawn this phase":
        return [{"op": "damage", "count_from": "cards_drawn", "t": parse_target("a unit")}], True
    if printed == "deal damage to an enemy unit equal to the number of units you control in its arena":
        return [{"op": "damage", "count_from": "friendly_target_arena", "t": parse_target("an enemy unit")}], True
    if printed == "choose a unit that entered play this phase. it gets -4/-4 for this phase":
        return [{"op": "buff", "p": -4, "h": -4, "t": {**parse_target("a unit"), "entered_this_phase": True}}], True
    if printed == "you may return a friendly non-leader, non-vehicle unit to its owner's hand":
        return [{"op": "bounce", "t": {**parse_target("a friendly non-leader non-vehicle unit"), "opt": True}}], True
    if printed == "you may return an enemy non-leader unit with less power than this unit to its owner's hand":
        return [{"op": "bounce", "t": {**parse_target("an enemy non-leader unit"),
                 "opt": True, "less_power_than_source": True}}], True
    if printed == "give an experience token to each of up to 3 rebel units that attacked this phase":
        return [{"op": "experience", "t": {**parse_target("up to 3 rebel units"), "attacked_this_phase": True}}], True
    if printed == "this unit deals damage equal to his power to an enemy ground unit":
        return [{"op": "damage", "count_from": "source_power", "t": parse_target("an enemy ground unit")}], True
    if printed == "discard a card from your deck. if it's a unit, you may return it to your hand":
        return [{"op": "mill", "n": 1}, {"op": "recover", "kind": "unit", "discarded_by_effect": True,
                 "optional": True, "if_did": True}], True
    if printed == "discard a card from your deck. if it shares an aspect with your base, return it to your hand":
        return [{"op": "mill", "n": 1}, {"op": "recover", "discarded_by_effect": True, "all": True,
                 "if": {"discarded_shares_base_aspect": True}, "if_did": True}], True
    if printed == "you may discard a card from your deck. if it doesn't share an aspect with your base, deal 2 damage to a ground unit":
        return [{"op": "mill", "n": 1, "optional": True},
                {"op": "damage", "n": 2, "t": parse_target("a ground unit"), "if_did": True,
                 "if": {"not": {"discarded_shares_base_aspect": True}}}], True
    if printed == "if the defending player controls no ready resources, create a battle droid token":
        return [{"op": "token", "name": "battle_droid", "if": {"defender_no_ready_resources": True}}], True
    if printed == "draw a card. each opponent who controls more resources than you discards a card from their hand":
        return [{"op": "draw", "n": 1}, {"op": "discard", "who": "opponent", "if": {"fewer_resources": True}}], True
    if printed == "for each player with 15 or more damage on their base, draw a card":
        return [{"op": "draw", "count_from": "heavily_damaged_bases"}], True
    if printed == "deal damage to each player's base equal to the number of cards in that player's hand":
        return [{"op": "damage", "amount": "target_controller_hand", "t": parse_target("each base")}], True
    if printed == "deal 3 damage to a unit. if that unit is guarding any captured cards, deal 6 damage instead":
        return [{"op": "damage", "amount": "guard_damage", "t": parse_target("a unit")}], True
    if printed == "give an enemy unit -2/-0 for this phase. if you control a force unit, give the enemy unit -2/-2 for this phase instead":
        return [{"op": "buff", "p": -2, "h": -2, "hp_if": {"control": parse_target("a friendly force unit")},
                 "t": parse_target("an enemy unit")}], True
    if printed == "give an enemy unit -4/-0 for this phase. it can't attack for this phase":
        return [{"op": "buff", "p": -4, "t": parse_target("an enemy unit")},
                {"op": "grant_temporary_ability", "t": {"s": "it"}, "ability": {"trigger": "constant", "flag": "cannot_attack"},
                 "if_did": True}], True
    if printed == "heal up to 2 damage from another unit and deal that much damage to this unit":
        return [{"op": "heal_up_to", "n": 2, "t": parse_target("another unit")},
                {"op": "damage", "amount": "healed", "t": {"s": "self"}, "if_did": True}], True
    if printed == "exhaust an enemy unit and return all upgrades on it that cost 4 or less to their owner's hands":
        return [{"op": "exhaust", "t": parse_target("an enemy unit")},
                {"op": "return_target_upgrades", "max_cost": 4, "t": {"s": "it"}}], True
    if printed == "return this unit and each upgrade on her to their owners' hands":
        return [{"op": "return_target_upgrades", "t": {"s": "self"}}, {"op": "bounce", "t": {"s": "self"}}], True
    if printed == "choose a friendly unit and give it +2/+2 for this phase. then, you may defeat a non-leader unit with power equal to or less than the chosen unit":
        return [{"op": "buff", "p": 2, "h": 2, "t": parse_target("a friendly unit")},
                {"op": "defeat", "t": {**parse_target("a non-leader unit"), "power_at_most_it": True, "opt": True}, "if_did": True}], True
    if printed == "give a friendly unit +2/+2 for this phase. exhaust each enemy unit in its arena with less power than it":
        return [{"op": "buff", "p": 2, "h": 2, "t": parse_target("a friendly unit")},
                {"op": "exhaust", "t": {**parse_target("each enemy unit"), "arena_of_it": True, "power_below_it": True},
                 "if_did": True}], True
    if printed == "you may play a lightsaber upgrade from your hand for free on this unit. if you do, ready him":
        return [{"op": "play_from_hand", "kind": "upgrade", "trait": "lightsaber", "free": True,
                 "attach_to_source": True, "optional": True},
                {"op": "ready", "t": {"s": "self"}, "if_did": True}], True
    if printed == "play a non-heroism unit from your hand for free. deal damage to your base equal to its cost":
        return [{"op": "play_from_hand", "kind": "unit", "exclude_aspect": "heroism", "free": True},
                {"op": "damage", "count_from": "selected_cost", "t": {"s": "own_base"}, "if_did": True}], True
    if printed == "heal 1 damage from a friendly unit and 1 damage from another friendly unit":
        return [{"op": "heal", "n": 1, "t": parse_target("a friendly unit")},
                {"op": "heal", "n": 1, "t": {**parse_target("a friendly unit"), "not_it": True}}], True
    if printed == "choose a non-leader unit and pay any number of resources. for each resource paid this way, give an experience token to the chosen unit":
        return [{"op": "select", "t": parse_target("a non-leader unit")}, {"op": "choose_payment", "if_did": True},
                {"op": "experience", "count_from": "resources_paid_now", "t": {"s": "it"}, "if_did": True}], True
    aspect_variants = {
        "you may heal 2 damage from a unit. if you control a aggression or cunning unit, you may heal 4 damage from a unit instead":
            ("heal", 2, 4, "a unit", ["aggression", "cunning"]),
        "you may deal 3 damage to a ground unit. if you control a command or cunning unit, you may deal 5 damage to a ground unit instead":
            ("damage", 3, 5, "a ground unit", ["command", "cunning"]),
        "you may return a non-leader unit that costs 2 or less to its owner's hand. if you control a command or aggression unit, you may return a non-leader unit that costs 4 or less instead":
            ("bounce", 2, 4, "a non-leader unit", ["command", "aggression"]),
    }
    if printed in aspect_variants:
        op, standard, boosted, target, aspects = aspect_variants[printed]
        base = {"op": op, "t": parse_target(target)}
        enhanced = dict(base)
        if op == "bounce":
            base["t"]["max_cost"] = standard
            enhanced["t"] = {**base["t"], "max_cost": boosted}
        else:
            base["n"] = standard
            enhanced["n"] = boosted
        return [{"op": "choose_one", "optional": True, "options": [
            {"label": f"{op.capitalize()} ({standard})", "effects": [base]},
            {"label": f"{op.capitalize()} ({boosted})", "if": {"friendly_unit_any_aspect": aspects},
             "effects": [enhanced]},
        ]}], True
    if printed == "give an experience token to this unit. if you control a cunning or vigilance unit, give 2 experience tokens to him instead":
        return [{"op": "experience", "t": {"s": "self"}, "count_from": "experience_by_friendly_aspect"}], True
    if printed == "discard 3 cards from your deck. you may return an underworld card discarded this way to your hand":
        return [{"op": "mill", "n": 3}, {"op": "recover", "trait": "underworld", "discarded_by_effect": True,
                 "optional": True, "if_did": True}], True
    if printed == "you may defeat a non-unique upgrade. if you control a vigilance or command unit, you may defeat an upgrade instead":
        return [{"op": "choose_one", "optional": True, "options": [
            {"label": "Defeat a non-unique upgrade", "effects": [{"op": "defeat", "t": {**parse_target("an upgrade"), "unique": False}}]},
            {"label": "Defeat any upgrade", "if": {"friendly_unit_any_aspect": ["vigilance", "command"]},
             "effects": [{"op": "defeat", "t": parse_target("an upgrade")}]},
        ]}], True
    if printed == "deal 3 damage to a unit. if there are 4 or more different aspects among friendly units, you may deal 5 damage to that unit instead":
        return [{"op": "choose_one", "options": [
            {"label": "Deal 3 damage", "effects": [{"op": "damage", "n": 3, "t": parse_target("a unit")}]},
            {"label": "Deal 5 damage", "if": {"friendly_unit_distinct_aspects_min": 4},
             "effects": [{"op": "damage", "n": 5, "t": parse_target("a unit")}]},
        ]}], True
    if printed == "exhaust an enemy unit. if you do, ready a friendly unit in the same arena with power equal to or less than that enemy unit":
        return [{"op": "exhaust", "t": parse_target("an enemy unit")},
                {"op": "ready", "t": {**parse_target("a friendly unit"), "arena_of_it": True,
                 "power_at_most_it": True}, "if_did": True}], True
    if printed == "you may discard 2 cards named keeper of skara nal from your hand. if you do, this unit gets +15/+0 and gains overwhelm for this attack":
        return [{"op": "discard", "n": 2, "name": "keeper of skara nal", "require_full_count": True,
                 "chooser": "self", "optional": True},
                {"op": "buff", "p": 15, "dur": "attack", "t": {"s": "self"}, "if_did": True},
                {"op": "gain_kw", "kw": "overwhelm", "dur": "attack", "t": {"s": "self"}, "if_did": True}], True
    if printed == "if you control fewer resources than an opponent, you may resource a card from your hand. if you do, resource the top card of your deck":
        return [{"op": "_resource_hand", "optional": True, "if": {"fewer_resources": True}},
                {"op": "resource_top", "if_did": True}], True
    if printed == "attack with a friendly unit. then attack with it again, even if it's exhausted. it can't attack bases for the second attack":
        return [{"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True}},
                {"op": "attack_with", "t": {"s": "it", "allow_exhausted": True, "units_only": True}, "if_did": True}], True
    if printed == "you may discard the top card of your deck. if it's not villainy, give a weakness token to an enemy unit":
        return [{"op": "choose_one", "optional": True, "options": [{"label": "Discard the top card", "effects": [
            {"op": "mill", "n": 1},
            {"op": "weakness", "t": parse_target("an enemy unit"), "if_did": True,
             "if": {"discarded_lacks_aspect": "villainy"}}]}]}], True
    if printed == "if you played another first order card this phase, you may deal 1 damage to a unit. if you do, deal 1 damage to a base":
        return [{"op": "damage", "n": 1, "t": {**parse_target("a unit"), "opt": True},
                 "if": {"played_trait": "first order", "played_other_than_source": True}},
                {"op": "damage", "n": 1, "t": parse_target("a base"), "if_did": True}], True
    if printed == "defeat an enemy space unit with 3 or less remaining hp. if you do and an opponent controls no space units, you may give an experience token to a unit":
        return [{"op": "defeat", "t": {**parse_target("an enemy space unit"), "max_hp": 3}},
                {"op": "experience", "t": {**parse_target("a unit"), "opt": True}, "if_did": True,
                 "if": {"enemy_arena_empty": "space"}}], True
    if printed == "you may return another friendly non-leader unit to its owner's hand. if you do, deal damage to a unit equal to the returned unit's cost":
        return [{"op": "bounce", "t": {**parse_target("another friendly non-leader unit"), "opt": True}},
                {"op": "damage", "count_from": "selected_cost", "t": parse_target("a unit"), "if_did": True}], True
    if printed == "you may play a heroism unit from your hand. it costs 2 less for each arena in which you control the most units":
        return [{"op": "play_from_hand", "kind": "unit", "aspect": "heroism", "optional": True,
                 "discount_per_majority_arena": 2}], True
    if printed == "you may deal 1 damage to a unit. if that unit is defeated this way, give an advantage token to a unit":
        return [{"op": "damage", "n": 1, "t": {**parse_target("a unit"), "opt": True}, "resolve_defeat": True},
                {"op": "advantage", "t": parse_target("a unit"), "if": {"selected_defeated": True}, "if_did": True}], True
    if printed == "for each upgrade on attached unit not named advantage, give an advantage token to attached unit":
        return [{"op": "advantage", "t": {"s": "attached"}, "count_from": "non_advantage_upgrades_on_host"}], True
    if printed == "choose another friendly unit. while this unit is in play, the chosen unit gets +2/+2":
        return [{"op": "linked_bonus", "p": 2, "h": 2, "t": parse_target("another friendly unit")}], True
    if printed == "you may deal 1 damage to another ground unit. if you control that unit, the next unit you play this phase costs 1 less":
        return [{"op": "damage", "n": 1, "t": {**parse_target("another ground unit"), "opt": True}},
                {"op": "discount_next", "filter": {"kind": "unit"}, "if": {"selected_unit_friendly": True},
                 "if_did": True}], True
    if printed == "each of the next 3 republic cards you play this phase costs 1 less":
        return [{"op": "discount_next", "filter": {"kind": "card", "trait": "republic"}, "uses": 3}], True
    if printed == "if the defending player controls more resources than you, this unit gets +2/+0 for this attack":
        return [{"op": "buff", "p": 2, "dur": "attack", "t": {"s": "self"}, "if": {"fewer_resources": True}}], True
    if printed == "if you've attacked with another separatist unit this phase, this unit gets +3/+0 for this phase":
        return [{"op": "buff", "p": 3, "dur": "phase", "t": {"s": "self"},
                 "if": {"attacked_trait": "separatist", "attack_other_than_source": True}}], True
    if printed == "you may exhaust a friendly droid unit or general grievous. if you do, this unit gets +2/+0 for this attack":
        return [{"op": "exhaust", "t": {**parse_target("a friendly unit"), "opt": True, "ready": True,
                 "include_undeployed_leader": True,
                 "trait_or_name": {"trait": "droid", "name": "general grievous"}}},
                {"op": "buff", "p": 2, "dur": "attack", "t": {"s": "self"}, "if_did": True}], True
    if printed == "play a unit from your hand. it costs 1 less for each heroism aspect icon among friendly units":
        return [{"op": "play_from_hand", "kind": "unit", "discount_friendly_icons": "heroism"}], True
    if printed == "choose up to 3 units that share the same trait. each of those units gets +2/+0 for this phase":
        return [{"op": "buff", "p": 2, "dur": "phase", "shared_selection_trait": True,
                 "t": {**parse_target("a unit"), "count": 3, "upto": True}}], True
    if printed == "ready up to 3 units. each of those units gets +1/+0 and gains overwhelm for this phase":
        return [{"op": "ready", "t": {**parse_target("a unit"), "count": 3, "upto": True}, "record_all_targets": True},
                {"op": "buff", "p": 1, "dur": "phase", "t": {"s": "selected_group"}, "if_did": True},
                {"op": "gain_kw", "kw": "overwhelm", "dur": "phase", "t": {"s": "selected_group"}, "if_did": True}], True
    if printed == "choose 3 cards in your discard pile with different names. if you do, return 1 of them at random to your hand":
        return [{"op": "recover", "count": 3, "different_selection_names": True, "random_one": True}], True
    if printed == "give a unit -2/-2 for this phase. if you control a force unit, give it -3/-3 instead":
        return [{"op": "buff", "p": -1, "h": -1, "count_from": "force_debuff", "t": parse_target("a unit")}], True
    if printed == "a friendly non-vehicle unit deals damage equal to its remaining hp to an enemy unit":
        return [{"op": "select", "t": parse_target("a friendly non-vehicle unit")},
                {"op": "damage_from_it", "amount": "remaining_hp", "t": parse_target("an enemy unit"), "if_did": True}], True
    if printed == "each friendly unit with hidden can't be attacked for this phase":
        return [{"op": "cannot_be_attacked", "t": {**parse_target("each friendly unit"), "keyword": "hidden"}}], True
    if printed in ("heal up to 2 damage form a unit. if you do, deal that much damage to a unit",
                   "heal up to 2 damage from a unit. if you do, deal that much damage to a unit"):
        return [{"op": "heal_up_to", "n": 2, "t": parse_target("a unit")},
                {"op": "damage", "amount": "healed", "t": parse_target("a unit"), "if_did": True}], True
    if printed == "pay up to 6. for each resource paid this way, give an experience token to this unit":
        return [{"op": "choose_payment", "n": 6},
                {"op": "experience", "count_from": "resources_paid_now", "t": {"s": "self"}, "if_did": True}], True
    if printed == "if there are 4 or more exhausted units in play, create a spy token":
        return [{"op": "token", "name": "spy", "if": {"control": {"kind": "unit", "exhausted": True}, "min": 4}}], True
    if printed == "if you control chancellor palpatine, you may give an experience token to a unit":
        return [{"op": "experience", "t": {**parse_target("a unit"), "opt": True},
                 "if": {"controls_name": "chancellor palpatine"}}], True
    if printed == "you may disclose vigilance vigilance. if you do, heal up to 4 damage from among other units":
        return [{"op": "disclose", "aspects": ["vigilance", "vigilance"], "optional": True},
                {"op": "split_unit_damage", "n": 4, "heal": True, "target": {"kind": "unit", "other": True}, "if_did": True}], True
    if printed == "deal damage to a unit equal to twice the number of units you control in its arena":
        return [{"op": "damage", "n": 2, "count_from": "friendly_target_arena", "t": parse_target("a unit")}], True
    if printed == "you may disclose cunning. if you do, each opponent discards a random card from their hand":
        return [{"op": "disclose", "aspects": ["cunning"], "optional": True},
                {"op": "discard", "who": "opponent", "random": True, "if_did": True}], True
    if printed == "defeat a unit with cost equal to or less than the number of villainy aspect icons among friendly units":
        return [{"op": "defeat", "t": {**parse_target("a unit"), "cost_at_most_friendly_icons": "villainy"}}], True
    if printed == "you may give an experience token and a shield token to a unit. if you control a vigilance or aggression unit, you may give an experience token and a shield token to each of up to 2 units instead":
        condition = {"any": [{"control": {"kind": "unit", "side": "friendly", "aspect": aspect}}
                             for aspect in ("vigilance", "aggression")]}
        return [{"op": "give_pair", "tokens": ["experience", "shield"],
                 "t": {**parse_target("a unit"), "upto": True}, "count_if": condition, "matching_count": 2}], True
    if printed == "for each opponent, choose one: either deal 3 damage to that player's base, or that player discards a card from their hand":
        return [{"op": "choose_one", "options": [
            {"label": "Deal 3 damage to the opponent's base", "effects": [{"op": "damage", "n": 3, "t": {"s": "enemy_base"}}]},
            {"label": "Opponent discards a card", "effects": [{"op": "discard", "who": "opponent"}]},
        ]}], True
    captures = {
        "you may have this unit capture a friendly non-vehicle, non-leader unit":
            {"source_captures": True, "allow_friendly": True, "friendly_only": True, "optional_capture": True, "not_vehicle": True},
        "this unit captures an enemy non-leader unit that costs 2 or less":
            {"source_captures": True, "max_cost": 2},
        "attached unit captures an enemy non-leader unit with less remaining hp than it":
            {"attached_host_captures": True, "less_hp_than_guard": True},
        "your base captures an enemy non-leader unit. at the start of the regroup phase, its owner rescues it":
            {"base_captures": True, "rescue_at_regroup": True},
    }
    if printed in captures:
        return [{"op": "capture", "same_arena": False, **captures[printed]}], True
    attack_power_scales = {
        "attack with a unit. it gets +1/+0 for this attack for each unit the defending player controls in its arena": "defenders_in_arena",
        "attack with a unit. for this attack, it gets +1/+0 for each card in your hand": "hand",
        "attack with a unit. it gets +1/+0 for this attack for each unit controlled by the defending player": "defenders",
    }
    if printed in attack_power_scales:
        return [{"op": "attack_with", "t": {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True},
                 "power_scale": attack_power_scales[printed]}], True
    if printed == "attack with a vehicle unit. prevent all damage that would be dealt to it during this attack":
        return [{"op": "attack_with", "t": {"s": "choose", "kind": "unit", "trait": "vehicle", "side": "friendly", "can_attack": True},
                 "prevent_attack_damage": True}], True
    if printed == "prevent all combat damage that would be dealt to this unit for this attack":
        return [{"op": "prevent_attack_damage", "combat_only": True, "t": {"s": "self"}}], True
    if printed == "you may use the force. if you do, the attacker gets -2/-0 for this attack":
        return [{"op": "use_force", "optional": True},
                {"op": "buff", "p": -2, "dur": "attack", "t": {"s": "attacker"}, "if_did": True}], True
    if printed in ("attack with a unit. it gets +2/+0 and gains overwhelm for this attack. after completing this attack, defeat it",
                   "you may attack with another unit. it gets +2/+0 and gains overwhelm for this attack. after completing this attack, defeat it"):
        optional = printed.startswith("you may")
        return [{"op": "attack_with", "t": {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True,
                                             "opt": optional, "other": optional},
                 "pre": [{"op": "buff", "p": 2}, {"op": "gain_kw", "kw": "overwhelm"}]},
                {"op": "defeat", "t": {"s": "it"}, "if_did": True}], True
    if printed == 'attack with a vehicle unit. for this attack, it gets +2/+0 and gains: "when this unit deals damage to a base: draw a card."':
        return [{"op": "attack_with", "t": {"s": "choose", "kind": "unit", "trait": "vehicle", "side": "friendly", "can_attack": True},
                 "pre": [{"op": "buff", "p": 2}], "grant_attack_ability": {
                     "trigger": "any_base_damage_dealt", "text": "When this unit deals damage to a base: Draw a card.",
                     "effects": [{"op": "draw"}]}}], True
    if printed == 'draw a card, then attack with a unit. for this attack, it gets +2/+0 and gains: "when this unit deals combat damage: defeat it."':
        return [{"op": "draw"}, {"op": "attack_with",
                "t": {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True},
                "pre": [{"op": "buff", "p": 2}], "grant_attack_ability": {
                    "trigger": "combat_damage_dealt", "text": "When this unit deals combat damage: Defeat it.",
                    "effects": [{"op": "defeat", "t": {"s": "self"}}]}}], True
    if printed == "discard 2 cards from your deck. you may return a aggression card discarded this way to your hand":
        return [{"op": "mill", "n": 2}, {"op": "recover", "aspect": "aggression", "discarded_by_effect": True,
                                      "optional": True, "if_did": True}], True
    if printed == "if no resources were paid to play this unit, give an experience token to it":
        return [{"op": "experience", "t": {"s": "self"}, "if": {"played_without_resources": True}}], True
    if printed == "for this phase, each enemy unit gets -2/-0 while it's attacking a base":
        return [{"op": "grant_temporary_ability", "t": parse_target("each enemy unit"), "ability": {
            "trigger": "constant", "flag": "attack_base_bonus", "p": -2, "text": "Gets -2/-0 while attacking a base.",
        }}], True
    if printed == "you may choose a ground unit. if you do, it loses its keywords for this phase":
        return [{"op": "suppress_keywords", "t": {**parse_target("a ground unit"), "opt": True}}], True
    if printed == "if an opponent controls an upgrade, give an experience token to a unit":
        return [{"op": "experience", "t": parse_target("a unit"),
                 "if": {"control": {"kind": "upgrade", "side": "enemy"}}}], True
    if printed == "you may use the force. if you do, heal 2 damage from your base":
        return [{"op": "use_force", "optional": True}, {"op": "heal", "n": 2, "t": {"s": "own_base"}, "if_did": True}], True
    if printed == "heal 2 damage from a vehicle unit that attacked this phase":
        return [{"op": "heal", "n": 2, "t": {**parse_target("a vehicle unit"), "attacked_this_phase": True}}], True
    if printed == "defeat a non-leader upgrade attached to a unit. if you do, deal 1 damage to that unit":
        return [{"op": "defeat", "t": {**parse_target("an upgrade"), "nonleader": True, "host_kind": "unit"},
                 "remember_host": True}, {"op": "damage", "n": 1, "t": {"s": "remembered", "key": "defeated_upgrade_host"},
                 "if_did": True}], True
    if printed == "deal 3 damage to a space unit. if that unit is defeated this way, you may deal 2 damage to a base":
        return [{"op": "damage", "n": 3, "t": parse_target("a space unit"), "resolve_defeat": True},
                {"op": "damage", "n": 2, "t": {**parse_target("a base"), "opt": True}, "if": {"selected_defeated": True}}], True
    if printed == "if no other units have attacked this phase, heal 2 damage from your base":
        return [{"op": "heal", "n": 2, "t": {"s": "own_base"}, "if": {"no_other_units_attacked": True}}], True
    if printed == "if no other units have attacked this phase, you may give a unit -2/-0 for this phase":
        return [{"op": "buff", "p": -2, "dur": "phase", "t": {**parse_target("a unit"), "opt": True},
                 "if": {"no_other_units_attacked": True}}], True
    if printed == "choose an enemy unit. for this phase, that unit can't deal combat damage":
        return [{"op": "block_combat_damage", "t": parse_target("an enemy unit")}], True
    if printed == "choose an arena. you may deal 3 damage to each unit in that arena":
        return [{"op": "choose_one", "options": [
            {"label": arena.capitalize(), "arena": arena, "effects": [{"op": "damage", "n": 3,
                "optional": True, "t": {"s": "each", "kind": "unit", "arena": arena}}]}
            for arena in ("ground", "space")
        ]}], True
    if printed == "ready another friendly unit. it can't be attacked this phase":
        return [{"op": "ready", "t": parse_target("another friendly unit")},
                {"op": "cannot_be_attacked", "t": {"s": "it"}, "if_did": True}], True
    if printed == "you may defeat an upgrade attached to a space unit":
        return [{"op": "defeat", "t": {**parse_target("an upgrade"), "opt": True, "attached_arena": "space"}}], True
    if printed == "an opponent chooses a ground unit they control. you may deal 7 damage to that unit":
        return [{"op": "select", "chooser": "opponent", "t": parse_target("an enemy ground unit")},
                {"op": "damage", "n": 7, "t": {"s": "it"}, "optional": True, "if_did": True}], True
    if printed == "you may use the force. if you do, defeat each non-sith unit with 3 or less remaining hp":
        return [{"op": "use_force", "optional": True},
                {"op": "defeat", "t": {"s": "each", "kind": "unit", "not_trait": "sith", "max_hp": 3}, "if_did": True}], True
    if printed == "if a friendly non-leader unit shares a trait with a friendly leader, heal 4 damage from a unit or base":
        return [{"op": "heal", "n": 4, "t": parse_target("a unit or base"), "if": {"friendly_unit_shares_leader_trait": True}}], True
    if printed == "reveal the top card of your deck. if it shares a trait with a friendly unit, draw it":
        return [{"op": "inspect_deck_top", "deck": "self", "resolution": "reveal"},
                {"op": "draw", "if": {"revealed_shares_friendly_trait": True}, "if_did": True}], True
    if printed == "attack with a unit. if it shares a trait with another friendly unit, it gets +2/+0 for this attack":
        return [{"op": "attack_with",
                 "t": {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True},
                 "pre": [{"op": "buff", "p": 2, "if": {"selected_shares_other_friendly_trait": True}}]}], True
    if printed == "for each friendly unit with a different name, give each unit you control +1/+1 for this phase":
        return [{"op": "buff", "p": 1, "h": 1, "count_from": "distinct_friendly_names",
                 "t": parse_target("each friendly unit")}], True
    if printed == "if you control exactly one unit, play a non-vehicle unit from your hand that shares a trait with the unit you control. it costs 5 less":
        return [{"op": "play_from_hand", "kind": "unit", "not_trait": "vehicle", "share_only_friendly_unit_trait": True,
                 "discount": 5, "if": {"exactly_one_friendly_unit": True}}], True
    if printed == "reveal the top 2 cards of a deck. if you do, you may exhaust a unit that shares a trait with one of those cards. put those cards on the bottom of that deck in a random order":
        return [{"op": "choose_player"}, {"op": "reveal_deck_cards", "n": 2},
                {"op": "exhaust", "t": {**parse_target("a unit"), "shares_revealed_trait": True, "opt": True}, "if_did": True},
                {"op": "bottom_revealed_cards"}], True
    if printed == "if you created a token this phase, exhaust an enemy unit":
        return [{"op": "exhaust", "t": parse_target("an enemy unit"), "if": {"created_token_this_phase": True}}], True
    if printed == "choose an aspect, then discard a card from a deck. if it has the chosen aspect, create a credit token":
        return [{"op": "choose_aspect"}, {"op": "choose_player"}, {"op": "mill", "who": "selected_player"},
                {"op": "token", "name": "credit", "if": {"discarded_matches_aspect": True}}], True
    if printed == "you may defeat a friendly credit token. if you do, create 3 credit tokens":
        return [{"op": "defeat_friendly_credits", "optional": True}, {"op": "token", "name": "credit", "n": 3, "if_did": True}], True
    if printed == "defeat any number of friendly credit tokens. give an experience token to this unit for each credit defeated this way":
        return [{"op": "defeat_friendly_credits", "any": True},
                {"op": "experience", "t": {"s": "self"}, "count_from": "defeated_credits", "if_did": True}], True
    if printed == "you may defeat a credit token. if you do, give an experience token to this unit and another friendly unit":
        return [{"op": "defeat_friendly_credits", "optional": True},
                {"op": "experience", "t": {"s": "self"}, "if_did": True},
                {"op": "experience", "t": parse_target("another friendly unit"), "if_did": True}], True
    if printed == "you may defeat a credit token. if you do, deal 1 damage to a unit or base":
        return [{"op": "defeat_friendly_credits", "optional": True},
                {"op": "damage", "n": 1, "t": parse_target("a unit or base"), "if_did": True}], True
    if printed == "return any number of friendly resources to their owner's hands. for each resource returned this way, create a credit token":
        return [{"op": "return_resources", "all": True},
                {"op": "token", "name": "credit", "count_from": "returned_resources", "if_did": True}], True
    if printed == "for this phase, each friendly unit gains: \"on attack: create a credit token.\"":
        return [{"op": "grant_temporary_ability", "t": parse_target("each friendly unit"),
                 "ability": {"trigger": "on_attack", "text": "On Attack: Create a Credit token.",
                             "effects": [{"op": "token", "name": "credit"}]}}], True
    if printed == "create a credit token. you may deal damage to a unit equal to the number of friendly credit tokens":
        return [{"op": "token", "name": "credit"},
                {"op": "damage", "count_from": "friendly_credits", "t": {**parse_target("a unit"), "opt": True}}], True
    if printed == "if this unit had 5 or more power, for this phase you may play this unit from your discard pile for free and give 2 weakness tokens to it":
        return [{"op": "grant_discard_play", "cards": "source", "free": True, "weakness": 2,
                 "if": {"source_last_power_min": 5}}], True
    if printed == "for this phase, this unit's owner may play it from their discard pile for free":
        return [{"op": "grant_discard_play", "cards": "source", "player": "owner", "free": True}], True
    if printed == "choose an opponent. for this phase, they may play this unit from its owner's discard pile for free":
        return [{"op": "grant_discard_play", "cards": "source", "player": "opponent", "free": True}], True
    if printed == "choose a non-vehicle unit in your discard pile not named boga. for this phase, you may play that unit from your discard pile. it costs 1 less":
        return [{"op": "recover", "kind": "unit", "not_trait": "vehicle", "not_name": "boga", "select_only": True},
                {"op": "grant_discard_play", "cards": "selected", "discount": 1, "if_did": True}], True
    if printed in (
        "search the top 8 cards of your deck for any number of clone units with combined cost 4 or less and discard them. for this phase, you may play those cards from your discard pile for free",
        "search the top 10 cards of your deck for a unit that costs 2 or less and discard it. for this phase, you may play that card from your discard pile for free",
    ):
        clans = printed.startswith("search the top 8")
        filt = {"kind": "unit", "trait": "clone"} if clans else {"kind": "unit", "max_cost": 2}
        effect = {"op": "search", "n": 8 if clans else 10, "filter": filt, "destination": "discard", "count": 8 if clans else 1}
        if clans:
            effect["combined_cost"] = 4
        return [effect, {"op": "grant_discard_play", "cards": "searched", "free": True}], True
    if printed == "discard a card from the defending player's deck. for this phase, you may play that card from their discard pile, ignoring its aspect penalties":
        return [{"op": "mill", "who": "defending_player"},
                {"op": "grant_discard_play", "cards": "discarded", "ignore_aspects": True, "if_did": True}], True
    if printed == "look at an opponent's hand and discard a card from it. if you do, they draw a card. if the discarded card is a unit, for this phase you may play it from their discard pile, ignoring its aspect penalties":
        return [{"op": "discard", "who": "opponent", "chooser": "self", "look_at_hand": True},
                {"op": "draw", "who": "opponent", "if_did": True},
                {"op": "grant_discard_play", "cards": "discarded", "ignore_aspects": True,
                 "if": {"discarded_kind": "unit"}}], True
    if printed == "choose a non-leader unit. its owner puts it on the top or bottom of their deck":
        return [{"op": "owner_chooses_deck_position", "t": parse_target("a non-leader unit")}], True
    if printed == "defeat any number of non-leader units with a total of 6 or less remaining hp. create a mandalorian token for each unit defeated this way":
        return [{"op": "defeat", "combined_hp": 6, "track_defeats": True,
                 "t": {**parse_target("a non-leader unit"), "all_available": True, "upto": True}},
                {"op": "token", "name": "mandalorian", "count_from": "effect_defeats", "if_did": True}], True
    if printed == "return up to 2 non-leader units in the same arena with a combined cost 3 or less to their owners' hands":
        return [{"op": "bounce", "combined_cost": 3, "same_selection_arena": True,
                 "t": {**parse_target("a non-leader unit"), "count": 2, "upto": True, "max_cost": 3}}], True
    if printed in ("a friendly unit captures any number of enemy non-leader units with a total of 7 or less remaining hp",
                   "this unit captures up to 3 enemy non-leader units with a total of 8 or less remaining hp"):
        source_captures = printed.startswith("this unit")
        return [{"op": "capture", "source_captures": source_captures, "same_arena": False,
                 "combined_hp": 8 if source_captures else 7, "max_targets": 3 if source_captures else 9999}], True
    if printed == "the defending player may rescue a card they own guarded by this unit. if they do, draw 2 cards":
        return [{"op": "choose_captive", "source_guard": True, "chooser": "defending_player", "owned_only": True, "optional": True},
                {"op": "draw", "n": 2, "if_did": True}], True
    if printed == "if this upgrade was on a friendly night unit, return this upgrade from your discard pile to your hand":
        return [{"op": "recover_self", "if": {"was_on_friendly_night_unit": True}}], True
    if printed == 'for this phase, each friendly unit gains: "when defeated: deal 2 damage to an enemy unit."':
        return [{"op": "grant_temporary_ability", "t": parse_target("each friendly unit"),
                 "ability": {"trigger": "when_defeated", "text": "When Defeated: Deal 2 damage to an enemy unit.",
                             "effects": [{"op": "damage", "n": 2, "t": parse_target("an enemy unit")}]}}], True
    if printed == "an opponent creates credit tokens equal to this unit's cost":
        return [{"op": "token", "name": "credit", "who": "opponent", "count_from": "source_cost"}], True
    if printed == "you may collect that bounty again":
        return [{"op": "repeat_bounty", "optional": True}], True
    if printed == "you may use that ability again":
        return [{"op": "repeat_resolved_ability", "optional": True}], True
    if printed == "you may exhaust this leader. if you do, use that ability again":
        return [{"op": "exhaust", "optional": True, "t": {"s": "self"}},
                {"op": "repeat_resolved_ability", "if_did": True}], True
    if printed == "you may pay 2 and exhaust this leader. if you do, use that ability again":
        return [{"op": "pay_resources", "n": 2, "optional": True, "if": {"source_ready": True}},
                {"op": "exhaust", "t": {"s": "self"}, "if_did": True},
                {"op": "repeat_resolved_ability", "if_did": True}], True
    if printed == "you may use a \"when defeated\" ability on another friendly unit":
        return [{"op": "use_defeat_abilities", "t": {**parse_target("another friendly unit"), "opt": True, "has_defeat_ability": True}}], True
    if printed == "you may use all of its \"when defeated\" abilities again":
        return [{"op": "use_defeat_abilities", "repeat_subject": True, "optional": True}], True
    if printed in (
        "look at an opponent's hand. you may discard a card from it. if you do, that player draws a card",
        "look at an opponent's hand. you may discard 1 of those cards. if you do, that player draws a card",
        "look at the defending player's hand. you may discard a card from it. if you do, that player draws a card",
    ):
        who = "defending_player" if "defending player" in printed else "opponent"
        return [{"op": "discard", "who": who, "chooser": "self", "optional": True, "look_at_hand": True},
                {"op": "draw", "who": who, "if_did": True}], True
    if printed == "you may exhaust this leader. if you do, look at the top 2 cards of the defending player's deck. discard 1 of those cards":
        return [{"op": "exhaust", "t": {"s": "self"}, "optional": True},
                {"op": "scry", "n": 2, "who": "defending_player", "discard": True, "if_did": True}], True
    if printed == "you may pay 4. if you do, choose an arena. exhaust each unit in that arena":
        return [{"op": "pay_resources", "n": 4, "optional": True},
                {"op": "choose_one", "if_did": True, "options": [
                    {"label": arena.capitalize(), "arena": arena,
                     "effects": [{"op": "exhaust", "t": {"s": "each", "kind": "unit", "arena": arena}}]}
                    for arena in ("ground", "space")
                ]}], True
    if printed == "an opponent chooses one: they create a credit token. ready this unit. ‖ you may deal 5 damage to a unit":
        return [{"op": "choose_one", "who": "opponent", "options": [
            {"label": "Create a Credit and ready the unit", "effects": [
                {"op": "token", "name": "credit", "who": "opponent"}, {"op": "ready", "t": {"s": "self"}}]},
            {"label": "Let the unit deal 5 damage", "effects": [
                {"op": "damage", "n": 5, "t": {**parse_target("a unit"), "opt": True}}]},
        ]}], True
    if printed == "if you discarded a card from your hand or deck this phase, give a shield token to this unit":
        return [{"op": "shield", "t": {"s": "self"}, "if": {"discarded_from_hand_or_deck": True}}], True
    if printed == "reveal the top card of your deck and an opponent's deck. for each card that costs 3 or more revealed this way, this unit gets -2/-2 for this phase":
        return [{"op": "reveal_deck_tops", "min_cost": 3},
                {"op": "buff", "p": -2, "h": -2, "count_from": "revealed_cost_matches", "t": {"s": "self"}}], True
    if printed == "you may ready 2 resources":
        return [{"op": "ready_resource", "n": 2, "optional": True}], True
    if printed == "you may disclose cunning cunning villainy. if you do, ready 2 resources":
        return [{"op": "disclose", "aspects": ["cunning", "cunning", "villainy"], "optional": True},
                {"op": "ready_resource", "n": 2, "if_did": True}], True
    if printed == "give another unit +2/+2 for this phase. you may attack with that unit":
        return [{"op": "buff", "p": 2, "h": 2, "dur": "phase", "t": parse_target("another unit")},
                {"op": "attack_with", "t": {"s": "it"}, "optional": True, "if_did": True}], True
    if printed in ("attack with a unit. after completing the attack, give 3 advantage tokens to a unit",
                   "attack with a space unit. after completing this attack, you may exhaust a space unit"):
        space = printed.startswith("attack with a space")
        attacker = {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True}
        if space:
            attacker["arena"] = "space"
        follow_up = {"op": "exhaust", "t": {**parse_target("a space unit"), "opt": True}} if space else {
            "op": "advantage", "n": 3, "t": parse_target("a unit")}
        return [{"op": "attack_with", "t": attacker}, {**follow_up, "if_did": True}], True
    if printed == "an opponent chooses a unit they control. give a weakness token to it":
        return [{"op": "weakness", "chooser": "opponent", "t": parse_target("an enemy unit")}], True
    if printed == "an opponent chooses a unit or base they control. you may deal 2 damage to it":
        return [{"op": "select", "chooser": "opponent", "t": {"s": "choose", "kind": "unit_or_base", "side": "enemy"}},
                {"op": "damage", "n": 2, "t": {"s": "it"}, "optional": True, "if_did": True}], True
    if printed == "its controller may pay 2. if they don't, exhaust that leader":
        return [{"op": "exhaust_unless_paid", "n": 2, "t": {"s": "it"}}], True
    if printed == "if the defending unit isn't a droid or vehicle, you may pay 2. if you do, give 2 weakness tokens to it":
        return [{"op": "pay_resources", "n": 2, "optional": True, "if": {"defender_excludes_traits": ["droid", "vehicle"]}},
                {"op": "weakness", "n": 2, "t": {"s": "defender"}, "if_did": True}], True
    if printed in (
        "play an upgrade from your resources on a unit that entered play this phase. if you do, resource the top card of your deck",
        "you may play an upgrade from your resources on a friendly unit. if you do, resource the top card of your deck",
    ):
        optional = printed.startswith("you may")
        host = parse_target("a friendly unit" if optional else "a unit")
        if not optional:
            host["entered_this_phase"] = True
        return [{"op": "play_from_hand", "kind": "upgrade", "source_zone": "resource",
                 "attachment_filter": host, "resource_on_play": True, "optional": optional}], True
    if printed == "you may have it deal damage equal to its power to a unit in the same arena":
        return [{"op": "damage_from_it", "t": {**parse_target("a unit"), "arena_of_it": True, "opt": True}}], True
    if printed == "give a friendly unit +1/+0 for this phase for each other friendly unit with less power than it":
        return [{"op": "buff", "p": 1, "dur": "phase", "count_from": "weaker_friendly_units",
                 "t": parse_target("a friendly unit")}], True
    if printed == "discard a unit from your hand. deal 5 damage to a unit that costs more than the discarded card":
        return [{"op": "discard", "kind": "unit"},
                {"op": "damage", "n": 5, "t": {**parse_target("a unit"), "cost_above_discarded": True}, "if_did": True}], True
    if printed == "you may exhaust a friendly leader. if you do, this unit gets +2/+0 for this attack":
        return [{"op": "exhaust", "t": {"s": "choose", "kind": "leader", "side": "friendly", "opt": True, "ready": True}},
                {"op": "buff", "p": 2, "dur": "attack", "t": {"s": "self"}, "if_did": True}], True
    if printed == "you may ready another unit. if you do, heal damage from a base equal to that unit's cost":
        return [{"op": "ready", "t": {**parse_target("another unit"), "opt": True}, "track_ready": True},
                {"op": "heal", "count_from": "selected_cost", "t": parse_target("a base"), "if_did": True}], True
    if printed == "an opponent creates 2 tie fighter tokens and readies them. then, play a vehicle unit from your hand. it costs 3 less":
        return [{"op": "token", "name": "tie_fighter", "n": 2, "ready": True, "who": "opponent"},
                {"op": "play_from_hand", "kind": "unit", "trait": "vehicle", "discount": 3}], True
    if printed == "deal 8 indirect damage to a player. if you control a capital ship unit, deal 12 indirect damage instead":
        return [{"op": "indirect_damage", "n": 8, "capital_ship_amount": 12, "player": "choose"}], True
    if printed == "discard a card from your deck. if it has an odd cost, you may give an experience token to another unit":
        return [{"op": "mill"}, {"op": "experience", "t": {**parse_target("another unit"), "opt": True},
                                  "if": {"discarded_odd_cost": True}}], True
    if printed == "an opponent discards a card from their hand. if it's a unit, you may exhaust a unit":
        return [{"op": "discard", "who": "opponent"},
                {"op": "exhaust", "t": {**parse_target("a unit"), "opt": True}, "if": {"discarded_kind": "unit"}}], True
    if printed == "if you control another bounty hunter unit, you may deal damage equal to this unit's power to a ground unit":
        return [{"op": "damage", "count_from": "source_power", "t": {**parse_target("a ground unit"), "opt": True},
                 "if": {"control": {**parse_target("another friendly unit"), "trait": "bounty hunter"}}}], True
    if printed == "play the top card of your deck":
        return [{"op": "play_from_hand", "kind": "card", "source_zone": "deck_top"}], True
    if printed == "return this unit to your hand":
        return [{"op": "bounce", "t": {"s": "self"}}], True
    if printed == "defeat an enemy non-leader unit. its controller resources it from its owner's discard pile":
        return [{"op": "defeat", "t": parse_target("an enemy non-leader unit")},
                {"op": "resource_selected_discard", "who": "selected_controller", "if_did": True}], True
    if printed in ("you may choose a friendly unit and an enemy non-leader unit. if you do, defeat those units",
                   "choose a friendly unit and an enemy unit in the same arena. if you do, deal 3 damage to each of them"):
        same_arena = "same arena" in printed
        friendly = parse_target("a friendly unit")
        enemy = parse_target("an enemy unit" if same_arena else "an enemy non-leader unit")
        if same_arena:
            friendly["requires_enemy_in_arena"] = True
            enemy["arena_of_it"] = True
        else:
            friendly["opt"] = True
        action = {"op": "damage", "n": 3} if same_arena else {"op": "defeat"}
        return [{"op": "select_unit_pair", "selectors": [friendly, enemy], "effect": action, "require_both": True}], True
    if printed in ("each player chooses a unit they control. defeat those units",
                   "each player chooses a unit they control. deal 3 damage to each chosen unit"):
        action = {"op": "defeat"} if "defeat" in printed else {"op": "damage", "n": 3}
        return [{"op": "select_unit_pair", "selectors": [parse_target("a friendly unit"), parse_target("an enemy unit")],
                 "effect": action, "each_player": True}], True
    if printed == "give a weakness token to a unit. if you control a naboo base, give 2 weakness tokens to that unit instead":
        return [{"op": "weakness", "t": parse_target("a unit"), "count_from": "naboo_base_weakness"}], True
    if printed == "deal 2 damage to their base":
        return [{"op": "damage", "n": 2, "t": {"s": "enemy_base"}}], True
    if printed == "if an opponent controls an endor, kashyyyk, naboo, or tatooine base, draw a card":
        return [{"op": "draw", "if": compile_condition(printed.removeprefix("if ").removesuffix(", draw a card"))}], True
    if printed == "if you control more space units than an opponent, deal 4 damage to a ground unit that opponent controls":
        return [{"op": "damage", "n": 4, "t": parse_target("an enemy ground unit"), "if": {"more_units_in": "space"}}], True
    if printed == "choose a unit with less power than a friendly unit. it gets +2/+0 for this phase":
        return [{"op": "buff", "p": 2, "dur": "phase",
                 "t": {**parse_target("a unit"), "less_power_than_friendly": True}}], True
    if printed == "you may give a unit with less power than this unit +2/+0 for this phase":
        return [{"op": "buff", "p": 2, "dur": "phase",
                 "t": {**parse_target("a unit"), "less_power_than_source": True, "opt": True}}], True
    if printed == "you may defeat a friendly upgrade. if you do, deal 2 damage to the defending unit or a base":
        return [{"op": "defeat", "t": {**parse_target("a friendly upgrade"), "opt": True}},
                {"op": "damage", "n": 2, "t": {"s": "choose", "kind": "unit_or_base", "defender_or_base": True},
                 "if_did": True}], True
    if printed == "you may return an upgrade to its owner's hand. if it's returned to your hand, you may play it for free":
        return [{"op": "bounce", "t": {**parse_target("an upgrade"), "opt": True}},
                {"op": "play_from_hand", "kind": "upgrade", "only_selected": True, "free": True,
                 "optional": True, "if_did": True}], True
    if condition := re.fullmatch(r"if you control (?:at least )?(\d+)(?: or more)? units, deal (\d+) damage to each enemy unit", printed):
        return [{"op": "damage", "n": int(condition[2]), "t": parse_target("each enemy unit"),
                 "if": {"units_min": int(condition[1])}}], True
    if printed == "if your base was attacked this phase, create a mandalorian token":
        return [{**compile_sentence("create a mandalorian token")[0], "if": {"your_base_attacked": True}}], True
    if printed == "this unit deals damage equal to his power to a ground unit":
        return [{"op": "damage", "count_from": "source_power", "t": parse_target("a ground unit")}], True
    if printed == "either deal 2 damage to an undamaged ground unit or 5 damage to a damaged ground unit":
        options = [{"label": f"{amount} damage to {state} ground unit",
                    "effects": [{"op": "damage", "n": amount,
                                 "t": {**parse_target("a ground unit"), state: True}}]}
                   for state, amount in (("undamaged", 2), ("damaged", 5))]
        return [{"op": "choose_one", "options": options}], True
    if printed == "deal 1 damage to the defending unit. if this unit is upgraded, deal 2 damage to the defending unit instead":
        return [{"op": "damage", "n": 1, "t": {"s": "defender"}, "count_from": "one_plus_source_upgraded"}], True
    if printed == "deal damage to a unit equal to the total amount of damage on all units you control":
        return [{"op": "damage", "count_from": "friendly_unit_damage", "t": parse_target("a unit")}], True
    if printed == "heal 2 damage from a friendly base and 2 damage from a friendly unit":
        return [{"op": "heal", "n": 2, "t": target} for target in ({"s": "own_base"}, parse_target("a friendly unit"))], True
    if printed == "you may deal up to 6 damage to your base. the next unit you play this phase costs 1 less for every 2 damage dealt this way":
        return [{"op": "choose_base_damage", "n": 6},
                {"op": "discount_next", "filter": {"kind": "unit"}, "count_from": "damage_dealt", "count_divisor": 2, "if_did": True}], True
    if printed == "distribute up to 3 weakness tokens among any number of units":
        return [{"op": "split_unit_damage", "n": 3, "token": "weakness"}], True
    if printed == "you may distribute a number of advantage tokens equal to this unit's power among friendly units":
        return [{"op": "split_unit_damage", "amount_from_power": True, "token": "advantage", "all_if_started": True,
                 "target": {"kind": "unit", "side": "friendly"}}], True
    if printed == "you may give 2 advantage tokens to a unit. if this unit wasn't defeated by combat damage, you may give 3 advantage tokens to that unit instead":
        return [{"op": "select", "t": {**parse_target("a unit"), "opt": True}},
                {"op": "choose_one", "if_did": True, "options": [
                    {"label": "Give 2 Advantage tokens", "effects": [{"op": "advantage", "n": 2, "t": {"s": "it"}}]},
                    {"label": "Give 3 Advantage tokens", "if": {"not": {"defeated_by_combat": True}},
                     "effects": [{"op": "advantage", "n": 3, "t": {"s": "it"}}]},
                ]}], True
    name_rules = {
        "name a card. while this unit is in play, opponents can't play cards with that name": "opponent_ban",
        "name a card. while this unit is in play, opponents can't play the named card": "opponent_ban",
        "name a card. cards with that name can't be played this phase": "phase_ban",
        "name a card. while this unit is in play, each non-leader card an opponent owns with that name, including those not in play, loses all abilities": "blank",
        "look at an opponent's hand, then name a card. while this unit is in play, each card with that name costs 3 more for your opponents to play": "surcharge",
    }
    if printed in name_rules:
        return [{"op": "name_card", "rule": name_rules[printed], "look_at_hand": name_rules[printed] == "surcharge"}], True
    if printed == "name a card, then discard the top card of the defending player's deck. if a card with that name is discarded, this unit gets +4/+0 for this attack":
        return [{"op": "name_card"}, {"op": "mill", "who": "defending_player"},
                {"op": "buff", "p": 4, "dur": "attack", "t": {"s": "self"}, "if": {"discarded_matches_named_card": True}}], True
    if printed in ("name a card. look at an opponent's hand and discard a card with that name from it",
                   "name a card. an opponent reveals their hand and discards a card with that name from it"):
        reveal = "reveals" in printed
        return [{"op": "name_card"},
                {"op": "discard", "who": "opponent", "chooser": "opponent" if reveal else "self",
                 "look_at_hand": True, "named_card_only": True, "reveal_hand": reveal}], True
    if printed in ("name a card. the defending player reveals their hand. for each card in their hand with that name, create a spy token",
                   "name a card, then an opponent reveals their hand. for each copy of the named card in their hand, give an experience token to this unit"):
        spies = "spy token" in printed
        who = "defending_player" if spies else "opponent"
        reward = {"op": "token", "name": "spy"} if spies else {"op": "experience", "t": {"s": "self"}}
        return [{"op": "name_card"}, {"op": "reveal_hand", "who": who},
                {**reward, "count_from": "named_cards_in_hand", "count_player": who}], True
    if printed == "name a card, then look at the top card of your deck. if it's the named card, you may reveal and draw it":
        return [{"op": "name_card"}, {"op": "inspect_deck_top", "deck": "self", "resolution": "draw_named"}], True
    if printed == "give a shield token to a friendly unit and to an enemy unit":
        return [{"op": "shield", "t": parse_target(side)} for side in ("a friendly unit", "an enemy unit")], True
    if printed == "choose a friendly unit. if you do, play a unit from your hand. it costs 1 less. the chosen unit captures it":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "play_from_hand", "kind": "unit", "discount": 1, "captor_is_it": True, "if_did": True}], True
    top_deck_effects = {
        "look at the top card of each player's deck": ("all", "inspect"),
        "look at the top card of a deck. you may discard it": ("choose", "discard"),
        "look at the top card of a deck. you may put it on the bottom of that deck": ("choose", "bottom"),
        "look at the top card of your deck. either draw that card or discard it and heal 3 damage from your base": ("self", "draw_or_discard"),
    }
    if printed in top_deck_effects:
        deck, resolution = top_deck_effects[printed]
        return [{"op": "inspect_deck_top", "deck": deck, "resolution": resolution}], True
    if reveal := re.fullmatch(r"(you may )?reveal the top card of any player's deck\. exhaust a unit that costs the same as or less than the revealed card", printed):
        return [{"op": "inspect_deck_top", "deck": "choose", "resolution": "reveal", "optional": bool(reveal[1])},
                {"op": "exhaust", "t": {"s": "choose", "kind": "unit", "cost_at_most_revealed": True}, "if_did": True}], True
    if printed in (
        "look at the top card of your deck. you may play it. it costs 1 less. if you don't, you may discard it",
        "look at the top card of your deck. you may play it, discard it, or leave it on top of your deck",
        "look at the top card of your deck. you may play it, discard it, or leave it on top of your deck. if you play it, it costs 1 less",
        "you may exhaust this leader. if you do, look at the top card of your deck. you may play it, discard it, or leave it on top of your deck",
    ):
        pay_exhaust = printed.startswith("you may exhaust")
        discount = 1 if "1 less" in printed else 0
        inspect = {"op": "inspect_deck_top", "deck": "self", "resolution": "play_or_discard", "discount": discount}
        if pay_exhaust:
            return [{"op": "exhaust", "t": {"s": "self"}, "optional": True}, {**inspect, "if_did": True}], True
        return [inspect], True
    if printed == "look at the top card of your deck. you may play it. it costs 5 less. if your base has 5 or less remaining hp, you may play it for free instead":
        return [{"op": "inspect_deck_top", "deck": "self", "resolution": "play", "discount": 5, "free_at_base_hp": 5}], True
    if printed in (
        "choose an exhausted friendly unit. give an advantage token to it for each other friendly unit",
        "you may choose another exhausted friendly unit. if you do, give an advantage token to it for each other friendly unit",
    ):
        optional = printed.startswith("you may")
        target = {**parse_target("an exhausted friendly unit"), "opt": optional, "other": optional}
        return [{"op": "select", "t": target},
                {"op": "advantage", "t": {"s": "it"}, "count_targets": {"kind": "unit", "side": "friendly", "not_it": True}, "if_did": True}], True
    if printed in ("heal up to 8 total damage from any number of units",
                   "heal up to 8 total damage from any number of units and/or bases. deal that much damage to this unit"):
        includes_bases = "bases" in printed
        effects = [{"op": "split_unit_damage", "n": 8, "heal": True,
                    "target": {"kind": "unit_or_base" if includes_bases else "unit"}}]
        if includes_bases:
            effects.append({"op": "damage", "amount": "healed", "t": {"s": "self"}})
        return effects, True
    if printed == "heal up to 2 damage from a unit. give an advantage token to it for each damage healed this way":
        return [{"op": "heal_up_to", "n": 2, "t": parse_target("a unit")},
                {"op": "advantage", "count_from": "healed", "t": {"s": "it"}, "if_did": True}], True
    if printed == "heal up to 2 damage from a unit. if you do, deal that much damage to your base":
        return [{"op": "heal_up_to", "n": 2, "t": parse_target("a unit")},
                {"op": "damage", "amount": "healed", "t": {"s": "own_base"}, "if_did": True}], True
    if printed == "if this unit wasn't defeated by combat damage, create 2 mandalorian tokens":
        return [{**compile_sentence("create 2 mandalorian tokens")[0], "if": {"not": {"defeated_by_combat": True}}}], True
    if printed == "an opponent gives 2 advantage tokens to a unit they control. if they do, the next unit you play this phase gains shielded for this phase":
        return [{"op": "advantage", "n": 2, "t": parse_target("an enemy unit"), "chooser": "opponent", "creator": "opponent"},
                {"op": "modify_next_unit", "keyword": "shielded", "if_did": True}], True
    if printed == "exhaust a unit unless its controller pays 2":
        return [{"op": "exhaust_unless_paid", "n": 2, "t": parse_target("a unit")}], True
    divided = re.fullmatch(r"(you may )?deal (\d+) damage divided as you choose among enemy (ground |space )?units", printed)
    if divided:
        target = {"kind": "unit", "side": "enemy"}
        if divided[3]:
            target["arena"] = divided[3].strip()
        return [{"op": "split_unit_damage", "n": int(divided[2]), "target": target,
                 "required": not divided[1], "all_if_started": True}], True
    if printed == "choose a friendly unit. that unit deals damage equal to its power divided as you choose among any number of units in its arena":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "split_unit_damage", "dealer_is_it": True, "required": True,
                 "target": {"kind": "unit", "arena_of_it": True}, "if_did": True}], True
    if printed == "give a friendly unit +2/+2 for this phase. then, it deals damage equal to its power divided as you choose among any number of other units":
        return [{"op": "select", "t": parse_target("a friendly unit")},
                {"op": "buff", "p": 2, "h": 2, "dur": "phase", "t": {"s": "it"}, "if_did": True},
                {"op": "split_unit_damage", "dealer_is_it": True, "required": True,
                 "target": {"kind": "unit", "not_it": True}, "if_did": True}], True
    if printed == (
        "reveal the top 3 cards of your deck. draw a unit revealed this way, then discard the other revealed cards"
    ):
        return [{"op": "search", "n": 3, "filter": {"kind": "unit"},
                 "reveal_all": True, "discard_rest": True, "required": True}], True
    if printed == "choose up to 3 units. those units lose all abilities and can't gain abilities for this round":
        return [{"op": "blank_abilities", "dur": "round",
                 "t": {**parse_target("a unit"), "opt": True, "count": 3}}], True
    if printed == "an enemy unit loses all abilities for this phase. if it costs 3 or less, defeat it":
        return [{"op": "blank_abilities", "dur": "phase", "t": parse_target("an enemy unit")},
                {"op": "defeat", "t": {"s": "it"}, "if": {"selected_max_cost": 3}, "if_did": True}], True
    if printed == "if you control more units than the defending player, you may defeat a non-leader unit they control":
        return [{"op": "defeat", "if": {"compare_units": "more"}, "optional": True,
                 "t": {**parse_target("an enemy non-leader unit"), "opt": True}}], True
    text = printed
    if text in ("if you played this unit from your hand, an opponent takes control of it",
                "if you played this unit from your hand, an opponent takes control of this unit"):
        return [{"op": "take_control", "who": "opponent", "t": {"s": "self"},
                 "if": {"played_from_hand": True}}], True
    if text == "if you own this unit, play it from your discard pile for free and give an experience token to it":
        return [{"op": "play_defeated_source", "owner_only": True},
                {"op": "experience", "t": {"s": "it"}, "if_did": True}], True
    if text == "play this unit for free. it enters play ready. at the start of the regroup phase, defeat it":
        # The errata explicitly permits playing the bountied unit from capture as well as discard.
        return [{"op": "play_defeated_source", "from_capture": True, "ready": True, "defeat_at_regroup": True}], True
    if text == "discard a captured card guarded by a friendly unit":
        return [{"op": "choose_captive", "friendly_guard": True, "discard": True}], True
    if text == "exhaust a unit. you may rescue a captured card guarded by that unit":
        return [{"op": "exhaust", "t": parse_target("a unit")},
                {"op": "choose_captive", "selected_guard": True, "optional": True}], True
    if text == "the next time you take the initiative this phase, exhaust all units":
        return [{"op": "schedule_initiative", "effects": [{"op": "exhaust", "t": parse_target("all units")}]}], True
    if text == "choose any number of players. they each draw a card":
        return [{"op": "choose_one", "optional": True, "options": [
            {"label": label, "effects": [{"op": "draw", "n": 1, "who": who}]}
            for label, who in (("You draw a card", "self"), ("Opponent draws a card", "opponent"), ("Both players draw a card", "all"))
        ]}], True
    if text == "you may choose 2 players. if you do, they each draw a card":
        return [{"op": "draw", "n": 1, "who": "all", "optional": True}], True
    if text == "choose an opponent. defeat each unit that player controls":
        return [{"op": "defeat", "t": parse_target("each enemy unit")}], True
    if text == "defeat any number of units you own but don't control. for each unit defeated this way, create a credit token and draw a card":
        return [{"op": "defeat", "t": {**parse_target("an enemy unit"), "owned_by_self": True,
                                      "all_available": True, "opt": True}, "track_defeats": True},
                {"op": "token", "name": "credit", "n": 1, "count_from": "effect_defeats"},
                {"op": "draw", "n": 1, "count_from": "effect_defeats"}], True
    if upgrade_defeat := re.fullmatch(r"(you may )?defeat (any number of|all non-unique) upgrades on a unit", text):
        return [{"op": "choose_host_upgrades", "optional": bool(upgrade_defeat[1]),
                 "all_non_unique": upgrade_defeat[2] == "all non-unique"}], True
    if text == "ready a vehicle unit. it can't attack bases for this phase":
        return [{"op": "ready", "t": parse_target("a vehicle unit")},
                {"op": "no_base_attack", "t": {"s": "it"}, "if_did": True}], True
    if text == "you may deal 1 damage to the defender or to a base":
        return [{"op": "damage", "n": 1, "optional": True,
                 "t": {"s": "choose", "kind": "unit_or_base", "defender_or_base": True}}], True
    if text == "give it raid 1 and saboteur for this phase":
        return [{"op": "gain_kw", "kw": keyword, "dur": "phase", "t": {"s": "it"}}
                for keyword in ("raid", "saboteur")], True
    if text == "give a shield token to a friendly unit in the same arena as the attacker":
        return [{"op": "shield", "t": {**parse_target("a friendly unit"), "arena_of_it": True}}], True
    if text == "attack with 2 space units":
        attack = {"op": "attack_with", "t": {**parse_target("a friendly space unit"), "ready": True, "can_attack": True}}
        return [attack, {**attack, "t": {**attack["t"], "different": True}}], True
    if text == "for every 3 resources you control, create a beast token":
        return [{"op": "token", "name": "beast", "n": 1, "count_from": "resources", "count_divisor": 3}], True
    sole_unit = re.fullmatch(
        r"(you may )?give a friendly unit \+2/\+2( and sentinel)? for this phase if it's the only (non-leader )?unit you control in its arena",
        text,
    )
    if sole_unit:
        selector = {**parse_target("a friendly unit"), "sole_friendly_in_arena": True}
        if sole_unit[3]:
            selector["nonleader"] = True
        if sole_unit[1]:
            selector["opt"] = True
        effects = [{"op": "buff", "p": 2, "h": 2, "dur": "phase", "t": selector}]
        if sole_unit[2]:
            effects.append({"op": "gain_kw", "kw": "sentinel", "dur": "phase", "t": {"s": "it"}, "if_did": True})
        return effects, True
    if text == "give a unit sentinel for this phase. if you have the initiative, also give that unit +2/+2 for this phase":
        return [{"op": "gain_kw", "kw": "sentinel", "dur": "phase", "t": parse_target("a unit")},
                {"op": "buff", "p": 2, "h": 2, "dur": "phase",
                 "t": {"s": "it"}, "if": {"has_initiative": True}, "if_did": True}], True
    if text == "you may choose another unit. if you have the initiative, you may choose up to 2 other units instead. give each chosen unit +2/+2 for this phase":
        return [{"op": "buff", "p": 2, "h": 2, "dur": "phase",
                 "t": {**parse_target("another unit"), "upto": True, "count_with_initiative": 2}}], True
    if text == "deal 3 damage to a unit. then, if you have the initiative, you may deal 2 damage to another unit in the same arena":
        return [{"op": "damage", "n": 3, "t": parse_target("a unit")},
                {"op": "damage", "n": 2, "optional": True, "if": {"has_initiative": True},
                 "t": {**parse_target("a unit"), "arena_of_it": True, "not_it": True}, "if_did": True}], True
    if text == "choose a friendly non-leader unit. an opponent takes control of it. if they do, deal 4 damage to another unit in the same arena":
        return [{"op": "select", "t": parse_target("a friendly non-leader unit")},
                {"op": "take_control", "who": "opponent", "t": {"s": "it"}, "if_did": True},
                {"op": "damage", "n": 4, "if_did": True,
                 "t": {**parse_target("a unit"), "arena_of_it": True, "not_it": True}}], True
    if repeat_damage := re.fullmatch(r"deal 1 damage to a damaged enemy unit\. then, if it has (\d+) or more damage on it, deal 1 damage to it", text):
        return [{"op": "damage", "n": 1, "t": parse_target("a damaged enemy unit")},
                {"op": "damage", "n": 1, "t": {"s": "it"}, "if": {"selected_min_damage": int(repeat_damage[1])},
                 "if_did": True}], True
    if text == "each friendly force unit gains raid 1 and saboteur for this phase":
        target = parse_target("each friendly force unit")
        return [{"op": "gain_kw", "kw": keyword, "dur": "phase", "t": target}
                for keyword in ("raid", "saboteur")], True
    if text == "choose a ground unit. you may deal 1 damage to it for each damage on this unit":
        return [{"op": "select", "t": parse_target("a ground unit")},
                {"op": "damage", "n": 1, "count_from": "source_damage", "optional": True,
                 "t": {"s": "it"}, "if_did": True}], True
    if text == "each player discards all but 3 cards from their hand":
        return [{"op": "discard", "keep": 3}, {"op": "discard", "keep": 3, "who": "opponent"}], True
    if text == "give a unit +1/+0 for this phase for each damage on it":
        return [{"op": "buff", "p": 1, "h": 0, "dur": "phase", "count_from": "target_damage",
                 "t": parse_target("a unit")}], True
    if text == "defeat all shield tokens on a unit. deal 3 damage to that unit":
        return [{"op": "defeat_shields", "t": parse_target("a unit")},
                {"op": "damage", "n": 3, "t": {"s": "it"}, "if_did": True}], True
    if text == ("choose a non-leader unit. give that unit -3/-0 for this phase, then take control of it. "
                "at the start of the regroup phase, its owner takes control of it"):
        return [{"op": "buff", "p": -3, "dur": "phase", "t": parse_target("a non-leader unit")},
                {"op": "take_control", "regroup_return": True, "t": {"s": "it"}, "if_did": True}], True
    if text == "give a unit +3/+3 and overwhelm for this phase":
        return [{"op": "buff", "p": 3, "h": 3, "dur": "phase", "t": parse_target("a unit")},
                {"op": "gain_kw", "kw": "overwhelm", "dur": "phase", "t": {"s": "it"}, "if_did": True}], True
    if text == "choose a unit. it can't be attacked this phase":
        return [{"op": "cannot_be_attacked", "t": parse_target("a unit")}], True
    if text == "each unit gains sentinel and loses saboteur for this phase":
        target = parse_target("each unit")
        return [{"op": "gain_kw", "kw": "sentinel", "dur": "phase", "t": target},
                {"op": "lose_kw", "kw": "saboteur", "dur": "phase", "t": target}], True
    if text == "return him to his owner's hand":
        return [{"op": "bounce", "t": {"s": "self"}}], True
    if text == "draw 2 cards. each opponent whose base you've damaged this phase discards 2 cards from their hand":
        return [{"op": "draw", "n": 2}, {"op": "discard", "n": 2, "who": "opponent", "if": {"enemy_base_damage_dealt": 1}}], True
    if text in ("choose a friendly unit. each enemy unit gets -4/-0 while attacking that unit this phase",
                "choose a friendly unit. for this phase, while that unit is defending, the attacker gets -4/-0"):
        return [{"op": "reduce_attackers_power", "n": 4, "t": parse_target("a friendly unit")}], True
    if text == "you may defeat a unit that attacked your base this phase. if it's a leader unit, defeat this unit":
        return [{"op": "defeat", "t": {**parse_target("a unit"), "attacked_your_base": True, "opt": True}},
                {"op": "defeat", "t": {"s": "self"}, "if_did": True, "if": {"selected_leader": True}}], True
    if text == "use the force. if you do, attack with a unit. it gets +2/+0 for this attack and deals its combat damage before the defender":
        return [{"op": "use_force"}, {"op": "attack_with", "if_did": True, "first_strike": True,
                "pre": [{"op": "buff", "p": 2}], "t": {**parse_target("a friendly unit"), "ready": True, "can_attack": True}}], True
    if re.fullmatch(r"if you played an event this phase, this unit gets \+1/\+0 for this attack and deals combat damage before the defend(?:er|ing unit)", text):
        condition = {"played_kind": "event"}
        return [{"op": "buff", "p": 1, "h": 0, "dur": "attack", "if": condition, "t": {"s": "self"}},
                {"op": "combat_first_strike", "if": condition, "t": {"s": "self"}}], True
    if defender := re.fullmatch(r"if the defender (is exhausted|has a bounty), it gets -4/-0 for this attack", text):
        return [{"op": "buff", "p": -4, "dur": "attack", "t": {"s": "defender"},
                "if": {"defender_state": "exhausted" if defender[1] == "is exhausted" else "bounty"}}], True
    if search := compile_deck_play_search(text):
        return [search], True
    han = re.fullmatch(r"put (a card from your hand|the top card of your deck) into play as a resource and ready it\. "
                       r"at the start of the next action phase, defeat a resource you control", text)
    if han:
        op = "_resource_hand" if han[1] == "a card from your hand" else "resource_top"
        return [{"op": op, "ready": True}, {"op": "schedule_action_start", "effects": [{"op": "_choose_defeat_resource"}]}], True
    # Apply the official errata for SEC_245 to the original printed wording too.
    if text in ("play a card with plot from your resources. put the top card of your deck into play as a resource",
                "play a card with plot from your resources. if you do, put the top card of your deck into play as a resource"):
        return [{"op": "play_from_hand", "source_zone": "resource", "keyword": "plot", "resource_on_play": True}], True
    if text in ("defeat a friendly non-leader unit. then, you may play that unit from your discard pile for free",
                "you may defeat a friendly night unit not named old daka. then, you may play that unit from your discard pile for free"):
        if text.startswith("you may "):
            target = {**parse_target("a friendly night unit"), "opt": True, "not_name": "old daka"}
        else:
            target = parse_target("a friendly non-leader unit")
        return [{"op": "defeat", "t": target}, {"op": "play_from_hand", "kind": "unit", "source_zone": "discard",
                "optional": True, "only_selected": True, "free": True, "if_did": True}], True
    if text == ("if an enemy unit was defeated this phase, play an upgrade from your hand or from any player's discard pile, "
                "ignoring its aspect penalty"):
        return [{"op": "play_from_hand", "kind": "upgrade", "source_zone": "hand_or_discard", "ignore_aspects": True,
                "if": {"enemy_defeated_this_phase": True}}], True
    if text == "you may play an upgrade from your discard pile on a friendly non-vehicle unit. it costs 1 less":
        return [{"op": "play_from_hand", "kind": "upgrade", "source_zone": "discard", "discount": 1, "optional": True,
                 "attachment_filter": parse_target("a friendly non-vehicle unit")}], True
    if text == ("play an upgrade from your hand on a friendly non-vehicle unit. it costs 1 less. "
                "if you do, deal 1 damage to that unit"):
        return [{"op": "play_from_hand", "kind": "upgrade", "discount": 1, "attachment_filter": parse_target("a friendly non-vehicle unit"),
                 "attachment_damage": 1}], True
    if text == ("choose another card in your discard pile. search the top 5 cards of your deck "
                "for a card that shares a trait with the chosen card, reveal it, and draw it"):
        return [{"op": "recover", "select_only": True, "exclude_source": True},
                {"op": "search", "n": 5, "share_selected_trait": True, "if_did": True}], True
    if text == "you may return a force unit and a lightsaber upgrade from your discard pile to your hand":
        return [{"op": "choose_one", "optional": True, "options": [{"label": "Return cards from your discard pile", "effects": [
            {"op": "recover", "kind": "unit", "trait": "force"},
            {"op": "recover", "kind": "upgrade", "trait": "lightsaber"}]}]}], True
    if text == ("put up to 3 force units from your discard pile on the bottom of your deck in a random order. "
                "give that many units +4/+4 for this phase"):
        return [{"op": "recover", "kind": "unit", "trait": "force", "count": 3, "upto": True,
                 "destination": "deck", "bottom": True, "random_order": True},
                {"op": "buff", "p": 4, "h": 4, "dur": "phase", "if_did": True,
                 "t": {**parse_target("a unit"), "count_from_discard": True}}], True
    if text == "put a unit from your discard pile on the bottom of your deck. deal damage equal to that unit's power to an enemy ground unit":
        return [{"op": "recover", "kind": "unit", "destination": "deck", "bottom": True},
                {"op": "damage", "amount": "selected_printed_power", "t": parse_target("an enemy ground unit"), "if_did": True}], True
    if text in ("choose a unit in your discard pile. if it was defeated this phase, put it into play as a resource",
                "choose a card in your discard pile. put it into play as a resource if it shares a name with a unit you control"):
        defeated = "defeated this phase" in text
        return [{"op": "recover", "kind": "unit" if defeated else "card", "select_only": True},
                {"op": "resource_selected_discard", "if_did": True,
                 "if": {"selected_defeated" if defeated else "selected_name_controlled": True}}], True
    if text == "you may put this card from your discard pile on top of your deck. if you do, heal 2 damage from a base":
        return [{"op": "recover_self", "optional": True, "top": True},
                {"op": "heal", "n": 2, "t": parse_target("a base"), "if_did": True}], True
    if text == ("search the top 10 cards of your deck for 2 non-unit cards, reveal them, and draw them. "
                "then, if this unit isn't unique, discard a card from your hand"):
        search = compile_deck_draw_search(text.split(". ")[0])
        return [search, {"op": "discard", "if": {"source_nonunique": True}}], True
    if text == ("you may search the top 8 cards of your deck for a droid unit, reveal it, and draw it. "
                "if it costs 2 or less, you may play it for free"):
        search = compile_deck_draw_search(text.split(". ")[0].removeprefix("you may "))
        return [{**search, "optional": True}, {"op": "play_from_hand", "kind": "unit", "optional": True,
                "max_cost": 2, "only_selected": True, "free": True}], True
    discard_play = re.fullmatch(r"(you may )?play (a (?:heroism )?unit(?: that was defeated this phase)?) "
                                r"from your discard pile\. it costs (\d+) less", text)
    if discard_play:
        optional, target, discount = discard_play.groups()
        effect = {"op": "play_from_hand", "kind": "unit", "source_zone": "discard", "discount": int(discount),
                  "optional": bool(optional), "defeated_this_phase": "defeated" in target}
        if "heroism" in target:
            effect["aspect"] = "heroism"
        return [effect], True
    if text == "play up to 3 non-vehicle units that each cost 2 or less from your discard pile for free":
        return [{"op": "play_from_hand", "kind": "unit", "source_zone": "discard", "not_trait": "vehicle",
                 "max_cost": 2, "count": 3, "optional": True, "free": True}], True
    if text == "play a vehicle unit from your discard pile. then, deal 1 damage to it":
        return [{"op": "play_from_hand", "kind": "unit", "source_zone": "discard", "trait": "vehicle", "deal_damage_on_play": 1}], True
    temporary_play = re.fullmatch(r"(you may )?play (a unit(?: that was defeated this phase)?|an item upgrade) "
                                  r"from your (hand|discard pile)\. it costs (\d+) less( and enters play ready)?\. "
                                  r"at the start of the(?: next)? regroup phase, defeat it", text)
    if temporary_play:
        optional, target, zone, discount, ready = temporary_play.groups()
        effect = {"op": "play_from_hand", "kind": "upgrade" if target == "an item upgrade" else "unit",
                  "optional": bool(optional), "source_zone": "discard" if zone == "discard pile" else "hand",
                  "discount": int(discount), "ready": bool(ready), "defeat_at_regroup": True}
        if target == "an item upgrade":
            effect["trait"] = "item"
        if "defeated" in target:
            effect["defeated_this_phase"] = True
        return [effect], True
    if text == "play a unit from your discard pile. it costs 6 less. if it's a force unit, it costs 8 less instead":
        return [{"op": "play_from_hand", "kind": "unit", "source_zone": "discard", "discount": 6, "force_discount": 8}], True
    if text in ("play a non-vehicle from your discard pile and give an experience token to it",
                "play a non-vehicle unit from your discard pile and give an experience token to it"):
        return [{"op": "play_from_hand", "kind": "unit", "not_trait": "vehicle", "source_zone": "discard", "give_experience": 1}], True
    if text == ("put a force unit from your discard pile on the bottom of your deck. "
                "if you do, play a unit from your hand and give 2 experience tokens to it"):
        return [{"op": "recover", "kind": "unit", "trait": "force", "destination": "deck", "bottom": True},
                {"op": "play_from_hand", "kind": "unit", "if_did": True, "give_experience": 2}], True
    if text == "you may deal damage to a unit equal to the number of damaged enemy units":
        return [{"op": "damage", "t": {**parse_target("a unit"), "opt": True, "min_hp": 1},
                 "count_targets": {**parse_target("a damaged enemy unit"), "min_hp": 1}}], True
    if counted := compile_counted_trigger(body):
        return counted, True
    if text == "you may use the force. if you do, draw 2 cards. if you do not, draw a card":
        return [{"op": "use_force", "optional": True}, {"op": "draw", "n": 2, "if_did": True},
                {"op": "draw", "if_not_did": True}], True
    if text == "exhaust a friendly unit. if you do, give a shield token and 2 experience tokens to it":
        return [{"op": "exhaust", "t": parse_target("a friendly unit")},
                {"op": "give_pair", "tokens": ["shield", "experience", "experience"], "t": {"s": "it"}, "if_did": True}], True
    if text == ("discard a lightsaber card from your hand. if you do, "
                "deal 4 damage to a ground unit and draw a card"):
        return [{"op": "discard", "trait": "lightsaber"},
                {"op": "damage", "n": 4, "t": parse_target("a ground unit"), "if_did": True},
                {"op": "draw", "if": {"discarded_trait": "lightsaber"}}], True
    if text == "choose a player. they discard 2 cards from their hand":
        return [{"op": "choose_player"}, {"op": "discard", "n": 2, "who": "selected_player"}], True
    if text in ("each player discards a card from their hand", "each player discards all but 2 cards from their hand"):
        return [{"op": "discard", "who": who, **({"keep": 2} if "all but" in text else {})}
                for who in ("self", "opponent")], True
    if text == "return each unit in your discard pile that was defeated this phase to your hand":
        return [{"op": "recover", "kind": "unit", "defeated_this_phase": True, "all": True}], True
    if text == "draw 3 cards, then put a card from your hand on the top of your deck and another card from your hand on the bottom of your deck":
        return [{"op": "draw", "n": 3}, {"op": "_bottom_from_hand", "top": True}, {"op": "_bottom_from_hand"}], True
    if text == "draw 2 cards. if you control no token units, put 2 cards from your hand on the bottom of your deck in any order":
        return [{"op": "draw", "n": 2}, {"op": "_bottom_from_hand", "n": 2, "if": compile_condition("you control no token units")}], True
    if text == "ready a unit that was played this phase. if it costs 3 or less, create a spy token":
        return [{"op": "ready", "t": {**parse_target("a unit"), "played_by_either": True}},
                {"op": "token", "name": "spy", "if_did": True, "if": {"selected_max_cost": 3}}], True
    if text == "ready each unit you control. at the start of the regroup phase, you lose the game":
        return [{"op": "ready", "t": parse_target("each friendly unit")},
                {"op": "schedule_regroup", "effects": [{"op": "game_result"}]}], True
    if text == "draw a card. at the start of the regroup phase, discard a card from your hand":
        return [{"op": "draw"}, {"op": "schedule_regroup", "effects": [{"op": "discard"}]}], True
    arena_regroup = {
        "choose an arena. at the start of the next regroup phase, deal 3 damage to each enemy unit in that arena": "damage",
        "choose an arena. at the start of the regroup phase, if you are the only player who controls units in that arena, you win the game": "game_result",
    }.get(text)
    if arena_regroup:
        options = []
        for arena in ("ground", "space"):
            effect = {"op": arena_regroup}
            if arena_regroup == "damage":
                effect.update(n=3, t={"s": "each", "kind": "unit", "side": "enemy", "arena": arena})
            else:
                effect.update(win=True, **{"if": {"sole_arena_control": arena}})
            options.append({"label": arena.title(), "arena": arena,
                            "effects": [{"op": "schedule_regroup", "effects": [effect]}]})
        return [{"op": "choose_one", "options": options}], True
    if text == "you may pay 2. if you do, move this unit to the ground arena and give 2 experience tokens to it":
        return [{"op": "pay_resources", "optional": True, "n": 2},
                {"op": "move_arena", "arena": "ground", "t": {"s": "self"}, "if_did": True},
                {"op": "experience", "n": 2, "t": {"s": "self"}, "if_did": True}], True
    if combat := compile_attack_action(text):
        return combat, True
    if text == 'deal 7 damage to an enemy unit unless its controller says "no." if they do, draw 3 cards':
        return [{"op": "select", "t": parse_target("an enemy unit")},
                {"op": "choose_one", "who": "selected_controller", "if_did": True, "options": [
                    {"label": "Take 7 damage", "effects": [{"op": "damage", "n": 7, "t": {"s": "it"}}]},
                    {"label": "Say no · opponent draws 3 cards", "effects": [{"op": "draw", "n": 3}]},
                ]}], True
    if text == ("heal up to 3 damage from a unit. if you control a force unit, "
                "you may deal that much damage to another unit"):
        return [{"op": "heal_up_to", "n": 3, "t": parse_target("a unit")},
                {"op": "damage", "amount": "healed", "if_did": True,
                 "if": compile_condition("you control a force unit"), "optional": True,
                 "t": {**parse_target("a unit"), "different": True, "opt": True}}], True
    if text == ("choose a player. that player discards a card from their hand. "
                "then, if you control a force unit, you may deal damage to a unit equal to the cost of the discarded card"):
        return [{"op": "choose_player"}, {"op": "discard", "who": "selected_player"},
                {"op": "damage", "amount": "discarded_cost", "if_did": True,
                 "if": compile_condition("you control a force unit"), "optional": True,
                 "t": {**parse_target("a unit"), "opt": True}}], True
    if text == "choose a player. that player discards a card from their hand. if it costs 3 or less, create a spy token":
        return [{"op": "choose_player"}, {"op": "discard", "who": "selected_player"},
                {"op": "token", "name": "spy", "if_did": True, "if": {"discarded_max_cost": 3}}], True
    arena_effects = re.fullmatch(r"choose an arena\. (exhaust|deal (\d+) damage to) each (enemy )?unit in that arena\.?", body.strip().lower())
    if arena_effects:
        effect = {"op": "damage", "n": int(arena_effects[2])} if arena_effects[2] else {"op": "exhaust"}
        return [{"op": "choose_one", "options": [
            {"label": arena.capitalize(), "effects": [{**effect, "t": {"s": "each", "kind": "unit", "arena": arena,
                                                                       "side": "enemy" if arena_effects[3] else "any"}}]}
            for arena in ("ground", "space")
        ]}], True
    if body.strip().lower().rstrip(".") == ("if an opponent controls a space unit, give a shield token to this unit. "
                                           "otherwise, give 2 advantage tokens to this unit"):
        condition = compile_condition("an opponent controls a space unit")
        return [{"op": "shield", "if": condition, "t": {"s": "self"}},
                {"op": "advantage", "n": 2, "if": {"not": condition}, "t": {"s": "self"}}], True
    if body.strip().lower().rstrip(".") == "look at an opponent's hand. you may discard a card from it. if you do, they draw a card":
        return [{"op": "discard", "who": "opponent", "chooser": "self", "optional": True},
                {"op": "draw", "who": "opponent", "if_did": True}], True
    if body.strip().lower().rstrip(".") == "an opponent chooses a unit they control. defeat that unit":
        return [{"op": "opponent_defeat"}], True
    if re.search(r"chooses? (?:one|two(?:, in any order|\. you may choose the same option more than once)?):", body, re.I):
        c = compile_choose_one(body.strip())
        return (c, True) if c else ([], False)
    effects, ok = [], True
    body = re.sub(r"(?<=\.)\s+if ", " If ", body.strip())
    for sent in SPLIT_SENT.split(re.sub(r", then\s+", ". Then ", body, flags=re.I)):
        sent = sent.strip()
        if not sent:
            continue
        low = sent.lower()
        cond, if_did = None, False
        m = re.match(r"^if (.+?), (.+)$", sent, re.I)
        if m and (m.group(1).lower() == "you do" or (
                m.group(1).lower() == "they do" and effects and effects[-1].get("who") == "opponent")):
            if_did, sent = True, m.group(2)
        elif m and m.group(1).lower() == "you don't" and effects and effects[-1]["op"] == "disclose":
            sent = m.group(2)
            cond = {"disclose_declined": True}
        elif m:
            cond = compile_condition(m.group(1))
            if cond is None and (resources := re.fullmatch(r"you control (\d+) or more resources", m.group(1).lower())):
                cond = {"resource_count": int(resources[1])}
            if cond is None:
                ok = False
                continue
            sent = m.group(2)
        elif re.match(r"^then,? ", low):
            sent = re.sub(r"^then,? ", "", sent, flags=re.I)
        sp = compile_special(sent)
        if sp is not None:
            c = sp
        elif re.match(r"^(otherwise|an opponent chooses|search|for each)", sent.lower()):
            ok = False
            continue
        else:
            c = compile_sentence(sent[0].upper() + sent[1:])
        if c is None and " and " in sent:
            a_part, b_part = sent.split(" and ", 1)
            ca = compile_sentence(a_part[0].upper() + a_part[1:])
            cb = compile_sentence(b_part[0].upper() + b_part[1:])
            if ca is not None and cb is not None:
                if ca and ca[0].get("optional"):
                    for effect in cb:
                        effect["if_did"] = True
                c = ca + cb
        if c is None:
            ok = False
            continue
        for e in c:
            if cond:
                e["if"] = cond
            if if_did:
                e["if_did"] = True
        effects += c
    # "Attack with a unit. It gets +3/+0 for this attack." -> buff applied before combat
    merged = []
    for e in effects:
        if merged and merged[-1]["op"] == "take_control" and e["op"] == "_mod_control_return":
            merged[-1]["regroup_return"] = True
            continue
        if e["op"] == "_mod_control_return":
            ok = False
            continue
        if (merged and merged[-1]["op"] == "attack_with" and e["op"] == "attack_with"
                and e["t"].get("other")):
            e["t"]["different"] = True
            e["t"].pop("other")
        if merged and merged[-1]["op"] == "play_from_hand" and e["op"] == "_mod_last_play":
            merged[-1].update({k: v for k, v in e.items() if k != "op"})
            continue
        if (merged and merged[-1]["op"] == "play_from_hand" and e["op"] == "gain_kw"
                and e["kw"] == "ambush" and e["dur"] == "phase" and e["t"].get("s") == "it"):
            merged[-1]["gain_kw"] = "ambush"
            continue
        if merged and merged[-1]["op"] == "attack_with" and e["op"] in ("buff", "gain_kw")                 and e.get("t", {}).get("s") == "it" and e.get("dur") == "attack":
            merged[-1].setdefault("pre", []).append(e)
        else:
            merged.append(e)
    return merged, ok


TRIGGERS = [
    (r"^when you draw this card during the action phase", ["drawn_during_action"]),
    (r"^when a unit with the highest cost among enemy units is defeated", ["costliest_enemy_defeated"]),
    (r"^when another friendly non-vehicle unit is defeated", ["other_friendly_non_vehicle_defeated"]),
    (r"^when another friendly unit is dealt damage and survives", ["friendly_unit_survived_damage"]),
    (r"^when a friendly wookiee unit is dealt combat damage and isn't defeated", ["wookiee_survived_combat_damage"]),
    (r"^when a friendly unit deals damage to an enemy unit", ["friendly_unit_damaged_enemy"]),
    (r"^when indirect damage is dealt to a unit", ["indirect_damage_to_unit"]),
    (r"^when a friendly unit is dealt damage and survives", ["friendly_unit_survived_damage"]),
    (r"^when an opponent plays a card", ["opponent_card_played"]),
    (r"^when an opponent plays their second card each phase", ["opponent_second_card"]),
    (r"^when you play an upgrade on a unit", ["played_upgrade_on_unit"]),
    (r"^when a pilot attaches to this unit", ["pilot_attached"]),
    (r"^when an enemy unit readies during the action phase", ["enemy_unit_readied_in_action"]),
    (r"^when deployed/on attack", ["when_deployed", "on_attack"]),
    (r"^when an upgraded enemy unit is defeated", ["upgraded_enemy_defeated"]),
    (r"^when an enemy unit with a weakness token on it is defeated", ["weak_enemy_defeated"]),
    (r"^when you deal damage to an enemy base", ["enemy_base_damaged_by_you"]),
    (r"^when you deal 4 or more damage to a unit or base", ["damage_four_by_you"]),
    (r"^when non-combat damage is dealt to a friendly unit or base", ["friendly_noncombat_damaged"]),
    (r"^when another friendly unit that costs 3 or less is dealt damage", ["other_cheap_friendly_unit_damaged"]),
    (r"^when combat damage is dealt to this unit", ["received_combat_damage"]),
    (r"^when played/when damage is dealt to this unit", ["when_played", "received_damage"]),
    (r"^when an enemy unit attacks", ["enemy_unit_attacks"]),
    (r"^when this event is discarded from your hand or deck", ["discarded_event"]),
    (r"^when you discard a card from your deck", ["own_deck_discard"]),
    (r"^when a player discards a card from their hand", ["any_hand_discard"]),
    (r"^when a friendly unit is defeated while attacking", ["friendly_attacker_defeated"]),
    (r"^when another unique unit is defeated", ["other_unique_defeated"]),
    (r"^when another friendly official unit attacks", ["other_friendly_official_attacks"]),
    (r"^when a friendly unit attacks", ["friendly_attack"]),
    (r"^when 1 or more upgrades attach to this unit", ["upgrades_attached_here"]),
    (r"^when a non-token unit is defeated", ["non_token_unit_defeated"]),
    (r'^when you use a "when defeated" ability', ["own_when_defeated_resolved"]),
    (r'^when you use an "on attack" ability', ["own_on_attack_resolved"]),
    (r"^when you collect a bounty", ["bounty_collected"]),
    (r"^when a friendly unit deals combat damage to a base", ["friendly_combat_damage_to_base"]),
    (r"^when an enemy leader deploys", ["enemy_leader_deployed"]),
    (r"^when an opponent draws 1 or more cards during the action phase", ["enemy_action_cards_drawn"]),
    (r"^when you reveal or discard 1 or more cards from your hand", ["hand_revealed_or_discarded"]),
    (r"^when a player draws 1 or more cards during the action phase", ["any_action_cards_drawn"]),
    (r"^when an enemy unit leaves play", ["enemy_unit_leaves"]),
    (r"^when (?:a|another) friendly unit is defeated", ["friendly_unit_defeated"]),
    (r"^when a friendly unit enters play", ["friendly_enters"]),
    (r"^when a friendly unit with ambush enters play", ["friendly_ambush_enters"]),
    (r"^when you play or create a unit", ["friendly_played_or_created"]),
    (r"^when an enemy ground unit attacks your base", ["enemy_ground_attacks_base"]),
    (r"^when an enemy unit attacks your base", ["enemy_attacks_base"]),
    (r"^when a non-leader ground unit enters play", ["nonleader_ground_enters"]),
    (r"^when attached unit's attack or defense ends", ["host_combat_end"]),
    (r"^when you use the force", ["force_used"]),
    (r"^when you draw 1 or more cards during the action phase", ["action_cards_drawn"]),
    (r"^when you draw 1 or more cards", ["cards_drawn"]),
    (r"^when (?:your base is dealt damage|damage is dealt to your base)", ["own_base_damaged"]),
    (r"^when an opponent plays an event", ["opponent_event"]),
    (r"^when you play an upgrade on this unit", ["upgrade_played_here"]),
    (r"^when a pilot upgrade attaches to this unit", ["pilot_attached"]),
    (r"^when a friendly upgrade is defeated", ["friendly_upgrade_defeated"]),
    (r"^when played/on attack/when defeated", ["when_played", "on_attack", "when_defeated"]),
    (r"^when played/when a friendly unit is defeated", ["when_played", "friendly_unit_defeated"]),
    (r"^when played/when this unit completes an attack", ["when_played", "attack_complete"]),
    (r"^when played/when attack ends", ["when_played", "attack_end"]),
    (r"^when played/on attack", ["when_played", "on_attack"]),
    (r"^when played as a unit/on attack", ["when_played", "on_attack"]),
    (r"^on attack/when defeated", ["on_attack", "when_defeated"]),
    (r"^when played/when defeated", ["when_played", "when_defeated"]),
    (r"^when played as an upgrade", ["when_played_upgrade"]),
    (r"^when played as a unit", ["when_played"]),
    (r"^when played using smuggle", ["when_smuggled"]),
    (r"^when an enemy unit is defeated", ["enemy_unit_defeated"]),
    (r"^when you deploy a leader", ["friendly_leader_deployed"]),
    (r"^when this unit is attacked", ["when_attacked"]),
    (r"^on defense", ["when_attacked"]),
    (r"^when you take the initiative", ["when_claiming_initiative"]),
    (r"^when played", ["when_played"]),
    (r"^on attack", ["on_attack"]),
    (r"^when defeated", ["when_defeated"]),
    (r"^when deployed", ["when_deployed"]),
    (r"^when attack ends", ["attack_end"]),
    (r"^when this unit completes an attack", ["attack_complete"]),
    (r"^when the regroup phase starts", ["regroup_start"]),
    (r"^when the action phase starts", ["action_start"]),
    (r"^when this unit deals combat damage to (?:a|an opponent's) base", ["base_damage"]),
    (r"^when an enemy unit deals combat damage to your base", ["enemy_combat_damage_to_base"]),
    (r"^when your base is dealt combat damage", ["enemy_combat_damage_to_base"]),
    (r"^when this unit is dealt damage and survives", ["survived_damage"]),
    (r"^when 1 or more damage is healed from this unit", ["unit_healed"]),
]


def compile_attack_action(text: str) -> list | None:
    if text.lower().rstrip(".") == "attack with a unit. for this attack, you may deal its excess damage to another unit in the same arena":
        return [{"op": "attack_with", "t": {**parse_target("a friendly unit"), "can_attack": True}, "redirect_excess": True}]
    if text.lower().rstrip(".") == ('attack with a fighter unit. for this attack, it gets +4/+0 and gains: '
                                   '"on attack: discard 2 cards from the defending player\'s deck. deal unpreventable damage equal to the difference in the discarded cards\' costs to this unit."'):
        return [{"op": "attack_with", "t": {**parse_target("a friendly fighter unit"), "can_attack": True}, "pre": [{"op": "buff", "p": 4}],
                 "grant_attack_ability": {"trigger": "on_attack", "effects": [
                     {"op": "mill", "who": "defending_player", "n": 2},
                     {"op": "damage", "count_from": "discarded_cost_difference", "unpreventable": True, "t": {"s": "self"}},
                 ]}}]
    choose_unit = {"s": "choose", "kind": "unit", "side": "friendly", "ready": True, "can_attack": True}
    if text == ("attack with a space unit. it gains saboteur and can attack ground units for this attack. "
                "if it attacks a ground unit, it gets +2/+0 and the defender gets -2/-0 for this attack"):
        modifiers = [{"kw": "saboteur", "dur": "attack"}, {"dur": "attack", "abilities": [
            {"trigger": "constant", "flag": "attack_other_arena", "arenas": ["ground"]}]}]
        return [{"op": "attack_with", "t": {**choose_unit, "arena": "space", "attack_modifiers": modifiers}, "swoop_bonus": True}]
    if text == "attack with a unit. it gets +1/+0 for this attack for each damage on the defender at the start of this attack":
        return [{"op": "attack_with", "t": choose_unit, "defender_damage_bonus": True}]
    if text == ("attack with a unit. it gets +1/+0 and gains overwhelm for this attack. "
                "if it attacks a unit, the defender loses all abilities for this attack"):
        return [{"op": "attack_with", "t": choose_unit, "blank_defender": True,
                "pre": [{"op": "buff", "p": 1}, {"op": "gain_kw", "kw": "overwhelm"}]}]
    if text == ('attack with a unit. for this attack, it gains: "on attack: '
                'return any number of non-unique upgrades attached to the defender to their owners\' hands."'):
        effect = {"op": "bounce", "t": {"s": "choose", "kind": "upgrade", "unique": False, "attached_to_defender": True, "opt": True, "count": 99}}
        modifier = {"dur": "attack", "abilities": [{"trigger": "on_attack", "effects": [effect]}]}
        return [{"op": "attack_with", "t": {**choose_unit, "attack_modifiers": [modifier]}}]
    attack = re.fullmatch(r"(you may )?attack with (.+?)(, even if it's exhausted)?\. (.+)", text)
    if not attack:
        return None
    optional, subject, exhausted, follow_up = attack.groups()
    selector = {"s": "self"} if subject == "this unit" else parse_target(subject)
    if not selector or selector.get("kind", "unit") != "unit":
        return None
    selector = {**selector, "side": "friendly", "can_attack": True, "allow_exhausted": bool(exhausted)}
    if optional and selector["s"] == "choose":
        selector["opt"] = True
    effect = {"op": "attack_with", "t": selector, "optional": bool(optional)}
    if defender := re.fullmatch(r"the defender gets ([+-]\d+)/([+-]\d+) for this attack", follow_up):
        effect["pre"] = [{"op": "buff", "p": int(defender[1]), "h": int(defender[2]), "t": {"s": "defender"}}]
        return [effect]
    boost = re.fullmatch(r"(?:for this attack, )?it gets ([+-]\d+)/([+-]\d+)(?: and gains (overwhelm|saboteur|restore \d+))?(?: for this attack)?", follow_up)
    restricted = re.fullmatch(r"it (?:gets ([+-]\d+)/([+-]\d+) and )?can't attack bases for this attack", follow_up)
    if restricted:
        selector["units_only"] = True
        if restricted[1]:
            effect["pre"] = [{"op": "buff", "p": int(restricted[1]), "h": int(restricted[2])}]
        return [effect]
    if boost:
        effect["pre"] = [{"op": "buff", "p": int(boost[1]), "h": int(boost[2])}]
        if boost[3]:
            keyword, *value = boost[3].split()
            selector["attack_modifiers"] = [{"kw": keyword, "v": int(value[0]) if value else 1, "dur": "attack"}]
        return [effect]
    if follow_up == "it gains restore 2 for this attack if you control the same number of units as the defending player":
        effect["pre"] = [{"op": "gain_kw", "kw": "restore", "v": 2, "if": {"compare_units": "equal"}}]
        return [effect]
    comparisons = {
        "if you control more units than the defending player": {"compare_units": "more"},
        "if you played an event this phase": {"played_kind": "event"},
        "if it's a bounty hunter": {"selected_trait": "bounty hunter"},
        "if it's attacking a unit": {"attack_defender_is_unit": True},
    }
    if conditional := re.fullmatch(r"(.+), (?:the attacker|it) gets ([+-]\d+)/([+-]\d+) for this attack", follow_up):
        if conditional[1] in comparisons:
            effect["pre"] = [{"op": "buff", "p": int(conditional[2]), "h": int(conditional[3]), "if": comparisons[conditional[1]]}]
            return [effect]
    extra_saboteur_power = {
        "it gains saboteur for this attack. if it's a trooper, it also gains +2/+0 for this attack": {"selected_trait": "trooper"},
        "it gains saboteur for this attack. if you control fewer resources than an opponent, it gets +2/+0 for this attack": {"fewer_resources": True},
    }
    if follow_up in extra_saboteur_power:
        selector["attack_modifiers"] = [{"kw": "saboteur", "v": 1, "dur": "attack"}]
        effect["pre"] = [{"op": "buff", "p": 2, "if": extra_saboteur_power[follow_up]}]
        return [effect]
    if follow_up == "for this attack, it deals damage equal to its remaining hp instead of its power":
        effect["attack_with_hp"] = True
        return [effect]
    return None


def compile_attack_end_body(body: str, triggers: list[str]):
    condition = {}
    low = body.lower().rstrip(".")
    if low == "if it dealt combat damage to a base, give an advantage token to this unit" and "friendly_attack_end" in triggers:
        return [{"op": "advantage", "t": {"s": "self"}, "if": {"min_trigger_amount": 1}}], True, {}
    if "friendly_attack_end" in triggers:
        advantage = re.fullmatch(r"if it dealt 3 or more combat damage to a base, you may (exhaust this leader\. if you do, )?(?:give )?an advantage token to a different unit", low)
        exhaustion = re.fullmatch(r"you may (exhaust this leader\. if you do, )?exhaust a unit that costs less than the amount of combat damage dealt to a base this attack(?:\. use this ability only once each round)?", low)
        if advantage or exhaustion:
            has_cost = bool((advantage or exhaustion)[1])
            condition = {"min_trigger_amount": 3 if advantage else 1}
            target = {"s": "choose", "kind": "unit", "opt": not has_cost}
            if advantage:
                target["exclude_subject"] = True
            else:
                target["cost_below_trigger_amount"] = True
            effect = {"op": "advantage" if advantage else "exhaust", "t": target, "if": condition}
            if has_cost:
                return [{"op": "exhaust", "optional": True, "t": {"s": "self"}, "if": condition},
                        {**effect, "if_did": True}], True, {}
            limit = {"limit": 1, "limit_period": "round", "optional_limit": True} if exhaustion else {}
            return [effect], True, limit
    match = re.match(r"if (the defend(?:ing unit|er) was defeated|this unit survived|"
                     r"this unit deal[st] combat damage to (?:a base|an opponent's base|1 or more non-leader units)), (.+)",
                     body, re.I)
    if match and any(t in {"attack_end", "attack_complete", "friendly_attack_end"} for t in triggers):
        cause, body = match.groups()
        cause = cause.lower()
        if cause.startswith("the defend"):
            condition = {"combat_result": "defender_defeated"}
        elif cause == "this unit survived":
            condition = {"combat_result": "attacker_survived"}
        elif cause.endswith("non-leader units"):
            condition = {"combat_result": "nonleader_combat_uid"}
        else:
            condition = {"combat_result": "base_combat_damage"}
    low = body.lower().rstrip(".")
    if low in ("ready him", "ready her") and triggers == ["attack_end"]:
        effects = [{"op": "ready", "t": {"s": "self"}}]
    elif low == "give an experience token to this unit and heal 3 damage from him":
        effects = [{"op": "experience", "t": {"s": "self"}}, {"op": "heal", "n": 3, "t": {"s": "self"}}]
    elif low == "heal that much damage from your base" and condition.get("combat_result") == "base_combat_damage":
        effects = [{"op": "heal", "use_trigger_amount": True, "t": {"s": "own_base"}}]
    elif low == "defeat those units" and condition.get("combat_result") == "nonleader_combat_uid":
        effects = [{"op": "defeat", "t": {"s": "combat_damaged_unit"}}]
    elif low == "deal 2 damage to each unit that opponent controls in this unit's arena" and condition.get("combat_result") == "base_combat_damage":
        effects = [{"op": "damage", "n": 2, "t": {"s": "each", "kind": "unit", "side": "enemy", "attack_arena": True}}]
    elif low == "give a number of experience tokens to this unit equal to the defeated unit's cost":
        effects = [{"op": "experience", "count_from": "defender_cost", "t": {"s": "self"}}]
    elif low == "put the defeated unit into play as a resource under your control":
        effects = [{"op": "resource_defender"}]
    elif low == "you may choose an enemy non-leader unit. this unit captures it":
        effects = [{"op": "capture", "source_captures": True, "same_arena": False, "optional_capture": True}]
    elif low == "you may defeat a unit with less power than this unit":
        effects = [{"op": "defeat", "t": {"s": "choose", "kind": "unit", "less_power_than_source": True, "opt": True}}]
    elif low == "you may defeat a unit with less remaining hp than this unit's power":
        effects = [{"op": "defeat", "t": {"s": "choose", "kind": "unit", "hp_less_than_source_power": True, "opt": True}}]
    elif low == "you may exhaust this leader. if you do, give an experience token to that friendly unit":
        effects = [{"op": "exhaust", "optional": True, "t": {"s": "self"}},
                   {"op": "experience", "if_did": True, "t": {"s": "subject"}}]
    elif low == "you may give an experience token to that friendly unit":
        effects = [{"op": "experience", "optional": True, "t": {"s": "subject"}}]
    elif low == "defeat an experience token on it":
        effects = [{"op": "defeat", "t": {"s": "choose", "kind": "upgrade", "token_name": "experience", "attached_to_source": True}}]
    else:
        effects, ok, limit = compile_limited_body(body)
        if condition and ok:
            for e in effects:
                e.setdefault("if", {}).update(condition)
        return effects, ok, limit
    if condition:
        for e in effects:
            e["if"] = condition
    return effects, True, {}


def compile_shared_trigger_body(body: str, triggers: list[str]):
    low = body.lower().rstrip(".")
    if low == "an opponent chooses a non-leader unit they control. defeat that unit":
        return [{"op": "opponent_defeat", "nonleader": True}], True, {}
    if low == "you may use the force. if you don't, deal 9 damage to your base":
        return [{"op": "use_force", "optional": True},
                {"op": "damage", "n": 9, "t": {"s": "own_base"}, "if_not_did": True}], True, {}
    if low == "give another friendly unit +1/+0 and saboteur for this phase":
        return [{"op": "buff", "p": 1, "t": parse_target("another friendly unit")},
                {"op": "gain_kw", "kw": "saboteur", "if_did": True, "t": {"s": "it"}}], True, {}
    if low == "give this unit and an enemy unit sentinel for this phase":
        return [{"op": "gain_kw", "kw": "sentinel", "t": {"s": "self"}},
                {"op": "gain_kw", "kw": "sentinel", "t": parse_target("an enemy unit")}], True, {}
    if low == "you may give an experience token to another friendly unit. it gains sentinel for this phase":
        target = parse_target("another friendly unit")
        target["opt"] = True
        return [{"op": "experience", "t": target},
                {"op": "gain_kw", "kw": "sentinel", "if_did": True, "t": {"s": "it"}}], True, {}
    counted = compile_counted_trigger(body)
    if counted:
        return counted, True, {}
    if any(t in {"attack_end", "attack_complete", "friendly_attack_end"} for t in triggers):
        return compile_attack_end_body(body, triggers)
    return compile_limited_body(body)


def compile_counted_trigger(body: str):
    text = body.lower().rstrip(".")
    if text == "draw a card. you may deal damage to a ground unit equal to the number of cards you've drawn this phase":
        return [{"op": "draw"}, {"op": "damage", "count_from": "cards_drawn", "t": {**parse_target("a ground unit"), "opt": True}}]
    if damage := re.fullmatch(r"deal damage equal to this unit's power to (.+)", text):
        if t := parse_target(damage[1]):
            return [{"op": "damage", "count_from": "source_power", "t": t}]
    if text == "if this unit had 7 or more power, return him to his owner's hand":
        return [{"op": "recover_self", "minimum_power": 7}]
    if text == "you may give a weakness token to this unit. if you do, create a beast token for each weakness token on this unit":
        return [{"op": "weakness", "optional": True, "t": {"s": "self"}},
                {"op": "token", "name": "beast", "count_from": "source_weakness", "if_did": True}]
    if text == "for each other friendly wookiee unit, resource the top card of your deck. ready each card resourced this way":
        return [{"op": "resource_top", "ready": True, "count_targets": parse_target("another friendly wookiee unit")}]
    if text == "this unit gets +1/+0 for this attack for each damaged unit the defending player controls":
        return [{"op": "buff", "p": 1, "dur": "attack", "count_targets": parse_target("an enemy damaged unit"), "t": {"s": "self"}}]

    counts = {
        "(the number of )?resources you control": "resources",
        "(the number of )?cards in your hand": "hand",
        "the number of units you control in its arena": "friendly_target_arena",
        "the (?:amount of )?damage on this unit": "source_damage",
        "this unit's power": "source_power",
        "different aspect among units you control": "friendly_unit_aspects",
        "other card you played this phase": "other_cards_played",
        "different cost among cards in your discard pile": "discard_costs",
        "enemy unit that was defeated this phase": "enemy_defeated",
        "friendly unit that was defeated this phase": "friendly_defeated",
        "the number of experience tokens on friendly units": "friendly_experience",
    }
    for pattern, source in counts.items():
        count_phrase = rf"(?:{pattern})"
        match = re.fullmatch(rf"(?:(.+?) (?:equal to|for each) {count_phrase}|for each {count_phrase}, (.+))", text)
        if match:
            # The count regex may contain capture groups, so use the first and last groups.
            effects = compile_sentence(match[1] or match.groups()[-1])
            if effects and len(effects) == 1:
                return [{**effects[0], "count_from": source}]

    scaled_damage = re.fullmatch(r"you may deal damage(?: to (.+?))? equal to (.+?)(?: minus (\d+))?(?: to (.+))?", text)
    scaled_heal = re.fullmatch(r"you may heal damage from (.+) equal to (.+)", text)
    if scaled_damage or scaled_heal:
        if scaled_damage:
            target_phrase = scaled_damage[1] or scaled_damage[4]
            source_phrase = scaled_damage[2]
        else:
            target_phrase, source_phrase = scaled_heal.groups()
        target = parse_target(target_phrase) if target_phrase else None
        source = next((key for pattern, key in counts.items() if re.fullmatch(pattern, source_phrase)), None)
        unit_count = source_phrase.removeprefix("twice ").removeprefix("the number of ").removesuffix(" you control")
        if source_phrase.endswith(" you control") and (unit_count == "units" or unit_count.endswith(" units")):
            unit_count = "friendly " + unit_count
        selector = parse_target("a " + unit_count.replace(" units", " unit", 1)) if unit_count.endswith(" units") else None
        if target and (source or selector):
            target["opt"] = True
            effect = {"op": "damage" if scaled_damage else "heal", "t": target}
            if source:
                effect["count_from"] = source
            else:
                effect["count_targets"] = selector
                if source_phrase == "twice the number of units you control":
                    effect["n"] = 2
            if scaled_damage and scaled_damage[3]:
                effect["count_offset"] = -int(scaled_damage[3])
            return [effect]

    # "Choose ..., deal/heal ... for each ..." resolves through the same target picker.
    match = re.fullmatch(r"choose (.+?)\. (deal|heal) (\d+) damage (?:to|from) it for each (.+)", text)
    if match:
        text = f"{match[2]} {match[3]} damage {'to' if match[2] == 'deal' else 'from'} {match[1]} for each {match[4]}"
    match = re.fullmatch(r"(?:(.+) for each (.+)|for each (.+?), (.+))", text)
    if not match:
        return None
    phrase, filter_phrase = (match[1], match[2]) if match[1] else (match[4], match[3])
    if filter_phrase.endswith("unit you control"):
        selector = parse_target("a friendly " + filter_phrase.removesuffix(" you control"))
    elif filter_phrase.startswith(("friendly ", "enemy ", "other friendly ")):
        selector = parse_target("a " + filter_phrase)
    else:
        return None
    if phrase == "ready a friendly resource":
        effects = [{"op": "ready_resource"}]
    else:
        effects = compile_sentence(phrase)
    if selector and selector["kind"] == "unit" and effects and len(effects) == 1:
        return [{**effects[0], "count_targets": selector}]
    return None


def parse_action_cost(inner: str) -> dict:
    cost = {"exhaust": False, "resources": 0}
    for part in [p.strip().lower() for p in inner.split(",")]:
        if part == "exhaust":
            cost["exhaust"] = True
        elif part.startswith("c="):
            cost["resources"] = to_int(part[2:], 0)
        elif part.isdecimal():
            cost["resources"] = int(part)
        elif part:
            cost["other"] = part
    return cost


def compile_limited_body(body: str, action: bool = False):
    match = re.fullmatch(r"(.+?)\.\s*Use this ability (?:only once|no more than (\d+) times) each (round|phase|game)\.?", body, re.I)
    if not match:
        effects, complete = compile_body(body)
        return effects, complete, {}
    effects, complete = compile_body(match[1])
    if not complete or not effects:
        return [], False, {}
    limit = {"limit": int(match[2] or 1), "limit_period": match[3].lower()}
    if not action and match[1].lower().startswith("you may "):
        first = effects[0]
        if not (first.get("optional") or first.get("t", {}).get("opt")):
            return [], False, {}
        limit["optional_limit"] = True
    return effects, True, limit


CHOICE_SEP = " \u2016 "   # joins option lines into one logical line


def merge_choose_one(text: str) -> str:
    """Fold 'Choose one:' + following option lines into a single line so the
    per-line compiler sees the whole modal ability."""
    lines = text.split("\n")
    out = []
    i = 0
    while i < len(lines):
        line = lines[i].rstrip()
        if re.search(r"(?:choose|chooses) (?:one|a different option|two(?:, in any order|\. you may choose the same option more than once)?):\s*$", strip_reminders(line).strip(), re.I):
            opts = []
            j = i + 1
            while j < len(lines):
                nxt = strip_reminders(lines[j]).strip()
                if not nxt:
                    j += 1
                    continue
                if re.match(r"^(when |on attack|action \[|epic action|attached unit|smuggle|bounty|coordinate|piloting)", nxt, re.I):
                    break
                opts.append(nxt.lstrip("\u2022- ").strip())
                j += 1
            out.append(line.strip() + " " + CHOICE_SEP.join(opts))
            i = j
            continue
        out.append(lines[i])
        i += 1
    return "\n".join(out)


def compile_choose_one(body: str):
    """'Choose one: A || B' -> choose_one effect (or None if an option can't compile)."""
    who = "self"
    count = 1
    repeat = re.match(r"^choose two\. you may choose the same option more than once:\s*(.+)$", body, re.I)
    if repeat:
        choice = compile_choose_one("Choose two: " + repeat[1])
        return [{**choice[0], "repeat_modes": True}] if choice else None
    m = re.match(r"^(an opponent|each opponent) chooses? one:\s*(.+)$", body, re.I)
    if m:
        who = "opponent"
        rest = m.group(2)
    else:
        m = re.match(r"^(?:for each opponent, )?choose (one|two)(?:, in any order)?:\s*(.+)$", body, re.I)
        if not m:
            return None
        count, rest = num(m.group(1)), m.group(2)
    parts = [p.strip() for p in rest.split(CHOICE_SEP.strip()) if p.strip()]
    if len(parts) == 1 and re.match(r"^either ", parts[0], re.I):
        e = compile_sentence(parts[0])
        if e:
            e[0]["who"] = who
        return e
    opts = []
    for part in parts:
        effs, ok = compile_body(part)
        if not ok or not effs:
            return None
        opts.append({"label": part.rstrip("."), "effects": effs})
    if len(opts) < 2:
        return None
    return [{"op": "choose_one", "options": opts, "who": who, "count": count}]


def attachment_requirement(phrase: str) -> dict | None:
    phrase = phrase.lower().strip()
    if " or " in phrase:
        alternatives = [attachment_requirement(part) for part in phrase.split(" or ")]
        return {"any": alternatives} if all(alternatives) else None
    if phrase == "a non-heroism, non-villainy unit":
        return {"exclude_aspects": ["heroism", "villainy"]}
    match = re.fullmatch(r"an? ([a-z][a-z' -]*?)(?: unit)?", phrase)
    if match:
        if match[1] in {"heroism", "villainy", "vigilance", "command", "aggression", "cunning"}:
            return {"aspect": match[1]}
        return {"trait": match[1]}
    if re.fullmatch(r"(?:the )?[a-z][a-z'-]+(?: [a-z][a-z'-]+)*", phrase):
        return {"name": phrase}
    return None


def compile_granted_ability(text: str) -> list | None:
    low = text.rstrip(".").lower()
    if low == "this unit gets +1/+1 for each trooper unit you control":
        return [dict(trigger="continuous", target="self", p=1, h=1,
                     scale_target={"kind": "unit", "side": "friendly", "trait": "trooper"}, text=text)]
    if low == "if you would search a number of cards from your deck, search twice that number of cards instead":
        return [dict(trigger="constant", flag="double_deck_search", text=text)]
    if low == "while you are paying costs, this unit provides its aspect icons":
        return [dict(trigger="constant", flag="provides_aspects", text=text)]
    if low == "when this unit readies: you may pay 3. if you don't, exhaust this unit":
        return [dict(trigger="unit_readied", effects=[dict(op="exhaust_unless_paid", n=3, t={"s": "self"})], text=text)]
    modifier = re.fullmatch(r"on attack: (?:give the defender|the defender gets) (-\d+)/(-?\d+) for this (phase|attack)", low)
    if modifier:
        return [dict(trigger="on_attack", effects=[dict(op="buff", p=int(modifier[1]), h=int(modifier[2]),
                                                        dur=modifier[3], t={"s": "defender"})], text=text)]
    if low == "on attack: deal 1 damage to each ground unit the defending player controls":
        return [dict(trigger="on_attack", effects=[dict(op="damage", n=1, t=parse_target("each enemy ground unit"))], text=text)]
    if low == "on attack: if this unit isn't attacking a base, you may deal 2 damage to a unit in the defender's arena":
        target = dict(s="choose", kind="unit", same_arena=True, opt=True)
        return [dict(trigger="on_attack", effects=[dict(op="damage", n=2, t=target, unit_defender=True)], text=text)]
    if low == "while attacking a force unit, this unit gets +2/+0":
        return [dict(trigger="constant", flag="attack_force_bonus", p=2, text=text)]
    rules, _, status = compile_text(text, [])
    return rules if rules and status == "full" else None


def compile_attachment_line(line: str) -> list | None:
    text = line.rstrip(".").strip()
    low = text.lower()
    if low == 'while attached unit is attacking, it gains: "on attack: the defending player may disclose vigilance villainy. if they do, this unit gets -6/-0 for this attack" and loses all other abilities':
        return [{"trigger": "on_attack", "replaces_attacker_abilities": True, "text": line, "effects": [
            {"op": "disclose", "who": "defending_player", "aspects": ["vigilance", "villainy"], "optional": True},
            {"op": "buff", "p": -6, "dur": "attack", "t": {"s": "self"}, "if_did": True},
        ]}]
    if low == "if attached unit would take damage, it takes twice as much damage instead":
        return [{"trigger": "damage_replacement", "mode": "multiply", "n": 2, "granted": True, "text": line}]
    if low == "while attached unit is defending, the attacker loses overwhelm":
        return [{"trigger": "constant", "flag": "remove_attacker_overwhelm", "granted": True, "text": line}]
    if low == "if attached unit is boba fett and damage would be dealt to him, prevent 2 of that damage":
        return [{"trigger": "damage_replacement", "mode": "reduce", "n": 2, "host_name": "boba fett", "granted": True, "text": line}]
    if low == "attached unit gets +3/+3 and gains grit":
        return [{"trigger": "upgrade_form", "power": 3, "hp": 3, "text": line},
                {"trigger": "attached_kw", "kw": "grit", "v": 1, "text": line}]
    if low == "when this upgrade detaches from a unit: that unit's owner takes control of it" or \
            low == "when this upgrade becomes unattached from a unit: that unit's owner takes control of it":
        return [dict(trigger="return_control_on_detach", text=line)]
    if low == "when this upgrade becomes attached to a non-leader unit that costs 3 or less: take control of that unit":
        return [dict(trigger="when_attached", text=line, effects=[
            {"op": "take_control", "until_source_leaves": True, "t": {"s": "attached"}, "if": {"host_max_nonleader_cost": 3}}
        ])]
    bounty = re.fullmatch(r'''attached unit gains:\s*["“]bounty - (heal|deal) (\d+) damage (from|to) (a unit or base|a base)\. if this unit is unique, (?:heal|deal) (\d+) damage instead\.?["”]''', low)
    if bounty:
        return [dict(trigger="bounty", granted=True, text=line, effects=[{
            "op": "heal" if bounty[1] == "heal" else "damage", "n": int(bounty[2]),
            "unique_source_n": int(bounty[5]), "t": parse_target(bounty[4]),
        }])]
    if low == "attached unit is a leader unit and gains the mandalorian trait":
        return [dict(trigger="attached_traits", add_trait="mandalorian", makes_leader=True, text=line)]
    if low == "when attached unit readies: exhaust it unless its controller pays 2":
        return [dict(trigger="host_readied", effects=[dict(op="exhaust_unless_paid", n=2, t={"s": "attached_unit"})], text=line)]
    prevents = {
        "attached unit can't attack bases": "no_base_attack",
        "attached unit can't ready": "cannot_ready",
        "this unit can't be exhausted by enemy card abilities": "enemy_exhaust_immune",
        "this unit can't be captured, defeated, or returned to its owner's hand by enemy card abilities": "enemy_removal_immune",
    }
    if low in prevents:
        return [dict(trigger="constant", flag=prevents[low], text=line, granted=low.startswith("attached unit"))]
    if low == "attached unit gets -3/-0 while attacking a base":
        return [dict(trigger="constant", flag="attack_base_bonus", p=-3, text=line, granted=True)]
    if low == "attached unit's printed power is considered to be 5 and its printed hp is considered to be 5":
        return [dict(trigger="printed_stats", power=5, hp=5, text=line)]
    if low == "while attached unit is defending, the attacker gets -1/-0":
        return [dict(trigger="constant", flag="enemy_attack_power", p=-1, text=line, granted=True)]
    if low == "when attached unit's attack ends: deal 4 damage to it and defeat this upgrade":
        return [dict(trigger="host_attack_end", effects=[dict(op="damage", n=4, t={"s": "attached_unit"}),
                                                         dict(op="defeat", t={"s": "self"})], text=line)]
    if low.startswith("when played: "):
        body = low.removeprefix("when played: ")
        if body == "return any number of other upgrades on attached unit to their owners' hands":
            return [dict(trigger="when_played", effects=[{"op": "bounce", "t": {
                "s": "choose", "kind": "upgrade", "other": True, "all_available": True, "upto": True,
                "attached_to_sources_host": True}}], text=line)]
        direct = {
            "deal damage to an enemy unit equal to attached unit's power": [
                dict(op="damage", amount="attached_power", t=parse_target("an enemy unit"))],
            "you may have attached unit deal 1 damage to a ground unit": [
                dict(op="damage", attached_is_source=True, n=1, t=dict(s="choose", kind="unit", arena="ground", opt=True))],
            "you may exhaust a unit in attached unit's arena": [
                dict(op="exhaust", t=dict(s="choose", kind="unit", same_arena=True, opt=True))],
            "attached unit can't be attacked this phase": [dict(op="cannot_be_attacked", t={"s": "attached"})],
            "you may deal 1 damage to a ground unit. then, deal 1 damage to the same unit. then, deal 1 damage to the same unit": [
                dict(op="damage", n=1, t=dict(s="choose", kind="unit", arena="ground", opt=True)),
                dict(op="damage", n=1, if_did=True, t={"s": "it"}),
                dict(op="damage", n=1, if_did=True, t={"s": "it"})],
        }.get(body)
        if direct:
            return [dict(trigger="when_played", effects=direct, text=line)]
    if low.startswith("attached unit can't ready. it gains:"):
        inner = text.split(":", 1)[1].strip().strip('"')
        rules, _, status = compile_text(inner, [])
        if rules and status == "full":
            return [dict(trigger="constant", flag="cannot_ready", granted=True, text=line)] + [
                dict(rule, granted=True) for rule in rules]
        return None
    match = re.fullmatch(r"When Played: If attached unit is (.+?), (.+)", text, re.I)
    if match and (requirement := attachment_requirement(match[1])):
        if match[2].lower() == "heal all damage from him and give a shield token to him":
            effects, complete = [dict(op="heal", all_damage=True, t={"s": "attached"}),
                                 dict(op="shield", t={"s": "attached"})], True
        else:
            body = re.sub(r"\b(to|from) (?:it|him|her)$", r"\1 attached unit", match[2], flags=re.I)
            effects, complete = compile_body(body)
        if effects and complete:
            return [dict(trigger="when_played", host_requires=requirement, effects=effects, text=line)]
        return None
    requirement = None
    match = re.fullmatch(r"If attached unit is (.+?), (?:it|he|she) gains[:,]?\s+(.+)", text, re.I)
    if match:
        requirement = attachment_requirement(match[1])
        if requirement is None:
            return None
        payload = match[2]
    else:
        match = re.fullmatch(r"While attached unit is exhausted, it gains[:,]?\s+(.+)", text, re.I)
        if match:
            requirement, payload = {"exhausted": True}, match[1]
        else:
            match = re.fullmatch(r"While attached unit has (\d+) or more upgrades on it, it gains[:,]?\s+(.+)", text, re.I)
            if match:
                requirement, payload = {"upgrades_min": int(match[1])}, match[2]
            else:
                match = re.fullmatch(r"Attached (?:unit|base) gains[:,]?\s+(.+)", text, re.I)
                if not match:
                    loss = re.fullmatch(r"Attached unit loses the (.+?) trait and gains (.+)", text, re.I)
                    if not loss:
                        return None
                    rules = compile_attachment_line("Attached unit gains " + loss[2])
                    return [dict(trigger="attached_traits", remove_trait=loss[1].lower(), text=line)] + rules if rules else None
                payload = match[1]
    quoted = re.findall(r'"([^"]+)"', payload)
    outer = re.sub(r'"[^"]+"', '', payload).strip()
    outer = re.sub(r"(?:\s+and)?[:,]?$|^and\b", "", outer).strip()
    rules = []
    if outer:
        traits = re.fullmatch(r"the ([a-z' -]+) trait", outer, re.I)
        if traits:
            rules.append(dict(trigger="attached_traits", add_trait=traits[1].lower(), text=line))
        else:
            keywords = re.split(r",\s*(?:and\s+)?|\s+and\s+", outer.lower())
            for part in keywords:
                keyword = re.fullmatch(r"(sentinel|saboteur|overwhelm|grit|ambush|hidden|raid|restore)(?: (\d+))?", part)
                if not keyword:
                    return None
                rules.append(dict(trigger="attached_kw", kw=keyword[1], v=int(keyword[2] or 1), text=line))
    for inner in quoted:
        sub = compile_granted_ability(inner)
        if not sub:
            return None
        rules.extend(dict(rule, granted=True) for rule in sub)
    if requirement:
        for rule in rules:
            rule["host_requires"] = requirement
    return rules or None


def compile_text(text: str, keywords: list, base: bool = False) -> tuple[list, list, str]:
    """Return (abilities, gains, status) where status is full|partial|manual|vanilla."""
    if not text:
        return [], [], "full"
    text = norm_text(text)
    text = re.sub(r"(?m)^Dn opponent discards a card from their hand\.$", "An opponent discards a card from their hand.", text)
    abilities, unparsed, parsed = [], [], 0
    text = merge_choose_one(text)
    text = re.sub(r"(?<=the chosen unit\.)\s*\n\s*(?=You may attack with the chosen unit)", " ", text, flags=re.I)
    text = re.sub(r"(?<=and discard them\.)(?:\s*\([^\n]+?\))?[^\S\n]*\n\s*(?=For this phase, you may play the discarded cards)", " ", text, flags=re.I)
    text = re.sub(r'(unit gains:)\s*\n\s*(?=["“]When Defeated:)', r'\1 ', text, flags=re.I)
    text = re.sub(
        r"On Attack: If you control a:\s*\n(\s*Vigilance unit,[^\n]+)\n(\s*Command unit,[^\n]+)\n"
        r"(\s*Aggression unit,[^\n]+)\n(\s*Cunning unit,[^\n]+)",
        lambda match: CHOICE_SEP.join(["On Attack: If you control a:"] + [part.strip() for part in match.groups()]),
        text, flags=re.I,
    )
    for raw_line in text.split("\n"):
        line = strip_reminders(raw_line).strip()
        if not line:
            continue
        low = line.lower()
        if low.rstrip(".") == "each unit gains: \"action [exhaust]: discard cards from an opponent's deck equal to half this unit's remaining hp, rounded up.\"":
            abilities.append({"trigger": "grant_unit_action", "text": line, "ability": {"trigger": "action",
                "text": "Action [Exhaust]: Discard cards from an opponent's deck equal to half this unit's remaining HP, rounded up.",
                "cost": {"exhaust": True}, "effects": [{"op": "mill", "who": "opponent", "count_from": "source_remaining_hp", "count_divisor": 2, "count_offset": 1}]}})
            parsed += 1
            continue
        if low.rstrip(".") == 'each friendly upgraded unit gets +1/+0 and gains "when defeated: you may return an upgrade that was attached to this unit to its owner\'s hand."':
            target = {"kind": "unit", "side": "friendly", "upgraded": True}
            gained = {"trigger": "when_defeated", "effects": [{"op": "recover_defeated_attachment"}], "text": "When Defeated: Return an upgrade that was attached to this unit"}
            abilities.extend([{"trigger": "continuous", "target": "friendly", "selector": target, "p": 1, "text": line},
                              {"trigger": "grant_defeat_ability", "target": target, "ability": gained, "text": line}])
            parsed += 1
            continue
        if low.startswith("on attack: if you control a: ‖ "):
            clauses = line.split(CHOICE_SEP)[1:]
            effects = []
            for clause in clauses:
                subject, instruction = clause.split(", ", 1)
                test = parse_target("a friendly " + subject.lower())
                if instruction.lower().rstrip(".") == "exhaust or ready a resource":
                    compiled = [{"op": "choose_resources", "toggle": True, "side": "any"}]
                else:
                    compiled, complete = compile_body(instruction)
                    if not complete:
                        break
                if not test or len(compiled) != 1:
                    break
                effects.append({**compiled[0], "if": {"control": test}})
            if len(effects) == len(clauses):
                abilities.append({"trigger": "on_attack", "effects": effects, "text": line})
                parsed += 1
                continue
        if low.rstrip(".") in {
            "action [c=4]: take control of this unit. any player may use this ability",
            "action [defeat a friendly credit token]: take control of this unit. any player may use this ability",
            "action [exhaust]: deal damage equal to this unit's power to another ground unit. only opponents may use this ability",
        }:
            if "take control" in low:
                cost = {"resources": 4} if "[c=4]" in low else {"other": "defeat a friendly credit token"}
                effects = [{"op": "take_control", "t": {"s": "self"}}]
                users = "any"
            else:
                cost = {"exhaust": True}
                effects = [{"op": "damage", "count_from": "source_power", "t": parse_target("another ground unit")}]
                users = "opponent"
            abilities.append({"trigger": "action", "action_users": users, "cost": cost, "effects": effects, "text": line})
            parsed += 1
            continue
        if low.rstrip(".") == "this unit gains each of the following keywords if it is on an imperial unit in your discard pile: ambush, grit, hidden, overwhelm, saboteur, sentinel, shielded, support":
            abilities.extend({"trigger": "continuous", "target": "self", "kw": kw, "v": 1,
                              "condition": {"imperial_discard_keyword": kw}, "text": line}
                             for kw in ("ambush", "grit", "hidden", "overwhelm", "saboteur", "sentinel", "shielded", "support"))
            parsed += 1
            continue
        borrowed = {
            "this unit gains ambush while another friendly unit has ambush. the same is true for grit, hidden, overwhelm, saboteur, sentinel, and shielded":
                {kw: 1 for kw in ("ambush", "grit", "hidden", "overwhelm", "saboteur", "sentinel", "shielded")},
            "this unit gains raid 2 while another friendly unit has raid. the same is true for restore":
                {"raid": 2, "restore": 2},
        }
        if low.rstrip(".") in borrowed:
            abilities.extend({"trigger": "continuous", "target": "self", "kw": kw, "v": value,
                              "condition": {"control": {**parse_target("another friendly unit"), "keyword": kw}}, "text": line}
                             for kw, value in borrowed[low.rstrip(".")].items())
            parsed += 1
            continue
        if low.rstrip(".") == "while this unit is in the space arena, she can't ready and gains: \"action [use the force]: move this unit to the ground arena and give each friendly heroism unit +2/+2 for this phase.\"":
            abilities.extend([
                {"trigger": "constant", "flag": "cannot_ready", "requires_arena": "space", "text": line},
                {"trigger": "action", "requires_arena": "space", "cost": {"other": "use the force"}, "text": line,
                 "effects": [{"op": "move_arena", "arena": "ground", "t": {"s": "self"}},
                             {"op": "buff", "p": 2, "h": 2, "t": parse_target("each friendly heroism unit")}]},
            ])
            parsed += 1
            continue
        if low.rstrip(".") == "you may play that upgrade" and abilities and abilities[-1]["trigger"] == "event":
            preceding = abilities[-1]["effects"]
            if len(preceding) == 1 and preceding[0].get("op") == "search" and preceding[0].get("filter", {}).get("kind") == "upgrade":
                preceding.append({"op": "play_from_hand", "kind": "upgrade", "optional": True, "only_selected": True})
                abilities[-1]["text"] += "\n" + line
                parsed += 1
                continue
        if combat_defeat := re.fullmatch(r"when this unit deals combat damage to a (non-leader unit|unit) while attacking: defeat that unit\.?", low):
            selector = "combat_damaged_unit" if combat_defeat[1] == "non-leader unit" else "any_combat_damaged_unit"
            abilities.append({"trigger": "attack_end", "effects": [{"op": "defeat", "t": {"s": selector}}], "text": line})
            parsed += 1
            continue
        constant = compile_continuous(line)
        if constant is not None:
            abilities.append(constant)
            parsed += 1
            continue
        if low.startswith(("while ", "ignore ")) and len(parts := re.split(r"\.\s+(?=[a-z])", line, flags=re.I)) > 1:
            ongoing = [compile_continuous(part) for part in parts]
            if all(ongoing):
                abilities.extend(ongoing)
                parsed += 1
                continue
        coordinate = re.fullmatch(r"coordinate\s*-\s*(.+)", line, re.I)
        if coordinate:
            inner = coordinate.group(1)
            sub, _, status = compile_text(inner, [])
            if sub and status == "full" and all(a["trigger"] in {
                "action", "on_attack", "when_played", "when_defeated", "attack_end", "attack_complete",
                "opponent_second_card",
            } for a in sub):
                for ability in sub:
                    ability["requires_coordinate"] = True
                    ability["text"] = line
                abilities.extend(sub)
                parsed += 1
            else:
                unparsed.append(line)
            continue
        # keyword lines are handled natively
        first = re.split(r"[\s\[\-]", low, maxsplit=1)[0]
        bounty = re.fullmatch(r"bounty\s*-\s*(.+)", line, re.I)
        if bounty:
            effects, complete = compile_body(bounty.group(1))
            if effects and complete:
                abilities.append({"trigger": "bounty", "effects": [{"op": "choose_one", "optional": True, "bounty_offer": True,
                    "options": [{"label": "Collect bounty", "effects": effects}]}], "text": line})
                parsed += 1
            else:
                unparsed.append(line)
            continue
        if first in ("piloting",):
            # Listed keywords are not implementation. Keep unimplemented
            # mechanics visible in coverage until their engine path exists.
            unparsed.append(line)
            continue
        listed = {k["k"] for k in keywords}
        if low.startswith("smuggle [") and any(keyword.get("extra_damage") for keyword in keywords if keyword["k"] == "smuggle"):
            parsed += 1
            continue
        parts = re.split(r",\s*|\s+and\s+", low.rstrip("."))
        entries = [re.fullmatch(r"([a-z]+)(?:\s+\d+)?(?:\s*\[[^\]]+\])?", p.strip()) for p in parts]
        if all(e and e.group(1) in listed - {"bounty", "coordinate", "piloting"} for e in entries):
            parsed += 1
            continue
        if low.startswith("attach to"):
            phrase = low.removeprefix("attach to ").rstrip(".")
            target = parse_target(phrase)
            if phrase == "a capital ship or transport unit":
                target = {"s": "choose", "kind": "unit", "side": "any", "traits_any": ["capital ship", "transport"]}
            if target:
                abilities.append({"trigger": "attach_restriction", "target": target, "text": line})
                parsed += 1
            else:
                unparsed.append(line)
            continue
        epic = re.fullmatch(r"epic action(?: \[([^\]]+)\])?:\s*(.+)", line, re.I) if base else None
        if epic:
            body = epic.group(2)
            effects, complete = compile_body(body)
            if body.lower().rstrip(".") == ("play a card from your hand, ignoring 1 of its vigilance, "
                                            "command, aggression, or cunning aspect penalties"):
                effects, complete = [{"op": "play_from_hand", "kind": "card", "ignore_one_basic_aspect": True}], True
            if effects and complete:
                abilities.append({"trigger": "action", "epic": True, "cost": parse_action_cost(epic.group(1) or ""),
                                  "effects": effects, "text": line})
                parsed += 1
            else:
                unparsed.append(line)
            continue
        m = re.match(r"^action(?:\s*\[([^\]]*)\])?:\s*(.+)$", line, re.I)
        if m:
            eff, ok, limit = compile_limited_body(m.group(2), action=True)
            if eff and not inert(eff, ok):
                rule = {"trigger": "action", "cost": parse_action_cost(m.group(1) or ""), "effects": eff, "text": line, **limit}
                if eff[0].get("t") == {"s": "source_card"}:
                    rule["discard_action"] = True
                abilities.append(rule)
            else:
                eff = [] if inert(eff, ok) else eff
            (parsed := parsed + 1) if ok and eff else unparsed.append(line)
            continue
        attachments = compile_attachment_line(line)
        if attachments:
            abilities.extend(attachments)
            parsed += 1
            continue
        m = re.match(r"^attached (?:unit|base) gains:?\s*\"?(.+?)\"?$", line.rstrip("."), re.I)
        if m:
            inner = m.group(1).strip().strip('"')
            sub, _, sub_status = compile_text(inner, [])
            kw = re.match(r"^(sentinel|saboteur|overwhelm|grit|ambush|hidden|raid \d+|restore \d+)$", inner.lower())
            if kw:
                parts = inner.lower().split()
                abilities.append({"trigger": "attached_kw", "kw": parts[0], "v": to_int(parts[1], 0) if len(parts) > 1 else 0, "text": line})
                parsed += 1
            elif sub and sub_status == "full":
                for a in sub:
                    a["granted"] = True
                abilities += sub
                parsed += 1
            else:
                unparsed.append(line)
            continue
        mf = re.match(r"^when a friendly ([a-z ]+?) unit attacks\s*:\s*(.+)$", line, re.I)
        if mf:
            eff, ok = compile_body(mf.group(2))
            if eff and ok:
                abilities.append({"trigger": "friendly_attack", "trait": mf.group(1).lower(), "effects": eff, "text": line})
                parsed += 1
            else:
                unparsed.append(line)
            continue
        played = re.fullmatch(r"when you play (.+?):\s*(.+)", line, re.I)
        if played:
            description, body = played.groups()
            play_filter = compile_play_trigger(description.lower())
            if play_filter is not None:
                body = re.sub(r"\bthat unit\b", "the played unit", body, flags=re.I)
                eff, ok, limit = compile_shared_trigger_body(body, ["friendly_card_played"])
                if ok and eff:
                    abilities.append({"trigger": "friendly_card_played", "filter": play_filter,
                                      "effects": eff, "text": line, **limit})
                    parsed += 1
                    continue
        attack_defeat = re.fullmatch(r"when (this|a friendly) unit attacks and defeats a (unit|non-leader unit)\s*:\s*(.+)", line, re.I)
        friendly_attack_end = re.fullmatch(r"when a friendly(?: (.+?))? unit's attack ends\s*:\s*(.+)", line, re.I)
        if attack_defeat or friendly_attack_end:
            trigger = "attack_end" if attack_defeat and attack_defeat[1].lower() == "this" else "friendly_attack_end"
            body = attack_defeat[3] if attack_defeat else friendly_attack_end[2]
            eff, ok, limit = compile_shared_trigger_body(body, [trigger])
            if eff and ok:
                rule = {"trigger": trigger, "effects": eff, "text": line, **limit}
                if attack_defeat:
                    rule["combat_result"] = "nonleader_defender_defeated" if attack_defeat[2] == "non-leader unit" else "defender_defeated"
                if friendly_attack_end and friendly_attack_end[1]:
                    rule["attacker_trait"] = friendly_attack_end[1].lower()
                abilities.append(rule)
                parsed += 1
            else:
                unparsed.append(line)
            continue
        matched = False
        for pat, trig in TRIGGERS:
            mm = re.match(pat + r"\s*:\s*(.+)$", line, re.I)
            if mm:
                matched = True
                body = mm.group(1)
                if trig[0] in {"nonleader_ground_enters", "friendly_played_or_created"}:
                    body = re.sub(r"\bthat unit\b", "the played unit", body, flags=re.I)
                eff, ok, limit = compile_shared_trigger_body(body, trig)
                if trig == ["enemy_unit_defeated"] and mm.group(1).lower().rstrip(".") == "deal 1 damage to its controller's base":
                    eff, ok = [{"op": "damage", "n": 1, "t": {"s": "subject_base"}}], True
                if trig == ["opponent_event"] and mm.group(1).lower().rstrip(".") == "deal 1 damage to that player's base":
                    eff, ok = [{"op": "damage", "n": 1, "t": {"s": "subject_base"}}], True
                if trig == ["base_damage"] and mm.group(1).lower().rstrip(".") == "you may deal 3 damage to a ground unit that opponent controls":
                    eff, ok = [{"op": "damage", "n": 3, "optional": True, "t": parse_target("an enemy ground unit")}], True
                if trig == ["unit_healed"] and mm.group(1).lower().rstrip(".") == "you may deal that much damage to a unit":
                    eff, ok = [{"op": "damage", "use_trigger_amount": True, "optional": True, "t": parse_target("a unit")}], True
                if trig[0] in {"enemy_unit_defeated", "friendly_leader_deployed", "when_attacked",
                              "when_claiming_initiative", "when_smuggled"} and not ok:
                    eff = []
                if inert(eff, ok):
                    eff = []
                if eff:
                    if line.lower().startswith(("when another friendly unit is defeated:", "when another friendly unit is dealt damage and survives:")):
                        limit = {**limit, "other_subject": True}
                    for tg in trig:
                        abilities.append({"trigger": tg, "effects": eff, "text": line, **limit})
                (parsed := parsed + 1) if ok and eff else unparsed.append(line)
                break
        if matched:
            continue
        # constant abilities we understand
        mm = re.match(r"^(?:this unit|he|she) can't attack bases$", low)
        if mm:
            abilities.append({"trigger": "constant", "flag": "no_base_attack", "text": line}); parsed += 1; continue
        # bare event body ("Deal 3 damage to a unit.")
        eff, ok = compile_body(line)
        if eff and ok:
            abilities.append({"trigger": "event", "effects": eff, "text": line}); parsed += 1
        else:
            unparsed.append(line)
    if not unparsed:
        status = "full"
    elif parsed or abilities:
        status = "partial"
    else:
        status = "manual"
    return abilities, unparsed, status


def compile_play_trigger(description: str) -> dict | None:
    if description == "a non-unit card":
        return {"kind": "non-unit", "other": False}
    if description == "a unit that has 1 or more keywords":
        return {"kind": "unit", "min_keyword_count": 1}
    if description == "a unit with 3 or less power":
        return {"kind": "unit", "max_power": 3}
    match = re.fullmatch(r"(a|an|another) (?:(bounty hunter|\w+) )?(unit|card|event|upgrade)"
                         r"(?: that costs (\d+) or less|( from your resources)|( using smuggle))?", description)
    if not match:
        return None
    article, qualifier, kind, maximum, resource, smuggle = match.groups()
    target = {"kind": kind, "other": article == "another"}
    if maximum:
        target["max_cost"] = int(maximum)
    if resource or smuggle:
        target["from_resource"] = True
    if smuggle:
        target["smuggle"] = True
    if qualifier:
        if qualifier == "unique":
            target["unique"] = True
        elif qualifier in {"heroism", "villainy", "vigilance", "command", "aggression", "cunning"}:
            target["aspect"] = qualifier
        else:
            target["trait"] = qualifier
    return target


def compile_continuous(line: str):
    if line.lower().rstrip(".") == "during the action phase, this unit isn't defeated by having no remaining hp":
        return {"trigger": "constant", "flag": "survive_zero_hp_action", "text": line}
    """Only exact recognized ongoing rules; never guess unknown text."""
    text = line.lower().rstrip(".").strip()
    damage_replacements = {
        "if this unit would be dealt damage, prevent 1 of that damage": {"mode": "reduce", "n": 1},
        "if an enemy card ability would deal damage to this unit, prevent 2 of that damage": {"mode": "reduce", "n": 2, "enemy_ability": True},
        "if damage would be dealt to another friendly unit, prevent 1 of that damage": {"mode": "reduce", "n": 1, "scope": "other_friendly"},
        "if damage would be dealt to this unit by another card, deal that much damage plus 1 instead": {"mode": "increase", "n": 1, "other_source": True},
        "the first time this unit would take damage each phase, prevent that damage": {"mode": "prevent", "once_per_phase": True},
        "if a friendly creature unit would deal damage to a friendly unit, prevent that damage": {"mode": "prevent", "scope": "friendly_creature_to_friendly"},
        "if a friendly ability would deal damage, you may have that ability deal that much damage plus 1 instead": {"mode": "increase", "n": 1, "scope": "friendly_ability", "optional": True},
        "if damage would be dealt to another friendly unit, you may defeat a shield token on this unit. if you do, prevent that damage": {"mode": "spend_shield", "scope": "other_friendly", "optional": True},
        "if damage would be dealt to this unit, you may defeat another friendly unit that shares a trait with this unit. if you do, prevent that damage": {"mode": "sacrifice", "optional": True},
    }
    if text in damage_replacements:
        return {"trigger": "damage_replacement", "text": line, **damage_replacements[text]}
    flags = {
        "as an additional cost for each opponent to play an event, they must deal 2 damage to their base": "opponent_event_base_damage",
        "this unit can attack 2 units instead of 1": "can_attack_two_units",
        "if you would create a number of tokens, you may defeat this unit. if you do, create twice that number of tokens instead": "double_tokens_on_defeat",
        "if an upgrade on your base would be defeated, you may defeat this unit instead": "protect_base_upgrade",
        "while paying resources, you may defeat this token. if you do, pay 1 less": "native_credit_payment",
        "each friendly droid unit may be exhausted to pay costs as if it were a resource": "droids_pay_resources",
        "each leader loses all abilities except for epic actions and can't gain abilities": "suppress_leader_abilities",
        "while paying costs, you pay half as many resources, rounded up": "half_resource_costs",
        "you may have this unit enter play as a copy of a non-leader, non-vehicle unit in play, except it gains the clone trait and is not unique": "copy_entry_form",
        "this leader starts the game with this side faceup": "starts_front_faceup",
        "each friendly resource gains smuggle. the gained smuggle cost is that card's cost plus 2 and its aspect icons": "grant_resource_smuggle",
        "while playing this unit, you may defeat any number of ready resources you control. for each resource defeated this way, this unit costs 3 less to play": "discount_defeat_ready_resource",
        "while playing this unit, you may choose any number of friendly units. deal 1 damage to each of them. for each unit chosen this way, this unit costs 1 less": "discount_damage_friendly_unit",
        'you may have this unit enter play with the "when played" abilities of another unit in play': "copy_entry_abilities",
        'as an additional cost to play this unit, put up to 2 units that each cost 5 or less from your discard pile on the bottom of your deck. this unit gains those units\' "when played" abilities for this phase': "entry_abilities_from_discard",
        "there is an additional regroup phase after the first regroup phase each round,": "additional_regroup",
        "if this unit would be captured, defeat him and deal 3 damage to each enemy ground unit instead": "defeat_instead_of_capture",
        "this unit gains each friendly leader's traits except force, even while she's not in play": "borrow_leader_traits",
        "each friendly creature unit and each creature unit you own that isn't in play gains the underworld trait": "underworld_creatures",
        "while you control 7 or more units, their printed power is considered to be 7 and printed hp is considered to be 7": "printed_seven",
    }
    if text in flags:
        return {"trigger": "constant", "flag": flags[text], "text": line}
    if text == "each other friendly spectre unit gains this unit's keywords":
        return {"trigger": "continuous", "target": "friendly", "other": True, "trait": "spectre",
                "copy_keywords": True, "text": line}
    if text == "friendly units that have damaged an opponent's base this phase can't be attacked":
        return {"trigger": "continuous", "target": "friendly", "cannot_be_attacked": 1,
                "selector": {"kind": "unit", "damaged_enemy_base": True}, "text": line}
    if text == "while you have the initiative, this unit isn't defeated by having no remaining hp and can't be defeated by enemy card abilities":
        return {"trigger": "constant", "flags": ["survive_zero_hp", "enemy_defeat_immune"],
                "requires_initiative": True, "text": line}
    if text == "while this unit has exactly 1 friendly upgrade on it, that upgrade can't be defeated or returned to hand by enemy card abilities":
        return {"trigger": "constant", "flag": "protect_sole_friendly_upgrade", "text": line}
    if text == "while there are 3 or more command aspect icons among friendly units and upgrades, this unit gains raid 4":
        return {"trigger": "continuous", "target": "self", "kw": "raid", "v": 4,
                "condition": {"friendly_command_icons_min": 3}, "text": line}
    if text == "each friendly unit with the most power among friendly units gains overwhelm":
        return {"trigger": "continuous", "target": "friendly", "kw": "overwhelm", "v": 1,
                "selector": {"kind": "unit", "highest_power_from": parse_target("each friendly unit")}, "text": line}
    if text == "this card can't be played from your hand":
        return {"trigger": "constant", "flag": "cannot_play_from_hand", "text": line}
    exhausted_bounty = re.fullmatch(r'''while this unit is exhausted, (?:she|it) gains[:,]? ["“]bounty - (.+?)\.?["”]''', text)
    if exhausted_bounty:
        effects, complete = compile_body(exhausted_bounty[1])
        if complete:
            return {"trigger": "bounty", "requires_exhausted": True, "effects": effects, "text": line}
    if text == "while there are 5 or more different costs among cards in your discard pile, this unit gets +3/+0":
        return {"trigger": "continuous", "target": "self", "p": 3, "condition": {"distinct_discard_costs_min": 5}, "text": line}
    if text == "this unit gets +1/+0 if you control another jedi unit and +1/+0 if you control a lightsaber upgrade":
        return {"trigger": "continuous", "target": "self", "p": 1, "scale_by": "jedi_and_lightsaber", "text": line}
    if text == "while a friendly tusken unit is defending, it gets +1/+0 for each raid it has":
        return {"trigger": "continuous", "target": "defender", "combat_source": "friendly_defender",
                "selector": {"kind": "unit", "trait": "tusken"}, "p": 1, "scale_by": "target_raid", "text": line}
    if text == "for each upgrade on your base, this unit gets +1/+0 and gains restore 1":
        return {"trigger": "continuous", "target": "self", "p": 1, "kw": "restore", "v": 1,
                "scale_by": "base_upgrades", "text": line}
    grant = re.fullmatch(r"""each (other )?friendly (non-token |clone )?unit gains:\s*["“](when defeated: .+?)["”]""", text, re.I)
    if grant:
        rule = compile_granted_ability(grant[3])
        if rule and len(rule) == 1:
            target = {"kind": "unit", "side": "friendly", "other": bool(grant[1])}
            if grant[2] == "non-token ":
                target["token"] = False
            elif grant[2] == "clone ":
                target["trait"] = "clone"
            return {"trigger": "grant_defeat_ability", "target": target, "ability": rule[0], "text": line}
    if text == "draw 1 more card during the regroup phase":
        return {"trigger": "constant", "regroup_extra_draw": 1, "text": line}
    if aura := re.fullmatch(r"(other )?friendly units that cost (\d+) or more gain raid (\d+)", text):
        return {"trigger": "continuous", "target": "friendly", "other": bool(aura[1]),
                "kw": "raid", "v": int(aura[3]), "selector": {"kind": "unit", "min_cost": int(aura[2])}, "text": line}
    if text == "each other friendly unit that has 1 or more keywords gets +1/+0":
        return {"trigger": "continuous", "target": "friendly", "other": True,
                "p": 1, "selector": {"kind": "unit", "min_keyword_count": 1}, "text": line}
    if text == "this unit can't be attacked while you control 2 or more exhausted units":
        return {"trigger": "continuous", "target": "self", "cannot_be_attacked": 1,
                "condition": compile_condition("you control 2 or more exhausted units"), "text": line}
    if text == "while this is the only friendly non-leader ground unit, she gains sentinel":
        return {"trigger": "continuous", "target": "self", "kw": "sentinel", "v": 1,
                "selector": {"kind": "unit", "arena": "ground", "nonleader": True, "sole_friendly_in_arena": True}, "text": line}
    if text == "if your base would be dealt more than 4 damage, prevent all but 4 of that damage":
        return {"trigger": "constant", "flag": "limit_base_damage", "text": line}
    if text == "each friendly unit's raid is doubled":
        return {"trigger": "continuous", "target": "friendly", "raid_doubles": 1, "text": line}
    if text == "enemy credit tokens lose all abilities":
        return {"trigger": "constant", "flag": "disable_enemy_credits", "text": line}
    if text == "advantage tokens on friendly units lose all abilities":
        return {"trigger": "constant", "flag": "suppress_friendly_advantage", "text": line}
    if text == "damage dealt by friendly underworld cards is unpreventable":
        return {"trigger": "constant", "flag": "unpreventable_underworld_damage", "text": line}
    if text == "friendly upgraded units can't be exhausted or returned to hand by enemy card abilities":
        return {"trigger": "continuous", "target": "friendly", "selector": {"kind": "unit", "upgraded": True},
                "enemy_exhaust_immunity": 1, "enemy_bounce_immunity": 1, "text": line}
    if text == "friendly leaders gain the mandalorian trait":
        return {"trigger": "constant", "flag": "mandalorian_leaders", "text": line}
    if text == "friendly units that are rescued enter play ready":
        return {"trigger": "constant", "flag": "rescue_ready", "text": line}
    if text == "this unit doesn't ready during the regroup phase unless its power is 4 or more":
        return {"trigger": "constant", "flag": "regroup_ready_min_power", "power": 4, "text": line}
    if text == "friendly units can attack bases while using ambush":
        return {"trigger": "continuous", "target": "friendly", "ambush_base": 1, "text": line}
    if host_price := re.fullmatch(r"this upgrade costs (\d+) less to play on an? (imperial|mandalorian|unique) unit", text):
        return {"trigger": "host_price", "n": int(host_price[1]),
                "filter": parse_target("a " + host_price[2] + " unit"), "text": line}
    if host_first := re.fullmatch(r"the first upgrade you play on (this unit|another friendly unit) each (round|phase) costs (\d+) less", text):
        return {"trigger": "host_first_discount", "host": "self" if host_first[1] == "this unit" else "other",
                "period": host_first[2], "n": int(host_first[3]), "text": line}
    if text == "this card costs 1 less to play for each friendly rebel unit and leader":
        return {"trigger": "own_discount", "n": 1, "target_groups": [
            {"kind": kind, "side": "friendly", "trait": "rebel"} for kind in ("unit", "leader")], "text": line}
    if text == "attached unit loses its current abilities and can't gain abilities":
        return {"trigger": "attached_blank", "text": line}
    if text == "attached unit loses the force trait and all abilities except for grit":
        return {"trigger": "attached_blank", "except_keyword": "grit", "remove_trait": "force", "text": line}
    if text == "if an opponent controls no ground units, this unit enters play ready":
        return {"trigger": "continuous", "target": "self", "enter_ready": 1,
                "condition": compile_condition("an opponent controls no ground units"), "text": line}
    if copies := re.fullmatch(r"a deck can have up to (\d+) copies of this card", text):
        return {"trigger": "deck_copy_limit", "count": int(copies[1]), "text": line}
    if text == "if damage would be dealt to attached unit, prevent that damage. if you do, defeat a shield token on it":
        return {"trigger": "constant", "flag": "shield_token", "text": line}
    if text == "each event an opponent plays costs 1 more":
        return {"trigger": "opponent_cost_increase", "filter": {"kind": "event"}, "n": 1, "text": line}
    if text == "the first event played by each opponent each round loses all abilities":
        return {"trigger": "constant", "flag": "blank_first_opponent_event", "text": line}
    if text == "this unit can't be defeated by enemy card abilities":
        return {"trigger": "constant", "flag": "enemy_defeat_immune", "text": line}
    if text == "this unit can't be captured, damaged, or defeated by enemy card abilities":
        return {"trigger": "constant", "flags": ["enemy_defeat_immune", "enemy_damage_immune", "enemy_capture_immune"], "text": line}
    if text == "this unit costs 1 less to play for each friendly pilot unit and upgrade":
        return {"trigger": "own_discount", "n": 1, "target_groups": [
            {"kind": kind, "side": "friendly", "trait": "pilot"} for kind in ("unit", "upgrade")], "text": line}
    if text == "each friendly unit that was healed this phase gets +1/+0":
        return {"trigger": "continuous", "target": "friendly", "selector": {"healed_this_phase": True}, "p": 1, "text": line}
    if text == "bases can't be healed":
        return {"trigger": "constant", "flag": "prevent_base_heal", "text": line}
    if text == "play only as your first action in the action phase":
        return {"trigger": "constant", "flag": "first_action_only", "text": line}
    if text == "you may look at the top card of your deck at any time":
        return {"trigger": "constant", "flag": "peek_own_deck", "text": line}
    if text == "if attached base would be dealt 5 or more damage, prevent that damage. if you do, defeat this upgrade and draw a card":
        return {"trigger": "constant", "flag": "base_damage_shield", "text": line}
    price = compile_price_rule(text)
    if price is not None:
        return {**price, "text": line}
    if text == "enemy units lose ambush and support":
        return {"trigger": "constant", "suppress_keywords": ["ambush", "support"], "text": line}
    if text == "all units lose sentinel":
        return {"trigger": "constant", "suppress_keywords": ["sentinel"], "suppress_target": "all", "text": line}
    if text == "while this unit is upgraded, he loses sentinel and gains saboteur":
        return {"trigger": "continuous", "target": "self", "condition": {"upgraded": True},
                "kw": "saboteur", "suppress_keywords": ["sentinel"], "text": line}
    if text == "opponents can't take control of this unit":
        return {"trigger": "constant", "flag": "cannot_take_control", "text": line}
    if text == "you assign all indirect damage you deal to opponents":
        return {"trigger": "constant", "flag": "assign_indirect", "text": line}
    if text == "you assign all indirect damage dealt by this unit":
        return {"trigger": "constant", "flag": "assign_unit_indirect", "text": line}
    if text == "indirect damage you deal to opponents is increased by 1":
        return {"trigger": "constant", "flag": "increase_indirect", "text": line}
    if text == "while attacking, this unit deals combat damage before the defender":
        return {"trigger": "constant", "flag": "first_strike", "text": line}
    if text == "while attacking, you may have the defending unit deal combat damage before this unit":
        return {"trigger": "constant", "flag": "may_defender_strike_first", "text": line}
    if text == "while attacking, if no other units have attacked this phase, this unit deals combat damage before the defending unit":
        return {"trigger": "constant", "flag": "first_strike", "no_other_attacks": True, "text": line}
    if text == "while attacking an exhausted unit that didn't enter play this phase, this unit deals combat damage before the defender":
        return {"trigger": "constant", "flag": "first_strike", "exhausted_older_defender": True, "text": line}
    if cross_arena := re.fullmatch(r"this unit (?:can|may) attack (ground|space) units|this unit (?:can|may) attack units in (?:the (ground|space)|either) arena", text):
        arena = cross_arena[1] or cross_arena[2]
        return {"trigger": "constant", "flag": "attack_other_arena", "arenas": [arena] if arena else ["ground", "space"], "text": line}
    if text == "if attached unit is luke skywalker, he gains sentinel":
        return {"trigger": "attached_kw", "host_name": "luke skywalker", "kw": "sentinel", "text": line}
    if combat := compile_combat_bonus(text):
        return {**combat, "text": line}
    condition = {}
    conditional = re.fullmatch(r"(?:while|if) (.+?),\s*(.+)", text) or \
        re.fullmatch(r"while (this unit is undamaged) (it gains .+)", text)
    if conditional:
        clause, text = conditional.groups()
        condition = compile_condition(clause)
        if condition is None:
            states = {"this unit is damaged": {"damaged": True}, "this unit is undamaged": {"undamaged": True},
                      "this unit is ready": {"ready": True}, "this unit is exhausted": {"exhausted": True}}
            condition = states.get(clause)
        if condition is None:
            resources = re.fullmatch(r"you control (\d+) or more resources", clause)
            if resources is None:
                return None
            condition = {"resources_min": int(resources[1])}
    elif match := re.fullmatch(r"coordinate\s*-\s*(.+)", text):
        condition, text = {"units_min": 3}, match[1]
        if combat := compile_combat_bonus(text):
            return {**combat, "condition": condition, "text": line}
    if text == "this unit can't attack" and not condition:
        return {"trigger": "constant", "flag": "cannot_attack", "text": line}
    if text == "this unit can't attack unless it's damaged":
        return {"trigger": "constant", "flag": "cannot_attack", "condition": {"undamaged": True}, "text": line}
    if text == "this unit can't attack bases" and not condition:
        return {"trigger": "constant", "flag": "no_base_attack", "text": line}
    result = {"trigger": "continuous", "target": "self", "condition": condition, "text": line}
    target = re.fullmatch(r"(?:each )?((?:other )?(?:friendly|enemy) .*?units?(?: (?:that costs \d+ or more|named .+?|"
                          r"with sentinel|with no abilities|with \d+ or more different keywords))?) (gets? .+|gains? .+|enters? play ready)", text)
    if target:
        qualifier, text = target.groups()
        name = re.fullmatch(r"(friendly units?) named (zuckuss|4-lom)", qualifier)
        description = (name[1] if name else qualifier).replace("units", "unit")
        # The selector handles multiple qualifiers (e.g. another friendly ground unit with Sentinel).
        t = parse_target(("another " if description.startswith("other ") else "a ") + description.removeprefix("other "))
        if t is None:
            return None
        if name:
            t["name"] = name[2]
        result.update(target=t["side"], selector=t)
    elif text.startswith("each leader unit you control "):
        result.update(target="friendly", trait="leader")
        text = text.removeprefix("each leader unit you control ")
    else:
        text = re.sub(r"^(this unit|he|she|it) ", "", text)
    if text in ("enters play ready", "enter play ready"):
        if result["target"] == "self" and not condition:
            return {"trigger": "constant", "flag": "enters_ready", "text": line}
        if (selector := result.get("selector", {})).get("side") != "enemy":
            result["enter_ready"] = 1
            return result
    if text == "can't be attacked" and condition:
        result["cannot_be_attacked"] = 1
        return result
    if text == "each token unit you create enters play ready":
        result.update(target="friendly", selector={"kind": "unit", "side": "friendly", "token": True}, enter_ready=1)
        return result
    # Record what the rule counts separately from what receives the bonus.
    scale = re.fullmatch(r"(.+) for each (.+)", text)
    if scale:
        text, description = scale.groups()
        if description in ("damage on it", "damage on him", "damage on her"):
            result["scale_by"] = "target_damage"
        elif description in ("resource you control", "card in your hand", "upgrade on him", "upgrade on it",
                             "exhausted resource you control", "captured card it's guarding", "upgrade on other friendly units"):
            result["scale_by"] = {"resource you control": "resources", "card in your hand": "hand",
                                  "exhausted resource you control": "exhausted_resources", "captured card it's guarding": "captives",
                                  "upgrade on other friendly units": "upgrades_on_other_units"}.get(description, "target_upgrades")
        elif discard := re.fullmatch(r"(trooper unit|law card) in your discard pile", description):
            result["scale_by"] = "discard"
            word, kind = discard[1].split()
            result["scale_filter"] = {"trait": word, "kind": kind}
        elif description == "other friendly swarming vulture droid":
            result["scale_target"] = {"side": "friendly", "other": True, "name": "swarming vulture droid"}
        elif re.fullmatch(r"(?:other )?(?:(?:exhausted|damaged) )?(?:(?:friendly|enemy) )?(?:[\w -]+ )?unit(?: with \d+ power)?", description):
            selector = parse_target("a " + description)
            if selector is None:
                return None
            result["scale_target"] = selector
        else:
            return None
    elif divisor := re.fullmatch(r"(.+) for every (\d+) resources you control", text):
        text = divisor[1]
        result.update(scale_by="resources", scale_divisor=int(divisor[2]))
    elif divisor := re.fullmatch(r"(.+) for every (\d+) damage on your base", text):
        text = divisor[1]
        result.update(scale_by="base_damage", scale_divisor=int(divisor[2]))
    mixed = re.fullmatch(r"gets? ([+-]\d+)/([+-]\d+)(?: and (gains? .+))?", text)
    if mixed:
        result.update(p=int(mixed[1]), h=int(mixed[2]))
        if mixed[3] is None:
            return result
        text = mixed[3]
    keywords_pattern = r"ambush|sentinel|grit|saboteur|overwhelm|hidden|shielded|raid|restore"
    if condition.get("units_min") and re.fullmatch(rf"(?:{keywords_pattern})(?: \d+)?", text):
        text = "gains " + text
    if text.startswith(("gain ", "gains ")):
        keywords = re.split(r",\s*(?:and\s+)?|\s+and\s+", text.split(" ", 1)[1])
        entries = [re.fullmatch(rf"({keywords_pattern})(?: (\d+))?", part)
                   for part in keywords]
        if all(entries):
            if len(entries) == 1:
                result.update(kw=entries[0][1], v=int(entries[0][2] or 1))
            else:
                result["keywords"] = {entry[1]: int(entry[2] or 1) for entry in entries}
            return result
    return None


def compile_combat_bonus(text: str) -> dict | None:
    """Continuous modifiers to combatants, active only for the current attack."""
    rules = [
        (r"while this unit is defending, (?:it|he|she) gets? (.+)", "defender", "defender", {}),
        (r"this unit gets? (.+) while defending", "defender", "defender", {}),
        (r"while this unit is defending, the attacker gets? (.+)", "defender", "attacker", {}),
        (r"while this unit is attacking, the defending unit gets? (.+)", "attacker", "defender", {"kind": "unit"}),
        (r"while this unit is attacking, the defender gets? (.+)", "attacker", "defender", {"kind": "unit"}),
        (r"while this unit is attacking a ground unit, the defender gets? (.+)", "attacker", "defender", {"arena": "ground"}),
        (r"while attacking a space unit, this unit gets? (.+)", "attacker", "attacker", {"arena": "space"}),
        (r"this unit gets? (.+) while attacking a damaged unit", "attacker", "attacker", {"damaged": True}),
        (r"while attacking a damaged unit, this unit gets? (.+)", "attacker", "attacker", {"damaged": True}),
        (r"while attacking a unit with a bounty, this unit gets? (.+)", "attacker", "attacker", {"keyword": "bounty"}),
    ]
    for pattern, source, target, selector in rules:
        if match := re.fullmatch(pattern, text):
            stats = re.fullmatch(r"([+-]\d+)/([+-]\d+)(?: and gains (overwhelm))?", match[1])
            if stats is None:
                continue
            result = dict(trigger="continuous", target=target, combat_source=source, defender=selector,
                          p=int(stats[1]), h=int(stats[2]))
            if stats[3]:
                result["kw"] = stats[3]
            return result
    if text == "while a friendly unit is attacking a damaged unit, the attacker gains overwhelm":
        return dict(trigger="continuous", target="attacker", combat_source="friendly_attacker",
                    defender={"damaged": True}, kw="overwhelm")
    if m := re.fullmatch(r"while (a|another) friendly unit is attacking, the defend(?:er|ing unit) gets? ([+-]\d+)/([+-]\d+)", text):
        return dict(trigger="continuous", target="defender", combat_source="friendly_attacker", other_combatant=m[1] == "another",
                    p=int(m[2]), h=int(m[3]))
    if m := re.fullmatch(r"while (a|another) friendly unit is defending, it gets? ([+-]\d+)/([+-]\d+)", text):
        return dict(trigger="continuous", target="defender", combat_source="friendly_defender", other_combatant=m[1] == "another",
                    p=int(m[2]), h=int(m[3]))
    if m := re.fullmatch(r"while a friendly unit is attacking using ambush, the defender gets ([+-]\d+)/([+-]\d+)", text):
        return dict(trigger="continuous", target="defender", combat_source="friendly_attacker", ambush=True, p=int(m[1]), h=int(m[2]))
    if m := re.fullmatch(r"while attacking using ambush, this unit gets ([+-]\d+)/([+-]\d+)", text):
        return dict(trigger="continuous", target="attacker", combat_source="attacker", ambush=True, p=int(m[1]), h=int(m[2]))
    if text == "each exhausted enemy unit gets -2/-0 while defending":
        return dict(trigger="continuous", target="defender", combat_source="any",
                    selector={"side": "enemy", "exhausted": True}, p=-2)
    if text == "enemy ground units get -1/-0 while attacking":
        return dict(trigger="continuous", target="attacker", combat_source="any", selector={"side": "enemy", "arena": "ground"}, p=-1)
    if text == "each friendly unit that costs 3 or less gets +1/+0 and gains overwhelm while attacking an enemy unit":
        return dict(trigger="continuous", target="attacker", combat_source="friendly_attacker", selector={"max_cost": 3},
                    defender={"kind": "unit"}, p=1, kw="overwhelm")
    return None


def compile_play_filter(description: str) -> dict | None:
    match = re.fullmatch(r"(?:(non-heroism, non-villainy|[a-z]+(?: [a-z]+)?) )?(card|unit|event|upgrade)", description)
    if not match:
        return None
    qualifier, kind = match.groups()
    result = {"kind": kind}
    if qualifier == "non-heroism, non-villainy":
        result["exclude_aspects"] = ["heroism", "villainy"]
    elif qualifier in {"heroism", "villainy", "vigilance", "command", "aggression", "cunning"}:
        result["aspect"] = qualifier
    elif qualifier:
        result["trait"] = qualifier
    return result


def compile_price_rule(text: str) -> dict | None:
    text = text.replace("\u2011", "-")
    if text.removesuffix(". sentinel") == "this unit costs 1 less to play for each unit controlled by the opponent who controls the most units":
        return {"trigger": "own_discount", "n": 1, "targets": parse_target("each enemy unit")}
    if text == "while playing this upgrade on general grievous, it costs 2 less to play":
        return {"trigger": "host_price", "filter": {"name": "general grievous"}, "n": 2}
    if text == "while playing this upgrade on a mandalorian unit, ignore its aspect penalty":
        return {"trigger": "host_ignore_aspects", "filter": {"trait": "mandalorian"}}
    if text == "ignore the aspect penalty on each lightsaber upgrade you play on this unit":
        return {"trigger": "ignore_host_upgrade_aspects", "trait": "lightsaber"}
    if text == "while you control a kashyyyk base, the first, second, and third units you play each round cost 1 less, 2 less, and 3 less, respectively":
        return {"trigger": "play_discount", "n": 1, "progressive": 3, "condition": {"base_trait": "kashyyyk"},
                "filter": {"kind": "unit"}}
    if text == "if you dealt indirect damage this phase, this unit costs 1 less to play":
        return {"trigger": "own_discount", "n": 1, "condition": {"indirect_damage_this_phase": True}}
    if text == "if you've defeated an enemy unit this phase, this event costs 2 less to play":
        return {"trigger": "own_discount", "n": 2, "condition": {"defeated_enemy_this_phase": True}}
    if text == "this unit costs 1 less to play for each unit controlled by the opponent who controls the most units":
        return {"trigger": "own_discount", "n": 1, "targets": parse_target("each enemy unit")}
    match = re.fullmatch(r"while playing this unit, ignore (?:her|his) (heroism|villainy) aspect penalty if you control (.+)", text)
    if match:
        return {"trigger": "ignore_own_aspect", "aspect": match[1], "condition": {"controls_name": match[2]}}
    if text == "this card costs 1 less to play for each card discarded from your hand this phase":
        return {"trigger": "own_discount", "n": 1, "discarded_hand": True}
    if text == "ignore the aspect penalty on the first clone unit you play each round":
        return {"trigger": "ignore_play_aspects", "condition": {}, "filter": {"kind": "unit", "trait": "clone"}, "first": "round"}
    if text == "ignore the aspect penalties of the first non-unit card you play each phase":
        return {"trigger": "ignore_play_aspects", "condition": {}, "filter": {"kind": "non-unit"}, "first": "phase"}
    if text == "ignore the aspect penalties on non-villainy official units you play":
        return {"trigger": "ignore_play_aspects", "condition": {}, "filter": {"kind": "unit", "trait": "official", "exclude_aspects": ["villainy"]}}
    if text == "the first unit you play each round that has a \"when defeated\" ability costs 1 less":
        return {"trigger": "play_discount", "n": 1, "first": "round", "filter": {"kind": "unit", "when_defeated": True}}
    ignore = re.fullmatch(r"(?:while (.+?), )?ignore the aspect penalt(?:y|ies) on (.+) you play", text)
    if ignore:
        condition = compile_condition(ignore[1]) if ignore[1] else {}
        selector = compile_play_filter(ignore[2].removesuffix("s"))
        if condition is not None and selector is not None:
            return {"trigger": "ignore_play_aspects", "condition": condition, "filter": selector}
    match = re.fullmatch(r"this (?:unit|event|upgrade|card) costs (\d+) less to play for each (.+)", text)
    if match:
        amount, phrase = match.groups()
        if phrase == "other card you played this phase":
            return {"trigger": "own_discount", "n": int(amount), "played": True}
        target = parse_target("each " + phrase)
        if target and target["kind"] == "unit":
            return {"trigger": "own_discount", "n": int(amount), "targets": target}
    match = re.fullmatch(r"this (?:unit|event|upgrade|card) costs (\d+) less to play for every (\d+) damage on your base", text)
    if match:
        return {"trigger": "own_discount", "n": int(match[1]), "base_damage_divisor": int(match[2])}
    match = re.fullmatch(r"(?:if|while) (.+), this (?:unit|event|upgrade|card) costs (?:c=)?(\d+) less to play", text)
    if match:
        clause, amount = match.groups()
        condition = compile_condition(clause)
        resources = re.fullmatch(r"you control (\d+) or more resources", clause)
        opponent_units = re.fullmatch(r"an opponent controls (\d+) or more (ground|space) units", clause)
        if resources:
            condition = {"resource_count": int(resources[1])}
        elif opponent_units:
            condition = {"control": {"kind": "unit", "side": "enemy", "arena": opponent_units[2]},
                         "min": int(opponent_units[1])}
        if condition is not None:
            return {"trigger": "own_discount", "n": int(amount), "condition": condition}
    match = re.fullmatch(r"each (.+?) you play costs (\d+) less", text)
    if match:
        selector = compile_play_filter(match[1])
        if selector is not None:
            return {"trigger": "play_discount", "filter": selector, "n": int(match[2])}
    match = re.fullmatch(r"the first (.+?) you play each (round|phase) costs (\d+) less", text)
    if match:
        selector = compile_play_filter(match[1])
        if selector is not None:
            return {"trigger": "play_discount", "filter": selector, "n": int(match[3]), "first": match[2]}
    return None


def parse_keywords(card: dict, text: str) -> list:
    out, seen = [], set()
    text = norm_text(text or "")
    # The source DB's Keywords index also lists keywords mentioned in conditional
    # abilities and attached-unit text. It is a search index, not a list of
    # unconditional abilities. Only standalone printed keyword lines grant one.
    listed = []
    for raw in text.split("\n"):
        printed = strip_reminders(raw).strip().rstrip(".").lower()
        if re.fullmatch(r"smuggle\s*\[c=\d+(?: [a-z]+)*, deal \d+ damage to a friendly unit\]", printed):
            listed.append("smuggle")
            continue
        parts = re.split(r",\s*(?:and\s+)?|\s+and\s+", printed)
        matches = [re.fullmatch(r"([a-z]+)(?:\s+\d+)?(?:\s*\[[^\]]+\])?", part.strip()) for part in parts]
        if all(match and match[1] in NATIVE_KEYWORDS for match in matches):
            listed.extend(match[1] for match in matches)
    # The DB sometimes omits keywords from its list; bare keyword lines in the text count too.
    for line in text.split("\n"):
        m = re.match(r"^\s*([A-Za-z]+)(?:\s+\d+)?\s*(?:\(|$|\[|-)", strip_reminders(line) + "\n" if False else line)
        if m and m.group(1).lower() in ("bounty", "coordinate") and m.group(1).lower() not in listed:
            listed.append(m.group(1).lower())
    for kw in listed:
        k = kw.lower()
        if k in ("keyword", "keywords") or k in seen:
            continue
        seen.add(k)
        entry = {"k": k}
        if k in VALUE_KEYWORDS:
            m = re.search(rf"\b{k}\s+(\d+)", text, re.I)
            entry["v"] = int(m.group(1)) if m else 1
        if k in ("smuggle", "piloting"):
            m = re.search(rf"\b{k}\s*\[\s*C=(\d+)([^\]]*)\]", text, re.I)
            if m:
                entry["v"] = int(m.group(1))
                icons, _, additional_cost = m.group(2).partition(",")
                entry["aspects"] = [a.lower() for a in icons.split()]
                if k == "smuggle" and (hit := re.fullmatch(r"deal (\d+) damage to a friendly unit", additional_cost.strip(), re.I)):
                    entry["extra_damage"] = int(hit[1])
        out.append(entry)
    return out


SABER_HINTS = [("vader", "red"), ("sidious", "red"), ("palpatine", "red"), ("maul", "red"), ("dooku", "red"),
               ("kylo", "red"), ("ventress", "red"), ("inquisitor", "red"), ("windu", "purple"),
               ("yoda", "green"), ("qui-gon", "green"), ("ahsoka", "white"), ("rey", "yellow"),
               ("luke", "green"), ("obi-wan", "blue"), ("ben kenobi", "blue"), ("anakin", "blue")]


def saber_color(card: dict) -> str | None:
    traits = [t.lower() for t in card.get("Traits") or []]
    if "force" not in traits and "jedi" not in traits and "sith" not in traits:
        return None
    name = card["Name"].lower()
    for key, col in SABER_HINTS:
        if key in name:
            return col
    return "red" if "Villainy" in (card.get("Aspects") or []) or "sith" in traits else "blue"


PILOT_LEADER_STATS = {
    "001": (3, 4), "003": (5, 5), "006": (5, 5), "008": (3, 4), "009": (4, 4),
    "011": (3, 3), "012": (4, 5), "013": (2, 1), "015": (3, 5), "017": (3, 4), "018": (2, 3),
}


def compile_pilot_leader(card, number, back, front, abilities, missing):
    def ab(trigger, effects, text=back, **extra):
        return dict(trigger=trigger, effects=effects, text=text, **extra)

    def target(**extra):
        return dict(s="choose", kind="unit", **extra)

    def damage(n, **extra):
        return dict(op="damage", n=n, t=target(**extra))

    def give(kw):
        return dict(trigger="attached_kw", kw=kw)

    def on_attack(effects, **extra):
        return ab("on_attack", effects, granted=True, **extra)

    def deploy(effects):
        return ab("when_deployed_upgrade", effects)

    def front_action(effects, resources=0):
        return ab("action", effects, front, cost={"resources": resources, "exhaust": True})

    blank = {"op": "blank_abilities", "t": target(side="friendly", opt=True, count=999)}
    power, hp = PILOT_LEADER_STATS[number]
    upgrade = {
        "001": [give("grit"), on_attack([damage(1, side="friendly", opt=True),
                                         dict(damage(1, side="enemy", arena_of_it=True), if_did=True)])],
        "003": [give("sentinel"), deploy([dict(op="shield", t=target(different_arena=True, opt=True))])],
        "006": [deploy([dict(op="token", name="tie_fighter", n=2)])],
        "008": [on_attack([dict(op="discount_next", n=1, filter=dict(kind="card", trait="pilot"))])],
        "009": [deploy([dict(op="split_unit_damage", n=4)])],
        "011": [on_attack([dict(op="buff", p=1, t=target(other=True, same_arena=True, opt=True))])],
        "012": [dict(trigger="constant", flag="enemy_defeat_immune"),
                on_attack([damage(3, opt=True)], host_trait="fighter")],
        "013": [ab("action", [{"op": "_reattach_pilot"}], cost={"resources": 1}, limit=1, limit_period="round")],
        "015": [give("saboteur"), dict(trigger="continuous", target="self", p=1, host_trait="transport", granted=True)],
        "017": [deploy([dict(op="ready_resource", amount="odd_permanent")])],
        "018": [on_attack([blank])],
    }[number]
    card["pilot"] = dict(power=power, hp=hp, aspects=card["aspects"], abilities=upgrade,
                         makes_leader=number != "013", text=back)
    if number == "013":
        card["pilot"]["flip_cost"] = 1
        missing = []
    if number == "001":
        abilities = [front_action([damage(1, side="friendly"),
                                   dict(damage(1, side="enemy", arena_of_it=True), if_did=True)])]
    if number == "003":
        abilities = [front_action([dict(op="play_from_hand", kind="card"),
                                   {"op": "shield", "t": target(), "if": {"both_arenas": True}, "if_did": True}], 1)]
        missing = []
    if number == "006":
        abilities[0]["effects"][0]["if"]["attacked_non_token"] = True
    if number == "008":
        abilities = [front_action([dict(op="play_from_hand", kind="upgrade", pilot_only=True, discount=1)])]
        missing = []
    if number == "009":
        abilities = [ab("noncombat_damage", [
            dict(op="exhaust", t={"s": "self"}, optional=True),
            dict(op="indirect_damage", n=1, player="choose", if_did=True)], front)]
        missing = []
    if number == "011":
        abilities = [front_action([
            dict(op="play_from_hand", kind="unit", traits_any=["vehicle"]),
            dict(op="buff", p=1, dur="phase", t=target(not_it=True), if_did=True)])]
        missing = []
    if number == "015":
        selector = target(side="friendly", arena="space", ready=True, can_attack=True,
                          attack_modifiers=[{"kw": "saboteur", "v": 1, "dur": "attack"}])
        abilities = [front_action([dict(op="attack_with", t=selector, pre=[{"op": "buff", "p": 1}])], 1)]
        missing = []
    if number == "017":
        abilities[0]["effects"][-1]["different_odd_power"] = True
        missing = []
    if number == "018":
        abilities = [front_action([dict(op="blank_abilities", t=target(side="friendly")), dict(op="extra_action")])]
        missing = []
    unit_text = re.split(r"\n(?:Attached unit|This upgrade|When deployed as an upgrade)", back, maxsplit=1)[0]
    if unit_text.startswith(("Attached unit", "This upgrade", "Action")):
        unit_text = ""
    leader_unit = card["leader_unit"]
    leader_unit["text"] = unit_text
    leader_unit["keywords"] = parse_keywords({}, unit_text)
    leader_unit["abilities"] = [ab("on_attack", [blank])] if number == "018" else []
    return abilities, missing


def compile_special_base(card, abilities, missing):
    cid = card["id"]
    setup = {"JTL_021": {"opening_hand_delta": -1}, "JTL_024": {"deck_size_delta": 10},
             "JTL_025": {"deck_size_delta": -5}, "JTL_028": {"opening_hand_delta": 3, "no_mulligan": True}}
    if cid in setup:
        card.update(setup[cid])
        if cid != "JTL_028":
            return [], []
        return [dict(trigger="action_start", effects=[dict(op="_bottom_opening_hand", n=3)], text=card["text"])], []
    if cid == "LOF_025":
        return [dict(trigger="friendly_combat_damage_to_base", effects=[dict(op="force_token")], text=card["text"])], []
    target = {"s": "choose", "kind": "unit"}
    table = {
        "LAW_019": ({"other": "defeat a friendly token"}, [{"op": "choose_one", "options": [
            {"label": "Give an Experience token", "effects": [{"op": "experience", "t": target}]},
            {"label": "Give a Shield token", "effects": [{"op": "shield", "t": target}]},
            {"label": "Create a Credit token", "effects": [{"op": "token", "name": "credit"}]},
        ]}]),
        "LAW_029": ({"resources": 1}, [{"op": "_recycle_resource"}]),
        "LAW_023": ({"other": "discard a unit from your hand"}, [{"op": "_search_named", "name": "The Sarlacc of Carkoon"}]),
        "LAW_026": ({}, [{"op": "_mill_recover_top", "n": 3}]),
        "TS26_010": ({}, [{"op": "play_from_hand", "kind": "unit", "discount_by_leaders": True}]),
        "TS26_011": ({}, [{"op": "_per_leader", "effects": [{"op": "damage", "n": 2, "t": {**target, "opt": True}}]}]),
        "TS26_009": ({}, [{"op": "_per_leader", "effects": [{"op": "experience", "t": target}]}]),
        "TS26_012": ({}, [{"op": "_sundari"}]),
    }
    if cid not in table:
        return abilities, missing
    cost, effects = table[cid]
    return [dict(trigger="action", epic=True, cost=cost, effects=effects, text=card["text"])], []


def normalise(c: dict) -> dict:
    cid = card_id(c["Set"], c["Number"])
    typ = TYPE_MAP.get(c["Type"], c["Type"].lower())
    text = c.get("FrontText") or ""
    if cid == "TWI_098":
        text = text.replace("units. Sentinel", "units.\nSentinel")
    out = {
        "id": cid, "set": c["Set"], "number": c["Number"], "name": c["Name"].replace("C-3P0", "C-3PO"),
        "subtitle": c.get("Subtitle") or "", "type": typ,
        "arena": (c.get("Arenas") or [None])[0].lower() if c.get("Arenas") else None,
        "cost": to_int(c.get("Cost"), 0), "power": to_int(c.get("Power"), 0), "hp": to_int(c.get("HP"), 0),
        "aspects": [a.lower() for a in c.get("Aspects") or []],
        "traits": [t.lower() for t in c.get("Traits") or [] if t],
        "unique": bool(c.get("Unique")), "rarity": c.get("Rarity", ""),
        "text": norm_text(text), "art": art_name(cid),
    }
    if cid == "SOR_215":
        # The source dump calls this an Event and omits its printed +1/+1.
        typ = out["type"] = "upgrade"
        out.update(power=1, hp=1)
    out["keywords"] = parse_keywords(c, text)
    pilot_entry = next((k for k in out["keywords"] if k["k"] == "piloting" and "v" in k), None)
    stats = PILOT_STATS.get(cid.removeprefix("JTL_")) if cid.startswith("JTL_") else None
    if pilot_entry is not None and stats is not None and typ == "unit":
        abilities, unparsed, status = compile_pilot(out, pilot_entry, stats)
    else:
        rules_text = norm_text(text)
        if typ == "event":
            rules_text = re.sub(r"(?<=[.!])\n\s*(?=then\b|if you do\b)", " ", rules_text, flags=re.I)
        abilities, unparsed, status = compile_text(rules_text, out["keywords"], base=typ == "base")
    if typ == "leader":
        out["epic_cost"] = out["cost"]
        out["leader_unit"] = {"arena": out["arena"] or "ground", "power": out["power"], "hp": out["hp"],
                              "text": norm_text(c.get("BackText") or "")}
        back_rules = split_joined_keyword_lines(c.get("BackText") or "")
        back_kw = parse_keywords({"Keywords": c.get("Keywords")}, back_rules)
        out["leader_unit"]["keywords"] = [k for k in back_kw if re.search(rf"\b{k['k']}\b", c.get("BackText") or "", re.I)]
        out["keywords"] = [k for k in out["keywords"] if re.search(rf"\b{k['k']}\b", text, re.I)]
        number = cid.removeprefix("JTL_")
        if number in PILOT_LEADER_STATS and cid.startswith("JTL_"):
            abilities, unparsed = compile_pilot_leader(out, number, out["leader_unit"]["text"], norm_text(text), abilities, unparsed)
            b_ab, b_un, b_status = out["leader_unit"]["abilities"], [], "full"
            status = "partial" if unparsed else "full"
        else:
            b_ab, b_un, b_status = compile_text(back_rules, out["leader_unit"]["keywords"])
        out["leader_unit"]["abilities"] = b_ab
        if any(ability.get("flag") == "starts_front_faceup" for ability in abilities) and out["leader_unit"]["hp"] == 0:
            out["leader_faces"] = [
                {"name": "Chancellor Palpatine", "aspects": ["cunning", "heroism"], "traits": ["republic", "official"]},
                {"name": "Darth Sidious", "aspects": ["cunning", "villainy"], "traits": ["force", "separatist", "sith"]},
            ]
        out["art_back"] = cid
        unparsed += b_un
        if unparsed and (abilities or b_ab or status == "partial" or b_status == "partial"):
            status = "partial"
        elif unparsed:
            status = "manual"
    if typ == "base":
        abilities, unparsed = compile_special_base(out, abilities, unparsed)
        status = "partial" if unparsed and abilities else ("manual" if unparsed else "full")
    if cid in {"SEC_074", "SEC_129", "SEC_234"}:
        first, disclosure = abilities
        follow_up = disclosure["effects"][-1]["t"]
        follow_up.pop("other", None)
        follow_up["not_it"] = True
        first["effects"].extend(disclosure["effects"])
        first["text"] = norm_text(text)
        abilities = [first]
    if cid == "SOR_106":
        friendly = parse_target("a friendly unit")
        abilities = [{"trigger": "event", "text": norm_text(text), "effects": [
            {"op": "buff", "p": 3, "h": 3, "dur": "phase", "t": friendly},
            {"op": "remember_target", "key": "first_pattern_unit", "t": {"s": "it"}, "if_did": True},
            {"op": "buff", "p": 2, "h": 2, "dur": "phase", "t": {**friendly, "not_it": True}},
            {"op": "buff", "p": 1, "h": 1, "dur": "phase",
             "t": {**friendly, "not_it": True, "exclude_remembered": "first_pattern_unit"}},
        ]}]
    if cid in {"HMW_009", "JTL_123", "SOR_217", "SHD_128", "TWI_123", "JTL_124"}:
        pick = {"s": "choose", "kind": "unit", "side": "friendly", "can_attack": True}
        if cid in {"HMW_009", "JTL_123"}:
            pick.update(allow_exhausted=True, units_only=True)
        attack = {"op": "attack_with", "t": pick}
        if cid == "HMW_009":
            abilities = [{"trigger": "action", "cost": {"resources": 2, "exhaust": True},
                          "effects": [attack], "text": out["text"]}]
            out["leader_unit"]["abilities"] = [
                {"trigger": "action", "effects": [attack], "limit": 1, "limit_period": "round",
                 "text": out["leader_unit"]["text"]}]
        else:
            effects = [attack]
            if cid == "SOR_217":
                attack.update(first_strike=True, pre=[{"op": "buff", "p": 1}])
            if cid in {"SHD_128", "TWI_123"}:
                effects.append({"op": "attack_with", "t": {**pick, "not_it": True}})
            if cid == "JTL_124":
                attack["t"] = {**pick, "arena": "space"}
                effects.append({"op": "attack_with", "t": {**pick, "arena": "ground"},
                                "if_did": True, "pre": [{"op": "buff", "p": 2}]})
            abilities = [{"trigger": "event", "effects": effects, "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "SHD_120":
        abilities = [{"trigger": "when_played", "effects": [{"op": "capture", "source_captures": True}], "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "SOR_228":
        abilities = [{"trigger": "when_played", "effects": [{"op": "reveal_hand"}], "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "ASH_005":
        abilities = [{"trigger": "friendly_attack_end", "text": out["text"], "effects": [
            {"op": "exhaust", "optional": True, "t": {"s": "self"}},
            {"op": "heal", "n": 1, "if_did": True, "t": {"s": "subject"}},
        ]}]
        out["leader_unit"]["abilities"] = [
            {"trigger": "friendly_attack_end", "text": out["leader_unit"]["text"], "effects": [
                {"op": "heal", "n": 2, "t": {"s": "choose", "kind": "unit_or_base", "side": "friendly", "attacking_unit_or_base": True}}
            ]}
        ]
        unparsed, status = [], "full"
    if cid == "HMW_004":
        rule = {"trigger": "constant", "flag": "ignore_fortify_aspects"}
        abilities.append(rule)
        out["leader_unit"]["abilities"].append(rule)
        unparsed, status = [], "full"
    if cid == "JTL_249":
        abilities = [{"trigger": "constant", "flag": flag} for flag in ("extra_pilot", "power_per_pilot")]
        unparsed, status = [], "full"
    if cid == "JTL_144":
        abilities = [{"trigger": "event", "effects": [{"op": "damage", "leave_at_one": True,
                      "t": {"s": "choose", "kind": "unit", "nonleader": True}}], "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "JTL_209":
        abilities = [{"trigger": "event", "effects": [{"op": "ready", "if": {"fewer_units_in": "space"},
                      "t": {"s": "each", "kind": "unit", "arena": "space", "side": "friendly"}}], "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "SOR_005":
        abilities = [{"trigger": "action", "cost": {"resources": 1, "exhaust": True},
                      "effects": [{"op": "shield", "t": {"s": "choose", "kind": "unit", "side": "friendly",
                                   "aspect": "heroism", "played_this_phase": True}}], "text": out["text"]}]
        unparsed, status = [], "full"
    if cid == "SEC_001":
        abilities = [{"trigger": "action", "cost": {"resources": 1, "exhaust": True}, "text": out["text"],
                      "effects": [{"op": "search", "n": 5, "count": 1, "filter": {"keyword": "plot"}}]}]
        out["leader_unit"]["abilities"] = [{"trigger": "when_deployed", "text": out["leader_unit"]["text"],
            "effects": [{"op": "discount_next", "n": 3, "plot_only": True, "filter": {"kind": "card"}}]}]
        unparsed, status = [], "full"
    if cid == "TWI_015":
        pick = {"s": "choose", "kind": "unit", "trait": "droid", "opt": True}
        out["leader_unit"]["abilities"] = [{"trigger": "on_attack", "text": out["leader_unit"]["text"],
            "effects": [{"op": "buff", "p": 1, "dur": "phase", "t": pick},
                        {"op": "gain_kw", "kw": "sentinel", "dur": "phase", "if_did": True, "t": {"s": "it"}}]}]
        unparsed, status = [], "full"
    if cid in {"ASH_078", "HMW_257", "TWI_180", "TWI_142", "HMW_061"}:
        friendly = lambda **kw: {"s": "choose", "kind": "unit", "side": "friendly", **kw}
        patch = {
            "ASH_078": dict(trigger="continuous", target="self", kw="sentinel", condition={"friendly_unit": friendly(arena="ground")}),
            "HMW_257": dict(trigger="continuous", target="self", kw="ambush", condition={"friendly_unit": friendly(other=True, max_cost=3)}),
            "TWI_180": dict(trigger="continuous", target="self", kw="raid", v=2, condition={"friendly_unit": friendly(other=True, trait="separatist")}),
            "TWI_142": dict(trigger="continuous", target="self", p=2, condition={"base_damage_min": 15}),
            "HMW_061": dict(trigger="on_attack", effects=[dict(op="draw", n=1, **{"if": {"base_upgraded": True}})]),
        }[cid]
        abilities = [{**patch, "text": out["text"]}]
        unparsed, status = [], "full"
    out["abilities"] = abilities
    upgrade_form = next((ability for ability in abilities if ability["trigger"] == "upgrade_form"), None)
    if upgrade_form:
        out["upgrade_form"] = {"power": upgrade_form["power"], "hp": upgrade_form["hp"]}
    out["unparsed"] = unparsed
    out["implemented"] = status
    sc = saber_color(c)
    if sc:
        out["saber"] = sc
    return out


def complete_pilot_rules(card, pilot, unit, unit_missing, upgrade_missing):
    cid = card["id"].removeprefix("JTL_")
    def target(**extra):
        return dict(s="choose", kind="unit", **extra)
    def ability(trigger, effects, granted=False):
        lines = upgrade_missing if trigger in {"when_played_upgrade", "host_attack_end"} or granted else unit_missing
        return dict(trigger=trigger, effects=effects, granted=granted, text=" ".join(lines))
    def attack(*effects):
        return ability("on_attack", list(effects), True)
    immune = dict(trigger="constant", flag="enemy_defeat_bounce_immune")
    pilots = dict(trigger="continuous", target="self", scale_by="other_pilots", p=1)
    on_upgrade = {
        "197": [ability("host_attack_end", [dict(op="bounce", t={"s": "self"}, optional=True)])],
        "150": [dict(trigger="continuous", target="self", h=1, host_trait="transport", granted=True)],
        "215": [ability("when_played_upgrade", [dict(op="_mill_return_odd", n=2)])],
        "189": [ability("when_played_upgrade", [dict(op="_pilot_boba_damage")])],
        "048": [attack(dict(op="_mill_defender_draw"))],
        "103": [dict(immune, granted=True)],
        "142": [attack(dict(op="_vader_pilot_damage", t=target(opt=True)))],
        "139": [attack(dict(op="indirect_damage", n=2, player="choose", underworld_bonus=True))],
        "203": [ability("when_played_upgrade", [dict(op="attack_with", t={"s": "attached"},
                                                    optional=True, falcon_first_strike=True)])],
        "109": [dict(trigger="continuous", target="self", condition={"both_arenas": True}, kw="sentinel", granted=True)],
        "094": [dict(trigger="constant", flag="defeat_into_unit")],
        "093": [dict(pilots, granted=True)],
        "066": [attack(dict(op="split_unit_damage", n=2, heal=True))],
    }
    on_unit = {
        "103": [immune],
        "093": [pilots],
        "049": [dict(trigger="constant", flag="defeat_into_pilot")],
        "100": [ability("when_played", [dict(op="token", name="x_wing"),
                                       dict(op="_unit_into_pilot", optional=True)])],
    }
    if cid in on_upgrade:
        pilot["abilities"].extend(on_upgrade[cid])
        upgrade_missing.clear()
    if cid in on_unit:
        # Some compound lines were only partially compiled; replace their trigger as a whole.
        if cid == "100":
            unit[:] = [a for a in unit if a["trigger"] != "when_played"]
            # The printed card and official card entry give Piloting cost 2.
            pilot["cost"] = 2
            for kw in card["keywords"]:
                if kw["k"] == "piloting":
                    kw["v"] = 2
            card["text"] = card["text"].replace("Piloting [C=3", "Piloting [C=2")
        unit.extend(on_unit[cid])
        unit_missing.clear()


def compile_pilot(card: dict, keyword: dict, stats: tuple[int, int]):
    pilot_block = re.search(r"(?im)^piloting\s*\[[^\]]+\][^\n]*", card["text"])
    unit_lines = card["text"][:pilot_block.start()]
    upgrade_lines = card["text"][pilot_block.end():]
    unit_keywords = parse_keywords({}, unit_lines)
    card["keywords"] = unit_keywords + [keyword]
    abilities, missing, _ = compile_text(unit_lines, unit_keywords)
    upgrade_abilities, upgrade_missing = [], []
    for raw in upgrade_lines.strip().splitlines():
        line = strip_reminders(raw).strip()
        if not line:
            continue
        attach = re.fullmatch(r"when this upgrade attaches to a unit:\s*(.+)", line, re.I)
        if attach:
            body = re.sub(r"\bthat unit\b", "attached unit", attach.group(1), flags=re.I)
            effects, complete = compile_body(body)
            if effects and complete:
                upgrade_abilities.append({"trigger": "when_attached", "effects": effects, "text": line})
                continue
        parsed, rest, _ = compile_text(line, [])
        if not rest and parsed and all(a["trigger"] != "event" for a in parsed):
            # When played as a pilot, "this arena" is the host's arena and
            # "another unit" excludes the host, not the attached card.
            for ability in parsed:
                upgrade_abilities.append(ability)
        else:
            upgrade_missing.append(line)
    pilot = {"cost": keyword["v"], "aspects": keyword.get("aspects", []),
             "power": stats[0], "hp": stats[1], "abilities": upgrade_abilities,
             "text": card["text"][pilot_block.start():].strip()}
    if card["id"] == "JTL_245":
        pilot["extra_slot"] = True
        upgrade_missing = [line for line in upgrade_missing if line not in {
            "This upgrade can be played on a friendly Vehicle unit with a Pilot on it.",
            'Attached unit gains: "You may play or deploy 1 additional Pilot on this unit."',
        }]
    complete_pilot_rules(card, pilot, abilities, missing, upgrade_missing)
    card["pilot"] = pilot
    missing += upgrade_missing
    return abilities, missing, "partial" if missing else "full"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=str(DEFAULT_SRC))
    args = ap.parse_args()
    raw = json.loads(Path(args.src).read_text(encoding="utf-8"))
    cards, seen = {}, set()
    for c in raw:
        if c.get("VariantType") != "Normal":
            continue
        n = normalise(c)
        if n["id"] in seen:
            continue
        seen.add(n["id"])
        cards[n["id"]] = n
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({"version": 1, "count": len(cards), "cards": cards}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

    # coverage report
    by_status = collections.Counter(c["implemented"] for c in cards.values())
    by_set = collections.defaultdict(collections.Counter)
    for c in cards.values():
        by_set[c["set"]][c["implemented"]] += 1
    unparsed = collections.Counter()
    for c in cards.values():
        for u in c["unparsed"]:
            unparsed[re.sub(r"\d+", "N", u.split(":")[0])[:60]] += 1
    lines = ["# Card coverage report", "",
             f"Generated by `tools/import_cards.py` from `{Path(args.src).name}`. {len(cards)} unique cards.", "",
             "| Status | Cards | Meaning |", "|---|---|---|",
             f"| full | {by_status['full']} | Every line of text is compiled to the effect DSL or is a natively implemented keyword |",
             f"| partial | {by_status['partial']} | Some lines compiled; the rest are shown to the player but not enforced |",
             f"| manual | {by_status['manual']} | Printed rules require engine or importer support |", "",
             "## By set", "", "| Set | full | partial | manual |", "|---|---|---|---|"]
    for s in sorted(by_set):
        b = by_set[s]
        lines.append(f"| {s} | {b['full']} | {b['partial']} | {b['manual']} |")
    lines += ["", "## Most common uncompiled ability openers", "", "| Opener | Count |", "|---|---|"]
    for k, v in unparsed.most_common(40):
        lines.append(f"| {k.replace('|', '/')} | {v} |")
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {len(cards)} cards -> {OUT}")
    print(dict(by_status))
    return 0


if __name__ == "__main__":
    sys.exit(main())
