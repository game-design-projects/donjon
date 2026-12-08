# Games, and the monsters that bring them

Every game is a row of one table, `data/minigames.json` `games`, and is played one way: its rule in `src/rules/minigames/`, its
picture in `src/view/minis/`, its bot in `src/rules/mini_bots/`, a WATCH / PLAY card, a level from 1 to 5 (`rules/stakes.gd`),
stars for doing it right, and a stand in the test room. Some are shared, and a fight's shared turns bring them; the rest each
belong to one kind of monster (`monster` in the row), which brings them on its own turns.

Every kind of monster (`data/kinds.json`, five to a floor) fights with four things: its **signature attack**, the dodge it always
had and keeps as it is, and **three games of its own**. A game is not a pattern of lit squares: it has its own
rule, its own picture (`src/view/minis/<id>.gd`), its own keys where it needs them (`static func key`), its own bot
(`src/rules/mini_bots/<id>.gd`) and a scripted demo for its WATCH / PLAY card (one or two right moves, then one mistake and what
it costs). It is played with the arrows only, lasts about as long as a mini-game (5 to 9 s), costs a few hits at most when played
badly, and runs at a level from 1 to 5 by the same rule as the mini-games (`rules/stakes.gd`).

The test for a game: what the player **does** (the verb) is not what anyone else in the game does, and it comes from the monster's
nature or its `note`. The check table at the end lists every verb once.

Banned for every new game: rhythm (anything judged against a beat) and arrow prompts (press the arrow shown, in time, in order, or
repeat a sequence).

## Which game comes

**Which game comes.** Every game is a row of one table (`data/minigames.json` `games`); a row with a `monster` is that kind's own, the others are shared. A fight's turns take turns: every second turn is a shared game, chosen among those this floor has reached, the run's least played first and never the one just played (leaning to a game to play with a monster that likes you, a test from one that is angry). Every other turn is the monster's own, from its four (`data/kinds.json` `attacks`): its signature attack, then its first game, then its second, then round those three; its third game, its trump, comes the first own turn it fights at half its health or less, and is in the round from then on (a friendly monster holds its trump back, and a clan's elite brings it out on its fourth own turn whatever its health). A champion's own turns go round its floor's signatures, then its own attack, then its floor's trumps. In the test room a monster goes round all four, and every game has a stand; `attack=N` makes every turn a monster's Nth, and `mini=<id>` makes every shared turn that game.

The monster's `cornered` turn is saved; an old save's monster has its kind's four. The rule is in `rules/attacks.gd` and
`rules/stakes.gd`.

## The 16 shared games, audited by what you do

| Mini-game | What you actually do | Verb | Verdict |
| --- | --- | --- | --- |
| gates (WALLS) | Be at the gap of a wall flying in | dodge to a gap | **Replace** (same verb as the attacks CRUSH and VENOM). Its script stays for the dragon's trial only. New: **MAGNET** |
| stars (STARS) | Walk to falling stars, avoid splashes | catch | Keep |
| dance (DANCE) | Be on the moving pad when the beat lands | rhythm (position) | **Replace** (rhythm cluster). New: **ICE RINK** |
| beats (DRUMS) | Press a lane's arrow as its note crosses the line | rhythm (arrow lanes) | **Keep, the one rhythm game**, now charted from the fight's own music (below) |
| guard (SHIELD) | Turn the shield to the side a bolt comes from | block / face | Keep |
| fuses (SNUFF) | Run to the bomb whose fuse is shortest | prioritise targets | Keep |
| bite (THE LINE) | Pull on the real bite, never on a nibble | go / no-go reflex | Keep |
| leap (LEAP) | Jump over stones, stay low under beams | jump | Keep |
| echo (ECHO) | Play back a sequence of lit pads | repeat a sequence (arrow prompt) | **Replace** (arrow cluster). New: **ODD ONE** |
| dash (RUNAWAY) | Turn a runner that never stops | steer | Keep |
| sigils (SIGILS) | Press a shown row of arrows in order | arrow prompt | **Replace** (arrow cluster). New: **SHUFFLE** |
| freeze (HOT AND COLD) | Still on blue, moving on orange | stop / go | **Replace** (same verb as STATUES). New: **BALLOON** |
| statues (STATUES) | Walk while the eye is shut, freeze while it is open | stop / go | Keep |
| volley (VOLLEY) | Shoot falling things from the bottom row | shoot | Keep |
| dig (DIG) | Chip rock to tunnel down before the roof lands | dig | Keep |
| sway (TIGHTROPE) | Lean against the wind on a rope | balance | Keep |

Overlaps found: the arrow/rhythm cluster (dance, beats, echo, sigils, and ROCK's signature RHYTHM); the stop/go pair (freeze,
statues); gates against the attacks' "get to the gap" (CRUSH, VENOM). Near ones kept apart on purpose: bite (react to a true cue)
and statues (stop while watched) differ in what you wait for; stars (catch) and fuses (prioritise) differ in that a fuse costs you
if left.

The replacements:

| New mini-game (replaces) | What you do | Verb |
| --- | --- | --- |
| MAGNET `magnet` (gates) | Your soul is a magnet: an iron ball in line with you rolls a square toward you after a step toward it (or into its line), away from you after a step away, and by itself if you dawdle; lure it onto its pad, and a ball that reaches you clamps on (a hit) | attract and repel |
| ICE RINK `icerink` (dance) | Every step slides you until a rock or the edge stops you; reach the star before it melts; stopping on thin ice cracks it under you (a hit) | slide to a stop |
| ODD ONE `oddone` (echo) | Shapes all alike but one (smaller, turned, a notch missing): walk onto it; a wrong one pops (a hit) | spot the odd one |
| SHUFFLE `shuffle` (sigils) | A 3x3 picture with one gap, you the gap: slide its tiles back into place before time runs out (a hit) | reorder tiles |
| BALLOON `balloon` (freeze) | Up pumps the balloon (bigger past the ring pays more), down cashes in; it pops somewhere above the ring, where you never know (a hit) | gamble |

## Rhythm: one game, on the fight's own music

The music a fight plays is Abdulla's fight themes (`music-set`, on by default: `set-fight.ogg` for a monster, `set-boss.ogg` for
a champion, `set-final.ogg` for the last), rendered from MIDI with FluidSynth; the MIDI ships beside the renders in
`tools/music/music-set/`. (The per-place tunes in `assets/audio/music/` are `tools/music/build-themes.py` renders; a fight plays
them only with `no-music-set`.) Measured on the shipped files (librosa 0.11.0): set-fight 172 BPM (tracked as 86.1), its beat
grid within 7.7 ms (SD) of a straight line; set-boss the same tempo, 9.8 ms; the MIDI's notes land on onsets measured in the
audio at a lag of +2 ms, 93 to 100% of the kettle's and the strings' within 20 ms.

