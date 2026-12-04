# SEAMWILD — Technical Architecture

Godot 4.7.x · GDScript (fully type-hinted) · Mobile renderer · no plugins.

## Folder structure

```
seamwild/
├── project.godot                 # mobile settings, autoloads
├── icon.svg
├── docs/                         # design, architecture, checklist
├── data/                         # ALL tunable content (.tres Resources)
│   ├── characters/               # CharacterData  (M1)
│   ├── cards/<character|neutral>/# CardData       (M2–M3)
│   ├── effects/                  # shared EffectData presets (M3)
│   ├── enemies/                  # EnemyData + IntentPattern (M2)
│   ├── encounters/               # EncounterData (M4)
│   ├── relics/                   # RelicData (M3)
│   ├── terrain/                  # TerrainData (M2)
│   ├── events/                   # EventData (M4)
│   └── acts/                     # ActData: map gen rules, pools (M4)
├── scenes/
│   ├── menus/                    # main_menu, character_select, settings_screen
│   ├── run/                      # run_overview (M1) → map, reward, shop, rest, event
│   ├── combat/                   # combat_screen, lane_view, creature_view, card_view, hand_view
│   └── shared/                   # reusable scenes (modal, tooltip, card_zoom)
├── scripts/
│   ├── autoload/                 # singletons (see below)
│   ├── core/                     # pure logic: RunState, save backends, registries, RNG
│   ├── data/                     # Resource class definitions (CharacterData, CardData…)
│   ├── combat/                   # CombatState, resolver, effect executor, enemy AI (no UI!)
│   ├── map/                      # map generator, MapState
│   ├── audio/                    # SfxSynth (placeholder audio)
│   └── ui/                       # theme, palette, components, screens/
└── assets/
    ├── art/{cards,creatures,enemies,backgrounds,ui,relics}/
    ├── audio/{music,sfx}/
    └── fonts/
```

## Autoloads (in load order)

| Autoload | Responsibility | Depends on |
|---|---|---|
| `EventBus` | Global signals between systems that don't know each other | — |
| `SaveManager` | Versioned JSON save/load, backup + corruption quarantine, profile data | EventBus |
| `SettingsManager` | Settings values, validation, debounced persistence | SaveManager |
| `AudioManager` | Buses, SFX pool, music crossfade, UI sounds | SettingsManager |
| `Haptics` | Vibration with settings and platform checks | SettingsManager |
| `RunManager` | Owns the current `RunState`; start/continue/abandon/end runs | SaveManager, DataRegistry |
| `GameManager` | Scene routing with fades, global theme, back handling, button feedback, lifecycle flush | all above |

Not autoloads (deliberately): **CombatManager, DeckManager, EnemyManager, MapManager**. They exist only while their screen exists. They're created by the combat/map scene and receive the `RunState`. That keeps combat state from leaking between fights and makes combat testable in isolation.

`DataRegistry` is a **static class** (no node). It lazily loads and caches every `.tres` in a data folder, keyed by `id`. It handles exported `.remap` files.

## Layering rules
1. **Data** (`data/`, `scripts/data/`): Resources only. No logic beyond helpers.
2. **Logic** (`scripts/core`, `scripts/combat`, `scripts/map`): `RefCounted` classes. They never touch nodes or UI and emit signals or return results. Combat is a pure state machine: `CombatState` + `CombatResolver.apply(action) -> Array[CombatEvent]`.
3. **Presentation** (`scenes/`, `scripts/ui`): reads state and plays back `CombatEvent`s as animations. Animation speed comes from settings, and the UI never mutates state directly. It submits actions.
4. **Persistence:** `SaveManager` → `SaveBackend` (abstract) → `LocalSaveBackend`. An `ICloudSaveBackend` (via a GDExtension/plugin in M7+) can replace it without touching callers.

## Card & effect data model (M2–M3 preview)
```
CardData (Resource)
  id, display_name, card_type (CREATURE|SPELL|STRUCTURE|TERRAIN|GEAR|SNARL)
  cost, rarity, character_pool, art: Texture2D, flavor
  targeting: TargetRule (NONE|LANE|OWN_SLOT|EMPTY_OWN_SLOT|ENEMY_UNIT|ANY_UNIT|SELF_OR_ALLY)
  creature: CreatureStats (attack, hp, affinity, keywords)   # creatures only
  effects: Array[EffectData]        # on_play
  triggers: Array[TriggerData]      # event → condition → effects
  upgrade: CardUpgrade              # field overrides for upgraded version
  keywords: Array[StringName]

EffectData (Resource, subclassed): DamageEffect, StitchEffect, HealEffect, DrawEffect,
  GainSparkEffect, SummonEffect, ModifyStatsEffect, SetTerrainEffect, MoveEffect,
  TransformCardEffect, CreateCardEffect, ApplyStatusEffect …
  each: amount, target selector, optional ConditionData (e.g. "lane terrain == Meadow",
  "last card played was a creature", "lane is empty", "a creature died this turn")
  execute(ctx: EffectContext) -> void   # mutates CombatState, records CombatEvents
```
New cards are new `.tres` files that combine existing effects. Only genuinely new mechanics need a new `EffectData` subclass.

## Save files (`user://saves/`)
| File | Contents |
|---|---|
| `profile.json` | unlocks, Spool XP, stats, best runs, compendium-seen lists |
| `settings.json` | settings |
| `run.json` | current RunState (written at node boundaries; deleted when run ends) |

Envelope: `{ "version": int, "saved_at": unix, "data": {...} }`. Write goes temp file → backup the old file → swap in. On load, if the file is corrupt it's renamed `*.corrupt`, then `*.bak` is tried, then defaults. Migrations are keyed on `version`.

## Signals (EventBus)
`settings_changed(key, value)`, `theme_rebuilt(theme)`, `profile_changed()`, `run_started(run)`, `run_ended(victory, unlocked_ids)`, `back_requested()`. Combat-local signals live on `CombatController`, not the global bus.

## Development roadmap (solo-dev realistic)
| Milestone | Content | Est. |
|---|---|---|
| **M1 Foundation** ✅ | Project, settings, autoloads, save system, theme, menus, character select, run start/continue/abandon | 1 week |
| **M2 Combat foundation** ✅ | CombatState, lanes and terrain, CardData/CreatureStats, hand (drag + tap-to-target), summon, Clash, Stitch, Spark, enemy intents and AI, win/lose | 3 weeks |
| **M3 Card systems** ✅ | Effect/trigger/condition system, DeckManager (draw/discard/exhaust), 24 slice cards, card rewards, RelicData + hooks | 3 weeks |
| **M4 Roguelike systems** ✅ | Quilt map generator and UI, node routing, Hearth/Trunk/Peddler/Curio, run victory/defeat, run save at nodes → **vertical slice playable** | 3 weeks |
| M5 Content (in progress: Ink/Kindle done) | 60+ cards, Mott and Hesper, Acts 2–3, 15+ enemies, 6 elites, 3 bosses, 30 relics, 20 events | 6 weeks |
| M6 Polish | Final art pipeline, VFX, music/SFX, juice, onboarding, accessibility pass | 4 weeks |
| M7 Test & export | Device matrix, perf, save fuzzing, iOS/Android export, TestFlight | 2 weeks |
