"""Generates Seamwild content .tres files (cards + upgraded versions, minions, enemies, relics).

Run from the project root:  python tools/gen_data.py .
Every card also gets an upgraded "<id>+" version (rules in upgrade_of()).
Text placeholders: {e0},{e1}.. = effect amounts, {s0}.. = structure-effect amounts.
If you start editing these files in the Godot inspector instead, stop running this script.
"""
import copy, os, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
K = dict(DAMAGE=0, STITCH=1, HEAL=2, DRAW=3, GAIN_SPARK=4, SET_TERRAIN=5, BUFF_ATTACK=6, BUFF_HEALTH=7,
         CREATE_CARD=8, PLACE_STRUCTURE=9, GAIN_INK=10, SPEND_INK=11)
T = dict(CHOSEN=0, HERO=1, FOE=2, ALL_ENEMY=3, ALL_ALLY=4, LANE_ENEMY=5, LANE_ALLY=6, SELF=7)
C = dict(NONE=0, TERRAIN=1, FOLLOWUP=2, ENEMY_EMPTY=3, ALLY_EMPTY=4, NO_ALLIES=5, INK=6, LUMEN=7)
TER = dict(BARE=0, MEADOW=1, BOG=2, CINDER=3, FROST=4)
CT = dict(CREATURE=0, SPELL=1, STRUCTURE=2, TERRAIN=3)
R = dict(STARTER=0, COMMON=1, UNCOMMON=2, RARE=3, MINION=4)
TR = dict(NONE=0, EMPTY_ALLY=1, ENEMY_LANE=2, ALLY_OR_HERO=3, ALLY_UNIT=4, ENEMY_UNIT=5, ANY_LANE=6)
IK = dict(STRIKE=0, SUMMON=1, STITCH_SELF=2, SHIFT=3, RALLY=4)
LR = dict(RANDOM=0, FIXED=1, STRONGEST=2, EMPTY_PLAYER=3, EMPTY_ENEMY=4)
RT = dict(NONE=0, COMBAT_START=1, TURN_START=2, FIRST_SUMMON=3, ON_SUMMON=4, ON_CARD_PLAYED=5)
RR = dict(STARTER=0, COMMON=1, UNCOMMON=2, RARE=3)

CARD_PATHS = {}  # id -> res path (filled as cards are defined)


def q(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def eff(kind, amount=0, target='CHOSEN', terrain='BARE', cond='NONE', cond_terrain='BARE', card=None, lane=-1, value=0):
    return dict(kind=K[kind], amount=amount, target=T[target], terrain=TER[terrain],
                condition=C[cond], condition_terrain=TER[cond_terrain], card=card, lane_override=lane,
                condition_value=value)


class Writer:
    """Builds one .tres with ext/sub resources."""
    def __init__(self, script_class, script_path):
        self.script_class = script_class
        self.ext = [("Script", script_path, "1_main")]
        self.subs = []

    def ext_id(self, type_, path):
        for t, p, i in self.ext:
            if p == path:
                return i
        i = f"{len(self.ext) + 1}_{os.path.basename(path).split('.')[0].replace('+', '_plus')}"
        self.ext.append((type_, path, i))
        return i

    def effect_sub(self, prefix, e):
        script = self.ext_id("Script", "res://scripts/data/effect_data.gd")
        sid = f"{prefix}_{len(self.subs) + 1}"
        body = [f'[sub_resource type="Resource" id="{sid}"]', f'script = ExtResource("{script}")']
        for k in ("kind", "amount", "target", "terrain", "condition", "condition_terrain", "lane_override", "condition_value"):
            body.append(f"{k} = {e[k]}")
        if e.get("card"):
            body.append(f'card = ExtResource("{self.ext_id("Resource", CARD_PATHS[e["card"]])}")')
        self.subs.append("\n".join(body))
        return f'SubResource("{sid}")'

    def write(self, path, props):
        steps = len(self.ext) + len(self.subs) + 1
        out = [f'[gd_resource type="Resource" script_class="{self.script_class}" load_steps={steps} format=3]', ""]
        out += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in self.ext]
        out.append("")
        for s in self.subs:
            out += [s, ""]
        out += ["[resource]", 'script = ExtResource("1_main")'] + props
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w").write("\n".join(out) + "\n")


