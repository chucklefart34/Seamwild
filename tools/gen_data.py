"""Generates Seamwild .tres content files. Run: python3 gen_data.py <project_root>"""
import os, sys
ROOT = sys.argv[1]
K = dict(DAMAGE=0, STITCH=1, HEAL=2, DRAW=3, GAIN_SPARK=4, SET_TERRAIN=5, BUFF_ATTACK=6, BUFF_HEALTH=7)
T = dict(CHOSEN=0, HERO=1, FOE=2, ALL_ENEMY=3, ALL_ALLY=4, LANE_ENEMY=5, LANE_ALLY=6, SELF=7)
C = dict(NONE=0, TERRAIN=1, FOLLOWUP=2, ENEMY_EMPTY=3, ALLY_EMPTY=4)
TER = dict(BARE=0, MEADOW=1, BOG=2, CINDER=3, FROST=4)
CT = dict(CREATURE=0, SPELL=1, STRUCTURE=2, TERRAIN=3)
R = dict(STARTER=0, COMMON=1, UNCOMMON=2, RARE=3, MINION=4)
TR = dict(NONE=0, EMPTY_ALLY=1, ENEMY_LANE=2, ALLY_OR_HERO=3, ALLY_UNIT=4, ENEMY_UNIT=5, ANY_LANE=6)
IK = dict(STRIKE=0, SUMMON=1, STITCH_SELF=2, SHIFT=3, RALLY=4)
LR = dict(RANDOM=0, FIXED=1, STRONGEST=2, EMPTY_PLAYER=3, EMPTY_ENEMY=4)

def q(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

def eff(kind, amount=0, target='CHOSEN', terrain='BARE', cond='NONE', cond_terrain='BARE'):
    return dict(kind=K[kind], amount=amount, target=T[target], terrain=TER[terrain],
                condition=C[cond], condition_terrain=TER[cond_terrain])

def card(folder, id, name, ctype, rarity, cost, target, text, flavor='', atk=0, hp=0, aff='BARE',
         effects=(), collectible=True):
    lines = []
    subs = []
    for i, e in enumerate(effects):
        sid = f"Effect_{i+1}"
        body = [f'[sub_resource type="Resource" id="{sid}"]', 'script = ExtResource("2_effect")']
        body += [f"{k} = {v}" for k, v in e.items()]
        subs.append("\n".join(body))
    head = f'[gd_resource type="Resource" script_class="CardData" load_steps={2 + len(effects) + (1 if effects else 0)} format=3]\n\n'
    head += '[ext_resource type="Script" path="res://scripts/data/card_data.gd" id="1_card"]\n'
    if effects:
        head += '[ext_resource type="Script" path="res://scripts/data/effect_data.gd" id="2_effect"]\n'
    body = ['[resource]', 'script = ExtResource("1_card")', f'id = &"{id}"', f'display_name = {q(name)}',
            f'card_type = {CT[ctype]}', f'rarity = {R[rarity]}', f'cost = {cost}', f'target = {TR[target]}',
            f'rules_text = {q(text)}', f'flavor = {q(flavor)}', f'collectible = {"true" if collectible else "false"}',
            f'attack = {atk}', f'health = {hp}', f'affinity = {TER[aff]}',
            'effects = [' + ", ".join(f'SubResource("Effect_{i+1}")' for i in range(len(effects))) + ']']
    out = head + "\n" + ("\n\n".join(subs) + "\n\n" if subs else "") + "\n".join(body) + "\n"
    d = os.path.join(ROOT, "data/cards", folder); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, id + ".tres"), "w").write(out)

# ---------------- player cards
W = "wren"; N = "neutral"
card(N, "snip", "Snip", "SPELL", "STARTER", 1, "ENEMY_LANE",
     "Deal 6 to the enemy in a lane (or the Foe if the lane is empty).", "A loose thread, cut clean.",
     effects=[eff("DAMAGE", 6)], collectible=False)
card(N, "patch_up", "Patch Up", "SPELL", "STARTER", 1, "ALLY_OR_HERO",
     "Give 5 Stitch to yourself or one of your creatures.", "Needle, thread, hope.",
     effects=[eff("STITCH", 5)], collectible=False)
card(W, "mossling", "Mossling", "CREATURE", "STARTER", 1, "EMPTY_ALLY",
     "Meadow-born.", "A small, damp optimist.", atk=2, hp=4, aff="MEADOW", collectible=False)
