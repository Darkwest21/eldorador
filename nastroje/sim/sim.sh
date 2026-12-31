#!/bin/bash
# Rychlé zkoušení balancu: sám přeloží simulátor a vyveze čísla ze hry (jen když se něco změnilo).
#   sim.sh run --map udoli --games 200                      všechny taktiky
#   sim.sh run --tactics mistr,nej --mul unit.*.damage=1.1  zkouška jiných čísel
#   sim.sh porovnej varianty.txt [--games 200 ...]          víc variant vedle sebe
#   sim.sh over 3                                           nahraje 3 skutečné hry na taktiku a porovná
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
		shift
		N=${1:-3}
		P=$(project)
		cp "$HERE/zaznam.gd" "$W/zaznam.gd"
		D=$(mktemp -d "$W/zaznamXXXXXX")
		printf '%s\n' mistr nej hvezdy strelci kamen_na_praky vyvazene vetsinou_zblizka pasti pul_napul sirka_pak_sipky male cela_rada nahodne zblizka |
			xargs -P "$(nproc)" -I{} bash -c 'H=$(mktemp -d '"$W"'/homeXXXXXX); HOME=$H timeout 3000 '"$GODOT"' --headless --fixed-fps 20 --path '"$P"' -s '"$W"'/zaznam.gd -- udoli {} '"$N"' '"$D"'/{}.log 2>&1 | grep --line-buffered "VYSLEDEK\|SCRIPT ERROR\|Parse"'
		cat "$D"/*.log >"$W/zaznam.log"
		"$W/sim" replay --data "$W/data.tsv" --log "$W/zaznam.log" --games 100 | tee "$W/replay.txt"
		ODCHYLKA=$(grep -o 'odchylka dosažené vlny [0-9.]*' "$W/replay.txt" | grep -o '[0-9.]*$')
		if awk -v d="$ODCHYLKA" 'BEGIN { exit !(d != "" && d <= 1.5) }'; then
			echo "$RULES" >"$HERE/overeno.txt"
		else
			echo "Simulátor se od hry liší o víc než 1,5 vlny: oprav sim.cpp, výsledkům zatím nevěř." >&2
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