# ------------------------------------------------------------------ cards

ALL_CARDS = []


def card(folder, id, name, ctype, rarity, cost, target, text, flavor="", atk=0, hp=0, aff="BARE",
         effects=(), structure=(), collectible=True, upgrade=None, upgradable=True):
    d = dict(folder=folder, id=id, name=name, ctype=ctype, rarity=rarity, cost=cost, target=target, text=text,
             flavor=flavor, atk=atk, hp=hp, aff=aff, effects=list(effects), structure=list(structure),
             collectible=collectible, upgrade=upgrade or {}, upgradable=upgradable and rarity != "MINION")
    CARD_PATHS[id] = f"res://data/cards/{folder}/{id.replace('+', '_plus')}.tres"
    if d["upgradable"]:
        CARD_PATHS[id + "+"] = f"res://data/cards/{folder}/{id}_plus.tres"
    ALL_CARDS.append(d)
    return d


def bump(e):
    e = copy.deepcopy(e)
    k = e["kind"]
    if k in (K["DAMAGE"], K["STITCH"], K["HEAL"]):
        e["amount"] += 3 if e["amount"] >= 4 else 2
    elif k in (K["DRAW"], K["BUFF_ATTACK"], K["BUFF_HEALTH"]):
        e["amount"] += 1
    return e


def upgrade_of(d):
    u = copy.deepcopy(d)
    u["id"] = d["id"] + "+"
    u["name"] = d["name"] + "+"
    u["collectible"] = False
    u["upgradable"] = False
    ov = d["upgrade"]
    if d["ctype"] == "CREATURE":
        u["atk"] += ov.get("atk", 1)
        u["hp"] += ov.get("hp", 2)
    if not ov.get("keep_amounts"):
        u["effects"] = [bump(e) for e in d["effects"]]
        u["structure"] = [bump(e) for e in d["structure"]]
    u["effects"] += ov.get("extra_effects", [])
    if "cost" in ov:
        u["cost"] = ov["cost"]
    if "text" in ov:
        u["text"] = ov["text"]
    return u


def render_text(d):
    vals = {f"e{i}": e["amount"] for i, e in enumerate(d["effects"])}
    vals.update({f"s{i}": e["amount"] for i, e in enumerate(d["structure"])})
    vals.update(atk=d["atk"], hp=d["hp"])
    return d["text"].format(**vals)


def write_card(d):
    w = Writer("CardData", "res://scripts/data/card_data.gd")
    effects = [w.effect_sub("Effect", e) for e in d["effects"]]
    structure = [w.effect_sub("Structure", e) for e in d["structure"]]
    props = [f'id = &"{d["id"]}"', f'display_name = {q(d["name"])}', f'card_type = {CT[d["ctype"]]}',
             f'rarity = {R[d["rarity"]]}', f'cost = {d["cost"]}', f'target = {TR[d["target"]]}',
             f'rules_text = {q(render_text(d))}', f'flavor = {q(d["flavor"])}',
             f'collectible = {"true" if d["collectible"] else "false"}',
             f'character_pool = &"{d["folder"] if d["folder"] in ("wren", "mott", "hesper") else ""}"',
             f'attack = {d["atk"]}', f'health = {d["hp"]}', f'affinity = {TER[d["aff"]]}',
             'structure_effects = [' + ", ".join(structure) + ']',
             f'upgraded_id = &"{d["id"] + "+" if d["upgradable"] else ""}"',
             'effects = [' + ", ".join(effects) + ']']
    w.write(os.path.join(ROOT, CARD_PATHS[d["id"]].replace("res://", "")), props)


W, N, H, MO, MI = "wren", "neutral", "hesper", "mott", "minions"

