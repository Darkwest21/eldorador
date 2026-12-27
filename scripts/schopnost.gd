extends RefCounted
## Zvláštní schopnosti jednotek: jména, čísla a popisy na jednom místě.

## Sekera: jak dlouho se točí, kolik ran za tu dobu padne a jak silných.
const WHIRL_TIME := 1.5
const WHIRL_HITS := 5
const WHIRL_DAMAGE := 0.5
## Kopí: jak daleko projde (v polích).
const THRUST_TILES := 3.0
## Dýka: o kolik víc zezadu.
const BACKSTAB := 1.3
## Prak: kamenů najednou.
const TWIN := 2
## Oštěp: o kolik polí odhodí a jak dlouho pak zvíře nejde odhodit znovu.
const KNOCK_TILES := 2.0
const KNOCK_REST := 3.0
## Luk: kolik zabití spustí rychlopalbu, kolikrát je rychlejší a jak dlouho.
const FRENZY_KILLS := 3
const FRENZY_RATE := 2.0
const FRENZY_TIME := 3.5
## Kuše: cíl dostane dvojnásobek, okolí do 1 pole polovinu.
const BLAST_TARGET := 2.0
const BLAST_AROUND := 0.5
const BLAST_TILES := 1.0
## Katapult: mršina leží, zpomaluje a tráví (za sekundu tenhle díl zranění katapultu).
const CARCASS_TIME := 6.0
const CARCASS_SLOW := 0.4
const CARCASS_POISON := 0.08
## Trebuchet: velký balvan.
const BOULDER_DAMAGE := 1.5
const BOULDER_TIME := 5.0
## Kanón: kartáčový výstřel nablízko.
const CANISTER_TILES := 4.5
const CANISTER_ANGLE := 0.45

const NAMES := {"whirl": "Vichřice!", "thrust": "Průraz!", "double": "Dvojsek!", "twin": "Dva kameny!", "knock": "Odhození!",
	"frenzy": "Rychlopalba!", "blast": "Výbušný šíp!", "carcass": "Mršina!", "boulder": "Balvan!", "canister": "Kartáč!"}


static func text(data: UnitData) -> String:
	var when := ""
	if data.skill_every > 0:
		when = "Každý %d. útok" % data.skill_every
	elif data.skill_chance > 0.0:
		when = "Někdy (%d %%)" % roundi(data.skill_chance * 100)
	match data.skill:
		"whirl":
			return "%s se 1,5 s točí a seká všechny kolem." % when
		"thrust":
			return "%s probodne všechny v řadě až na 3 pole." % when
		"backstab":
			return "Když stojí zvířeti za zády, dává o 30 % větší zranění."
		"double":
			return "%s sekne dvakrát." % when
		"twin":
			return "%s hodí 2 kameny." % when
		"knock":
			return "%s odhodí zvíře o 2 pole zpátky." % when
		"frenzy":
			return "Po každém 3. zabití střílí 3,5 s dvakrát rychleji."
		"blast":
			return "%s střelí výbušný šíp: cíl dostane dvojnásobek, okolí polovinu." % when
		"carcass":
			return "%s vystřelí mršinu, která 6 s zpomaluje a tráví." % when
		"boulder":
			return "%s hodí balvan, který na 5 s zatarasí cestu." % when
		"canister":
			return "%s vypálí nablízko kartáč na všechny před sebou." % when
	return ""


## Kolikrát víc zranění v průměru přidá schopnost (pro výpočet hvězd; plošné účinky se nepočítají).
static func worth(data: UnitData) -> float:
	return {"twin": 1.33, "double": 1.25, "blast": 1.2, "frenzy": 1.2, "boulder": 1.17, "backstab": 1.15}.get(data.skill, 1.0)


## Stručně do encyklopedie: kdy a kolik procent běžného útoku.
static func short(data: UnitData) -> String:
	var when := ""
	if data.skill_every > 0:
		when = " (každý %d. útok)" % data.skill_every
	elif data.skill_chance > 0.0:
		when = " (%d %%)" % roundi(data.skill_chance * 100)
	match data.skill:
		"whirl":
			return "Vichřice%s: %d ran všem kolem, každá %d %% útoku." % [when, WHIRL_HITS, roundi(WHIRL_DAMAGE * 100)]
		"thrust":
			return "Průraz%s: 100 %% útoku všem v řadě do %d polí." % [when, THRUST_TILES]
		"backstab":
			return "Zezadu: %d %% útoku." % roundi(BACKSTAB * 100)
		"double":
			return "Dvojsek%s: 2× 100 %% útoku." % when
		"twin":
			return "Dva kameny%s: 2× 100 %% útoku." % when
		"knock":
			return "Odhození%s: zvíře vrátí o %d pole." % [when, KNOCK_TILES]
		"frenzy":
			return "Rychlopalba: po %d zabitích %d× rychleji na %s s." % [FRENZY_KILLS, FRENZY_RATE, str(FRENZY_TIME).replace(".", ",")]
		"blast":
			return "Výbuch%s: cíl %d %%, okolí %d %% útoku." % [when, roundi(BLAST_TARGET * 100), roundi(BLAST_AROUND * 100)]
		"carcass":
			return "Mršina%s: %d s zpomalí o %d %% a tráví %d %% útoku za sekundu." % [when, CARCASS_TIME, roundi(CARCASS_SLOW * 100), roundi(CARCASS_POISON * 100)]
		"boulder":
			return "Balvan%s: %d %% útoku a %d s blokuje cestu." % [when, roundi(BOULDER_DAMAGE * 100), BOULDER_TIME]
		"canister":
			return "Kartáč%s: 100 %% útoku všem před sebou." % when
	return ""