card(W, "seed_scatter", "Seed Scatter", "TERRAIN", "STARTER", 1, "ANY_LANE",
     "Turn a lane into Meadow. Draw 1.", "Anything can grow here if you ask nicely.",
     effects=[eff("SET_TERRAIN", terrain="MEADOW"), eff("DRAW", 1)], collectible=False)
card(W, "thornback_hog", "Thornback Hog", "CREATURE", "COMMON", 2, "EMPTY_ALLY",
     "Summon: if this lane is Meadow, gain 3 Stitch.", "All prickle, no patience.", atk=3, hp=6, aff="MEADOW",
     effects=[eff("STITCH", 3, "SELF", cond="TERRAIN", cond_terrain="MEADOW")])
card(N, "cinder_newt", "Cinder Newt", "CREATURE", "COMMON", 1, "EMPTY_ALLY",
     "Cinder-born. Fragile, fierce.", "It eats sparks. It is always hungry.", atk=3, hp=2, aff="CINDER")
card(N, "marsh_toad", "Marsh Toad", "CREATURE", "COMMON", 2, "EMPTY_ALLY",
     "Summon: give yourself 4 Stitch.", "Sits. Waits. Judges.", atk=2, hp=8, aff="BOG",
     effects=[eff("STITCH", 4, "HERO")])
card(N, "hailburst", "Hailburst", "SPELL", "COMMON", 1, "ENEMY_LANE",
     "Deal 4. If the lane is Frost, deal 4 more.", "",
     effects=[eff("DAMAGE", 4), eff("DAMAGE", 4, cond="TERRAIN", cond_terrain="FROST")])
card(N, "follow_through", "Follow Through", "SPELL", "COMMON", 0, "ENEMY_LANE",
     "Deal 3. Follow-up (last card was a creature): deal 3 more.", "",
     effects=[eff("DAMAGE", 3), eff("DAMAGE", 3, cond="FOLLOWUP")])
card(W, "sprout_surge", "Sprout Surge", "SPELL", "COMMON", 1, "ALLY_UNIT",
     "Give one of your creatures +2 Attack and heal it 3.", "",
     effects=[eff("BUFF_ATTACK", 2), eff("HEAL", 3)])
card(N, "frost_hem", "Frost Hem", "TERRAIN", "COMMON", 1, "ANY_LANE",
     "Turn a lane into Frost. Your creature there gains 3 Stitch.", "",
     effects=[eff("SET_TERRAIN", terrain="FROST"), eff("STITCH", 3, "LANE_ALLY")])
card(N, "bog_down", "Bog Down", "TERRAIN", "COMMON", 0, "ANY_LANE",
     "Turn a lane into Bog.", "Everything slows. Everything sinks a little.",
     effects=[eff("SET_TERRAIN", terrain="BOG")])
card(N, "kindling", "Kindling", "TERRAIN", "COMMON", 1, "ANY_LANE",
     "Turn a lane into Cinder. Deal 3 to the enemy there (or the Foe).", "",
     effects=[eff("SET_TERRAIN", terrain="CINDER"), eff("DAMAGE", 3, "LANE_ENEMY")])
card(N, "dewdrop_sprite", "Dewdrop Sprite", "CREATURE", "COMMON", 1, "EMPTY_ALLY",
     "Frost-born. Summon: draw 1.", "", atk=1, hp=3, aff="FROST", effects=[eff("DRAW", 1)])
card(N, "second_wind", "Second Wind", "SPELL", "COMMON", 1, "NONE",
     "Draw 2 cards.", "", effects=[eff("DRAW", 2)])
card(W, "hedge_guardian", "Hedge Guardian", "CREATURE", "UNCOMMON", 3, "EMPTY_ALLY",
     "Summon: all your creatures gain 2 Stitch.", "The hedge remembers who planted it.",
     atk=4, hp=10, aff="MEADOW", effects=[eff("STITCH", 2, "ALL_ALLY")])
card(N, "wildfire", "Wildfire", "SPELL", "UNCOMMON", 2, "NONE",
     "Deal 5 to every enemy creature.", "", effects=[eff("DAMAGE", 5, "ALL_ENEMY")])