# Shared starters
card(N, "snip", "Snip", "SPELL", "STARTER", 1, "ENEMY_LANE",
     "Deal {e0} to the enemy in a lane (or the Foe if the lane is empty).", "A loose thread, cut clean.",
     effects=[eff("DAMAGE", 6)], collectible=False)
card(N, "patch_up", "Patch Up", "SPELL", "STARTER", 1, "ALLY_OR_HERO",
     "Give {e0} Stitch to yourself or one of your creatures.", "Needle, thread, hope.",
     effects=[eff("STITCH", 5)], collectible=False)
# Wren
card(W, "mossling", "Mossling", "CREATURE", "STARTER", 1, "EMPTY_ALLY",
     "Meadow-born.", "A small, damp optimist.", atk=2, hp=4, aff="MEADOW", collectible=False)
card(W, "seed_scatter", "Seed Scatter", "TERRAIN", "STARTER", 1, "ANY_LANE",
     "Turn a lane into Meadow. Draw {e1}.", "Anything can grow here if you ask nicely.",
     effects=[eff("SET_TERRAIN", terrain="MEADOW"), eff("DRAW", 1)], collectible=False)
card(W, "thornback_hog", "Thornback Hog", "CREATURE", "COMMON", 2, "EMPTY_ALLY",
     "Summon: if this lane is Meadow, gain {e0} Stitch.", "All prickle, no patience.", atk=3, hp=6, aff="MEADOW",
     effects=[eff("STITCH", 3, "SELF", cond="TERRAIN", cond_terrain="MEADOW")])
card(W, "sprout_surge", "Sprout Surge", "SPELL", "COMMON", 1, "ALLY_UNIT",
     "Give one of your creatures +{e0} Attack and heal it {e1}.", "",
     effects=[eff("BUFF_ATTACK", 2), eff("HEAL", 3)])
card(W, "hedge_guardian", "Hedge Guardian", "CREATURE", "UNCOMMON", 3, "EMPTY_ALLY",
     "Summon: all your creatures gain {e0} Stitch.", "The hedge remembers who planted it.",
     atk=4, hp=10, aff="MEADOW", effects=[eff("STITCH", 2, "ALL_ALLY")])
card(W, "seed_pouch", "Seed Pouch", "SPELL", "COMMON", 1, "NONE",
     "Add {e0} Mosslings to your hand.", "Shake gently. Something will answer.",
     effects=[eff("CREATE_CARD", 2, card="mossling")], upgrade=dict(cost=0, keep_amounts=True))
card(W, "sunwell", "Sunwell", "STRUCTURE", "UNCOMMON", 2, "ANY_LANE",
     "Start of turn: heal your creature here {s0}. If this lane is Meadow, gain {s1} Spark.", "",
     structure=[eff("HEAL", 2, "LANE_ALLY"), eff("GAIN_SPARK", 1, cond="TERRAIN", cond_terrain="MEADOW")])
# Neutral
card(N, "cinder_newt", "Cinder Newt", "CREATURE", "COMMON", 1, "EMPTY_ALLY",
     "Cinder-born. Fragile, fierce.", "It eats sparks. It is always hungry.", atk=3, hp=2, aff="CINDER")
card(N, "marsh_toad", "Marsh Toad", "CREATURE", "COMMON", 2, "EMPTY_ALLY",
     "Summon: give yourself {e0} Stitch.", "Sits. Waits. Judges.", atk=2, hp=8, aff="BOG",
     effects=[eff("STITCH", 4, "HERO")])
card(N, "hailburst", "Hailburst", "SPELL", "COMMON", 1, "ENEMY_LANE",
     "Deal {e0}. If the lane is Frost, deal {e1} more.", "",
     effects=[eff("DAMAGE", 4), eff("DAMAGE", 4, cond="TERRAIN", cond_terrain="FROST")])
card(N, "follow_through", "Follow Through", "SPELL", "COMMON", 0, "ENEMY_LANE",
     "Deal {e0}. Follow-up (last card was a creature): deal {e1} more.", "",
     effects=[eff("DAMAGE", 3), eff("DAMAGE", 3, cond="FOLLOWUP")])
