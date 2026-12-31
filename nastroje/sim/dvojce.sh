#!/bin/bash
# dvojce.sh SLOŽKA mapa her první_číslo [volby simulátoru, třeba --endless --until 30]: stejné bitvy v simulátoru i ve skutečné hře, snímek po snímku.
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/../.." && pwd)
W=${SIM_WORK:-/tmp/vezar-sim}; GODOT=${GODOT:-/tmp/gd47/Godot_v4.7.2-stable_linux.x86_64}
OUT=$1; MAP=$2; N=$3; FIRST=${4:-1}
export SIM_TY="$HERE/jako_ty.txt"
KEY=$(cd "$ROOT" && cat project.godot data/*.tres data/*/*.tres scripts/*.gd scripts/data/*.gd "$HERE/zamek.py" "$HERE/kostka.gd" | sha256sum | cut -c1-16)
if [ "$KEY" != "$(cat "$W/zamek.key" 2>/dev/null)" ]; then
	P=$(mktemp -d "$W/zamekXXXXXX")
	tar -C "$ROOT" --exclude=.godot --exclude=./android --exclude=./kresby --exclude='*.keystore' --exclude='*heslo*' -cf - . | tar -C "$P" -xf -
	python3 "$HERE/zamek.py" "$P" || exit 1
	HOME=$(mktemp -d "$W/homeXXXXXX") timeout -k 5 300 "$GODOT" --headless --path "$P" --import >"$W/zamek.txt" 2>&1
	echo "$P" >"$W/zamek.path"; echo "$KEY" >"$W/zamek.key"
fi
P=$(cat "$W/zamek.path"); cp "$HERE/dvojce.gd" "$P/dvojce.gd"
mkdir -p "$OUT"
"$W/sim" dvojce --data "$W/data.tsv" --map "$MAP" --games "$N" --seed "$FIRST" --log "$OUT" "${@:5}"
seq "$FIRST" $((FIRST + N - 1)) | xargs -P "$(nproc)" -I{} bash -c 'H=$(mktemp -d '"$W"'/homeXXXXXX); HOME=$H timeout 1500 '"$GODOT"' --headless --fixed-fps 20 --path '"$P"' -s dvojce.gd -- '"$OUT/$MAP"'_{}.tahy '"$OUT/$MAP"'_{}.hra 2>&1 | grep "SCRIPT ERROR\|Parse\|   at: .*gd" | sort | uniq -c | head -5'
