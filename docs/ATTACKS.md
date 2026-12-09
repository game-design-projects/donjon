# A monster's four attacks

Every kind of monster (`data/kinds.json`, five to a floor) has four attacks: its **signature**, the one it always had, and three
more around the same idea. `attacks` in its line lists them, signature first and **trump** last; `genre` stays the signature, so
an old save and anything that only knows one attack still work. Each attack is a file in `src/rules/minigames/` registered in
`MINI_GAMES` (`src/rules/dodge_run.gd`), with its name and one-line rule in `data/encounter.json` `genres`.

The rule for a new attack: it is a different way of dodging, not the signature redrawn. What you watch (a shape, a moving thing, a
beat, a memory), where you stand (away, in a gap, close in, still) and when you move (at once, on the beat, after a stop) differ
from the kind's other three. Its difficulty is its floor's: B1F has one thing to read at a time and long warnings; deeper floors add
a second threat, a moving safe spot, controls that change, or something to remember.

## Which one it uses (`src/rules/attacks.gd`)

| When | What it fights with | Why |
| --- | --- | --- |
| Its first three turns of its own | The signature, then the second, then the third | Each is new once, one a turn: the player meets them in a fixed order |
| The first turn it is at half health or less | Its trump | A wounded monster brings out the worst it has; the player earns that moment by fighting |
| After that | Round the ones it has shown, never the same twice running (the first three while it holds the trump back; all four once it has used it, those it had not shown yet first) | Variety without surprise |
| It is friendly | Holds the trump back however hurt | Matches the spare route: a monster that likes you pulls its punches |
| A clan's elite | Its trump as its fourth turn, whatever its health | An elite is furious: it shows everything |
| A champion | Its floor's five signatures, then its own (`also`, VEXALITH's fire), then the floor's five trumps, one a turn | The champion sums up the floor |
| Test room | Round all four in order | A tester sees every one in four turns |
| `attack=N` / `attack=<id>` | Its Nth (or that one) every turn, no mini-game between | Try one attack straight away |

A turn that is a mini-game's (every third, `encounter.mini_games`) is not one of its own: the order carries on after it. The
monster remembers the turn it brought its trump out (`cornered` in its save). Nothing rolls a die: a view can say what comes next.

## Teaching by showing

The first time you meet an attack (with the tips on; in the test room once a session), its dodge runs at 0.8 of its pace and
what it lands in its first 1.8 s is a **demonstration**: drawn faint with an outline, it lands, shows its whole motion, and hurts
nobody. Then it carries on for real. The hint line keeps the one short rule every attack has always had; there is no other text.
(`DodgeRun.teach`, `Coach.fresh`, the `demo` mark in `view/overlay.gd`.)

## The attacks

★ = trump. Difficulty is the floor's: the shared speed (`intensity × pace`) rises down the floors, and each attack adds its own.

### B1F — one thing to read at a time

| Kind | Attack | How it works | Why it fits |
| --- | --- | --- | --- |
| SLIME | GOO RAIN `bullet` | Blobs splash crosses, some aimed | (signature) |
| | ENGULF `engulf` | A 3x3 body creeps after you a square at a time, next square shown | A slime is mostly body; walk round it |
| | JIGGLE `jiggle` | Left four / right four columns slam on a beat, shown a beat ahead; turns to rows after four | A wobbling slime; rhythm and sides, the middle never safe |
| | ★ GOO FLOOD `flood` | Goo rises row by row from one side, holds, drains as it rises from the other; drops in the dry part | Space shrinks from one side; "rains goo" grown up |
| GUMDROP | BOUNCE `bounce` | Ricochets diagonally | (signature) |
| | HOPSCOTCH `hopscotch` | Hops up to two squares at you, lands in a plus and skids on a square | Discrete telegraphed jumps; step aside, not ahead |
| | YO-YO `yoyo` | Shoots down your row or column, waits, comes back the same way | Timing of a return: step out and stay out |
| | ★ GUMBALLS `gumpile` | Balls drop down columns and pile up as blocks that melt | Falling plus terrain that shrinks the bottom |
| BANDIT | CHESS `chess` | Piece lands, its squares light | (signature) |
| | LUNGE `lunge` | Crouches at an edge in line with you, dashes across, sets off back from where it stopped | A thief's dash; the line comes from a place you can track |
| | PATROL `patrol` | A guard walks the edge, stabbing four squares in; turns back now and then | "Walks a beat": stealth, stay behind or beyond its sight |
| | ★ AMBUSH `ambush` | Four bandits on four walls throw down their lines in numbered order | Read an order of four lines, the first aimed at you |
| SNAKE | SHADOW `shadow` | Orbiting lantern, hide behind pillars | (signature) |
| | TAILING `tailing` | Its head follows your exact tracks, slower than you | "Follows you a while": keep moving, never double back |
| | BURROW `burrow` | A harmless mound tunnels after you; when it stops, a 3x3 burst | React to a stop, not to a light |
| | ★ LANTERN TOSS `toss` | The lantern lands inside the box among four pillars and flares; shade from a point inside | The lantern, used up close |
| ROCK | RHYTHM `rhythm` | Stomp patterns on the beat | (signature) |
| | REVERB `reverb` | Shows two (three) stomps a beat each, then they land again in the dark, same order | Rhythm as memory |
| | RUMBLE `rumble` | Pebbles on you (move), then every square but yours shakes (hold still) | A rock that stays put asks you to stay put |
| | ★ CASCADE `cascade` | A chain of stones falls along a winding path toward you, the next few squares cracked ahead | A landslide; side-step a moving path |