So DRUMS stays, the only rhythm game, and plays to that music:

- Its charts (`data/charts/<track>.json`) are written from the tune's MIDI by its layers, not by beat positions
  (`tools/music/chart_from_midi.py`): level 1 what a listener claps on (every kettle stroke and the bass line's strongest
  attacks), 2 adds the theme's main rhythm (its long notes and phrase starts), 3 the whole theme, 4 the counter-line (high
  strings, the choir), 5 two layers striking together as two lanes. The theme takes the lanes by pitch, so the chart has the
  tune's shape. Every chart note is within 20 ms of a MIDI note and of an onset measured in the shipped `.ogg`
  (`tools/charts_test.py`); a note that can't be heard there is left out.
- A game plays the stretch of the chart coming up in the music when its card is sent, and judges each press by the music
  player's own clock (`Music.battle_clock`: playback position, time since the last mix, less the output latency), fed every
  frame by the dodge stage. A fight playing a tune with no chart switches its music to the fight theme for it.
- ROCK's signature RHYTHM stomps on the same chart's level 1 (level 2 when the foe presses hard) when the music is charted, and
  keeps its own beat when there is none; it never changes the music.

So five mini-games are replaced, not six.

## Every kind's own games (75)

### No numbers, no colours to tell apart, short enough for a turn

- Nothing is read as a number or a word: quantities are piles, lengths, sizes and tilts you see (SCALES weighs pebbles of visible
  sizes and the pan tips; MORE OR LESS flashes two heaps; the bars that run down show how long is left).
- No game asks you to tell colours apart or mix them: where two things differ, they differ in shape or size (GUMBALLS sorts round
  from square, SWAP THREE matches shapes, DISGUISE matches hats by shape).
