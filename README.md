# Seamwild — Milestones 1–4 (+ part of 5): a full playable Act 1

Godot 4.7.x · GDScript · Mobile renderer · landscape · no plugins.
See `docs/GAME_DESIGN.md` for the game and `docs/ARCHITECTURE.md` for systems and the roadmap.

## Play the latest build
- **Windows:** [Releases → latest](../../releases/tag/latest) → download `Seamwild-Windows.zip`, unzip, run `Seamwild.exe`. Rebuilt automatically on every push to `main`.
- **iPhone / iPad (sideload):** download `Seamwild-iOS-sideload.ipa` from the same release and install it with **[Sideloadly](https://sideloadly.io)** (Windows/Mac), **[AltStore](https://altstore.io)** or **SideStore**. They sign it with your own Apple ID as they install it. With a free Apple ID the app expires after 7 days; reinstall (or let AltStore refresh it) to keep playing. On iOS 16+ turn on *Settings → Privacy & Security → Developer Mode* the first time.

## Open & run in the editor
1. Godot Project Manager → **Import** → choose `project.godot` in this folder → Import & Edit.
2. Press **F5**. The main menu should appear with a night sky, a button-moon and drifting motes.
3. Nothing needs configuring in the editor: autoloads, main scene and mobile settings live in
   `project.godot`, and every screen builds its UI in code from a one-node `.tscn`.

## What works in M1
| Feature | Where |
|---|---|
| Mobile project settings (landscape sensor, 1280×720 base + expand, mobile renderer, ETC2/ASTC, touch↔mouse emulation, Android back handled) | `project.godot` |
| Autoload architecture: EventBus → SaveManager → SettingsManager → AudioManager → Haptics → RunManager → GameManager | `scripts/autoload/` |
| Corruption-safe saves (tmp → bak → swap; quarantine `.corrupt`; backup fallback; versioned envelope; cloud-ready backend) | `save_manager.gd`, `scripts/core/*save_backend.gd` |
| Settings: volumes, animation speed, screen shake, haptics, text size, high contrast, reduce motion; instant apply + debounced save | `settings_manager.gd`, `settings_screen.gd` |
| Code-built theme that rebuilds live for text size / contrast | `scripts/ui/ui_theme.gd` |
| Data-driven characters (`.tres` auto-discovered, export-safe) | `data/characters/`, `data_registry.gd` |
| Character select with locked characters + unlock rules | `character_select.gd` |
| Start / continue / abandon a run, with run save and profile stats | `run_manager.gd`, `run_state.gd` |
| Safe-area margins, scene fades, global button sound + haptic, confirm modals | `scripts/ui/components/` |

## Test checklist
- [ ] F5 → main menu shows; Output panel has no red errors.
- [ ] Buttons click (sound) and the screen fades between scenes.
- [ ] **Settings:** move the SFX slider → click volume changes. Text size "Huge" → all text grows instantly. High contrast → panels go black. Reduce motion → motes stop. Quit and relaunch → settings kept.
- [ ] **New Run** → character select. Wren selectable; Mott & Hesper show padlocks and hints; Begin is disabled for them.
- [ ] Begin Journey → run overview shows HP 72/72, 99 Buttons, a 10-card deck, Acorn Locket.
- [ ] Menu → main menu now shows **Continue · Wren**. Quit, relaunch → Continue still there.
- [ ] New Run while a run exists → abandon confirmation; Abandon → footer shows "Runs 1 · Wins 0".
- [ ] Esc on any screen acts as Back (opens quit confirm on the main menu; Esc again cancels the modal).
- [ ] Corruption test: close the game, open `%APPDATA%\Godot\app_userdata\Seamwild\saves\settings.json`, replace the contents with `garbage`, relaunch → no crash, settings restored from `.bak` (a `.corrupt` file appears).
- [ ] Resize the window to a tall 4:3 shape and a wide 21:9 shape → layout stays usable.

## Milestone 2 — Combat foundation
| Feature | Where |
|---|---|
| Card / effect / enemy / intent data model (Resources, no per-card scripts) | `scripts/data/` |
| 17 player cards + 4 minions + 3 Foes as `.tres` | `data/cards/`, `data/enemies/` |
| Terrain rules (Meadow, Bog, Cinder, Frost, Bare) in one place | `scripts/core/terrain.gd` |
| Pure rules engine: lanes, Spark, draw/discard, summoning, Clash, Stitch, enemy intents, Wren's Rooted, win/lose | `scripts/combat/` |
| Combat screen: drag-to-play **and** tap-card-then-tap-target, intent + incoming-damage previews, floating numbers, shake, haptics | `scripts/ui/screens/combat_screen.gd`, `scripts/ui/combat/` |
| Victory → Buttons + pick 1 of 3 cards → next floor; Defeat → run ends, unlocks checked | `run_manager.gd` |

`tools/gen_data.py` regenerates the card and enemy `.tres` files (`python tools/gen_data.py .`). If you edit cards in the Godot inspector, stop using the script for those files.

### Combat rules (short)
3 Spark and 5 cards per turn. Creatures go in your empty slots. **End Turn** → each of your creatures strikes the enemy across from it, or the Foe if that lane is empty. Then enemy minions strike back (your creature, or you if the lane is empty), and the Foe does exactly what its **Intent** says. Stitch blocks damage until your next turn. Reduce the Foe to 0 to win.

### M2 test checklist
- [ ] Run screen shows **Fight: <enemy>** → combat opens with 5 cards, 3 Spark, Foe intent shown.
- [ ] Drag Mossling onto an empty bottom slot → it appears. Tap Snip, then tap an enemy slot → damage number.
- [ ] Tap an unaffordable card → error buzz and a wiggle. Tap a selected card again → it deselects.
- [ ] Drag Seed Scatter onto a lane → lane turns MEADOW, you draw 1.
- [ ] Empty lane facing a minion shows **Incoming N to you** in red; End Turn → that much damage to you, unless you blocked with Stitch.
- [ ] Mossling on Meadow at the start of your turn → "Rooted +1/+1".
- [ ] Win → reward cards; pick one → run screen shows the bigger deck and floor +1.
- [ ] Menu → Leave mid-fight → run screen says **Resume Fight** with the same enemy.
- [ ] Lose (let enemies hit you) → Defeated screen → main menu, no Continue button.

## Milestone 3 — Card systems
| Feature | Where |
|---|---|
| **Relics** (`RelicData`): triggers (combat start, turn start, first summon, every summon, every Nth card) + passives (Spark, hand size, max HP). 3 starters + 6 findable | `scripts/data/relic_data.gd`, `data/relics/` |
| Starting relics now work (Acorn Locket, Leaky Quill, Everlamp) | `combat_controller.gd` |
| **Structures**: one per lane on your side; effects fire at the start of each of your turns | Bramble Fence, Scarecrow, Sunwell, Lantern Post |
| New effects: create cards in hand, place structures, "if you control no creatures" | `effect_data.gd` |
| **Upgrades**: every player card has a "+" version; choose "Upgrade a card instead" after a fight | `data/cards/**/<id>_plus.tres`, `RunManager.upgrade_card()` |
| 29 cards (+29 upgraded), Mott's and Hesper's starter decks complete | `tools/gen_data.py` |
| Relic reward every 3rd floor (moves to elites/treasure in M4) | `combat_screen.gd` |
| CI smoke test: compiles every script, loads every resource, bot-plays ~30 fights incl. all relics and upgraded decks, opens every screen | `tests/smoke_test.gd` |

### M3 test checklist
- [ ] First creature each fight shows "Acorn Locket" + 3 Stitch and +1/+1.
- [ ] Win a fight → "Upgrade a card instead" → tap a card → run screen shows e.g. "Snip+".
- [ ] Reach floor 3 → after the fight, a relic choice appears before the card choice.
- [ ] Play Bramble Fence on a lane → the lane label shows it; next turn it deals 2.

## Milestone 4 — Roguelike systems (vertical slice complete)
| Feature | Where |
|---|---|
| **Quilt Map**: 12 floors × 5 columns, 6 non-crossing paths, seeded per run. Row 1 fights, row 6 Trunks, row 11 Hearths, boss at the end; no elites before floor 5 | `scripts/map/quilt_map.gd`, `map_screen.gd`, `map_view.gd` |
| Node types: Fight, **Snag** (elite, relic reward), **Hearth** (heal 30% or upgrade), **Trunk** (relic + Buttons), **Peddler** (5 cards, 2 relics, card removal), **Curio** (6 events), **Unraveler** (boss) | `scripts/ui/screens/*_screen.gd` |
| 2 elites (Pincushion Ogre, Knotted Hag) and the boss **Grandmother Gloam** | `data/enemies/` |
| Run victory and defeat screens; unlock checks | `run_end_screen.gd` |
| Everything is seeded per node and saved: quitting never rerolls a shop, event or reward. Leaving a node shows **Resume** on the map | `RunManager.node_rng()` |

## Milestone 5 (started) — Content
- **Mott's Ink**: every spell adds 1 Ink (max 5); *Flourish N* cards spend Ink for big bonuses. 4 cards: Quill Storm, Inkblot Ward, Margin Note, Rewrite.
- **Hesper's Kindle**: structures gain 1 Lumen each turn and unlock effects at 3 and 5 Lumen. 4 cards: Beacon Tower, Ember Lamp, Lamplight Vigil, Wick Trimmer.
- Card rewards and shops only offer neutral cards and your own Wanderer's cards.
- 38 cards (+38 upgraded), 9 relics, 6 events, 6 enemies.
- Still to do for M5: Acts 2–3, more enemies and events, and growing the collection to 60+.

### M4 test checklist
- [ ] New Run → the map appears; only floor-1 nodes glow. Tap one → fight → win → back to the map with the next nodes glowing.
- [ ] Hearth: Rest heals; Mend opens the deck and upgrades the card you pick.
- [ ] Peddler: buy a card (Buttons go down, deck +1), remove a card (once per visit).
- [ ] Curio: pick an option → outcome text → Continue.
- [ ] Quit mid-node → Continue → map shows **Resume**.
- [ ] Beat Grandmother Gloam → "The Unraveling Recedes" → main menu.

## Automated builds (GitHub Actions)
Every push runs `.github/workflows/build.yml`:
1. **check**: Godot 4.7.2 headless import + smoke test. Fails on any script error.
2. **windows**: exports `Seamwild.exe` → artifact + the `latest` release.
3. **ios**: exports the Xcode project and builds an **unsigned `.ipa` for sideloading**. With signing secrets it also builds a signed `.ipa`, and with App Store Connect secrets it uploads to TestFlight.
4. **release**: publishes the Windows zip and the iOS `.ipa` to the `latest` release.

### iOS builds
The sideload `.ipa` above needs no setup. For TestFlight instead (no 7-day expiry, easy installs for friends) you need an [Apple Developer Program](https://developer.apple.com/programs/) membership ($99/yr). Once you have one, add these repo secrets (Settings → Secrets and variables → Actions):

| Secret | What it is |
|---|---|
| `IOS_TEAM_ID` | Your 10-character Team ID (developer.apple.com → Membership) |
| `IOS_P12_BASE64` | Your *Apple Distribution* certificate exported as .p12, base64-encoded |
| `IOS_P12_PASSWORD` | The .p12 password |
| `IOS_PROFILE_BASE64` | An App Store provisioning profile for `com.chucklefart34.seamwild`, base64-encoded |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` | (optional) App Store Connect API key → automatic TestFlight upload |

With all of them set, every push to `main` lands in TestFlight and installs on your iPhone through the TestFlight app. Without a paid account, the alternative is a Mac: open the Xcode project artifact, sign in with a free Apple ID, and run it on a plugged-in iPhone (it expires after 7 days).

## Known limits / edge cases to watch
- Placeholder art and sounds are generated in code. Final assets plug into `CharacterData.portrait` and `AudioManager.register_ui_sound()`.
- Android export: enable the **VIBRATE** permission for haptics.
- iOS can't quit itself, so the Quit button is hidden there by design.
- Mott's Ink and Hesper's Kindle mechanics come in Milestone 5; their starter decks already work.
- Card text is small on phones; long-press zoom comes in Milestone 6.
- Leaving a fight restarts it (mid-combat saving is deliberately out of scope).