card(N, "frost_hem", "Frost Hem", "TERRAIN", "COMMON", 1, "ANY_LANE",
     "Turn a lane into Frost. Your creature there gains {e1} Stitch.", "",
     effects=[eff("SET_TERRAIN", terrain="FROST"), eff("STITCH", 3, "LANE_ALLY")])
card(N, "bog_down", "Bog Down", "TERRAIN", "COMMON", 0, "ANY_LANE",
     "Turn a lane into Bog.", "Everything slows. Everything sinks a little.",
     effects=[eff("SET_TERRAIN", terrain="BOG")],
     upgrade=dict(extra_effects=[eff("DRAW", 1)], text="Turn a lane into Bog. Draw 1."))
card(N, "kindling", "Kindling", "TERRAIN", "COMMON", 1, "ANY_LANE",
     "Turn a lane into Cinder. Deal {e1} to the enemy there (or the Foe).", "",
     effects=[eff("SET_TERRAIN", terrain="CINDER"), eff("DAMAGE", 3, "LANE_ENEMY")])
card(N, "dewdrop_sprite", "Dewdrop Sprite", "CREATURE", "COMMON", 1, "EMPTY_ALLY",
     "Frost-born. Summon: draw {e0}.", "", atk=1, hp=3, aff="FROST", effects=[eff("DRAW", 1)])
card(N, "second_wind", "Second Wind", "SPELL", "COMMON", 1, "NONE",
     "Draw {e0} cards.", "", effects=[eff("DRAW", 2)])
card(N, "wildfire", "Wildfire", "SPELL", "UNCOMMON", 2, "NONE",
     "Deal {e0} to every enemy creature.", "", effects=[eff("DAMAGE", 5, "ALL_ENEMY")])
card(N, "bramble_fence", "Bramble Fence", "STRUCTURE", "COMMON", 1, "ANY_LANE",
     "Start of turn: deal {s0} to the enemy in this lane (or the Foe).", "",
     structure=[eff("DAMAGE", 2, "LANE_ENEMY")])
card(N, "scarecrow", "Scarecrow", "STRUCTURE", "COMMON", 1, "ANY_LANE",
     "Start of turn: if this lane has no creature of yours, gain {s0} Stitch.", "Nobody home. Nobody hurt.",
     structure=[eff("STITCH", 4, "HERO", cond="ALLY_EMPTY")])
# Hesper / Mott starters (characters unlock later; cards exist so their decks are valid)
card(H, "lantern_post", "Lantern Post", "STRUCTURE", "STARTER", 1, "ANY_LANE",
     "Start of turn: your creature in this lane gains {s0} Stitch.", "",
     structure=[eff("STITCH", 2, "LANE_ALLY")], collectible=False)
card(H, "chalk_line", "Chalk Line", "TERRAIN", "STARTER", 1, "ANY_LANE",
     "Turn a lane Bare. Gain {e1} Stitch.", "",
     effects=[eff("SET_TERRAIN", terrain="BARE"), eff("STITCH", 4, "HERO")], collectible=False)
card(MO, "ink_flick", "Ink Flick", "SPELL", "STARTER", 0, "ENEMY_LANE",
     "Deal {e0} to the enemy in a lane (or the Foe).", "", effects=[eff("DAMAGE", 3)], collectible=False)
card(MO, "quick_margin", "Quick Margin", "SPELL", "STARTER", 1, "NONE",
     "Draw {e0}. Gain {e1} Spark.", "", effects=[eff("DRAW", 1), eff("GAIN_SPARK", 1)], collectible=False)

# Mott: Ink (each spell adds 1 Ink, max 5). Flourish = spend Ink for a bonus.
card(MO, "quill_storm", "Quill Storm", "SPELL", "COMMON", 2, "ENEMY_LANE",
     "Deal {e0}. Flourish 3: deal {e1} more.", "",
     effects=[eff("DAMAGE", 6), eff("DAMAGE", 8, cond="INK", value=3), eff("SPEND_INK", 3, cond="INK", value=3)])