- Every game fits a fight turn (5 to 15 s) at every level. The planning games are tiny: PILE-UP is 2 babies at level 1 and 3 from
  level 3; BATTLESHIP a 4x4 sea with one 2-long ship, two from level 3, ten shots (thirteen against two ships); MINESWEEP a strip 3 wide and 5 long, its
  clues drawn as dots, not digits; GRAND TOUR 3 flags, 5 at level 5; HEAVE one stone, two from level 3.
- A planning game's bot also has `static func slip(run, t) -> String`, its one scripted mistake for the WATCH demo (the generic
  slips, idle, opposite, toward and mash, can't make a puzzle go wrong in 4.5 s).

Changed after review: LOOT became RICOCHET and KNOT became HOME (both were too slow to read in a turn), COUNT became LEVER (it counted), PRISM became SHADOW PLAY (it mixed colours), SUM became SPLIT SHOT (it
added numbers); GUMBALLS, SWAP THREE and DISGUISE tell things apart by shape, not colour.

### B1F

| Kind (note) | Game | What you do | Verb | Why it fits |
| --- | --- | --- | --- | --- |
| SLIME (Drifts about and rains goo.) | MERGE `merge` | Tilt the box: every blob slides to the wall; two the same size merge. Make the big one | tilt and merge | Slimes are blobs that run together |
|  | STUCK `stuck` | You're stuck in goo: rock left-right-left fast to pull free before the drop lands | wriggle (alternate) | Goo holds you; you wriggle out |
|  | SLIME TRAIL `trail` | Your trail is goo: cover every square before the first ones dry | cover every square | It drifts about, leaving slime |
| | ★ trump: **SLIME TRAIL** | | | |
| GUMDROP (Never stops bouncing.) | JUGGLE `juggle` | Gumdrops bounce on your head: get under each before it hits the floor | keep aloft | Never stops bouncing |
|  | SWAP THREE `swapthree` | Swap two neighbouring sweets; three of a shape in a line pop | match three | Candy |
|  | GUMBALLS `gumballs` | Flip the chute so each gumball rolls into the jar of its shape (round or square) | sort | A gumball machine |
| | ★ trump: **GUMBALLS** | | | |
| BANDIT (Walks a beat and fights like a chess piece.) | RICOCHET `ricochet` | Walk the floor and throw a knife on the slant (up: to the right, down: to the left); bank it off a side into the purse, past the crates (changed: was LOOT) | bank a shot | A thief's knife and a purse to cut |
|  | GETAWAY `getaway` | Guards take a step each time you do: reach the door without one reaching you | evade step by step | Walks a beat, and gets away |
|  | SHELL GAME `shellgame` | Follow the coin's cup as they shuffle, then pick it | track | A street thief's trick |
| | ★ trump: **SHELL GAME** | | | |
| SNAKE (Follows you a while, then fights with a lantern.) | HOME `home` | You are a long snake, your body following your head: crawl all of you into the burrow before the hawk's shadow reaches you (changed: was KNOT) | move a long body | A snake going to ground |
|  | CHARM `charm` | Keep your flute under its swaying head | pursuit tracking | Snake charming |
|  | LANTERN HUNT `lanternhunt` | In the dark, only your lantern's little light shows: find the eggs | search with a small light | It fights with a lantern |
| | ★ trump: **LANTERN HUNT** | | | |
| ROCK (Stays put and stomps on the beat.) | HEAVE `heave` | Push the stones onto the marks (they only push, never pull) | push puzzle | Stones to move |
|  | CAIRN `cairn` | A stone slides back and forth: drop it on the pile; what hangs over falls off | drop to align | Stacked stones |
|  | LEVER `lever` | Slide the stone under the bar until the bar tips the boulder off the hole (changed: was COUNT) | lever | A rock that won't move by hand |
| | ★ trump: **LEVER** | | | |

### B2F

