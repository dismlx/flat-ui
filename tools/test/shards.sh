#!/bin/sh
n=${1:-8}
jobs=${2:-$(nproc 2>/dev/null || echo 4)}
lua=${LUA:-lua5.4}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$lua" tools/test/FlatUI_test.lua FlatUI --plan "$n" --out "$out/plan.lua" || exit 1
seq 1 "$n" | xargs -P "$jobs" -I{} sh -c '"$1" tools/test/FlatUI_test.lua FlatUI --shard "{}/$2" --plan-file "$3/plan.lua" --out "$3/shard-{}.lua" > "$3/log-{}.txt" 2>&1; exit 0' sh "$lua" "$n" "$out"
for k in $(seq 1 "$n"); do
	if [ ! -f "$out/shard-$k.lua" ]; then
		echo "shard $k stopped:"
		tail -n 5 "$out/log-$k.txt"
	fi
done
"$lua" tools/test/FlatUI_test.lua FlatUI --merge "$out" --shards "$n"
