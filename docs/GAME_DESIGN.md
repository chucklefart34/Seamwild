# SEAMWILD — Game Design Document (v0.1)

> *The world is a quilt. Someone is pulling the thread.*

## 1. Title & Premise

**Seamwild** is a whimsical roguelike deck-builder with a battlefield built on lanes. The world, the Patchwork Vale, is a giant quilt. Long ago the Weaver stitched it together and fell asleep, and the moon in the sky is the button that holds it all in place. Now something called **the Unraveling** is pulling at the seams. Patches are fraying, creatures are getting loose from their stitching, and the threads lead up toward **the Spindle**, where the Weaver sleeps.

You play a **Wanderer**, one of the odd folk who can still *call* things through the seams. Every run is one climb up the thread: across stitched patches of meadow, bog, cinder and frost, through fights, trades and very strange encounters, to face whatever is doing the unraveling.

Tone: storybook warmth with a mean streak. A teapot tortoise who wants revenge on a spoon. A moth-witch who collects lost names. Funny first, then sad when you don't expect it.

## 2. World & Lore

| Act | Patch | Mood | Signature terrain |
|---|---|---|---|
| 1 | **Hemlock Hem**: meadows, hedgerows, buttercup villages | cozy, curious | Meadow |
| 2 | **The Drowned Hem**: bog-quilted marshes, sunken chapels | eerie, melancholy | Bog / Frost |
| 3 | **Cinderloft**: attic-like highlands of embers and dust | dangerous, grand | Cinder |
| Finale | **The Spindle**: the needle-tower above the moon-button | mythic | All, shifting |

Lore threads to discover across runs (told through events, card flavor and boss dialogue):
- The Weaver isn't asleep. They're *hiding* inside the quilt as one of the creatures you can call.
- The Unraveler (Grandmother Gloam) is unpicking the quilt to rescue someone who was stitched into it by mistake.
- Every Wanderer is a "loose thread", someone who doesn't belong to any patch. That's why they can call creatures through the seams.

