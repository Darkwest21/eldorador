#!/bin/bash
# Rychlé zkoušení balancu: sám přeloží simulátor a vyveze čísla ze hry (jen když se něco změnilo).
#   sim.sh run --map udoli --games 200                      všechny taktiky
#   sim.sh run --tactics mistr,nej --mul unit.*.damage=1.1  zkouška jiných čísel
#   sim.sh porovnej varianty.txt [--games 200 ...]          víc variant vedle sebe
#   sim.sh over 6                                           6 bitev na mapu ve hře i v simulátoru, snímek po snímku
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
# Kteří z vymyšlených hráčů hrají podobně dobře jako skutečný hráč (podle jeho her).
export SIM_TY="$HERE/jako_ty.txt"
ROOT=$(cd "$HERE/../.." && pwd)
W=${SIM_WORK:-/tmp/vezar-sim}
GODOT=${GODOT:-/tmp/gd47/Godot_v4.7.2-stable_linux.x86_64}
mkdir -p "$W"

if [ ! -x "$W/sim" ] || [ "$HERE/sim.cpp" -nt "$W/sim" ]; then
	g++ -O3 -march=native -std=c++17 -pthread -o "$W/sim" "$HERE/sim.cpp"
fi

# Otisk všeho, z čeho se vyváží.
KEY=$(cd "$ROOT" && cat project.godot data/*.tres data/*/*.tres scripts/*.gd scripts/data/*.gd "$HERE/export.gd" | sha256sum | cut -c1-16)
project() {
	if [ "$KEY" != "$(cat "$W/projekt.key" 2>/dev/null)" ]; then
		P=$(mktemp -d "$W/projektXXXXXX")
		tar -C "$ROOT" --exclude=.godot --exclude=./android --exclude=./kresby --exclude='*.keystore' --exclude='*heslo*' -cf - . | tar -C "$P" -xf -
		HOME=$(mktemp -d "$W/homeXXXXXX") timeout -k 5 300 "$GODOT" --headless --path "$P" --import >"$W/import.txt" 2>&1 || true
		echo "$P" >"$W/projekt.path"
		echo "$KEY" >"$W/projekt.key"
	fi
	cat "$W/projekt.path"
}
if [ "$KEY" != "$(cat "$W/data.key" 2>/dev/null)" ]; then
	P=$(project)
	cp "$HERE/export.gd" "$W/export.gd"
	HOME=$(mktemp -d "$W/homeXXXXXX") timeout -k 5 300 "$GODOT" --headless --path "$P" -s "$W/export.gd" -- "$W/data.tsv" 200 >"$W/export.txt" 2>&1
	grep -q "EXPORT hotovo" "$W/export.txt" || { cat "$W/export.txt"; exit 1; }
	"$W/sim" check --data "$W/data.tsv" || { echo "Vzorce v sim.cpp nesedí se hrou, oprav je." >&2; exit 1; }
	echo "$KEY" >"$W/data.key"
fi

# Pravidla, která sim.cpp opisuje: když se změní, je potřeba znovu ověřit.
RULES=$(cd "$ROOT/scripts" && cat wave_manager.gd unit.gd enemy.gd projectile.gd trap.gd economy.gd lezici.gd kartac.gd noc.gd schopnost.gd efekt_plivanec.gd map.gd main.gd | sha256sum | cut -c1-16)

case "$1" in
	porovnej)
		shift
		exec python3 "$HERE/porovnej.py" "$W/sim" "$W/data.tsv" "$@"
		;;
	over)
		# Stejné bitvy v simulátoru a ve skutečné hře. Smí se lišit nejvýš o 3 %.
		shift
		N=${1:-6}
		D=$(mktemp -d "$W/overXXXXXX")
		for m in udoli soutez brod pravek les; do
			bash "$HERE/dvojce.sh" "$D" $m $N 1
			bash "$HERE/dvojce.sh" "$D" $m 2 901 --endless --until 34
		done
		if python3 "$HERE/dvojce.py" "$D"; then
			echo "$RULES" >"$HERE/overeno.txt"
		else
			echo "Simulátor se od hry liší o víc než 3 %: oprav sim.cpp, výsledkům zatím nevěř." >&2
			exit 1
		fi
		;;
	*)
		if [ "$RULES" != "$(cat "$HERE/overeno.txt" 2>/dev/null)" ]; then
			echo "POZOR: herní skripty se od posledního ověření změnily. Výsledky ber s rezervou a pusť: sim.sh over" >&2
		fi
		CMD=$1
		shift
		exec "$W/sim" "$CMD" --data "$W/data.tsv" "$@"
		;;
esac
