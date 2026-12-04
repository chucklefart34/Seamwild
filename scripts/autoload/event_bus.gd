extends Node
## Global signal hub for systems that should not reference each other directly.
## Keep this list small: screen-local or combat-local signals belong on their own nodes.

## A setting changed. `key` matches SettingsManager.DEFAULTS.
signal settings_changed(key: String, value: Variant)
## The global UI theme was rebuilt (e.g. text size or contrast changed).
signal theme_rebuilt(theme: Theme)
## Profile data (unlocks, stats, progression) was modified and saved.
signal profile_changed
## A new run began.
signal run_started(run: RunState)
## The run finished. `unlocked_ids` lists characters unlocked by this result.
signal run_ended(victory: bool, unlocked_ids: Array)
## Android back button / Escape key. Screens and modals decide what it means.
signal back_requested
