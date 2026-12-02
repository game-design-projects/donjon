# The Forgotten Cycle: narrative inventory and integration

## Established in the current 3D game

- Five floors lead through seeded Halls, Undercroft, and Wet Caves to the champions Emberling, Cindera, Ashka, Scoria, and Vexalith, then the Last Door. The B3 chain takes health or a companion; the Last Door opens for a traveler with company. The existing lonely, ghost, quiet, blood, and tangled endings remain.
- Vexalith built the Hoard's gold bait and a Door for two, and waits for someone who is not alone. Wick lights the walls, says she owes the inhabitants light, and apologizes for what happened. Her friendship has its own conditions.
- The Crew came for gold and uses laughter to keep its members out of the walls. Old Stone predates the halls; its rocks are not established as former humans. Burrow remembers a fire and a dragon. Crew and Coil have their own dispute. The Burrow, Old Stone, Crew's Den, and Coil halls each have a lord's testimony. The clan lords Mother Gloop, Bedrock, Sirra, and the Coiled One, and the askers Dollop, Slate, Magpie, and Sissel already provide distinct favors.
- Existing wall writing, lord dialogue, monster ACTs, free speech, chat history, quests, recruitment, loyalty, and route endings already carry narrative information. Recent additions include story CGs, clan halls and requests, Keepsakes, warmth, and Wick as a companion. The game presents writing on approach, clan testimony in encounters, and endings at the final stairs.

## Implications and open questions

The halls fold; marks appear where there were none; names and solitary thieves remain in walls. Wick was involved enough to feel sorry, but her exact role is unconfirmed. Repeated names or marks may imply earlier journeys without proving that this player has been here. Some inhabitants may have lost memories or identities; no source establishes that every monster used to be human. Rock being Arthur and a life-preserving Hoard machine are concepts, not current canon.

## Where the new layer fits

The existing quiet cells, stair thresholds, wall writing, clan testimony, and ACT questions leave room for objects and records that connect those accounts. The procedural biome order and monster roster can vary without changing the established floor sequence or the Last Door's condition.

## Potential conflicts with the earlier concept

Old Stone cannot be treated as a clan of transformed adventurers; its rocks were here first. Wick cannot be called the cycle's operator on present evidence. Vexalith's stated gold bait and Door for two cannot become an unrelated preservation plan. A mandatory new ending would contradict the current route endings and companion gate. The added records therefore present uncertain traces rather than replacing those facts.

## Integration plan

Add short, authored objects and records to each floor. One clue at each mandatory stair guarantees a route through the central mystery; another clue in a seeded reachable cell rewards exploration. Existing wall writing is also recorded in the journal when read. Sources remain labeled as observations, documents, objects, or wall writing, and can disagree. A saved journal holds the exact discovered text, recent conversations, optional player notes, and free-text theories linked only to collected evidence. Theories never modify world facts.

Presenting collected evidence through ACT or mentioning it in speech calls a deterministic character response. Clan, history, personality, and current relationship determine whether a monster recognizes it, doubts it, or resents the question. Those reactions feed the existing trust and combat systems. A final-door epilogue recognizes sufficient discoveries while preserving every established route and completion condition.

## Boundaries for later narrative work

The new records do not prove that Wick operates a cycle, that Vexalith reconstructed human identities, or that the player previously entered. The Hoard can be investigated as bait and possibly as a means of preservation; its mechanism remains unresolved. More personal histories, contradictory witnesses, and alternate door decisions can build on collected evidence without replacing the established endings.

## Playable scope and current limits

J opens the journal during a run. Select a record to make it the active evidence for ACT > PRESENT EVIDENCE, or refer to the selected record as “this record” in SAY SOMETHING. Notes and theories are player-authored and saved in the run; the latest theory can be revised when new evidence appears. ACT > DISCUSS THEORY lets a monster address one linked record without certifying the player's interpretation. Both options cost a normal encounter turn. A monster responds according to clan, fear, trust, resentment, and what the record actually says. A record affects a given monster once. Existing Jev and local-mind decision checks still govern the encounter; the authored evidence response cannot create an item, end a fight, or establish a theory as fact.

The final door keeps its original companion condition and route endings. The optional door design, connected with three threshold records, adds a reflective line to a cleared ending. This phase does not add a new route, a way to shut down or repair the halls, or proof of a former player identity. Some characters still lack a direct conversation about the new records; the rule supplies a bounded acknowledgement rather than invented firsthand knowledge.

## Validation record

On macOS, `godot` below is `/Applications/Godot.app/Contents/MacOS/Godot`:

```sh
godot --headless --path . --import -- nosave nosound
godot --headless --path . -s res://tools/investigation_test.gd -- nosave nosound
GODOT=/Applications/Godot.app/Contents/MacOS/Godot tools/check.sh res://tools/investigation_test.gd -- nosave nosound
godot --headless --path . -s res://tools/social_test.gd -- nosave nosound
godot --headless --path . -s res://tools/saves_test.gd -- nosave nosound
godot --headless --path . -s res://tools/gameplay_test.gd -- nosave nosound
godot --headless --path . -s res://tools/view_test.gd -- nosave nosound
godot --headless --path . -s res://tools/features_test.gd -- nosave nosound
godot --headless --path . -s res://tools/meta_test.gd -- nosave nosound
godot --headless --path . -s res://tools/map_test.gd -- nosave nosound
godot --headless --path . -s res://tools/autoplay.gd -- seed=3 nosave nosound
godot --headless --path . -s res://tools/autoplay.gd -- seed=7042 mock nosave nosound
godot --path . -s res://tools/journal_shots.gd -- nosave nosound out=/tmp/donjon-journal
GODOT=/Applications/Godot.app/Contents/MacOS/Godot tools/run_tests.sh
python3 tools/doc_tools_test.py
python3 tools/changelog_test.py
git diff --check
```

Import, the investigation, social, save, gameplay, view, feature and meta suites, documentation and changelog checks, and whitespace check passed. The focused investigation suite checks 15 full seeded floors, all ten authored sources and links, original wall writing, theory revision and save integrity, forged evidence rejection, different clan responses, recruitment odds, ACT and free speech turns, individual memory across save, and the optional door line. The rendered journal screenshot was inspected and produced no script or focus errors. After correcting the autoplay favor timer, seeds 3 and 7042 both reached B5F's last stairs.

The final `tools/run_tests.sh` invocation passed 15 of 16 suites, plus the default, pacifist, fight-only, practice, skill-combat, six stall seeds, four favor runs, four clan request runs, and five lord runs. Its only failing check was the existing `map_test` sight timing threshold (caves worst 25.9 ms). `map_test` checked 1,000 floors of each biome: placement and reachability passed. The timing check also failed in an earlier standalone run on this machine (halls worst 16.2 ms, caves worst 17.3 ms), while passing in another full runner; Phase 1 independently recorded the same timing failure before this work. This measurement is intermittent.

The initial runner exposed a record-on-stair reservation error and a missing screenshot-tool UID; both were fixed. It also exposed an autoplay timer defect: a seed 3 run stalled identically in a separate checkout of the Phase 1 commit, before any Phase 2 code loaded. The timer now uses elapsed game time. A later lord route showed the pilot chasing a roaming favor target for over 1,000 extra steps; the pilot now leaves an unfinished chase after 250 steps, and all five lord seeds pass. Live Jev service behavior, voice quality, and human interpretation of the clues were not measured.