# ---------------- minions
M = "minions"
card(M, "thimble_gnat", "Thimble Gnat", "CREATURE", "MINION", 0, "EMPTY_ALLY", "", atk=2, hp=3, collectible=False)
card(M, "briar_sprout", "Briar Sprout", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Meadow-born.", atk=1, hp=5, aff="MEADOW", collectible=False)
card(M, "puddle_squire", "Puddle Squire", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Bog-born.", atk=3, hp=5, aff="BOG", collectible=False)
card(M, "ember_moth", "Ember Moth", "CREATURE", "MINION", 0, "EMPTY_ALLY", "Cinder-born.", atk=3, hp=3, aff="CINDER", collectible=False)

# ---------------- enemies
def intent(kind, amount=0, rule='RANDOM', fixed=0, summon=None, terrain='BARE'):
    return dict(kind=IK[kind], amount=amount, lane_rule=LR[rule], fixed_lane=fixed, summon=summon, terrain=TER[terrain])

def enemy(id, name, title, hp, color, terrain, intents, minions=(), lanes=(), gold=(12, 20), tier=0):
    minion_ids = sorted({m for m in minions} | {i["summon"] for i in intents if i["summon"]})
    ext = ['[ext_resource type="Script" path="res://scripts/data/enemy_data.gd" id="1_enemy"]',
           '[ext_resource type="Script" path="res://scripts/data/intent_data.gd" id="2_intent"]']
    ext_id = {}
    for n, mid in enumerate(minion_ids):
        ext_id[mid] = f"{n+3}_{mid}"
        ext.append(f'[ext_resource type="Resource" path="res://data/cards/minions/{mid}.tres" id="{ext_id[mid]}"]')
    subs = []
    for i, it in enumerate(intents):
        b = [f'[sub_resource type="Resource" id="Intent_{i+1}"]', 'script = ExtResource("2_intent")',
             f'kind = {it["kind"]}', f'amount = {it["amount"]}', f'lane_rule = {it["lane_rule"]}',
             f'fixed_lane = {it["fixed_lane"]}', f'terrain = {it["terrain"]}']
        if it["summon"]:
            b.append(f'summon = ExtResource("{ext_id[it["summon"]]}")')
        subs.append("\n".join(b))
    steps = 1 + len(ext) + len(subs)
    body = ['[resource]', 'script = ExtResource("1_enemy")', f'id = &"{id}"', f'display_name = {q(name)}',
            f'title = {q(title)}', f'tier = {tier}', f'max_hp = {hp}', f'accent_color = Color({color})',
            'intents = [' + ", ".join(f'SubResource("Intent_{i+1}")' for i in range(len(intents))) + ']',
            'starting_terrain = PackedInt32Array(' + ", ".join(str(TER[t]) for t in terrain) + ')',
            'starting_minions = [' + ", ".join(f'ExtResource("{ext_id[m]}")' for m in minions) + ']',
            'starting_minion_lanes = PackedInt32Array(' + ", ".join(str(l) for l in lanes) + ')',
            f'gold_min = {gold[0]}', f'gold_max = {gold[1]}']
    out = f'[gd_resource type="Resource" script_class="EnemyData" load_steps={steps} format=3]\n\n' + \
        "\n".join(ext) + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n".join(body) + "\n"
    d = os.path.join(ROOT, "data/enemies"); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, id + ".tres"), "w").write(out)

enemy("briar_imp", "Briar Imp", "Hedge Vandal", 36, "0.62, 0.78, 0.35, 1", ["MEADOW", "BARE", "BARE"],
      [intent("SUMMON", rule="EMPTY_ENEMY", summon="thimble_gnat"), intent("STRIKE", 6, "EMPTY_PLAYER"),
       intent("STITCH_SELF", 6), intent("STRIKE", 9, "STRONGEST")],
      minions=["briar_sprout"], lanes=[0])
enemy("moth_courier", "Moth Courier", "Bearer of Lost Letters", 32, "0.85, 0.75, 0.55, 1", ["BARE", "FROST", "BARE"],
      [intent("STRIKE", 5, "RANDOM"), intent("SHIFT", rule="STRONGEST", terrain="CINDER"),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="ember_moth"), intent("STRIKE", 10, "EMPTY_PLAYER")])
enemy("puddle_knight", "Puddle Knight", "Sworn to the Drowned Hem", 44, "0.45, 0.55, 0.85, 1", ["BOG", "BARE", "BOG"],
      [intent("STITCH_SELF", 8), intent("STRIKE", 7, "STRONGEST"), intent("RALLY", 1),
       intent("SUMMON", rule="EMPTY_ENEMY", summon="puddle_squire")],
      minions=["puddle_squire"], lanes=[1], gold=(15, 24))
print("ok")
