extends RefCounted
## Zvířata v osadě: jak daleko vidí, kolik lovců je potřeba a jak se chovají.

## sight = na kolik polí si všimne člověka, need = lovců, meat = jídlo, speed = polí za sekundu,
## mode: "flee" utíká, "attack" útočí, "defend" útočí jen zblízka.
const SPECIES := {
	"jelen": {"name": "Jelen", "sight": 6.0, "need": 1, "meat": 8, "speed": 1.6, "mode": "flee"},
	"divocak": {"name": "Divočák", "sight": 4.5, "need": 2, "meat": 12, "speed": 1.5, "mode": "attack"},
	"vlk": {"name": "Vlk", "sight": 7.0, "need": 3, "meat": 6, "speed": 1.7, "mode": "attack"},
	"kun": {"name": "Kůň", "sight": 6.0, "need": 2, "meat": 14, "speed": 1.7, "mode": "flee"},
	"bizon": {"name": "Bizon", "sight": 4.0, "need": 4, "meat": 30, "speed": 1.4, "mode": "defend"},
	"opice": {"name": "Opice", "sight": 4.0, "need": 1, "meat": 4, "speed": 1.5, "mode": "flee"},
	"krokodyl": {"name": "Krokodýl", "sight": 3.0, "need": 4, "meat": 14, "speed": 0.9, "mode": "attack"},
	"tygr": {"name": "Tygr", "sight": 4.5, "need": 6, "meat": 22, "speed": 2.0, "mode": "attack"},
	"zebra": {"name": "Zebra", "sight": 5.5, "need": 2, "meat": 12, "speed": 1.6, "mode": "flee"},
	"antilopa": {"name": "Antilopa", "sight": 7.0, "need": 1, "meat": 8, "speed": 1.9, "mode": "flee"},
	"slon": {"name": "Slon", "sight": 3.5, "need": 8, "meat": 60, "speed": 1.2, "mode": "defend"},
	"lev": {"name": "Lev", "sight": 6.0, "need": 6, "meat": 20, "speed": 1.9, "mode": "attack"},
	"velbloud": {"name": "Velbloud", "sight": 4.5, "need": 2, "meat": 16, "speed": 1.3, "mode": "flee"},
	"gazela": {"name": "Gazela", "sight": 7.0, "need": 1, "meat": 7, "speed": 1.9, "mode": "flee"},
	"had": {"name": "Had", "sight": 2.2, "need": 1, "meat": 2, "speed": 0.6, "mode": "attack"},
	"los": {"name": "Los", "sight": 4.5, "need": 3, "meat": 24, "speed": 1.4, "mode": "defend"},
	"medved": {"name": "Medvěd", "sight": 5.5, "need": 5, "meat": 30, "speed": 1.6, "mode": "attack"},
	"sob": {"name": "Sob", "sight": 5.5, "need": 2, "meat": 14, "speed": 1.5, "mode": "flee"},
	"pizmon": {"name": "Pižmoň", "sight": 3.0, "need": 4, "meat": 26, "speed": 1.2, "mode": "defend"},
	"ledni_medved": {"name": "Lední medvěd", "sight": 6.5, "need": 6, "meat": 32, "speed": 1.7, "mode": "attack"},
}
## Šířka kresby na mapě (stejně jako v nastroje/listy.py).
const SIZE := {"jelen": 84.0, "divocak": 74.0, "vlk": 70.0, "kun": 96.0, "bizon": 108.0, "opice": 58.0, "krokodyl": 100.0, "tygr": 98.0, "zebra": 94.0,
	"antilopa": 80.0, "slon": 146.0, "lev": 98.0, "velbloud": 112.0, "gazela": 70.0, "had": 56.0, "los": 116.0, "medved": 108.0, "sob": 88.0,
	"pizmon": 94.0, "ledni_medved": 116.0}

## sight = násobek zraku zvířat, hurt = jak dlouho se zraněný léčí, kill = jak často zásah zvířete zabije,
## enemy = síla nepřátel v boji, food = jídlo na začátku, lives = životy základny (násobek).
const DIFFICULTY := {
	"lehka": {"name": "Lehká", "sight": 0.75, "hurt": 15.0, "kill": 0.25, "enemy": 0.75, "food": 1.3, "lives": 1.5},
	"stredni": {"name": "Střední", "sight": 1.0, "hurt": 30.0, "kill": 0.45, "enemy": 1.0, "food": 1.0, "lives": 1.0},
	"tezka": {"name": "Těžká", "sight": 1.2, "hurt": 45.0, "kill": 0.7, "enemy": 1.3, "food": 0.85, "lives": 0.6},
	"smrtelna": {"name": "Smrtelná", "sight": 1.45, "hurt": 60.0, "kill": 1.0, "enemy": 1.7, "food": 0.7, "lives": 0.05},
}


class Beast:
	var kind: String
	var pos := Vector2.ZERO
	## Kolem čeho se drží.
	var home := Vector2.ZERO
	var target := Vector2.ZERO
	var state: String = "roam"
	var timer: float = 0.0
	## Kolik sekund ještě vydrží utíkat.
	var breath: float = 3.0
	var look: float = 1.0
	## Kolik sekund ještě trvá kousnutí a kam míří (jen kresba a klid zvířete).
	var bite := 0.0
	var bite_at := Vector2.ZERO
	var moving: bool = false
	var phase: float = randf() * 10.0
	## Kolik ještě vydrží v souboji.
	var hp: float = 0.0
	## Koho honí (index v lidech se mění, proto přímo odkaz).
	var victim: RefCounted
	## Obcházení překážek: body cesty, kam vede a při jakých zdech vznikla.
	var way := PackedVector2Array()
	var way_to := Vector2.INF
	var way_age := -1