### B2F — a second rule on top

| Kind | Attack | How it works | Why it fits |
| --- | --- | --- | --- |
| SPITTER | SPIT `spit` | Globs down lanes | (signature) |
| | SPRINKLER `sprinkler` | Spins in the middle; globs fly out along eight directions in turn | Spitting turned radial; a rotating gap |
| | BUBBLES `bubbles` | Bubbles rise slowly with a sway and pop in a plus where a ring shows | Slow drifting targets to read |
| | ★ HOSE `hose` | A stream sweeps lane by lane and breaks for a breath; cross in the break | A wall you cross in time, not in space |
| PICKPOCKET | TRAPS `traps` | Traps flash then hide | (signature) |
| | SHELL GAME `shellgame` | Three cups shuffle; the one that flashed first blows a 3x3 | Sleight of hand; follow one |
| | TRIPWIRE `tripwire` | Wires across rows and columns snap along their length when stepped on; grabs at your square push you to move | Triggered by you |
| | ★ SWITCH `switch` | Swaps you to a marked square; traps spring around where you land | It moves you; react on arrival |
| LOOKOUT | CROSSFIRE `crossfire` | Bolts down rows and columns | (signature) |
| | SEARCHLIGHT `searchlight` | A 3x3 light wanders; if it finds you, bolts down your row and column | Being seen is the danger |
| | ARROW RAIN `arrowrain` | A curtain of arrows sweeps across, holes alternating column to column | Zigzag with a sweep |
| | ★ SNIPER `sniper` | A crosshair tracks you, stops, fires; two at once later | Juke at the moment it locks |
| ADDER | SLITHER `slither` | Chases you | (signature) |
| | SIDEWINDER `sidewinder` | A zigzag band crawls across; ride its bends up and down | Move with the shape |
| | STRIKE `strike` | Coils, strikes three squares at you, slithers on, coils again | Wind-up and lunge from a moving body |
| | ★ EGGS `eggs` | Eggs count down, hatch into snakelets that dart straight at you | Several timers, then lines |
| PEBBLES | ROCKFALL `rockfall` | Stones stay in the way | (signature) |
| | SKIPPING STONES `skipping` | Stones skip across, landing every other square | Stand between the skips |
| | SLINGSHOT `slingshot` | An aim line swings from an edge, locks, fires down its whole length | Watch the swing, move at the lock |
| | ★ CAGE `cage` | Stones fall in a ring round you with one gap, then the middle drops | Get out before it closes |

### B3F — the safe place moves

