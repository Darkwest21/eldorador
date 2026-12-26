extends RefCounted
## Mapy do obrany. Souřadnice jsou v polích mřížky 20×9; trasa vede středem cesty široké 2 pole.

const ORDER := ["udoli", "brod", "soutez", "pravek"]
## Skryté mapy: od které dosažené vlny se ukážou.
const UNLOCK := {"pravek": 20}


static func unlocked(id: String) -> bool:
	return Settings.test_mode or Settings.best_wave >= int(UNLOCK.get(id, 0))

## Překážky: druh podle obrázku. time = kolik sekund se odstraňuje, cost = kolik jídla stojí.
const CLEARING := {
	"wood": {"time": 10.0, "cost": 30, "tool": "axe", "name": "Dřevo"},
	"stone": {"time": 15.0, "cost": 50, "tool": "pick", "name": "Kámen"},
	"ore": {"time": 25.0, "cost": 80, "tool": "pick", "name": "Ruda"},
}
const KIND := {"tree": "wood", "tree2": "wood", "drytree": "wood", "acacia": "wood", "baobab": "wood", "cactus": "wood",
	"log": "wood", "stump": "wood", "cycad": "wood", "fern": "wood", "rock": "stone", "redrock": "stone", "bones": "stone", "ore": "ore"}
## Jak široká je překážka na bojišti (body).
const SIZE := {"tree": 104.0, "tree2": 104.0, "drytree": 100.0, "acacia": 112.0, "baobab": 112.0, "cactus": 70.0, "log": 70.0,
	"stump": 52.0, "cycad": 92.0, "fern": 74.0, "rock": 70.0, "redrock": 72.0, "bones": 84.0, "ore": 66.0}