| Kind (note) | Game | What you do | Verb | Why it fits |
| --- | --- | --- | --- | --- |
| SPITTER (Spits globs down the lanes.) | SPLAT ART `splatart` | Spit on the squares to copy the picture beside the box | copy a picture | Spits where it means to |
|  | FILL `fill` | Hold the jar under the spit and pull it away at the line, not over | stop at a level | Spits globs |
|  | BARRICADE `barricade` | Push crates into the lanes before the globs come down them | defend lanes | Spits down lanes |
| | ★ trump: **BARRICADE** | | | |
| PICKPOCKET (Hides traps, and you have to remember where.) | PAIRS `pairs` | Turn over the stolen things two at a time; find the pairs | pair memory | Remember where things are |
|  | KEYRING `keyring` | Pick the key whose teeth fit the lock | match a shape | A thief's keys |
|  | DISGUISE `disguise` | A guard's eye sweeps the crowd: change your hat to the shape of those around you before it reaches you | blend in | A thief in a crowd |
| | ★ trump: **DISGUISE** | | | |
| LOOKOUT (Fires bolts down rows and columns, two at a time.) | RANGE `range` | Set the range marker to where the target stands before the bolt flies | estimate a distance | A lookout judges distance |
|  | CROSSING `crossing` | Cross the yard: bolts fly along the rows, some each way | cross traffic | Fires along rows |
|  | WATCH `watch` | Figures on the horizon; one is new each time. Point at the new one | notice the change | A lookout watches |
| | ★ trump: **WATCH** | | | |
| ADDER (Slithers through the box after you.) | FROG `frog` | Catch the frog: it hops away from you | tag a runner | Slithers after you |
|  | BURROWS `burrows` | Stamp a burrow and it and its neighbours flip. Shut them all | toggle puzzle | Snake holes |
|  | AMBUSH `ambush` | A mouse runs behind the grass: strike as it reaches you | anticipate | An adder lies in wait |
| | ★ trump: **AMBUSH** | | | |
| PEBBLES (Drops stones that stay in your way.) | STEPPING STONES `stepping` | See which stones hold, then cross on them | path memory | Stones that stay |
|  | SCALES `scales` | Put pebbles (big and small, you see which) on the pan until it hangs level | balance a sum | Pebbles of different weights |
|  | MOSAIC `mosaic` | Put in the missing pebbles so the pattern is whole | complete a pattern | A pebble mosaic |
| | ★ trump: **MOSAIC** | | | |

### B3F

