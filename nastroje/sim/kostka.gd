extends Node
## Náhoda, která jde stejně ve hře i v simulátoru: každé losování má druh (tag), místo (key) a pořadí.
## Používá ji jen zkušební kopie hry (viz zamek.py), stejný výpočet je v sim.cpp (struct Dice).
const M := 0xFFFFFFFF
static var number := 1
static var counts := {}


static func raw(tag: int, key: int) -> int:
	var id := tag * 1000 + key
	var n: int = counts.get(id, 0)
	counts[id] = n + 1
	var x := (number * 73856093 + tag * 19349663 + key * 83492791 + n * 2654435761) & M
	x ^= x >> 16
	x = (x * 0x85ebca6b) & M
	x ^= x >> 13
	x = (x * 0xc2b2ae35) & M
	return x ^ (x >> 16)


static func f(tag: int, key: int = 0) -> float:
	return raw(tag, key) / 4294967296.0


static func span(tag: int, key: int, from: float, to: float) -> float:
	return from + (to - from) * f(tag, key)


static func i(tag: int, key: int, count: int) -> int:
	return raw(tag, key) % count


static func mix(tag: int, list: Array) -> void:
	for k in range(list.size() - 1, 0, -1):
		var j := i(tag, 0, k + 1)
		var keep: Variant = list[k]
		list[k] = list[j]
		list[j] = keep