card(MO, "inkblot_ward", "Inkblot Ward", "SPELL", "COMMON", 1, "ALLY_OR_HERO",
     "Give {e0} Stitch. Flourish 2: draw {e1}.", "",
     effects=[eff("STITCH", 5), eff("DRAW", 2, cond="INK", value=2), eff("SPEND_INK", 2, cond="INK", value=2)])
card(MO, "margin_note", "Margin Note", "SPELL", "COMMON", 0, "NONE",
     "Draw {e0}. Gain {e1} Ink.", "Scribbled sideways, in a hurry.",
     effects=[eff("DRAW", 1), eff("GAIN_INK", 1)], upgrade=dict(text="Draw 2. Gain 1 Ink."))
card(MO, "rewrite", "Rewrite", "SPELL", "UNCOMMON", 1, "NONE",
     "Flourish 4: deal {e0} to every enemy creature and gain {e1} Spark.", "",
     effects=[eff("DAMAGE", 7, "ALL_ENEMY", cond="INK", value=4), eff("GAIN_SPARK", 2, cond="INK", value=4),
              eff("SPEND_INK", 4, cond="INK", value=4)])
# Hesper: Kindle (structures gain 1 Lumen each turn).
card(H, "beacon_tower", "Beacon Tower", "STRUCTURE", "COMMON", 2, "ANY_LANE",
     "Start of turn: your creature here gains {s0} Stitch. At 3+ Lumen, also deal {s1} to the enemy here.", "",
     structure=[eff("STITCH", 2, "LANE_ALLY"), eff("DAMAGE", 5, "LANE_ENEMY", cond="LUMEN", value=3)])
card(H, "ember_lamp", "Ember Lamp", "STRUCTURE", "COMMON", 1, "ANY_LANE",
     "Start of turn: deal {s0} to the enemy here (or the Foe). At 5+ Lumen, deal {s1} more.", "",
     structure=[eff("DAMAGE", 2, "LANE_ENEMY"), eff("DAMAGE", 6, "LANE_ENEMY", cond="LUMEN", value=5)])
card(H, "lamplight_vigil", "Lamplight Vigil", "STRUCTURE", "UNCOMMON", 2, "ANY_LANE",
     "Start of turn: gain {s0} Stitch. At 3+ Lumen, gain {s1} Spark.", "",
     structure=[eff("STITCH", 3, "HERO"), eff("GAIN_SPARK", 1, cond="LUMEN", value=3)])
card(H, "wick_trimmer", "Wick Trimmer", "CREATURE", "COMMON", 1, "EMPTY_ALLY",
     "Summon: place a Lantern Post in this lane.", "", atk=1, hp=5,
     effects=[eff("PLACE_STRUCTURE", card="lantern_post")])

# Minions (not upgradable)
card(MI, "thimble_gnat", "Thimble Gnat", "CREATURE", "MINION", 0, "EMPTY_ALLY", "", atk=3, hp=5, collectible=False)
card(MI, "briar_sprout", "Briar Sprout", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Meadow-born.", atk=2, hp=7,
     aff="MEADOW", collectible=False)
card(MI, "puddle_squire", "Puddle Squire", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Bog-born.", atk=4, hp=7,
     aff="BOG", collectible=False)
card(MI, "gloam_moth", "Gloam Moth", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Frost-born.", atk=4, hp=8,
     aff="FROST", collectible=False)
card(MI, "ember_moth", "Ember Moth", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Cinder-born.", atk=4, hp=5,
     aff="CINDER", collectible=False)

for d in list(ALL_CARDS):
    write_card(d)
    if d["upgradable"]:
        write_card(upgrade_of(d))


# ------------------------------------------------------------------ enemies

