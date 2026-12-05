# Architectural folds

## What the current game establishes

Vexalith made the Hoard's gold bait and the Last Door for two. The halls fold, and solitary thieves remain in their walls. Wick keeps the walls lit and regrets something about the folds, but her exact responsibility is unresolved. Old Stone predates the halls; it is not a group of transformed visitors. The Crew counts and talks when the walls move. The authored investigation already contains three knocks in stone on B2F and a survey that draws a hall twice on B3F. The survey is found at the stairs, while the knocks were an optional observation. Monsters can receive evidence through ACT, remember it, change trust and friendliness, and become more or less willing to join. These are current rules, not a proposed backstory.

The following interpretation is new: some old joints can settle into a passage between two corridors. The three marks identify those joints. The game does not say who made them, whether every fold is intentional, or whether anyone behind a wall is making the answering sound.

## Directions considered

Scores are relative, 1 to 5. Agency includes a choice the player can act on; compatibility includes procedural floors, existing progression, saves, and visibility.

| Direction | Canon anchor and discovery | Player action and consequences | Monsters and visual language | Coherence | Agency | Strategy | Investigation | Emotion | Visual fit | Replay | Feasibility | Compatibility |
| --- | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Witness joints** | Three knocks, Crew tally, folded inhabitants. A different joint interrupts normal masonry and answers touch. | Listen and record a physical observation; present it to an individual in ACT, affecting trust and recruitment. The answer is partial, so the player can test a theory elsewhere. | Old Stone recognizes older stone; a wary Crew companion dislikes the sound. Chains and three small worn marks sit in the established palette. | 5 | 4 | 3 | 5 | 4 | 4 | 4 | 4 | 5 |
| **Settling folds** | B3 survey draws one hall twice and Old Stone says its seams are older. A repeated three-mark pattern suggests a route. | Take the longer known route, spend time sounding the joint, or gain a trusted Old Stone companion who can settle it immediately. Monsters continue to move while an unaided player sounds it. | Old Stone helps only with sufficient loyalty; the Crew remembers a frightening fold. The closed art disappears when the existing wall mesh opens and the usual reveal flows into the newly visible hall. | 5 | 5 | 5 | 4 | 4 | 4 | 4 | 3 | 5 |
| **Wick's light memory** | Wick's account and torches that look toward visitors. A lit wall might expose what a prior visitor saw. | Carry Wick to a torch and spend warmth to reconstruct a brief scene, gaining evidence or a combat option. | Wick would have a personal role, and fire could reveal the scene through the current lighting. | 4 | 3 | 2 | 5 | 5 | 4 | 3 | 2 | 3 |
| **Hoard metal veins** | The true ending melts gold into the walls, and keepsakes are sealed in vaults. Veins could connect distant places. | Follow a vein to a sealed room or use a trinket to change an encounter. | The Hoard reacts; thin warm metal lines could use existing palettes. | 3 | 4 | 4 | 3 | 3 | 4 | 2 | 2 | 2 |

Engineering and overlap were decisive. Witness joints are moderate work because they must persist an observation and send it through the existing evidence pipeline; they resemble wall writing visually, but their source is a physical trace and their effect is a monster's response. Settling folds are moderate work with a real risk of bypassing progression or desynchronizing the mesh and map; generation therefore accepts only corridors with an existing walkable connection. They differ from cracked treasure walls and distant pads by changing local route choice. Wick's light memory would be high complexity: it needs authored scene fragments, lighting cues, and a fair cost for warmth, while Wick's exact part in past folds is unconfirmed. It could also become another form of wall writing. Hoard veins would be high complexity because the melted gold exists after the true ending; making it a normal-run rule would weaken that event, and a new distant connection would overlap pads or vaults.

Witness joints and settling folds share one specific architectural object, so the observation and the route reward each other. Wick's role in the folds is still uncertain, and gold in the walls is a post-ending condition, so those directions would require stronger story support before becoming rules. Pads already link distant places and cracked walls already hide treasure; the fold instead changes the local walk through a corridor the player can also reach normally. This avoids duplicating either existing secret.

## Playable chain

On a seeded B2F, B4F, or B5F, a distinct joint may sit between corridors that already connect by at least eight walkable steps. A player can leave it alone. Touching a B2F joint places the existing *Three knocks in stone* observation in the journal. Presenting it to a receptive Old Stone monster uses the existing evidence response, memory, trust, and recruitment rules. A loyal Old Stone companion recognizes a closed joint and settles it at once, gaining a little loyalty. A Crew companion who trusts the party gives its own account and loses a little loyalty through fear. Without that help, the player sounds the joint three times; someone who found the B3F folding survey needs two. Each unsuccessful sound takes a walking turn and can give roaming monsters an opening. Once open, the joint is an ordinary walkable cell. It neither moves the player to an unknown destination nor changes the stairs.

The joint reuses the hand-drawn chains and niche, with three short marks in the floor's accent colour. It participates in the ordinary wall mesh, depth buffer, warmth level, and progressive floor-to-wall-to-ceiling reveal. The same marks remain visible when reveal is disabled. The sound and text intentionally stop short of proving who or what answered.

This is optional architecture. A seed may not have a suitable joint. Old saves have none, and a new save keeps the selected joint, its observation state, its knock count, and the opened grid. The original B2F observation, B3F survey, wall writing, cracked vaults, pads, monster encounters, stair choices, and Last Door remain available on their existing routes.

## Visual captures

`godot --path . -s res://tools/reveal_shots.gd -- nosave nosound fold-only out=/tmp/donjon-fold` writes `fold_closed.png`, `fold_opening.png`, `fold_open.png`, and `fold_reveal_off.png`. The capture uses a seeded B2F floor and the real stage and post-processing. The playable knock sequence is checked by `tools/investigation_test.gd`.

The inspected reference frames are [closed](shots/fold-closed.png), [opening](shots/fold-opening.png), [open](shots/fold-open.png), and [open with reveal disabled](shots/fold-reveal-off.png). They retain the original wall geometry, torch colour, depth, and post-processing.
