# A monster's four attacks

Every kind of monster (`data/kinds.json`, five to a floor) has four attacks: its **signature**, the one it always had, and three
more around the same idea. `attacks` in its line lists them, signature first and **trump** last; `genre` stays the signature, so
an old save and anything that only knows one attack still work. Each attack is a file in `src/rules/minigames/` registered in
`MINI_GAMES` (`src/rules/dodge_run.gd`), with its name and one-line rule in `data/encounter.json` `genres`.

The rule for a new attack: it is a different way of dodging, not the signature redrawn. What you watch (a shape, a moving thing, a
beat, a memory), where you stand (away, in a gap, close in, still) and when you move (at once, on the beat, after a stop) differ
from the kind's other three. B1F has one thing to read at a time; deeper floors add a second threat, a moving safe spot, two
things at once, and at the bottom a chart to learn. How hard each presses is below.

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

★ = trump. Every attack is the square-stepping kind: one verb, the arrows, and squares that light before they hurt.

## How hard: the floor and the heat

How hard an attack presses comes from two things.

- **The floor.** The pace rises 0.12 a floor (`src/rules/pace.gd`: B1F 0.72, B5F 1.20), and the tuning targets below rise with it.
- **The heat** (`src/rules/hostility.gd`): how hostile the run is to this monster, 0 to 1.
  - It starts at 0.5 (neutral).
  - The ROUTE adds up to ±0.2 by how many you slew of all you finished, counted fully once six fights are done.
  - Each rank of its clan's anger (ANGRY, FURIOUS, ENRAGED) adds 0.07; each rank of its favour (FRIENDLY, TRUSTED, DEVOTED) takes 0.07 away.
  - Cold halls add up to 0.08 and beloved ones take 0.04 away.
  - An angry monster adds a little; a friendly or frightened one takes a little away.
  - EASY DODGE takes 0.25 away.

  The heat scales the dodge's pace from ×0.8 (a friend's run) through ×1.0 to ×1.2 (the hate route), so the same attack comes
  denser and faster as the run turns on you. The box's frame glows from ink toward the warning colour above neutral; nothing says
  it in words. `route=hate|neutral|kind` sets the heat outright, for the test room.

Three things hold every attack to its difficulty:

- **Read time.** A hazard is drawn at most `216 / pace` ms before it lands, so about 300 ms on B1F and less below. It is never
  drawn later than stepping clear takes: 300 ms for one step, plus 200 ms for each further step to a square nothing else lands on
  meanwhile (`DodgeRun._bite`). What it lights still lands when it would; it is only drawn later.
- **A chart to learn.** In the game an attack's randomness comes from a seed of its own, so it plays the same chart every time
  you meet it, and practice pays (`DodgeRun.chart`).
- **The top: the hate route's B5F.** Every B5F attack is a fixed chart (`src/rules/beat_chart.gd`): its squares don't follow
  you, and its beat stretches with the dodge's speed. On the hate route (pace 1.44) it plays like an All Perfect on a Phigros
  IN 15 chart:
  - the best path takes no hit;
  - every step landing anywhere within ±80 ms of the middle of its safe moment clears it;
  - 120 ms late is hit;
  - its busiest second asks for 8 or more steps.
  A neutral run plays the same chart slower and wider, and a friend's slower still.

The tuning targets are for the sharp hands of `tools/dodge_bot.gd`: they see 200 ms late and decide every 120 ms. Each is the
mean number of hits a dodge, on a neutral run, for every attack on the floor, signature included.

| Floor | Sharp hands, neutral |
| --- | --- |
| B1F | 0.25 to 0.80 |
| B2F | 0.45 to 1.05 |
| B3F | 0.65 to 1.30 |
| B4F | 0.85 to 1.55 |
| B5F | 1.00 to 1.80 |