def intent(kind, amount=0, rule='RANDOM', fixed=0, summon=None, terrain='BARE'):
    return dict(kind=IK[kind], amount=amount, lane_rule=LR[rule], fixed_lane=fixed, summon=summon, terrain=TER[terrain])


def enemy(id, name, title, hp, color, terrain, intents, minions=(), lanes=(), gold=(12, 20), tier=0):
    w = Writer("EnemyData", "res://scripts/data/enemy_data.gd")
    intent_script = w.ext_id("Script", "res://scripts/data/intent_data.gd")
    subs = []
    for i, it in enumerate(intents):
        sid = f"Intent_{i + 1}"
        b = [f'[sub_resource type="Resource" id="{sid}"]', f'script = ExtResource("{intent_script}")',
             f'kind = {it["kind"]}', f'amount = {it["amount"]}', f'lane_rule = {it["lane_rule"]}',
             f'fixed_lane = {it["fixed_lane"]}', f'terrain = {it["terrain"]}']
        if it["summon"]:
            b.append(f'summon = ExtResource("{w.ext_id("Resource", CARD_PATHS[it["summon"]])}")')
        w.subs.append("\n".join(b))
        subs.append(f'SubResource("{sid}")')
    minion_refs = [f'ExtResource("{w.ext_id("Resource", CARD_PATHS[m])}")' for m in minions]
    props = [f'id = &"{id}"', f'display_name = {q(name)}', f'title = {q(title)}', f'tier = {tier}',
             f'max_hp = {hp}', f'accent_color = Color({color})', 'intents = [' + ", ".join(subs) + ']',
             'starting_terrain = PackedInt32Array(' + ", ".join(str(TER[t]) for t in terrain) + ')',
             'starting_minions = [' + ", ".join(minion_refs) + ']',
             'starting_minion_lanes = PackedInt32Array(' + ", ".join(str(l) for l in lanes) + ')',
             f'gold_min = {gold[0]}', f'gold_max = {gold[1]}']
    w.write(os.path.join(ROOT, "data/enemies", id + ".tres"), props)


enemy("briar_imp", "Briar Imp", "Hedge Vandal", 60, "0.62, 0.78, 0.35, 1", ["MEADOW", "BARE", "BARE"],
      [intent("SUMMON", rule="EMPTY_ENEMY", summon="thimble_gnat"), intent("STRIKE", 9, "EMPTY_PLAYER"),
       intent("STITCH_SELF", 8), intent("STRIKE", 13, "STRONGEST")],
      minions=["briar_sprout"], lanes=[0])
enemy("moth_courier", "Moth Courier", "Bearer of Lost Letters", 54, "0.85, 0.75, 0.55, 1", ["BARE", "FROST", "BARE"],
      [intent("STRIKE", 8, "RANDOM"), intent("SHIFT", rule="STRONGEST", terrain="CINDER"),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="ember_moth"), intent("STRIKE", 14, "EMPTY_PLAYER")])
enemy("puddle_knight", "Puddle Knight", "Sworn to the Drowned Hem", 70, "0.45, 0.55, 0.85, 1", ["BOG", "BARE", "BOG"],
      [intent("STITCH_SELF", 10), intent("STRIKE", 11, "STRONGEST"), intent("RALLY", 2),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="puddle_squire")],
      minions=["puddle_squire"], lanes=[1], gold=(15, 24))


# Elites (tier 1)
enemy("pincushion_ogre", "Pincushion Ogre", "Bristling Brute", 96, "0.85, 0.42, 0.4, 1", ["BARE", "BOG", "BARE"],
      [intent("STRIKE", 12, "STRONGEST"), intent("SUMMON", rule="EMPTY_ENEMY", summon="thimble_gnat"),
       intent("STITCH_SELF", 12), intent("STRIKE", 16, "EMPTY_PLAYER"), intent("RALLY", 2)],
      minions=["thimble_gnat", "thimble_gnat"], lanes=[0, 2], gold=(30, 40), tier=1)
