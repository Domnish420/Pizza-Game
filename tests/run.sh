#!/bin/bash
# Run the test bots:  tests/run.sh [name ...]      (no names: all of them, quickest first)
#   name = the part after test_, e.g.  tests/run.sh wood_oven look_stick
# Each bot plays the real game on a virtual screen. Its log and screenshots go to tests/out/<name>/.
# A bot passes when it exits 0, prints PASS, and the log has no script errors or engine errors from our code.
# GODOT=<path> picks the Godot 4.7 binary (default: godot on the PATH); T=<seconds> is the time limit per bot (default 20 minutes, first_week 40).
cd "$(dirname "$0")/.." || exit 2
GODOT=${GODOT:-godot}
ORDER="stores kitbox pace wood_oven deck_ovens oven_heat ash upkeep defrost wear dough_temp kitchen_heat fridge_dough temper stick slow_bake underside pass drain deck night soot wet_wood ride rail_clock indicators side_counter back_of_house mop peel dough crust skills traps boxes people look_stick phone_look pad vr ar quest grab kitchen controls clock telephone smartphone sound weather gravity galaxy coop level intergalactic coop_level senior_training day day_2d day_wood first_week"
names=("$@")
if [ ${#names[@]} -eq 0 ]; then
	names=($ORDER)
	for f in tests/test_*.gd; do      # any test not in the list above runs last
		n=$(basename "$f" .gd); n=${n#test_}
		[[ " $ORDER " == *" $n "* ]] || names+=("$n")
	done
fi
fail=0
for n in "${names[@]}"; do
	f=tests/test_$n.gd
	if [ ! -f "$f" ]; then echo "FAIL  $n: no such test ($f)"; fail=1; continue; fi
	dir=tests/out/$n
	rm -rf "$dir"; mkdir -p "$dir"
	start=$(date +%s)
	limit=${T:-1200}
	[ "$n" = first_week ] && limit=${T:-2400}      # (four whole services on a software renderer: 13 to 24 minutes)
	timeout "$limit" xvfb-run -a "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 \
		--resolution 1280x720 -s "$f" -- "$PWD/$dir" > "$dir/log.txt" 2>&1
	code=$?
	secs=$(( $(date +%s) - start ))
	# engine errors at exit (leaks, unfreed shaders) are Godot's own noise when a script quits; anything else counts
	bad=$(grep -E "SCRIPT ERROR|^ERROR:" "$dir/log.txt" | grep -v -E "at exit|never freed|leaked" | head -6)
	if [ $code -eq 0 ] && grep -q "^PASS" "$dir/log.txt" && [ -z "$bad" ]; then
		printf "pass  %-16s %4ss  %s\n" "$n" "$secs" "$(grep '^PASS' "$dir/log.txt")"
	else
		fail=1
		why="exit $code"; [ $code -eq 124 ] && why="timed out after ${limit}s"
		printf "FAIL  %-16s %4ss  (%s)  log: %s\n" "$n" "$secs" "$why" "$dir/log.txt"
		{ grep -E "^  FAIL" "$dir/log.txt"; echo "$bad"; } | grep -v '^$' | head -10 | sed 's/^ */      /'
	fi
done
exit $fail