Currency: **Buttons** (spent at the Peddler's Wagon).

## 3. Core Gameplay Loop

```
Main Menu → Choose Wanderer → Quilt Map (choose path)
   → Node: Skirmish / Snag (elite) / Hearth (rest) / Trunk (treasure) /
           Peddler (shop) / Curio (event) / Tailor (upgrade-transform) / Loose Thread (hidden)
   → Rewards (cards, Buttons, relics) → back to Map → … → Act Boss
   → Next Act … → Victory or Defeat → Meta rewards (Spool XP, unlocks) → Main Menu
```

Target session lengths on mobile: **combat 3–5 min**, **act 12–15 min**, **full run 40–50 min**. Runs save at every node, so you can stop at any point.

## 4. Combat Rules

### Battlefield
- **3 lanes.** In landscape, the enemy row is on top and your row is underneath.
- Each lane has: an enemy **Slot** (creature) and enemy **Fixture** (structure), your **Slot** and **Fixture**, and one **Terrain**.
- Terrains: **Meadow, Bog, Cinder, Frost, Bare** (neutral). Each has a rule, and creatures with a matching **affinity** get its bonus.

| Terrain | Rule (everyone) | Affinity bonus |
|---|---|---|
| Meadow | At end of turn, creatures here heal 1 | +1 Attack |
| Bog | Creatures here can't be moved | Take 1 less damage from each hit |
| Cinder | At end of turn, non-affine creatures take 1 damage | +2 Attack |
| Frost | A creature's first strike each turn deals 1 less | Gains 2 Stitch at turn start |
| Bare | — | — |

### Sides
- **You** (the Wanderer) have HP that carries through the whole run.
- **The Foe** (the leader enemy) has HP and sits behind its lanes. It summons **minions** into lanes and casts its own actions. **Bring the Foe to 0 HP to win.** Remaining minions unstitch and fall apart.

### Turn structure
1. **Start of your turn:** your Stitch expires (Frost-affine creatures regain theirs), you gain **3 Spark** (energy), you draw **5 cards**. The enemy's **intents** for this turn are shown above every enemy lane and over the Foe.
2. **Your main phase:** play cards with Spark.
   - Creatures go into an empty Slot of your own. Tapping a creature you already have, then a lane, **repositions** it (1 per turn, free; not allowed out of Bog).
   - Structures go into your Fixture slot in a lane (one per lane; a new one replaces the old).
   - Terrain cards change a lane's terrain.
   - Spells resolve straight away and are discarded.
3. **End turn → Clash:** lanes resolve **left to right**. Each of your creatures strikes the opposing enemy minion. If there's no minion, it strikes **the Foe**.
4. **Enemy turn:** the enemy carries out exactly the intents it showed: summon in lane X, minion strikes, Foe casts, shift terrain, buff. **Enemy strikes are always lane-targeted.** They hit your creature in that lane, or you if the lane is empty.
5. End-of-turn terrain effects, then the hand is discarded (except cards with **Keep**).

### Defense
- **Stitch** is temporary armor (like Block). It can go on you or on a creature, and it absorbs damage until your next turn.
- Damage to creatures **persists** between turns (Card Wars style), so healing and replacing creatures are real decisions.
- No unavoidable damage: every incoming hit is shown in advance and can be answered by blocking with a creature, Stitch, killing the attacker, or moving.

### Why this works
Placement is the *defense layer* and the *damage layer* at once. A lane with a minion threatening 9 needs a body, a 6-Stitch, or a kill. Your best attacker might belong in the lane where the Foe is open. Hand and board decisions pull against each other, and that's where the depth comes from.

### Readability rules
- Intents always show a number and the lane they target. Long-press any intent for a plain-language description.
- Damage previews: while you drag an attack spell, the target shows its outcome HP.
- At most 3 enemy minions on the board. No hidden enemy information except cards marked **Mystery**.

## 5. How Card Wars Lanes Fit StS Deck-Building
| Card Wars idea | Slay the Spire idea | Seamwild synthesis |
|---|---|---|
| Lanes with landscapes | — | Terrain per lane, changeable by cards and enemies |
| Creatures fight across lanes | Block vs. readable intent | Creatures are your Block *and* your damage, positioned against shown intents |
| Floop (activated abilities) | — | **Tug** abilities: tap a creature to spend Spark on its ability, once per turn |
| Buildings | Powers | Structures: persistent per-lane effects you can see on the board |
| Fixed decks | Draft-as-you-go | Draft after fights; prune at Tailor/Peddler; relics change rules |
| — | Branching map, relics, elites | Quilt map with Snags, Hearths, Curios, Loose Threads |

## 6. Playable Wanderers

### Wren Brambleheart, the Hedge-Caller *(Wild Summoner)* — unlocked from the start
- **Playstyle:** fill lanes with creatures that grow over time; control the board.
- **Mechanic — Rooted:** a creature that starts your turn on terrain matching its affinity gets **+1/+1 permanently**. Leave Wren's creatures on Meadow and they snowball.
- **Starting relic — Acorn Locket:** the first creature you summon each combat gains +3 Stitch and Rooted immediately.
- **Starter deck (10):** Snip ×4, Patch Up ×3, Mossling ×2, Seed Scatter.

### Mott Inkwhistle, the Margin Witch *(Arcane Trickster)* — unlocked by reaching floor 6
- **Playstyle:** chain spells, draw, sequence, keep the board light.
- **Mechanic — Ink:** each spell you play adds 1 Ink (max 5). **Flourish** cards spend Ink for bonus effects. **Echo** cards repeat if they're the 3rd spell you play in a turn.
- **Starting relic — Leaky Quill:** your 3rd spell each turn refunds 1 Spark.
- **Starter deck (10):** Snip ×4, Patch Up ×4, Ink Flick, Quick Margin.

### Hesper Lockwood, the Lamplighter *(Relic Warden)* — unlocked by winning a run
- **Playstyle:** structures and terrain control; defensive, with big late effects.
- **Mechanic — Kindle:** structures gain 1 **Lumen** at the start of each turn. Many structures get stronger at 3 and 5 Lumen.
- **Starting relic — Everlamp:** each combat starts with a Lantern Post in the middle lane (gives 2 Stitch to the creature in its lane each turn).
- **Starter deck (10):** Snip ×4, Patch Up ×4, Lantern Post, Chalk Line.

Shared basics: **Snip** (1 Spark: deal 6 to the enemy in a lane, or the Foe if the lane is empty) and **Patch Up** (1 Spark: give 5 Stitch to you or a creature).

## 7. Card Categories
1. **Creature:** Attack / HP / affinity / keywords / triggers (on summon, on strike, on death, on adjacent summon). Tug abilities.
2. **Spell:** immediate effects: damage, heal, draw, Spark, move, transform, create cards. Some have **Follow-up** (bonus if the last card played was a creature).
3. **Structure:** lane-persistent. Buffs the lane, makes Spark or Stitch, sets traps, rewards empty lanes.
4. **Terrain:** change a lane's terrain, often with a rider (draw, Stitch, damage).
5. **Gear:** equipment that attaches to a creature until it dies (stat changes, keywords, new triggers).
6. **Relics** are *not* cards. They're passive run items that change rules (StS-style). **Curses/Snarls** are bad cards added by events and enemies.

Rarity: Common / Uncommon / Rare / Starter / Snarl. Upgrades come from the Tailor or Hearth (one upgraded version per card, defined in data).

Synergy pillars for the first 60 cards: matching terrain, adjacency, spell-after-creature, empty-lane payoffs, death payoffs, transformation, structure-lane auras, and rule-changing relics.

## 8. Roguelike Structure
- **Quilt Map:** each act is a stitched grid of 12 rows and up to 5 columns. Generated paths connect patches upward and can cross, but no two edges cross on screen.
- **Node types:** Skirmish (normal fight), **Snag** (elite, guaranteed relic), **Unraveler** (boss), **Trunk** (treasure), **Peddler** (shop: cards, relics, remove a card), **Curio** (event), **Hearth** (rest: heal 30% *or* upgrade a card), **Tailor** (transform or duplicate a card), **Loose Thread** (hidden nodes shown by relics or events: rare rewards, risky fights).
- **Generation rules:** row 1 is always Skirmish. Row 6 is always Trunk. The row before the boss is always Hearth. No Snag before row 4. No back-to-back Hearths or Peddlers on the same path.
- **Rewards:** after a fight, choose 1 of 3 cards (or skip for +10 Buttons), plus Buttons. Snags also drop a relic. Bosses offer a choice of rare cards and a boss relic.
- **Risk vs reward:** Snags, Loose Threads, events with costs, a shop's "Mystery Bundle", and boss relics with drawbacks.
- **Seeded RNG:** every run has a seed. Map, rewards and enemy rolls each use their own RNG stream, so one choice doesn't change unrelated outcomes, and runs can be shared.

## 9. Progression (meta)
- **Spool XP** per Wanderer, earned by floors reached and wins. Each level unlocks *breadth*: new cards and relics in that Wanderer's pools, a cosmetic patch pattern, or a lore page. **No permanent stat boosts.**
- **Wanderer unlocks:** Mott (reach floor 6 with anyone), Hesper (win a run).
- **Fraying levels** (difficulty ascension 1–10) unlock per Wanderer after a win. Each adds one modifier (e.g., elites have +10% HP, Hearths heal less).
- **Compendium** of seen cards, relics and enemies, plus run history and best scores.

## 10. Visual Direction — "Felt & Ink Storybook"
- **Materials:** everything looks *sewn*. Felt and linen patches, dashed stitch outlines, button and thread details. Thick ink outlines give strong silhouettes.
- **Palette:** deep indigo nights (#1d1b33) with warm parchment UI (#f3e6c8), thread-red accents (#d9534f), and terrain colors: Meadow moss (#6fae5b), Bog violet (#8a6fb3), Cinder ember (#ef8a3c), Frost teal (#5fc3c7). Gold (#f2c14e) for rewards and selection.
- **Lighting:** lantern glow, warm rim light on creatures, drifting light-motes.
- **Creatures:** plush-like odd folk: a teapot tortoise, a thimble knight, a moth courier. Readable at 120 px with one big shape and one silly detail each.
- **Cards:** embroidered patches on parchment. Cost sits in a button at top-left. Attack and HP badges at the bottom. A terrain-colored stitched border shows affinity. Illustration takes 55% of the card.
- **Battlefield:** three fabric strips (lanes) with textures that read clearly. Terrain changes play as a "re-stitch" wipe animation.
- **UI:** parchment buttons, thread-red primary actions, rounded corners, large type.
- **Placeholders:** generated emblems and shapes drawn in code, using the same palette, so the game looks consistent before final art exists. Every visual goes through an art slot in data (`Texture2D` exports), so final art can be swapped in without code changes.

## 11. Mobile UX Decisions
- **Landscape** (sensor landscape): three lanes plus side panels (draw/discard piles, Foe portrait) fit naturally, and it matches the Card Wars battlefield layout. Portrait would squash lane width or push the hand off-screen.
- Base resolution 1280×720 with `expand` stretch. iPads (4:3) get extra vertical space, so the layout uses anchors and containers instead of absolute positions.
- Touch targets ≥ 76 px at base resolution (≈44 pt on phones). Base font 28 px. Text-size setting goes up to 130%.
- **Two input modes for cards:** drag onto a target, *or* tap a card and then tap a highlighted target. Long-press opens a zoomed card view with keyword glossary.
- Safe-area margins on all screens. Back gesture/button support on Android.
- Settings: master/music/SFX volume, animation speed (1×/1.5×/2×), screen shake, haptics, text size, high contrast, reduce motion.

## 12. Balance Principles
- Every card answers "*when* would I pick this over the others?" No strict upgrades among rewards.
- Damage baseline: 1 Spark ≈ 6 damage or 5 Stitch. Creatures: 1 Spark ≈ 5 total stats, minus keyword cost.
- Randomness belongs in the *what* (rewards, encounters), not the *whether* (hit chance). No coin-flip combat.
- All numbers live in `.tres` data so balance passes need no code changes.
- First-time experience: the first Skirmish uses a scripted, gentle enemy, with in-context tips (no wall-of-text tutorial).

## 13. Vertical Slice Scope (end of Milestone 4)
- Main menu, settings, character select (Wren playable, others shown locked).
- Wren with 10-card starter deck and **24+ total cards** (creatures, spells, structures, terrain).
- 3 lanes with terrain, creature summoning, strikes, Stitch, Spark, turn manager, Clash resolution.
- Enemy AI that executes shown intents. **4 normal enemies** (Briar Imp, Moth Courier, Puddle Knight, Thimble Gnat Swarm), **1 Snag** (Pincushion Ogre), **1 boss** (Grandmother Gloam, the Unraveler).
- Act 1 Quilt Map (12 rows) with Skirmish, Snag, Hearth, Trunk, Peddler, Curio, Boss.
- Card rewards, Buttons, Acorn Locket plus 5 relics.
- Run victory and defeat screens. Profile updates, unlock checks.
- Save and resume at map nodes. Corruption-safe saves.
