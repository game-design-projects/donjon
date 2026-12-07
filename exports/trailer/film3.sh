#!/bin/bash
# Films every clip the trailer's cut (cut3.py) uses into the folder given: one .avi and one .log of marks each.
#   exports/trailer/film3.sh /some/dir && uv run --script exports/trailer/cut3.py /some/dir exports/trailer/donjon-trailer-v3.mp4
# Each film opens the game's window for a few seconds; it needs Godot on the PATH (the line below is where macOS keeps it).
export PATH="/Applications/Godot.app/Contents/MacOS:$PATH"
cd "$(dirname "$0")/../.." || exit 1 # the project
OUT="$1"
run() { # name, then the command's own words
  name="$1"; shift
  "$@" > "$OUT/$name.log" 2>&1 &
  pid=$!
  ( sleep 150 && kill $pid 2>/dev/null ) &
  dog=$!
  wait $pid
  kill $dog 2>/dev/null
  echo "$name: $(grep '^mark' "$OUT/$name.log" | sed 's/mark //' | tr '\n' ' ')"
}
fight() { # name kind floor acts
  FILM_KIND="$2" FILM_ACTS="$4" run "$1" Godot --path . --write-movie "$OUT/$1.avi" --fixed-fps 30 -s res://tools/fight_film.gd -- nosave floor=$3 seed=7 nofocus
}
walk() { # name, then explore_film's own words
  name="$1"; shift
  run "$name" Godot --path . --write-movie "$OUT/$name.avi" --fixed-fps 30 -s res://tools/explore_film.gd -- nosave seed=7 nofocus "$@"
}
for n in 1 2 3 4 5; do walk e$n floor=$n; done
FILM_HELLO=1 walk hello floor=1
walk k3 floor=3 only=crack
FILM_COLD=6 walk cold1 floor=1
for clan in coil burrow crew old_stone; do FILM_HALL=$clan walk h_$clan floor=2; done
fight a_slime slime 1 "talk:do you like oranges?|spare"
fight a_duelist duelist 3 "strike"
fight a_gazer gazer 3 "strike"
fight a_golem golem 5 "strike"
fight a_crusher crusher 4 "strike"
while read -r kind floor; do
  fight "$kind" "$kind" "$floor" "strike|strike"
done <<LIST
pebble 2
sapper 4
cobra 3
captain 5
bandit 1
spitter 2
rock 1
duelist 3
crusher 4
gazer 3
snake 1
adder 2
LIST
fight boss boss 5 "strike|heavy"
run b Godot --path . --write-movie "$OUT/b.avi" --fixed-fps 30 -s res://tools/clan_shots.gd -- nosave out="$OUT/bshots" linger=2.2 nofocus
echo ALL DONE