enemy("knotted_hag", "Knotted Hag", "Keeper of Tangles", 86, "0.6, 0.35, 0.65, 1", ["CINDER", "BARE", "CINDER"],
      [intent("SHIFT", rule="STRONGEST", terrain="CINDER"), intent("STRIKE", 10, "RANDOM"),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="ember_moth"), intent("STRIKE", 15, "STRONGEST")],
      minions=["ember_moth"], lanes=[1], gold=(30, 40), tier=1)
# Boss (tier 2)
enemy("grandmother_gloam", "Grandmother Gloam", "The Unraveler", 170, "0.55, 0.6, 0.85, 1", ["FROST", "BARE", "FROST"],
      [intent("SUMMON", rule="EMPTY_ENEMY", summon="gloam_moth"), intent("STRIKE", 14, "STRONGEST"),
       intent("SHIFT", rule="STRONGEST", terrain="FROST"), intent("STITCH_SELF", 16),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="gloam_moth"), intent("STRIKE", 20, "EMPTY_PLAYER"),
       intent("RALLY", 2)], gold=(90, 110), tier=2)


# ------------------------------------------------------------------ events

def option(label, result, **kw):
    d = dict(label=label, result_text=result)
    d.update(kw)
    return d


def event(id, title, body, options):
    w = Writer("EventData", "res://scripts/data/event_data.gd")
    opt_script = w.ext_id("Script", "res://scripts/data/event_option_data.gd")
    refs = []
    for i, o in enumerate(options):
        sid = f"Option_{i + 1}"
        b = [f'[sub_resource type="Resource" id="{sid}"]', f'script = ExtResource("{opt_script}")']
        for k, v in o.items():
            if isinstance(v, bool):
                b.append(f"{k} = {'true' if v else 'false'}")
            elif isinstance(v, int):
                b.append(f"{k} = {v}")
            elif k in ("add_card_id", "relic_id"):
                b.append(f'{k} = &"{v}"')
            else:
                b.append(f"{k} = {q(v)}")
        w.subs.append("\n".join(b))
        refs.append(f'SubResource("{sid}")')
    props = [f'id = &"{id}"', f'title = {q(title)}', f'body = {q(body)}', 'options = [' + ", ".join(refs) + ']']
    w.write(os.path.join(ROOT, "data/events", id + ".tres"), props)


event("button_well", "The Button Well",
      "A stone well, filled to the brim with buttons of every size. Something at the bottom glints. Something else bites.",
      [option("Reach in deep (lose 6 HP, gain 60 Buttons)", "Your fingers come back nipped and full.", hp_delta=-6, gold_delta=60),
       option("Toss a coin in (pay 20 Buttons, upgrade 2 random cards)", "The well hums. Your deck feels sharper.",
              min_gold=20, gold_delta=-20, upgrade_random_count=2),
       option("Leave it be", "Some wells are better left wishing.")])
event("teapot_tortoise", "The Teapot Tortoise",
      "An elderly tortoise with a teapot for a shell is complaining, loudly, about a spoon that wronged him in 1847.",
      [option("Listen to the whole story (heal 25%)", "It takes an hour. Somehow you feel rested.", heal_percent=25),
       option("Help him hunt the spoon (lose 10 HP, gain a relic)", "The spoon fought dirty. The tortoise gives you a gift.",
              hp_delta=-10, random_relic=True),
       option("Back away slowly", "He's still talking as you leave.")])
event("loose_thread", "A Loose Thread",
      "A glowing thread pokes out of the ground. Pull it, and something unravels. Tie it, and something holds.",
      [option("Pull it (remove a card from your deck)", "Something you didn't need comes undone.", remove_card=True),
       option("Tie it off (+5 max HP)", "The knot holds. So do you.", max_hp_delta=5)])
event("moth_librarian", "The Moth Librarian",
      "Between dusty stacks, a moth in spectacles squints at you. \"Overdue,\" she says. You've never been here before.",
      [option("Borrow a book (add a random card)", "The pages are warm, as if someone was just reading them.", add_random_card=True),
       option("Pay the late fees (pay 35 Buttons, gain a relic)", "She stamps your hand. Something rare slides across the desk.",
              min_gold=35, gold_delta=-35, random_relic=True),
       option("Leave quietly", "Shhh.")])
