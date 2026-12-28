#!/usr/bin/env python3
"""Víc variant balancu vedle sebe, na stejných mapách a se stejnou náhodou.

Soubor s variantami: jedna na řádek "název: volby simulátoru", např.
    teď:
    slabší zvířata: --mul enemy.*.max_hp=0.9
Použití přes sim.sh porovnej varianty.txt [--games 200 --map udoli --tactics ...]
"""
import shlex
import subprocess
import sys


def main():
    sim, data, path, *rest = sys.argv[1:]
    variants = []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        name, _, options = line.partition(":")
        variants.append((name.strip(), shlex.split(options)))
    table = {}
    tactics = []
    for name, options in variants:
        out = subprocess.run([sim, "run", "--data", data, "--tsv", *rest, *options], capture_output=True, text=True, check=True).stdout
        for row in out.splitlines()[1:]:
            tactic, games, wins, _, median, _ = row.split("\t")
            if tactic not in tactics:
                tactics.append(tactic)
            table[name, tactic] = (100.0 * int(wins) / int(games), int(median))
    width = max(14, *(len(n) + 2 for n, _ in variants))
    print("výhry % (medián vlny)".ljust(20) + "".join(n.rjust(width) for n, _ in variants))
    for tactic in tactics:
        print(tactic.ljust(20) + "".join(f"{table[n, tactic][0]:.0f} ({table[n, tactic][1]})".rjust(width) for n, _ in variants))
    print("průměr".ljust(20) + "".join(f"{sum(table[n, t][0] for t in tactics) / len(tactics):.0f}".rjust(width) for n, _ in variants))
    print("taktik ≥10 % výher".ljust(20) + "".join(str(sum(table[n, t][0] >= 10 for t in tactics)).rjust(width) for n, _ in variants))


if __name__ == "__main__":
    main()