| Kind (note) | Game | What you do | Verb | Why it fits |
| --- | --- | --- | --- | --- |
| OOZE (Leaves puddles that stay.) | DAM `dam` | The ooze spreads; you leave walls where you walk. Wall it in | contain | Leaves puddles that stay |
|  | SPONGE `sponge` | Soak up puddles, wring out at the drain; a full sponge is slow, and too many puddles at once floods the floor (changed: the flood is the cost) | manage a load | Puddles to clean |
|  | SMALLEST FIRST `smallest` | Pop the bubbles from smallest to biggest | rank by size | Ooze bubbles |
| | ★ trump: **SMALLEST FIRST** | | | |
| DUELIST (Moves like a queen: rows, columns and diagonals.) | SAFE SQUARE `safesquare` | Queens on the board: stand where none of them reaches | spatial reasoning | Moves like a queen |
|  | FOOTWORK `footwork` | Stay at blade's length as she steps in and out | keep spacing | A fencer |
|  | GRAND TOUR `grandtour` | Move as a queen (an arrow slides you as far as the box goes, two arrows together slide a diagonal): touch every flag in the fewest moves (changed: the eight ways on four arrows) | plan a route | Moves like a queen |
| | ★ trump: **GRAND TOUR** | | | |
| GAZER (Its gaze sweeps the box like a lighthouse.) | MIRRORS `mirrors` | Turn the mirrors so its gaze lands on the crystal | route a beam | Its gaze is a beam |
|  | SHADOW PLAY `shadowplay` | Move the lamp so the pillar's shadow falls on the sleeping one (changed: was PRISM) | cast a shadow | Light, and what it can't reach |
|  | FOCUS `focus` | Turn the lens until the eye is sharp; it says nearer or farther only by its blur | tune by feedback | An eye focusing |
| | ★ trump: **FOCUS** | | | |
| COBRA (Spits a ring of venom round you.) | ANTIDOTE `antidote` | Gather the herbs in the order the recipe shows | gather in order | Venom needs a cure |
|  | TUG `tug` | Pull only when the rope goes slack (it straightens a moment before it tightens); pull against it and you're dragged (changed: any arrow pulls) | pull on slack | A coiling body |
|  | MONGOOSE `mongoose` | Make it strike where a rock is, then bite while it's stunned | bait | Mongoose and cobra |
| | ★ trump: **MONGOOSE** | | | |
| BOULDER (Rolls down the rows.) | CHAIN `chain` | Set the stones so one roll knocks them all down: spare stones, one for each gap in the track, and a fallen stone knocks the next (changed: you set stones, you don't push them) | set a chain reaction | Rolls down the rows |
|  | BRAKE `brake` | It rolls faster downhill: each tap brakes. Stop it on the flag | control momentum | A rolling boulder |
|  | SWITCHYARD `switchyard` | Throw the switches so each boulder rolls into its own hole | route | Rolls along tracks |
| | ★ trump: **SWITCHYARD** | | | |

### B4F

| Kind (note) | Game | What you do | Verb | Why it fits |
| --- | --- | --- | --- | --- |
| SPLITTER (Lands big, then splits four ways.) | SPLIT SHOT `splitshot` | Pick where the big blob lands so its four pieces each hit a target (changed: was SUM) | place for a spread | Lands big, then splits four ways |
|  | ROUNDUP `roundup` | The little ones run from you: drive them into the pen | herd | It splits into little ones |
|  | MORE OR LESS `moreless` | Two heaps of blobs flash: step to the bigger heap | compare quantities | Splits into heaps |
| | ★ trump: **MORE OR LESS** | | | |
| SAPPER (Leaves bombs that tick down.) | DEFUSE `defuse` | Follow the tangled wires: cut the one that runs to the bomb | trace by eye | Bombs |
|  | HOT POTATO `hotpotato` | A bomb lands on you: throw it to a side where nobody stands | redirect | Bombs that tick |
|  | MINESWEEP `minesweep` | Numbers say how many mines touch a square: cross without one | deduce | Hidden charges |
| | ★ trump: **MINESWEEP** | | | |
| TWINHEAD (Two heads, two lanterns.) | BOTH HEADS `bothheads` | One key moves two heads, mirrored: bring one head to each lantern, past walls and pits | two at once | Two heads |
|  | OUTGUESS `outguess` | It bites with one head or the other in a pattern (bitten once in the air first, so you see the habit): hold the guard to the side it bites next | read a pattern | Two heads, one habit |
|  | MIDPOINT `midpoint` | Keep standing half way between its two heads as they move | bisect | Caught between two heads |
| | ★ trump: **MIDPOINT** | | | |
| QUAKESTONE (Stomps, and the floor rings out from where it lands.) | EPICENTER `epicenter` | Rings reach the stones at different times: stand where it began | locate a source | Rings from where it lands |
|  | BRACE `brace` | Stand (up) for a small tremor, crouch (down) for a big one | classify | The floor rings out |
|  | BRIDGE `bridge` | Walking onto a crack lays one of your few planks over it: cross before the cracks open | build a path | The floor cracks |
| | ★ trump: **BRIDGE** | | | |
| CRUSHER (Closes the walls in on you.) | PACK `pack` | Turn and slide the block as it falls so it fills the gap in the wall | pack shapes | Walls closing in |
|  | SQUEEZE `squeeze` | Squash or stretch to the shape of the window in the coming wall | change shape | Squeezed |
|  | FOLD `fold` | The press folds the sheet along a line: pick, from the lines drawn, the fold that puts the marks on the holes | fold in your head | It presses things flat |
| | ★ trump: **FOLD** | | | |

### B5F

| Kind (note) | Game | What you do | Verb | Why it fits |
| --- | --- | --- | --- | --- |
| BROOD MOTHER (Her babies hop after you.) | NURSERY `nursery` | The babies hop after you in a line, a square a beat: lead them over the rocks to their beds, and no faster than they hop or the line snaps (changed: the leash) | escort | Her babies follow |
|  | PILE-UP `pileup` | Move the stack of babies to the last of three beds, one at a time, never a big one on a small one (changed: three beds, so there is room to move them) | rearrange under a rule | Her babies pile up |
|  | LOST ONE `lostone` | Find the lost baby in the maze and bring it out, on a thread that only reaches so far (changed: the thread) | find a way | A lost baby |
| | ★ trump: **LOST ONE** | | | |
| TIDE (Floods the box but for one island.) | HIGH WATER `highwater` | Watch the tide rise and fall, each high water left as a pebble on the beach, then mark where the next one reaches | predict a cycle | The tide |
|  | BEACHCOMB `beachcomb` | Grab shells as the sea goes out; be back on the dry strip before it comes in, or it takes them and you | greed and retreat | The tide goes out |
|  | CURRENTS `currents` | Rivers push you a square further each step that ends in one: use them to reach the shore, round the whirlpools; from level 4 the rivers turn round now and then | navigate forces | Water moves you |
| | ★ trump: **CURRENTS** | | | |
| CAPTAIN (Marches a rank of pawns at you.) | BATTLESHIP `battleship` | Fire at squares; hits and misses show. Sink its ships, in ten shots at the most, thirteen against two ships (changed: was eight, too few to be fair; a shot at a square already fired at is wasted) | probe a hidden layout | A captain's ships |
|  | JUMP CHAIN `jumpchain` | Jump its pawns, one after another, without stopping: each jump soon after the last, and never into a corner with pawns left (changed: what stopping costs) | plan a sequence of jumps | Ranks of pawns |
|  | GANGPLANK `gangplank` | Shove the crew off the plank before they shove you | shove | A ship's plank |
| | ★ trump: **GANGPLANK** | | | |
| HYPNOCOIL (Turns left into right.) | SPIN `spin` | The keys turn a quarter every few steps (the dial shows how, and how many steps are left): get to the goal round the holes before the time is up (changed: a turn every few steps, not on a beat) | adapt to turning controls | Turns left into right |
|  | SLEEPWALK `sleepwalk` | Every step you press happens a moment later (footprints show the steps to come): walk to your bed round the holes | act under delay | Half asleep |
|  | WHICH IS ME `whichisme` | Several of you drift about; only one moves with your keys. Find yourself and get to the door before the time is up | find which one you control | Turns your head round |
| | ★ trump: **WHICH IS ME** | | | |
| GOLEM (Brings its fists down on the beat.) | RUNE `rune` | Walk the glyph on its chest, line by line (only the line you are on shows, and it goes dark if you are slow) | trace a shape | A golem's runes |
|  | ALIGN `align` | Turn the rings until the gems line up at the top (from level 3 the rings are geared together) before the time is up | rotate to align | A stone mechanism |
|  | ASSEMBLE `assemble` | Its parts lie scattered: carry each, one at a time, to the mark of its shape on the body; a wrong mark throws it back | assemble | A golem made of parts |
| | ★ trump: **ASSEMBLE** | | | |

The third game of each kind is its trump.

## No two the same

Every verb, once. The 26 signature attacks share one verb, "keep off the lit squares", and are kept as they are; they are listed by
the shape of their danger, and no new game is a dodge of lit squares.

| Verb | Game |
| --- | --- |
| act under delay | sleepwalk SLEEPWALK (HYPNOCOIL) |
| adapt to turning controls | spin SPIN (HYPNOCOIL) |
| place for a spread | splitshot SPLIT SHOT (SPLITTER) |
| anticipate | ambush AMBUSH (ADDER) |
| assemble | assemble ASSEMBLE (GOLEM) |
| attract and repel | magnet MAGNET (new mini) |
| bait | mongoose MONGOOSE (COBRA) |
| balance | sway TIGHTROPE (mini) |
| balance a sum | scales SCALES (PEBBLES) |
| bisect | midpoint MIDPOINT (TWINHEAD) |
| blend in | disguise DISGUISE (PICKPOCKET) |
| block / face | guard SHIELD (mini) |
| build a path | bridge BRIDGE (QUAKESTONE) |
| catch | stars (mini) |
| change shape | squeeze SQUEEZE (CRUSHER) |
| bank a shot | ricochet RICOCHET (BANDIT) |
| classify | brace BRACE (QUAKESTONE) |
| compare quantities | moreless MORE OR LESS (SPLITTER) |
| complete a pattern | mosaic MOSAIC (PEBBLES) |
| contain | dam DAM (OOZE) |
| control momentum | brake BRAKE (BOULDER) |
| copy a picture | splatart SPLAT ART (SPITTER) |
| lever | lever LEVER (ROCK) |
| cover every square | trail SLIME TRAIL (SLIME) |
| cross traffic | crossing CROSSING (LOOKOUT) |
| deduce | minesweep MINESWEEP (SAPPER) |
| defend lanes | barricade BARRICADE (SPITTER) |
| dig | dig DIG (mini) |
| drop to align | cairn CAIRN (ROCK) |
| escort | nursery NURSERY (BROOD MOTHER) |
| estimate a distance | range RANGE (LOOKOUT) |
| evade step by step | getaway GETAWAY (BANDIT) |
| find a way | lostone LOST ONE (BROOD MOTHER) |
| find which one you control | whichisme WHICH IS ME (HYPNOCOIL) |
| fold in your head | fold FOLD (CRUSHER) |
| gamble | balloon BALLOON (new mini) |
| gather in order | antidote ANTIDOTE (COBRA) |
| go / no-go reflex | bite THE LINE (mini) |
| greed and retreat | beachcomb BEACHCOMB (TIDE) |
| herd | roundup ROUNDUP (SPLITTER) |
| jump | leap LEAP (mini) |
| keep aloft | juggle JUGGLE (GUMDROP) |
| keep spacing | footwork FOOTWORK (DUELIST) |
| locate a source | epicenter EPICENTER (QUAKESTONE) |
| manage a load | sponge SPONGE (OOZE) |
| match a shape | keyring KEYRING (PICKPOCKET) |
| match three | swapthree SWAP THREE (GUMDROP) |
| cast a shadow | shadowplay SHADOW PLAY (GAZER) |
| navigate forces | currents CURRENTS (TIDE) |
| notice the change | watch WATCH (LOOKOUT) |
| pack shapes | pack PACK (CRUSHER) |
| pair memory | pairs PAIRS (PICKPOCKET) |
| path memory | stepping STEPPING STONES (PEBBLES) |
| plan a route | grandtour GRAND TOUR (DUELIST) |
| plan a sequence of jumps | jumpchain JUMP CHAIN (CAPTAIN) |
| predict a cycle | highwater HIGH WATER (TIDE) |
| prioritise targets | fuses SNUFF (mini) |
| probe a hidden layout | battleship BATTLESHIP (CAPTAIN) |
| pull on slack | tug TUG (COBRA) |
| pursuit tracking | charm CHARM (SNAKE) |
| push puzzle | heave HEAVE (ROCK) |
| rank by size | smallest SMALLEST FIRST (OOZE) |
| read a pattern | outguess OUTGUESS (TWINHEAD) |
| rearrange under a rule | pileup PILE-UP (BROOD MOTHER) |
| redirect | hotpotato HOT POTATO (SAPPER) |
| reorder tiles | shuffle SHUFFLE (new mini) |
| rhythm on the fight's music | beats DRUMS (mini) |
| rotate to align | align ALIGN (GOLEM) |
| route | switchyard SWITCHYARD (BOULDER) |
| route a beam | mirrors MIRRORS (GAZER) |
| search with a small light | lanternhunt LANTERN HUNT (SNAKE) |
| set a chain reaction | chain CHAIN (BOULDER) |
| shoot | volley VOLLEY (mini) |
| shove | gangplank GANGPLANK (CAPTAIN) |
| slide to a stop | icerink ICE RINK (new mini) |
| sort | gumballs GUMBALLS (GUMDROP) |
| spatial reasoning | safesquare SAFE SQUARE (DUELIST) |
| spot the odd one | oddone ODD ONE (new mini) |
| steer | dash RUNAWAY (mini) |
| stop / go | statues STATUES (mini) |
| stop at a level | fill FILL (SPITTER) |
| tag a runner | frog FROG (ADDER) |
| tilt and merge | merge MERGE (SLIME) |
| toggle puzzle | burrows BURROWS (ADDER) |
| trace a shape | rune RUNE (GOLEM) |
| trace by eye | defuse DEFUSE (SAPPER) |
| track | shellgame SHELL GAME (BANDIT) |
| tune by feedback | focus FOCUS (GAZER) |
| two at once | bothheads BOTH HEADS (TWINHEAD) |
| move a long body | home HOME (SNAKE) |
| wriggle (alternate) | stuck STUCK (SLIME) |
| keep off the lit squares | the 26 signature attacks: bullet (splashes), bounce (ricochet), chess (piece reach), shadow (hide from an orbiting light), rhythm (stomps, on the fight music's accents), spit (lanes), traps (remembered squares), crossfire (aimed bolts), slither (chaser), rockfall (stones that stay), puddles (lasting goo), queen (queen lines), gaze (turning beam), venom (ring with a gap), roll (rolling lanes), split (scatter), bombs (countdown crosses), twin (two lights), quake (rings), crush (closing walls), brood (hopping chasers), tide (one island), pawns (marching ranks), hypno (mirrored keys), golem (fists where you were), fire (dragon's breath) |