event("scarecrow_choir", "The Scarecrow Choir",
      "Six scarecrows sing in perfect harmony to an empty field. They pause, expectantly, when you arrive.",
      [option("Sing along (add a Scarecrow to your deck)", "One of them follows you home.", add_card_id="scarecrow"),
       option("Heckle (gain 30 Buttons, lose 4 HP)", "They pelt you with straw and loose change.", gold_delta=30, hp_delta=-4)])
event("mending_circle", "The Mending Circle",
      "Old menders sit around a lantern, patching the edge of the world. They make room for you.",
      [option("Rest with them (heal 15 HP)", "The lantern's warmth sinks into your bones.", hp_delta=15),
       option("Teach them a new stitch (upgrade a random card)", "They teach you one back.", upgrade_random_count=1)])


# ------------------------------------------------------------------ relics

def relic(id, name, desc, rarity, trigger="NONE", effects=(), type_filter=-1, every_n=1,
          spark=0, hand=0, hp=0, color="0.95, 0.76, 0.31, 1"):
    w = Writer("RelicData", "res://scripts/data/relic_data.gd")
    refs = [w.effect_sub("Effect", e) for e in effects]
    props = [f'id = &"{id}"', f'display_name = {q(name)}', f'description = {q(desc)}', f'rarity = {RR[rarity]}',
             f'trigger = {RT[trigger]}', 'effects = [' + ", ".join(refs) + ']',
             f'card_type_filter = {type_filter}', f'every_n = {every_n}', f'bonus_max_spark = {spark}',
             f'bonus_hand_size = {hand}', f'bonus_max_hp = {hp}', f'accent_color = Color({color})']
    w.write(os.path.join(ROOT, "data/relics", id + ".tres"), props)


relic("acorn_locket", "Acorn Locket", "Your first creature each combat gains 3 Stitch and +1/+1.", "STARTER",
      "FIRST_SUMMON", [eff("STITCH", 3, "LANE_ALLY"), eff("BUFF_ATTACK", 1, "LANE_ALLY"),
                       eff("BUFF_HEALTH", 1, "LANE_ALLY")], color="0.44, 0.68, 0.36, 1")
relic("leaky_quill", "Leaky Quill", "Every 3rd spell you play in a combat refunds 1 Spark.", "STARTER",
      "ON_CARD_PLAYED", [eff("GAIN_SPARK", 1)], type_filter=CT["SPELL"], every_n=3, color="0.54, 0.44, 0.7, 1")
relic("everlamp", "Everlamp", "Each combat begins with a Lantern Post in the middle lane.", "STARTER",
      "COMBAT_START", [eff("PLACE_STRUCTURE", card="lantern_post", lane=1)], color="0.94, 0.54, 0.24, 1")
relic("thimble_of_plenty", "Thimble of Plenty", "Max HP +8.", "COMMON", hp=8)
relic("tinderbox", "Tinderbox", "Start of combat: deal 4 to every enemy creature.", "COMMON",
      "COMBAT_START", [eff("DAMAGE", 4, "ALL_ENEMY")])
relic("bramble_charm", "Bramble Charm", "Whenever you summon a creature, it gains 2 Stitch.", "COMMON",
      "ON_SUMMON", [eff("STITCH", 2, "LANE_ALLY")])
relic("lonely_lantern", "Lonely Lantern", "Start of your turn: if you control no creatures, gain 5 Stitch.",
      "COMMON", "TURN_START", [eff("STITCH", 5, "HERO", cond="NO_ALLIES")])
relic("pocket_sundial", "Pocket Sundial", "Draw 1 extra card each turn.", "UNCOMMON", hand=1)
relic("crimson_spool", "Crimson Spool", "Gain 1 extra Spark each turn.", "RARE", spark=1)
print(f"ok: {len(ALL_CARDS)} base cards")
