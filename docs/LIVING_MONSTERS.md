# Living monsters: Phase 1

## Existing foundation

The current 3D game already generates a named individual from a species and kind, two traits, personal tastes, and three lasting feeling meters. ACT and typed TALK go through a mind (local or Jev), validated feeling and odds answers, then rule-owned changes to meters, mercy, attack pressure, and recruitment. FIGHT, SPARE, FLEE, Nerve, attack patterns, mood faces, and party loyalty already have gameplay effects. Temporary moods affect attack pressure; social offers have bounded history, promises, betrayal, and species-specific choices. Clan news is hearsay, separate from an individual's direct encounter. The floor seed, save snapshot, retry, and Dice already provide reproducible boundaries. The older 2D Jev code is outside this line.

The main gap was that social history and recent emotions rarely changed the monster's next legal action beyond the authored offer, pressure modifier, or the mind's probability. A frightened jumpy foe and a frightened proud foe could still both proceed to the same attack boundary.

## Phase 1 implementation

`rules/living.gd` keeps up to eight direct memories, coalesces repeats, and updates trust, resentment, and several fading emotions. An individual's existing traits and taste table scale the reaction. Attack attempts, threats, kindness, peace, questions, promises, betrayal, apologies, fleeing, and existing ACT intents leave different traces. The state is saved on the monster and survives fleeing and re-encountering it; old saves default to an empty state. Clan news remains in `heard` and is not written as a direct memory. Jev sees the bounded state as context, while local rules and authoritative fight code use it regardless of network availability.

The existing fight boundary now chooses a legal attack or one-turn hesitation. A high-fear jumpy or shy foe can hold back, with a cooldown; a proud foe pushes harder under the same fear. Accumulated trust and resentment adjust attack pressure, mercy, willingness to join, and whether the monster answers a floor question. A typed apology can be accepted or refused from the same remembered relationship. The result is announced in the fight log when it changes a visible action. Social promises and their betrayal use the same direct experience state while retaining their existing social mechanics.

## Phase 2 seam

Memories record `event`, `source`, and `count`; the source currently admits direct events only. A later investigation system can add authored subjects, evidence, speakers, and reliability without making hearsay equal to observation. Investigation-specific knowledge and ally memory are not yet modelled here. Allies retain the existing species opinion and loyalty system. Human playtests should assess whether the new hesitation and pressure changes are clear and balanced.

## Validation on this branch

Commands used on macOS, with `godot` resolved as `/Applications/Godot.app/Contents/MacOS/Godot`:

```sh
godot --headless --path . --import
godot --headless --path . -s res://tools/social_test.gd -- nosave nosound
godot --headless --path . -s res://tools/saves_test.gd -- nosave nosound
godot --headless --path . -s res://tools/rules_test.gd -- nosave nosound
godot --headless --path . -s res://tools/features_test.gd -- nosave nosound
godot --headless --path . -s res://tools/autoplay.gd -- seed=7042 mock nosound nosave
GODOT=/Applications/Godot.app/Contents/MacOS/Godot tools/run_tests.sh
godot --headless --path . -s res://tools/map_test.gd -- nosave nosound
godot --path . -s res://tools/screenshots.gd -- social-demo seed=7042 nosave nosound notips nofocus out=/tmp/donjon-living-shots
python3 tools/doc_tools_test.py
git diff --check
```

Import, the focused social, save, rules and feature suites, the seed 7042 game, documentation check and whitespace check passed. The full runner passed 14 of 15 suites and all seeded game roads, practice, skill combat, favours, clan requests and lords. It exited 1 only for the map sight timing check: caves worst 31.8 ms against a one-frame target. Running `map_test` alone also exited 1: halls worst 18.7 ms and caves worst 17.3 ms. No map or sight code was changed in this branch; this is a separate performance failure on this machine, not a confirmed baseline result. Seven social screenshots rendered, and the PIP popup and MALLOW promise scene were inspected. The screenshot script now suppresses the opening CG in memory so it can capture the combat scene. Live Jev service behavior and human readability or balance were not measured.