| Kind | Attack | How it works | Why it fits |
| --- | --- | --- | --- |
| OOZE | PUDDLES `puddles` | Puddles stay | (signature) |
| | MOULD `spread` | Grows square by square toward you, each new square shown a step ahead; now and then the square it takes is yours, with the squares beside you lit till a moment before; then it dries | Spreading terrain |
| | SLICK `slick` | Shiny strips glide you on in the way you were going until you are off them (they are redrawn every few seconds); drops fall on your square, often with the squares beside you lit till a moment before | Changes how you move |
| | ★ DIVIDE `divide` | Two halves close in on you from either side, turning toward you as they go; one next to you throws itself onto your square; where they meet they splash 3x3 | A pincer |
| DUELIST | QUEEN `queen` | Queen lines | (signature) |
| | FEINT `feint` | A real line (with its piece) and a thin flickering feint warn through your square; the feint never lands, so stay on it | Read the tell |
| | WHIRL `whirl` | A blade three squares out each way spins round the duelist, an eighth of a turn at a time, as it steps toward you; a blade over you may shut the squares beside you till a moment before | A short rotating blade on a moving pivot |
| | ★ CHECKMATE `checkmate` | A rook, bishop, rook and bishop land and their lines stay; then the queen takes every square you could still stand on but one, within two steps of you | Space shrinks to one answer |
| GAZER | GAZE `gaze` | Lighthouse beam | (signature) |
| | MIRRORS `mirrors` | A beam bounces off three mirrors; its path shows as a thin line, the mirrors turn between shots, and a beam over you may shut the squares beside you till a moment before | Geometry to read |
| | BLINDSPOT `blindspot` | Burns everything but the squares right beside the eye, each part shown as long as it takes to reach them; the eye opens a step or two from you | Safe means close |
| | ★ MEDUSA `medusa` | A gaze sweeps rows and columns round the middle while the squares you leave turn to stone behind you (never closing you in; they crumble) | Every step costs room |
| COBRA | VENOM `venom` | Ring with a gap | (signature) |
| | HOOD `hood` | A cone of spit from an edge, lined up with you, widening every other row; cones overlap | A shape that widens |
| | ACID `acid` | A diamond pool opens on you ring by ring and shrinks back from the edge; its whole size shows; it may shut the squares beside you first | Timing the size |
| | ★ CONSTRICT `constrict` | Rings of its body close round a square two or three steps from you, outermost first, and stay; the square at the heart is never taken | A path in under pressure |
| BOULDER | ROLL `roll` | Boulders roll across | (signature) |
| | SLAM `slam` | Lands 3x3 on you, then the ring round it a beat later (never on quite the same beat) | Out, then back in |
| | CAROM `carom` | A boulder strikes a resting stone, which rolls off at a right angle toward you, its path shown as a thin line; the next starts while it rolls | A bent path to predict |
| | ★ STAMPEDE `stampede` | Waves down every lane but one; the free lane is never the one you stand in and shifts a square each wave; a free lane a step from you may be lit till a moment before | Follow the gap |

### B4F — two things at once

| Kind | Attack | How it works | Why it fits |
| --- | --- | --- | --- |
| SPLITTER | SPLIT `split` | Lands big, splits four ways | (signature) |
| | SCATTER `scatter` | Lands in a plus on you; four daughters land two squares out as the diagonals burn, then each throws four glints at its corners and the middle burns again; every landing shows from the one before | Fractal landings |
| | PING-PONG `pingpong` | Two halves bounce, one along a row and one up a column, a square a step with a short tail; at each end the lane may move over to your line | Two oscillators |
| | ★ REUNION `reunion` | Four blobs rush in along a row and a column from the walls to a point beside you, all arriving together, then it bursts as a 3x3 and four diagonal rays; the knight's-move squares are never lit. A second meeting follows when it presses | Split in reverse |
| SAPPER | BOMBS `bombs` | Countdown crosses | (signature) |
| | LONG FUSE `longfuse` | Fuses are laid from the walls to bombs beside you (often on you), three to a volley, each thin and lit a square at a time by a spark; a bomb shows only as the spark nears it | Track a path to its end |
| | STICKY BOMB `sticky` | Every beat two bombs stick where you stood a moment ago; each counts down and blows along its whole row and column, the arms showing only a moment before | A hazard you carry |
| | ★ THE BIG ONE `bigone` | A huge bomb is set down near the middle; its blast takes every square within four steps, its outer ring showing last, and splinters strike your row or column just after it; one bomb at a time, the next as the last blows | Distance, not lines |
| TWINHEAD | TWIN LANTERNS `twin` | Two lanterns in turn | (signature) |
| | MIRRORED `mirrored` | Every drop lands on you, in a plus, and on your reflection through the middle of the box | Two heads, symmetry |
| | BRAID `braid` | Four bodies three squares wide, two pairs weaving down and up about your column, cross and part; each shows one row ahead | Two interleaved paths |
| | ★ HYDRA `hydra` | Heads grow on the walls, each breathing down its line in turn, the first aimed down your own; three in the first wave, one more each wave, up to five | More heads |
| QUAKESTONE | QUAKE `quake` | Rings from a stomp | (signature) |
| | FAULT `fault` | A jagged crack runs beside you and the side of it that tilts drops, its squares along the crack showing last; as it lands a new crack beside where you now stand shows the next side, four in a run | Pick the side |
| | SINKHOLE `sinkhole` | A hole opens a few squares off, grows a ring at a time, and pulls you a square toward it every beat (never onto a square already burning) | Walk against a pull |
| | ★ SPLINTER `splinter` | Cracks race out from a point beside you along three of the four axes and sprout side cracks as they go; two stones one after the other when it presses | A tree of lines |
| CRUSHER | CRUSH `crush` | Walls close in | (signature) |
| | PISTONS `pistons` | A piston to every row (and then every column) punches out from a wall to a different length, fist at its tip; the lines beside you always reach you; the volleys come close together | Machinery, per row |
| | STAMP `stamp` | A plank through a point beside you turns an eighth of a turn as a faint ghost that hurts nobody, then slams three squares wide in the next position round; its middle shows early, its edges last | Read a rotating shape |
| | ★ GEARS `gears` | Two gears turn their teeth between the rows-and-columns and the diagonals every beat, one in the position the other is not; the hubs always burn, and the next position shows as the last lands | Rotating machinery |

