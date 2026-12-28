class_name EnemyData
extends Resource

@export var display_name: String = ""
@export var max_hp: float = 10.0
## false = životy nerostou s vlnou ani s obtížností.
@export var scales: bool = true
## Dlaždice za sekundu.
@export var speed: float = 1.0
@export var reward: int = 1
@export var base_damage: int = 1
@export var radius: float = 16.0
## Kolik z poškození od jednotek kůže pohltí (pasti berou pořád stejně).
@export var armor: float = 0.0
## Po zranění jednou vyrazí sprintem (kolikrát rychleji, 0 = nikdy). Bahno sprint zastaví.
@export var sprint: float = 0.0
## Kdo ho nahradí, když přijde o životy (želva vyleze z krunýře).
@export var becomes: Resource
## S kým přibíhá a kolik jich je.
@export var escort: Resource
@export var escort_count: int = 0
## Kolikrát rychleji běží zvířata poblíž, dokud žije. Kdo projde bahnem, už nezrychlí.
@export var herd_boost: float = 0.0
## Po poslední ráně z něj opadne maso a vydrží ještě jednu.
@export var one_more_hit: bool = false
## Kolik padlých najednou oživí (0 = neumí to).
@export var raises: int = 0
## S jakou pravděpodobností se ve vlně vůbec objeví.
@export var appear: float = 1.0
## Kde ho hráč potká (do encyklopedie), když nechodí všude.
@export var home: String = ""
## Viditelná délka a šířka těla v pixelech (změřené z obrázku). Zbraně na blízko a bahno míří na tělo.
@export var body: Vector2 = Vector2.ZERO
@export var color: Color = Color.WHITE
## Letí: nezastaví ho pasti a zblízka na něj nedosáhnou.
@export var flying: bool = false
## Koho cestou přivolává, kolik najednou a jak často (sekundy).
@export var summons: Resource
@export var summon_count: int = 3
@export var summon_every: float = 7.0

## Jak často zatroubí a zrychlí zvířata kolem (sekundy, 0 = netroubí).
@export var trumpet_every: float = 0.0
## Jak často plivne jed na jednotku, která pak chvíli nebojuje (0 = neplive).
@export var spit_every: float = 0.0
## Finální boss mapy: přiletí jako poslední, má nahoře velký pruh životů a nejde odhodit.
@export var boss: bool = false
## Zařve po ztrátě třetiny a dvou třetin života: jednotky v dosahu tak dlouho nebojují (0 = neřve).
@export var screech: float = 0.0
## Kolikrát se za boj rozzuří a v zatáčce vrazí rovně do strany (0 = nikdy).
@export var charges: int = 0

@export_group("Ve vlnách")
@export var first_wave: int = 1
@export var base_count: int = 5
@export var count_per_wave: float = 1.0
@export var spawn_interval: float = 1.0
## Přijde jen každou kolikátou vlnu (od první).
@export var every: int = 1
## Vzácnější podoba, která ho občas nahradí.
@export var rare: Resource
@export var rare_chance: float = 0.0