The B5F cap is what a whole fight there leaves you alive with. A hero who gets to B5F, after two fights and a champion a floor,
is level 5 with 28 health and strikes for 12; B5F's toughest kind lasts 5 dodges.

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
| | SPRINKLER `sprinkler` | Spins in the box and creeps toward you; three globs fly out down three of its eight lines a little apart each turn; it sometimes turns back | Spitting turned radial; the lines that are safe keep moving |
| | BUBBLES `bubbles` | Bubbles rise one square at a time, drifting toward your column, and pop in an X (the square and its four diagonals) | Slow drifting targets to read |
| | ★ HOSE `hose` | A jet sweeps five lanes in from one edge, breaks a moment, then sweeps from the opposite edge (and across the other way after two): cross to the dry side in the break | A wall you cross in time, not in space |
| PICKPOCKET | TRAPS `traps` | Traps flash then hide | (signature) |
| | SHELL GAME `shellgame` | Three cups shuffle; the ball's cup blows an X on its square, then the four squares beside it a beat later | Sleight of hand; follow one |
| | TRIPWIRE `tripwire` | Short wires across rows and columns snap along their length when stepped on; a hand grabs your square and two beside it, leaving a wire square open, then a second hand falls on that one | Triggered by you |
| | ★ SWITCH `switch` | Swaps you to a marked square (an arrow beside it shows the way out); the traps round where you land spring, all but that way out | It moves you; react on arrival |
| LOOKOUT | CROSSFIRE `crossfire` | Bolts down rows and columns | (signature) |
| | SEARCHLIGHT `searchlight` | A 3x3 light wanders toward you; if it finds you it goes out and bolts come down your row, then your column | Being seen is the danger |
| | ARROW RAIN `arrowrain` | A curtain of arrows sweeps across, a hole in every column jumping two rows each time; the next sweep, across the other way, starts before this one ends | Zigzag with a sweep |
| | ★ SNIPER `sniper` | A crosshair creeps toward you, stops, and fires a burst of three along the way it came; a second one joins soon | Juke at the moment it locks |
| ADDER | SLITHER `slither` | Chases you | (signature) |
| | SIDEWINDER `sidewinder` | A zigzag band two squares thick crawls across, bending as it goes; a new one follows before it is gone | Move with the shape |
| | STRIKE `strike` | Coils, strikes three squares at you, slithers on, coils again | Wind-up and lunge from a moving body |
| | ★ EGGS `eggs` | Eggs count down, hatch into snakelets that dart straight at you | Several timers, then lines |
| PEBBLES | ROCKFALL `rockfall` | Stones stay in the way | (signature) |
| | SKIPPING STONES `skipping` | Two stones skip across opposite ways, landing every other square with a bar three squares tall; the squares between are safe | Stand between the skips |
| | SLINGSHOT `slingshot` | An aim line swings from an edge, locks, fires down its whole length | Watch the swing, move at the lock |
| | ★ CAGE `cage` | Stones fall in a ring round you with one gap and stay, then the middle drops, then the gap itself: go through it and on | Get out before it closes |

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

On the hate route (speed from 1.2) B4F's attacks also squeeze: the squares beside you that an attack leaves clear stay lit until a moment before it lands (`AttackKit.hold`, a shorter moment the faster the dodge runs), so the same attack is hit more as the run turns hostile.

### B5F — everything at once

B5F is played like the hardest chart of a rhythm game. Every B5F attack is a **fixed chart** (`src/rules/beat_chart.gd`): what lands
is the same whatever you do, the same on every meeting, so it can be learnt. A chart forces one square a beat: each beat lights what
is near you but for the next square of the route, so you step on the beat. Two lighting styles: **hole** (every square but a pocket
of two, where you are and where you go next) and **plus** (the four squares round you, and yours, all but the next). A chart's
rhythm is runs of beats in one style: a few slow, a quick run of plus beats, a second run of them, and the hole run at the end at
the fastest beat. A beat is drawn only once the one before it has landed: two hole beats drawn together leave one square dark, and
three would leave none, so what is read ahead is the mark on the next square of the route, shown a couple of beats early (never under
300 ms), and the bots and the fairness checks read each beat from its mark (its `read`). The beat is given at the hate route's speed and stretches for a calmer
run, so a friend's B5F plays the same chart slower; it never plays faster than that, however hard a champion presses. Each attack is its own **route** (the squares the clear one goes through, from
the middle) and its own mark on the square to step into:

| Kind | Attack | The chart's route | Why it fits |
| --- | --- | --- | --- |
| BROOD MOTHER | BROOD `brood` | The clear square goes round the box in blocks, across and down and back, an egg on it | The babies hop; the one place they have left |
| | SWARM `swarm` | A zig-zag across the box, an arrow on it | The flock swoops back and forth |
| | FEEDING TIME `feeding` | Out along the arms of a cross, round the edge and back, a morsel on it | The lanes to the food |
| | ★ EMBRACE `embrace` | Round the ring of sixteen about the middle, quicker every lap | The mother with her babies circling |
| TIDE | TIDE `tide` | The island hops a block at a time | One island |
| | RIPTIDE `riptide` | Long runs along the rows, one way and then the other | A current |
| | BREAKERS `breakers` | Up one column and down the next | Waves up and back |
| | ★ MAELSTROM `maelstrom` | A spiral out from the middle | A whirlpool |
| CAPTAIN | PAWNS `pawns` | Down a column and up the next | Marching ranks |
| | BROADSIDE `broadside` | Along each row in turn, down the box | A ripple of cannon |
| | ORDERS `orders` | Square turns on the beat | An arrow, obey it |
| | ★ BOARDING `boarding` | Along the edges, a hook where it turns | Ropes edge to edge |
| HYPNOCOIL | HYPNOSIS `hypno` | A spiral in, with left and right turned round | Mirrored controls |
| | VERTIGO `vertigo` | Round the middle while the keys turn a quarter every beat (a compass shows UP, an eye the next square) | Controls that change |
| | PENDULUM `pendulum` | A wide arc from side to side | Hypnotic sweep |
| | ★ DOPPELGANGER `doppel` | A figure of eight about two centres | Your double does the opposite |
| GOLEM | FISTS `golem` | A fist stamps, marching | Fists on the beat |
| | CLAP `clap` | Out to a wall, along it and back across | The hands close in |
| | TOPPLE `topple` | Down a column and along the floor | The long fall |
| | ★ BARRAGE `barrage` | A staircase across the box | A fist every beat on the line you are going |

How hard it is (`tools/attacks_test.gd`): on the hate route the best path takes no hit, every step has a window of about 200 ms
(never under 160) so landing anywhere within 80 ms of its middle is safe, 120 ms late breaks it in most dodges, and its busiest
second asks for 8 or more steps. The late hands are hit more on B5F than anywhere else; the sharp hands, reading the marks, now
clear most charts, so the charts are to be rebalanced (issue #376).

## Fairness and tests

`tools/kinds_test.gd` plays every attack, up to a B5F champion's speed (held to `DodgeRun.SPEED_MOST`). It fails an attack that:

- warns your square less than 300 ms ahead;
- leaves no way off it at five steps a second;
- lights the whole box;
- walls you into fewer than four squares;
- plays differently on the same seed.

`tools/attacks_test.gd` checks the turn rule above, then plays every attack on its floor's pace with `tools/dodge_bot.gd`. It
checks that:

- the sharp hands are hit within the floor's range above;
- hands 170 ms late are hit at least 0.3 more;
- standing still is hit at least 1.5 times and more than the late hands.

It also plays each attack on a friend's run and on the hate route, and checks the curve:

- each floor's load (the sharp and late hands' hits together) never drops as the heat rises;
- every floor is harder than the one above, for a novice and for the sharp hands;
- the hate route's B5F carries the most load of the game;
- a friend's B1F carries the least.

Until B5F's charts are rebalanced (#376, `CHART_REBALANCE` in the test) B5F is held to the late hands in these: its sharp hands'
floor is 0, it is harder than B4F and the hate route's B5F the hardest point for the late hands, and a friend's B1F is the
gentlest of the floors above it.

On B5F it adds the All Perfect checks (`_perfect`) and a whole fight's survival (`_survives_b5f`). `pace=`, `shown=`, `only=` and
`seeds=` try other settings. `tools/attack_shots.gd` takes a picture of each attack, early (the demonstration) and later.