### B5F — everything at once

| Kind | Attack | How it works | Why it fits |
| --- | --- | --- | --- |
| BROOD MOTHER | BROOD `brood` | Babies hop after you | (signature) |
| | SWARM `swarm` | A flock swoops after you with momentum and overshoots | Inertia to exploit |
| | FEEDING TIME `feeding` | Food drops; babies dash straight at it; catch it first | A lure, lines to the food |
| | ★ EMBRACE `embrace` | Mother (3x3) hops after you while her babies circle her | Big chaser with an orbit |
| TIDE | TIDE `tide` | One island | (signature) |
| | RIPTIDE `riptide` | A current shoves you a square toward the surf each beat | Walk against a push |
| | BREAKERS `breakers` | Waves rush up from one side to a foam line, then pull back | Read how far it reaches |
| | ★ MAELSTROM `maelstrom` | A pinwheel of water turns round the middle | Move with a rotation |
| CAPTAIN | PAWNS `pawns` | Marching ranks | (signature) |
| | BROADSIDE `broadside` | Cannons fire down the line, one after another | A ripple of shots |
| | ORDERS `orders` | An arrow shows; on the beat every square but the one it points you to fires | Obey on the beat |
| | ★ BOARDING `boarding` | Hooks land, ropes span the box, the crew charges down them | Lines that appear, then fire |
| HYPNOCOIL | HYPNOSIS `hypno` | Mirrored controls | (signature) |
| | VERTIGO `vertigo` | The keys turn a quarter each beat (a compass shows) | Controls that change |
| | PENDULUM `pendulum` | A swinging arc sweeps across | Hypnotic sweep |
| | ★ DOPPELGANGER `doppel` | Your double moves the opposite way; don't meet it | You steer the hazard |
| GOLEM | FISTS `golem` | Fists on the beat | (signature) |
| | CLAP `clap` | Two hands sweep in from both walls and clap in the middle | Pincer on the beat |
| | TOPPLE `topple` | It falls over: a long body lands, the shadow growing from its feet | Big slow area |
| | ★ BARRAGE `barrage` | A fist every beat where you are going if you keep going | Change direction |

## Fairness and tests

`tools/kinds_test.gd` plays every attack and fails one that warns your square less than 300 ms ahead, leaves no way off it at five
steps a second, lights the whole box, walls you in or plays differently on the same seed. `tools/attacks_test.gd` checks the turn
rule above and plays every attack on its floor's pace with `tools/dodge_bot.gd`: sharp hands are hardly hit, hands 170 ms late can
still play it, standing still is hit at least about once a dodge and never more than five times, and a deeper floor's new attacks
are no easier for a novice. `tools/attack_shots.gd` takes a picture of each, early (the demonstration) and later.
