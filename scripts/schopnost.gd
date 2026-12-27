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