const MAPS := {
	"udoli": {
		"name": "Údolí", "info": "Klidná louka s rybníkem a háji. Cesta je bez překážek, dobré na začátek.",
		"routes": {"main": [[0, 3], [6, 3], [6, 6], [13, 6], [13, 3], [20, 3]]},
		"camp": [18.6, 2.2],
		"ground": "4d8040", "blot": ["6b9e4d", "2e5c29"], "path": "b89966", "worn": "d1b580", "edge": "80633d",
		"tufts": true, "seed": 5,
		## Výzdoba v koutech daleko od cesty: [obrázek, x, y v polích, šířka]. Pod stromy se nestaví.
		"pond": [[1.2, 7.9, 150, 112], [2.3, 8.3, 150, 96], [1.9, 7.5, 108, 80]],
		"scenery": [["tree", 0.6, 1.0, 72], ["tree2", 1.8, 1.0, 68], ["tree2", 8.4, 0.95, 68], ["tree", 9.6, 1.05, 76], ["birch", 10.8, 0.95, 68],
			["birch", 8.6, 8.7, 92], ["tree", 9.9, 8.8, 108], ["tree", 16.8, 8.0, 110], ["tree2", 18.0, 8.7, 100], ["birch", 19.3, 7.8, 100],
			["rock", 19.4, 0.8, 74], ["rock", 12.6, 8.6, 62], ["berry", 3.4, 0.8, 58], ["berry", 15.4, 8.6, 58],
			["deco_log", 4.6, 8.4, 92], ["stump", 17.4, 0.9, 54], ["log", 16.3, 0.8, 74],
			["deco_reed", 0.3, 7.3, 56], ["deco_reed", 3.2, 8.1, 50], ["deco_lily", 1.3, 8.0, 34], ["deco_lily", 2.3, 8.5, 28],
			["deco_tall", 4.0, 1.0, 44], ["deco_tall", 12.0, 0.7, 48], ["deco_tall", 7.6, 8.6, 46], ["deco_fern", 7.4, 0.5, 48], ["deco_fern", 18.6, 4.6, 44]],
		"scenery_cells": [[0, 0], [1, 0], [8, 0], [9, 0], [10, 0], [8, 8], [9, 8], [16, 7], [17, 8], [18, 8], [19, 7], [19, 0], [12, 8], [0, 7], [1, 7], [2, 7], [0, 8], [1, 8], [2, 8], [3, 8]],
	},
	"brod": {
		"name": "Brod", "info": "Brod zpomaluje. Každou 4. vlnu je povodeň a jdou přes most. Od 10. vlny lezou z jeskyně.",
		"routes": {
			"main": [[0, 4], [4, 4], [4, 2], [13, 2], [13, 4], [17, 4], [17, 6], [20, 6]],
			"bridge": [[0, 4], [4, 4], [4, 7], [13, 7], [13, 4], [17, 4], [17, 6], [20, 6]],
			"cave": [[18, 3], [18, 6], [20, 6]],
		},
		"camp": [18.6, 5.2],
		"ground": "b89a4a", "blot": ["cdb05c", "97863a"], "path": "d6b67e", "worn": "e8cf9c", "edge": "8d6c42",
		"tufts": true, "seed": 12,
		"water": [[9, 0], [10, 0], [8, 3], [9, 3], [8, 4], [9, 4], [9, 5], [10, 5], [9, 8], [10, 8], [0, 7], [1, 7], [0, 8], [1, 8], [0, 6]],
		"ford": [[9, 1], [10, 1], [9, 2], [10, 2]],
		"bridge": [[8, 6], [9, 6], [10, 6], [8, 7], [9, 7], [10, 7]],
		"blocked": [[17, 0], [18, 0], [19, 0], [17, 1], [18, 1], [19, 1], [19, 2], [1, 6]],
		"decor": [["cave", 18.25, 1.2, 210]],
		"obstacles": [["tree2", 1, 1], ["tree", 2, 2], ["tree2", 6, 4], ["redrock", 6, 5], ["tree", 11, 4], ["log", 11, 5],
			["drytree", 15, 2], ["rock", 7, 0], ["ore", 12, 0], ["log", 2, 6], ["stump", 14, 6], ["ore", 15, 7], ["rock", 16, 7],
			["acacia", 2, 0], ["acacia", 6, 8], ["acacia", 12, 8], ["baobab", 19, 8]],
	},
	"soutez": {
		"name": "Soutěska", "info": "Dlouhá klikatá cesta. V tunelu na zvířata nedosáhneš.",
		"routes": {"main": [[0, 2], [5, 2], [5, 7], [10, 7], [10, 2], [15, 2], [15, 6], [20, 6]]},
		"camp": [18.6, 5.2],
		"ground": "a9764c", "blot": ["bd8a5c", "87593a"], "path": "d2ad7a", "worn": "e2c394", "edge": "7b5434",
		"tufts": false, "seed": 21,
		"tunnel": [[6, 6], [7, 6], [8, 6], [6, 7], [7, 7], [8, 7]],
		"blocked": [[1, 4], [2, 4], [1, 5], [2, 5], [7, 3], [8, 3], [7, 4], [8, 4], [6, 5], [7, 5], [8, 5],
			[12, 4], [13, 4], [12, 5], [13, 5], [17, 1], [18, 1], [17, 2], [18, 2]],
		"decor": [["mountain", 2.0, 4.9, 170], ["mountain", 8.0, 3.9, 190], ["mountain", 13.0, 4.9, 170], ["mountain", 18.0, 1.9, 170]],
		"obstacles": [["redrock", 3, 0], ["rock", 7, 1], ["redrock", 3, 6], ["rock", 11, 6], ["redrock", 17, 4], ["ore", 12, 3],
			["ore", 6, 2], ["cactus", 1, 0], ["cactus", 8, 0], ["cactus", 2, 8], ["cactus", 18, 8], ["cactus", 19, 3],
			["log", 13, 7], ["drytree", 0, 5]],
	},
	"pravek": {
		"name": "Pravěk", "info": "Dinosauři už od 3. vlny. Dehtová jáma zpomaluje, gejzír zraňuje.",
		"routes": {"main": [[0, 7], [6, 7], [6, 2], [11, 2], [11, 7], [16, 7], [16, 3], [20, 3]]},
		"camp": [18.6, 2.2],
		"ground": "5d6b3a", "blot": ["768447", "3b3f2c"], "path": "9c8266", "worn": "b39a7c", "edge": "57432f",
		"tufts": true, "seed": 33,
		"tar": [[10, 4], [11, 4], [10, 5], [11, 5]],
		"geyser": [6.0, 4.5],
		"blocked": [[1, 1], [2, 1], [3, 1], [1, 2], [2, 2], [3, 2], [1, 3], [2, 3], [3, 3]],
		"decor": [["volcano", 2.5, 2.3, 270], ["geyser", 6.0, 4.5, 80]],
		"obstacles": [["bones", 8, 4], ["cycad", 8, 5], ["rock", 7, 4], ["fern", 9, 3], ["fern", 4, 5], ["bones", 3, 5],
			["cycad", 0, 4], ["cycad", 4, 0], ["bones", 13, 3], ["fern", 14, 4], ["rock", 12, 5], ["ore", 14, 1],
			["cycad", 13, 0], ["fern", 19, 0], ["rock", 18, 5], ["bones", 18, 6], ["cycad", 17, 8], ["log", 9, 8], ["fern", 3, 8]],
		## Kdy kdo přijde (0 = vůbec), ostatní jako jinde.
		"waves": {"compsognathus": 3, "velociraptor": 7, "stegosaurus": 11, "triceratops": 14, "brachiosaurus": 18,
			"tyrannosaurus": 22, "bear": 0, "hippo": 0},
	},
}


static func get_map(id: String) -> Dictionary:
	return MAPS.get(id, MAPS["udoli"])


static func cells(info: Dictionary, key: String) -> Dictionary:
	var out := {}
	for pair: Array in info.get(key, []):
		out[Vector2i(pair[0], pair[1])] = true
	return out
