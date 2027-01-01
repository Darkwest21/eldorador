#include <array>
// Rychlý simulátor obrany Věžaře: stejná pravidla jako ve hře, bez grafiky a zvuku.
// Čísla se neopisují, čte je z vývozu export.gd. Pravidla jsou přepsaná ze scripts/*.gd;
// když se pravidlo ve hře změní, musí se změnit i tady a pustit ověření (viz README.md).
#include <algorithm>
#include <atomic>
#include <cassert>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <fstream>
#include <functional>
#include <map>
#include <memory>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

using std::string;
using std::vector;

static const int COLS = 20, ROWS = 9, TILE = 64, NCELL = COLS * ROWS;
static const float PI_F = 3.14159265358979f, TAU_F = 6.28318530717959f;

// ---------- vektor jako Godot Vector2 (float) ----------
struct V2 {
	float x = 0, y = 0;
	V2() {}
	V2(float a, float b) : x(a), y(b) {}
	V2 operator+(V2 o) const { return V2(x + o.x, y + o.y); }
	V2 operator-(V2 o) const { return V2(x - o.x, y - o.y); }
	V2 operator*(float s) const { return V2(x * s, y * s); }
	V2 operator*(V2 o) const { return V2(x * o.x, y * o.y); }
	V2 operator/(V2 o) const { return V2(x / o.x, y / o.y); }
	float len2() const { return x * x + y * y; }
	float len() const { return std::sqrt(len2()); }
	float dist(V2 o) const { return (*this - o).len(); }
	float dist2(V2 o) const { return (*this - o).len2(); }
	float dot(V2 o) const { return x * o.x + y * o.y; }
	float cross(V2 o) const { return x * o.y - y * o.x; }
	V2 normalized() const { float l = len(); return l == 0 ? V2() : V2(x / l, y / l); }
	V2 dir(V2 to) const { return (to - *this).normalized(); }
	float angle() const { return std::atan2(y, x); }
	V2 rotated(float a) const { float s = std::sin(a), c = std::cos(a); return V2(x * c - y * s, x * s + y * c); }
	V2 orthogonal() const { return V2(y, -x); }
	V2 toward(V2 to, float d) const {
		V2 v = to - *this;
		float l = v.len();
		return (l <= d || l < 1e-5f) ? to : *this + V2(v.x / l * d, v.y / l * d);
	}
};
static V2 from_angle(float a) { return V2(std::cos(a), std::sin(a)); }
static bool approx(float a, float b) {
	if (a == b) return true;
	float tol = 1e-5f * std::fabs(a);
	if (tol < 1e-5f) tol = 1e-5f;
	return std::fabs(a - b) < tol;
}
static bool approx(V2 a, V2 b) { return approx(a.x, b.x) && approx(a.y, b.y); }
static double angle_difference(double from, double to) {
	const double tau = 6.283185307179586;
	double d = std::fmod(to - from, tau);
	return std::fmod(2.0 * d, tau) - d;
}
static double lerp_angle(double from, double to, double w) { return from + angle_difference(from, to) * w; }
static V2 closest_on_segment(V2 p, V2 a, V2 b) {
	V2 ab = b - a;
	float l = ab.len2();
	if (l == 0) return a;
	float t = std::clamp((p - a).dot(ab) / l, 0.0f, 1.0f);
	return a + ab * t;
}

// ---------- náhoda ----------
struct Rng {
	uint64_t s;
	explicit Rng(uint64_t seed) : s(seed * 0x9E3779B97F4A7C15ULL + 0x2545F4914F6CDD1DULL) { next(); next(); }
	uint32_t next() {
		uint64_t z = (s += 0x9E3779B97F4A7C15ULL);
		z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
		z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
		return (uint32_t)((z ^ (z >> 31)) >> 32);
	}
	float f() { return next() * (1.0f / 4294967295.0f); }
	int i(int n) { return n <= 0 ? 0 : (int)(next() % (uint32_t)n); }
	float range(float a, float b) { return a + (b - a) * f(); }
	template <class T> void shuffle(vector<T> &v) {
		for (int k = (int)v.size() - 1; k > 0; k--) std::swap(v[k], v[i(k + 1)]);
	}
};

// ---------- data ----------
// Náhoda v pravidlech hry: každé losování má druh, místo a pořadí. Stejný výpočet je v kostka.gd,
// takže zkušební kopie hry a simulátor losují totéž a bitvy jdou porovnat snímek po snímku.
struct Dice {
	uint32_t number = 1;
	uint32_t counts[21][180] = {};
	uint32_t raw(int tag, int key) {
		uint32_t n = counts[tag][key]++;
		uint32_t x = number * 73856093u + tag * 19349663u + key * 83492791u + n * 2654435761u;
		x ^= x >> 16; x *= 0x85ebca6bu; x ^= x >> 13; x *= 0xc2b2ae35u;
		return x ^ (x >> 16);
	}
	double f(int tag, int key = 0) { return raw(tag, key) / 4294967296.0; }
	double span(int tag, int key, double a, double b) { return a + (b - a) * f(tag, key); }
	int i(int tag, int key, int n) { return n <= 0 ? 0 : (int)(raw(tag, key) % (uint32_t)n); }
	template <class T> void mix(int tag, vector<T> &v) { for (int k = (int)v.size() - 1; k > 0; k--) std::swap(v[k], v[i(tag, 0, k + 1)]); }
};

struct UnitType {
	string name, skill, shot;
	int cost = 0, unlock_wave = 0, max_level = 4, upgrade_cost = 0, evolve_cost = 0, evolve_wave = 0, volley_min = 1, pierce = 0, skill_every = 0;
	double damage = 0, attack_range = 0, cooldown = 1, projectile_speed = 0, damage_per_level = 0, range_per_level = 0, draw_size = 0, splash = 0, smoke = 0, muzzle = 0;
	double skill_chance = 0, special_chance = 0, special_damage = 1, special_radius = 0, special_slow = 0, special_slow_time = 0;
	vector<double> volley_chances;
	bool loads = false;
	int evolves_to = -1, id = -1;
};
struct TrapType {
	string name;
	int cost = 0, evolve_cost = 0, evolve_wave = 0, evolves_to = -1, id = -1;
	double slow = 0, most = 0.5;
	vector<double> share, slows;
	vector<int> upgrade_costs;
};
struct EnemyType {
	string name;
	double max_hp = 1, speed = 1, radius = 10, armor = 0, sprint = 0, herd_boost = 0, appear = 1, count_per_wave = 0, spawn_interval = 1, rare_chance = 0;
	double summon_every = 7, trumpet_every = 0, spit_every = 0;
	int reward = 0, base_damage = 1, escort_count = 0, raises = 0, summon_count = 3, first_wave = 0, base_count = 0, every = 1;
	bool scales = true, one_more_hit = false, flying = false, boss = false, dives = false, mud_proof = false, fixed_meat = false;
	double water_speed = 0, pack_boost = 0, jump_tiles = 0, jump_every = 0;
	double screech = 0, threat = 1, hide = 0;
	bool rams = false;
	V2 body;
	int becomes = -1, escort = -1, summons = -1, rare = -1, id = -1;
};
struct MapDef {
	string id;
	int seed = 0, goal = 20;
	double hp = 1; // násobek síly všech vln (jen pro zkoušky)
	bool only = false, night = false;
	string boss, chief;
	double b_more = 1.06, k[6] = {0, 0, 0, 0, 0, 0}, food[6] = {0, 0, 0, 0, 0, 0}, dur[6] = {0, 0, 0, 0, 0, 0}, b_beat = 0, b_peak = 1.25, b_rest = 0.85; // rozpočet vlny: síla, maso, čas (šest bodů od první do poslední vlny)
	double boss_hp = 0, b_first = 0.6, b_step = 0.1; // životy finálního bosse; první vlny po dohrání (velikost, přírůstek, síla)
	double lair = 0; // o kolik polí dál vyrazí boss z tůňky
	V2 pool;         // kde tůňka leží (body)
	float camp_x = 0, camp_y = 0;
	vector<std::pair<string, int>> waves;
	struct Rare { string name; int from; double chance; };
	vector<Rare> rare;
	struct Visit { string name; int least, most, from, to; };
	vector<Visit> seldom;
	vector<std::pair<string, vector<V2>>> routes;
	vector<int> free_cells, trap_cells, path_cells, ford, tar, tunnel, grave;
	bool geyser = false;
	float geyser_x = 0, geyser_y = 0, geyser_every = 9, geyser_reach = 1.3f;
};

struct Config {
	double start_food = 200, food_per_second = 1.2, base_lives = 22, wave_pause = 20;
	double more = 1.22, first_size = 0.6, size_step = 0.1, gap = 0.3, escort_gap = 0.45, extra_waves = 2;
	double star_share = 0.8, beyond_power = 2.5, beyond_price = 1.5, arrow_share = 0.3, melee_haste = 0.1, star_reach = 0.1;
	double star_power = -1;
	double star_price = -1, star_gate = 0, star_club = 1, silver_club = 2.6, silver_all = 1.15; // silver_* = násobek ceny stříbrných šipek // star_club = násobek ceny hvězdy jen u kyje // zkušební: cena hvězdy a odemykání hvězd vlnou // zkušební: síla hvězdy zvlášť od ceny (-1 = jako star_share)
	vector<double> star_split = {0.33, 0.18, 0.22};
	std::map<string, double> other;
	std::map<string, int> retire;
	// Pravidla, která ve hře nejsou v datech, ale dají se tu zkusit (výchozí = jak je ve hře).
	double sharp = 0, fire = 0, poison = 0;  // výzkumy z osady
};

struct Data {
	Config config;
	vector<UnitType> units;
	vector<TrapType> traps;
	vector<EnemyType> enemies;
	vector<int> unit_order, trap_order, enemy_order;
	vector<MapDef> maps;
	std::map<string, int> unit_id, trap_id, enemy_id;
	struct Check { string name; int count; double damage; int price; double reach, haste; int build; };
	vector<Check> checks;
	int enemy(const string &n) const {
		auto it = enemy_id.find(n);
		if (it == enemy_id.end()) { fprintf(stderr, "Neznámé zvíře %s\n", n.c_str()); exit(2); }
		return it->second;
	}
};

static vector<string> split(const string &s, char sep) {
	vector<string> out;
	size_t from = 0;
	while (true) {
		size_t at = s.find(sep, from);
		if (at == string::npos) { out.push_back(s.substr(from)); return out; }
		out.push_back(s.substr(from, at - from));
		from = at + 1;
	}
}
static double num(const string &s) { return s.empty() || s == "-" ? 0 : atof(s.c_str()); }
static vector<double> nums(const string &s) {
	vector<double> out;
	if (s.empty()) return out;
	for (auto &p : split(s, ',')) out.push_back(num(p));
	return out;
}
static vector<int> cell_list(const string &s) {
	vector<int> out;
	if (s.empty()) return out;
	for (auto &p : split(s, ' ')) {
		auto xy = split(p, ',');
		int x = atoi(xy[0].c_str()), y = atoi(xy[1].c_str());
		if (x >= 0 && y >= 0 && x < COLS && y < ROWS) out.push_back(y * COLS + x);
	}
	return out;
}

typedef std::map<string, std::map<string, string>> Table;

static void load(Data &d, const string &path, const vector<std::pair<string, string>> &sets, const vector<std::pair<string, double>> &muls) {
	std::ifstream in(path);
	if (!in) { fprintf(stderr, "Nejde otevřít %s\n", path.c_str()); exit(2); }
	Table units, traps, enemies, config;
	vector<string> uo, to, eo;
	string line;
	MapDef *m = nullptr;
	while (std::getline(in, line)) {
		auto f = split(line, '\t');
		const string &k = f[0];
		if (k == "config") config["config"][f[1]] = f[2];
		else if (k == "retire") d.config.retire[f[1]] = (int)num(f[2]);
		else if (k == "unit") units[f[1]][f[2]] = f.size() > 3 ? f[3] : "";
		else if (k == "trap") traps[f[1]][f[2]] = f.size() > 3 ? f[3] : "";
		else if (k == "enemy") enemies[f[1]][f[2]] = f.size() > 3 ? f[3] : "";
		else if (k == "order") {
			auto &dst = f[1] == "units" ? uo : f[1] == "traps" ? to : eo;
			dst.assign(f.begin() + 2, f.end());
		} else if (k == "check") {
			d.checks.push_back({f[1], (int)num(f[2]), num(f[3]), (int)num(f[4]), num(f[5]), num(f[6]), (int)num(f[7])});
		} else if (k == "map") {
			d.maps.emplace_back();
			m = &d.maps.back();
			m->id = f[1]; m->seed = (int)num(f[2]); m->goal = (int)num(f[3]); m->only = num(f[4]) != 0; m->night = num(f[5]) != 0; m->camp_x = num(f[6]); m->camp_y = num(f[7]);
		} else if (k == "mforce") { for (int i = 0; i < 6; i++) m->k[i] = num(f[i + 1]); }
		else if (k == "mfood") { for (int i = 0; i < 6; i++) m->food[i] = num(f[i + 1]); }
		else if (k == "mtime") { for (int i = 0; i < 6; i++) m->dur[i] = num(f[i + 1]); }
		else if (k == "mbeat") { m->b_beat = num(f[1]); m->b_peak = num(f[2]); m->b_rest = num(f[3]); }
		else if (k == "mboss_hp") { m->boss_hp = num(f[1]); m->chief = f[2]; }
		else if (k == "mboss") m->boss = f[1];
		else if (k == "mlair") { m->lair = num(f[1]); m->pool = V2((float)(num(f[2]) * 64.0), (float)(num(f[3]) * 64.0)); }
		else if (k == "mwave") m->waves.push_back({f[1], (int)num(f[2])});
		else if (k == "mrare") m->rare.push_back({f[1], (int)num(f[2]), num(f[3])});
		else if (k == "mseldom") m->seldom.push_back({f[1], (int)num(f[2]), (int)num(f[3]), (int)num(f[4]), (int)num(f[5])});
		else if (k == "route") {
			vector<V2> pts;
			for (auto &p : split(f[2], ' ')) { auto xy = split(p, ','); pts.push_back(V2(num(xy[0]), num(xy[1]))); }
			m->routes.push_back({f[1], pts});
		} else if (k == "cells") {
			auto list = cell_list(f.size() > 2 ? f[2] : "");
			if (f[1] == "free") m->free_cells = list;
			else if (f[1] == "trap") m->trap_cells = list;
			else if (f[1] == "path") m->path_cells = list;
			else if (f[1] == "ford") m->ford = list;
			else if (f[1] == "tar") m->tar = list;
			else if (f[1] == "tunnel") m->tunnel = list;
			else if (f[1] == "grave") m->grave = list;
		} else if (k == "geyser") {
			m->geyser = true; m->geyser_x = num(f[1]); m->geyser_y = num(f[2]); m->geyser_every = num(f[3]); m->geyser_reach = num(f[4]);
		}
	}
	// Úpravy z příkazové řádky: --set druh.jméno.pole=hodnota, --mul druh.jméno.pole=násobek (jméno může být *).
	auto edit = [&](const string &key, const std::function<string(const string &)> &change) {
		auto p = split(key, '.');
		if (p[0] == "config" && p.size() == 2) {
			if ((p[1] == "star_power" || p[1] == "star_price" || p[1] == "star_gate" || p[1] == "star_club" || p[1] == "silver_club" || p[1] == "silver_all") && !config["config"].count(p[1])) config["config"][p[1]] = (p[1] == "star_club" || p[1].rfind("silver", 0) == 0) ? "1" : "-1";
			if (!config["config"].count(p[1])) { fprintf(stderr, "Neznámé nastavení %s\n", key.c_str()); exit(2); }
			config["config"][p[1]] = change(config["config"][p[1]]);
			return;
		}
		if (p[0] == "map" && p.size() == 3) {
			int hits = 0;
			for (auto &mp : d.maps) {
				if (p[1] != "*" && mp.id != p[1]) continue;
				double *v = p[2] == "hp" ? &mp.hp : p[2] == "boss_hp" ? &mp.boss_hp : p[2] == "b_first" ? &mp.b_first : p[2] == "b_step" ? &mp.b_step : p[2] == "b_more" ? &mp.b_more : p[2] == "b_beat" ? &mp.b_beat : p[2].size() == 2 && p[2][0] == 'd' ? &mp.dur[p[2][1] - '0'] : p[2].size() == 2 && p[2][0] == 'f' ? &mp.food[p[2][1] - '0'] : p[2].size() == 2 && p[2][0] == 'k' ? &mp.k[p[2][1] - '0'] : p[2] == "b_peak" ? &mp.b_peak : p[2] == "b_rest" ? &mp.b_rest : nullptr;
				if (p[2] == "goal") { mp.goal = (int)num(change(std::to_string(mp.goal))); hits++; continue; }
				if (p[2].rfind("wave_", 0) == 0) {
					string who = p[2].substr(5);
					bool found = false;
					for (auto &w : mp.waves) if (w.first == who) { w.second = (int)num(change(std::to_string(w.second))); found = true; }
					if (!found) mp.waves.push_back({who, (int)num(change("0"))});
					hits++;
					continue;
				}
				if (!v) { fprintf(stderr, "Neznámé pole mapy %s\n", key.c_str()); exit(2); }
				// -1 = mapa nemá vlastní, platí obecné nastavení.
				double cur = *v;
				*v = num(change(std::to_string(cur)));
				hits++;
			}
			if (!hits) { fprintf(stderr, "Žádná mapa pro %s\n", key.c_str()); exit(2); }
			return;
		}
		Table *t = p[0] == "unit" ? &units : p[0] == "trap" ? &traps : p[0] == "enemy" ? &enemies : nullptr;
		if (!t || p.size() != 3) { fprintf(stderr, "Nerozumím %s\n", key.c_str()); exit(2); }
		int hits = 0;
		for (auto &row : *t) {
			if (p[1] != "*" && row.first != p[1]) continue;
			if (!row.second.count(p[2]) && p[2] != "threat" && p[2] != "hide") { fprintf(stderr, "Neznámé pole %s\n", key.c_str()); exit(2); }
			row.second[p[2]] = change(row.second[p[2]]);
			hits++;
		}
		if (!hits) { fprintf(stderr, "Nic neodpovídá %s\n", key.c_str()); exit(2); }
	};
	for (auto &s : sets) edit(s.first, [&](const string &) { return s.second; });
	for (auto &s : muls) edit(s.first, [&](const string &old) {
		auto p = split(s.first, '.');
		bool whole = p.back() == "base_damage" || p.back() == "reward" || p.back() == "cost" || p.back() == "upgrade_cost" || p.back() == "evolve_cost" || p.back() == "base_count";
		string out;
		for (auto &part : split(old, ',')) {
			double v = num(part) * s.second;
			if (whole && num(part) > 0) v = std::max(1.0, std::floor(v + 0.5));
			char buf[40];
			snprintf(buf, sizeof buf, "%.10g", v);
			out += (out.empty() ? "" : ",") + string(buf);
		}
		return out;
	});

	Config &c = d.config;
	auto &cf = config["config"];
	auto cg = [&](const char *key, double &v) { if (cf.count(key)) v = num(cf[key]); };
	cg("start_food", c.start_food); cg("food_per_second", c.food_per_second); cg("base_lives", c.base_lives); cg("wave_pause", c.wave_pause);
	cg("more", c.more); cg("first_size", c.first_size); cg("size_step", c.size_step);
	for (auto &mp : d.maps) { if (mp.b_more == 1.06) mp.b_more = c.more; mp.b_first = c.first_size; mp.b_step = c.size_step; }
	cg("gap", c.gap); cg("escort_gap", c.escort_gap); cg("extra_waves", c.extra_waves); cg("star_share", c.star_share); cg("beyond_power", c.beyond_power);
	cg("beyond_price", c.beyond_price); cg("arrow_share", c.arrow_share); cg("melee_haste", c.melee_haste); cg("star_reach", c.star_reach); cg("star_power", c.star_power); cg("star_price", c.star_price); cg("star_gate", c.star_gate); cg("star_club", c.star_club); cg("silver_club", c.silver_club); cg("silver_all", c.silver_all);
	cg("sharp", c.sharp); cg("fire", c.fire); cg("poison", c.poison);
	if (cf.count("star_split")) c.star_split = nums(cf["star_split"]);
	for (auto &kv : cf) c.other[kv.first] = num(kv.second);

	auto ids = [](Table &t, std::map<string, int> &out) { int i = 0; for (auto &r : t) out[r.first] = i++; };
	ids(units, d.unit_id); ids(traps, d.trap_id); ids(enemies, d.enemy_id);
	auto ref = [](std::map<string, int> &m, const string &n) { return n.empty() || n == "-" ? -1 : m.at(n); };
	for (auto &r : units) {
		UnitType u;
		auto &f = r.second;
		u.name = r.first; u.id = d.units.size();
		u.skill = f["skill"]; u.shot = f["shot"];
		u.cost = num(f["cost"]); u.unlock_wave = num(f["unlock_wave"]); u.max_level = num(f["max_level"]); u.upgrade_cost = num(f["upgrade_cost"]);
		u.evolve_cost = num(f["evolve_cost"]); u.evolve_wave = num(f["evolve_wave"]); u.volley_min = num(f["volley_min"]); u.pierce = num(f["pierce"]);
		u.skill_every = num(f["skill_every"]);
		u.damage = num(f["damage"]); u.attack_range = num(f["attack_range"]); u.cooldown = num(f["cooldown"]); u.projectile_speed = num(f["projectile_speed"]);
		u.damage_per_level = num(f["damage_per_level"]); u.range_per_level = num(f["range_per_level"]); u.draw_size = num(f["draw_size"]);
		u.splash = num(f["splash"]); u.smoke = num(f["smoke"]); u.muzzle = num(f["muzzle"]);
		u.skill_chance = num(f["skill_chance"]); u.special_chance = num(f["special_chance"]); u.special_damage = num(f["special_damage"]);
		u.special_radius = num(f["special_radius"]); u.special_slow = num(f["special_slow"]); u.special_slow_time = num(f["special_slow_time"]);
		u.volley_chances = nums(f["volley_chances"]);
		u.loads = num(f["loads"]) != 0;
		u.evolves_to = ref(d.unit_id, f["evolves_to"]);
		d.units.push_back(u);
	}
	for (auto &r : traps) {
		TrapType t;
		auto &f = r.second;
		t.name = r.first; t.id = d.traps.size();
		t.cost = num(f["cost"]); t.evolve_cost = num(f["evolve_cost"]); t.evolve_wave = num(f["evolve_wave"]);
		t.evolves_to = ref(d.trap_id, f["evolves_to"]);
		t.slow = num(f["slow"]); t.most = num(f["most"]);
		t.share = nums(f["share"]); t.slows = nums(f["slows"]);
		for (double v : nums(f["upgrade_costs"])) t.upgrade_costs.push_back((int)v);
		d.traps.push_back(t);
	}
	for (auto &r : enemies) {
		EnemyType e;
		auto &f = r.second;
		e.name = r.first; e.id = d.enemies.size();
		e.max_hp = num(f["max_hp"]); e.speed = num(f["speed"]); e.radius = num(f["radius"]); e.armor = num(f["armor"]); e.sprint = num(f["sprint"]);
		e.herd_boost = num(f["herd_boost"]); e.appear = num(f["appear"]); e.count_per_wave = num(f["count_per_wave"]); e.spawn_interval = num(f["spawn_interval"]);
		e.rare_chance = num(f["rare_chance"]); e.summon_every = num(f["summon_every"]); e.trumpet_every = num(f["trumpet_every"]); e.spit_every = num(f["spit_every"]);
		e.reward = num(f["reward"]); e.base_damage = num(f["base_damage"]); e.escort_count = num(f["escort_count"]); e.raises = num(f["raises"]);
		e.summon_count = num(f["summon_count"]); e.first_wave = num(f["first_wave"]); e.base_count = num(f["base_count"]); e.every = num(f["every"]);
		e.scales = num(f["scales"]) != 0; e.one_more_hit = num(f["one_more_hit"]) != 0; e.flying = num(f["flying"]) != 0;
		e.boss = num(f["boss"]) != 0; e.screech = num(f["screech"]);
		e.fixed_meat = num(f["fixed_meat"]) != 0; e.dives = num(f["dives"]) != 0; e.mud_proof = num(f["mud_proof"]) != 0; e.water_speed = num(f["water_speed"]);
		e.pack_boost = num(f["pack_boost"]); e.jump_tiles = num(f["jump_tiles"]); e.jump_every = num(f["jump_every"]);
		if (f.count("rams")) e.rams = num(f["rams"]) != 0;
		if (f.count("threat")) e.threat = num(f["threat"]);
		if (f.count("hide")) e.hide = num(f["hide"]);
		auto b = nums(f["body"]);
		if (b.size() == 2) e.body = V2(b[0], b[1]);
		e.becomes = ref(d.enemy_id, f["becomes"]); e.escort = ref(d.enemy_id, f["escort"]); e.summons = ref(d.enemy_id, f["summons"]); e.rare = ref(d.enemy_id, f["rare"]);
		d.enemies.push_back(e);
	}
	for (auto &n : uo) d.unit_order.push_back(d.unit_id.at(n));
	for (auto &n : to) d.trap_order.push_back(d.trap_id.at(n));
	for (auto &n : eo) d.enemy_order.push_back(d.enemy_id.at(n));
}

// ---------- vzorce jednotek (unit.gd) ----------
struct Rules {
	const Data &d;
	vector<vector<double>> power_tab;
	vector<vector<int>> price_tab;
	vector<int> build;
	explicit Rules(const Data &data) : d(data) {
		build.resize(d.units.size());
		for (auto &u : d.units) build[u.id] = build_price(u);
		power_tab.resize(d.units.size());
		price_tab.resize(d.units.size());
		for (auto &u : d.units) {
			for (int c = 0; c <= 3 * u.max_level + 1; c++) power_tab[u.id].push_back(power_raw(u, c));
			for (int c = 0; c < 3 * u.max_level; c++) price_tab[u.id].push_back(price_raw(u, c));
		}
	}
	double salvo(const UnitType &u) const {
		double n = u.volley_min;
		for (size_t i = 0; i < u.volley_chances.size(); i++) n += i * u.volley_chances[i];
		return n;
	}
	static double ability_worth(const UnitType &u) {
		const string &s = u.skill;
		return s == "twin" ? 1.33 : s == "double" ? 1.25 : s == "blast" ? 1.2 : s == "frenzy" ? 1.2 : s == "boulder" ? 1.17 : s == "backstab" ? 1.15 : 1.0;
	}
	int arrows_of(const UnitType &u, int level, int stars) const { return (stars > 0 ? u.max_level : level) - 1; }
	double haste_of(const UnitType &u, int level, int stars) const {
		if (u.projectile_speed > 0) return 1.0;
		return 1.0 + d.config.melee_haste * (arrows_of(u, level, stars) + stars);
	}
	double reach_of(const UnitType &u, int level, int stars) const {
		double extra = u.projectile_speed <= 0 ? d.config.star_reach * stars : u.range_per_level * arrows_of(u, level, stars);
		return u.attack_range + extra;
	}
	double output(const UnitType &u, int at_stars) const {
		return u.damage * salvo(u) / u.cooldown * haste_of(u, u.max_level, at_stars) * ability_worth(u);
	}
	int build_price(const UnitType &u) const {
		for (int first : d.unit_order) {
			const UnitType *step = &d.units[first];
			int sum = step->cost;
			while (step) {
				if (step->id == u.id) return sum;
				sum += step->evolve_cost;
				step = step->evolves_to >= 0 ? &d.units[step->evolves_to] : nullptr;
			}
		}
		return u.cost;
	}
	int arrow_price(const UnitType &u, int arrow) const {
		return (int)std::ceil(build_price(u) * d.config.arrow_share * (1.0 + 0.25 * arrow) / 5.0 - 0.001) * 5;
	}
	double next_price(const UnitType &u) const {
		const UnitType &n = d.units[u.evolves_to];
		double sum = llround(u.evolve_cost / 0.7 / 5.0) * 5;
		for (int a = 0; a < n.max_level - 1; a++) sum += arrow_price(n, a);
		return sum;
	}
	std::pair<double, double> stage(const UnitType &u, int rank) const {
		const UnitType *step = &u;
		double full = 1.0 + step->damage_per_level * (step->max_level - 1);
		double power = output(*step, 0) * full;
		double price = step->upgrade_cost * 10.0;
		for (int i = 0; i < rank; i++) {
			if (step->evolves_to >= 0) {
				price = next_price(*step);
				step = &d.units[step->evolves_to];
				power = output(*step, 0) * (1.0 + step->damage_per_level * (step->max_level - 1));
			} else {
				power *= d.config.beyond_power;
				if (i > 0) price *= d.config.beyond_price;
			}
		}
		return {power, price};
	}
	double rank_power(const UnitType &u, int rank) const {
		if (rank == 0) return 1.0 + u.damage_per_level * (u.max_level - 1);
		return (d.config.star_power > 0 ? d.config.star_power : d.config.star_share) * stage(u, rank).first / output(u, rank);
	}
	double power_raw(const UnitType &u, int count) const {
		int size = u.max_level;
		if (count < size) return 1.0 + u.damage_per_level * count;
		int rank = count / size;
		if (rank >= 3) return rank_power(u, 3);
		double a = rank_power(u, rank - 1), b = rank_power(u, rank);
		return a + (b - a) * ((double)(count % size + 1) / size);
	}
	int price_raw(const UnitType &u, int count) const {
		int size = u.max_level;
		if (count < size - 1) return arrow_price(u, count);
		int rank = (count + 1) / size, part = (count + 1) % size;
		int total = (int)std::ceil((d.config.star_price > 0 ? d.config.star_price : d.config.star_share) * stage(u, rank).second / 5.0 - 0.001) * 5;
		if (rank >= 3) return total;
		const auto &split_ = d.config.star_split;
		// Stříbrné šipky (část 1 a dál) jsou dražší, u kyje nejvíc.
		double more = d.config.silver_all * (&u == &d.units[d.unit_id.at("club")] ? d.config.silver_club : 1);
		auto silver = [&](int v) { return (int)std::llround(v * more / 5.0) * 5; };
		if (part < (int)split_.size()) {
			int piece = (int)std::llround(total * split_[part] / 5.0) * 5;
			return part == 0 ? piece : silver(piece);
		}
		int rest = total;
		for (double s : split_) rest -= (int)std::llround(total * s / 5.0) * 5;
		return silver(rest);
	}
	double power(int unit, int count) const { return power_tab[unit][std::min(count, (int)power_tab[unit].size() - 1)]; }
	int price(int unit, int count) const { return price_tab[unit][std::min(count, (int)price_tab[unit].size() - 1)]; }
};

// ---------- herní objekty ----------
struct Actor {
	enum Kind { UNIT, TRAP, ENEMY, SHOT, PILE, SPIT, CANISTER } kind;
	bool gone = false;
	explicit Actor(Kind k) : kind(k) {}
	virtual ~Actor() {}
};
struct Enemy : Actor {
	Enemy() : Actor(ENEMY) {}
	const EnemyType *data = nullptr;
	double max_hp = 1, hp = 1, multiplier = 1, trap_taken = 0;
	long id = 0;
	double travelled = 0, angle = 0, pace = 1;
	bool alive = true, covered = false, mired = false, sprinted = false, sickly = false;
	int bounty = 0, next = 1, cell = -1000000, raise_left = 2;
	double guard = 0, raise_in = 4, shove = 0, hatch = 0, dizzy = 0, toot_in = 3, rush = 0, spit_in = 2, spit = 0, shove_rest = 0;
	double screeching = 0;
	double intro = -1, fury_t = 0, corner_at = 0;  // příchod aligátora, rozzuřený nosorožec
	int fury = 0, judged = 0;
	V2 from, to, edge;
	int screeches = 0;
	double slow = 0, slow_left = 0, call_in = 3, calling = 0, sprint = 0, rising = 0;
	float burn_t = 0, burn_r = 0, poison_t = 0, poison_r = 0;  // ve hře ve Vector2 (float)
	int spit_at = -1;
	bool under = false, airborne = false;
	double jump_in = 2.5, jump_t = 0, jump_length = 0;
	int jump_next = 1;
	V2 jump_from, jump_to;
	V2 pos;
	vector<V2> pts;
};
struct Unit : Actor {
	Unit() : Actor(UNIT) {}
	const UnitType *data = nullptr;
	int level = 1, stars = 0, cell = 0, paid = 0;
	double away = -1;  // přesouvá se (0,7 s nebojuje)
	double cooldown = 0, since = 99, loading = 0, look_in = 0, frenzy = 0, whirl = 0, hold = 0, cross = 0, blind = 0;
	int attacks = 0, kills = 0, whirl_hits = 0;
	double angle = 0;
	Enemy *seen = nullptr, *second = nullptr;
	V2 pos;
};
struct Trap : Actor {
	Trap() : Actor(TRAP) {}
	const TrapType *data = nullptr;
	int level = 1, cell = 0, paid = 0;
	V2 pos;
};
struct Shot : Actor {
	Shot() : Actor(SHOT) {}
	int kind = 0;  // 0 obyčejná, 1 kámen, 2 balvan, 3 raketa, 4 koule, 5 střela
	bool fire = false, fixed = false, blast = false;
	int drop = 0, pierce = 0;  // drop: 1 mršina, 2 balvan
	double splash = 0, reach = 0, delay = 0, knock = 0, damage = 0, speed = 0, slow = 0, slow_time = 0, flown = 0;
	V2 pos, aim, scatter, dir;
	Enemy *target = nullptr;
	Unit *archer = nullptr;
	vector<Enemy *> hit;
};
struct Pile : Actor {
	Pile() : Actor(PILE) {}
	bool rock = false;
	double power = 0, age = 0, tick = 0;
	V2 pos;
};
struct Spit : Actor {
	Spit() : Actor(SPIT) {}
	int unit = -1;
	double age = 0;
	bool hit = false;
};
struct Canister : Actor {
	Canister() : Actor(CANISTER) {}
	double heading = 0, damage = 0, age = 0;
	V2 pos;
	vector<Enemy *> hit;
};

struct Stream { std::deque<int> queue; double timer = 0; int wave = 0, quick = 0; double pay = 1, mult = 0, tempo = 1; };

struct Result {
	int wave = 0, food = 0, lives = 0;
	bool won = false;
	vector<int> lives_at;  // životy na konci každé vlny (jako bot)
	std::map<string, int> kinds;
	double seconds = 0;
	int left = 0;
};

struct Action { long frame; int wave; string what, a, b; int x = -1, y = -1; };

static bool g_endless = false;
static int g_until = 120;
struct Game {
	const Data &d;
	const Rules &R;
	const MapDef &map;
	Dice dice;
	Rng bot_rng;
	std::ostream *trace = nullptr;  // zápis bitvy pro porovnání se hrou (příkaz dvojce)
	vector<string> *acts = nullptr;
	void act(const char *what, const string &name, int cell) { if (acts) acts->push_back(std::to_string(frame) + "\t" + what + "\t" + name + "\t" + std::to_string(cell % COLS) + "\t" + std::to_string(cell / COLS)); }
	double dt;  // jako delta v Godotu (double)

	vector<std::unique_ptr<Actor>> store;
	vector<Actor *> actors;          // pořadí jako strom uzlů
	vector<Enemy *> all, stinkers, held, leaders;
	vector<Pile *> stones;
	vector<Trap *> muds;
	vector<Unit *> units;            // v pořadí postavení (jako slovník ve hře)
	vector<Trap *> traps;
	Unit *unit_at[NCELL] = {};
	Trap *trap_at[NCELL] = {};
	bool occupied[NCELL] = {}, free_[NCELL] = {}, trapable[NCELL] = {}, path[NCELL] = {}, ford[NCELL] = {}, tar[NCELL] = {}, tunnel[NCELL] = {};
	vector<int> path_list;

	double lives;
	bool over = false, won = false, flooded = false;
	long frame = 0;
	std::map<const Enemy *, std::pair<long, int>> born;  // jen pro sondu
	// ekonomika
	int food;
	bool running = false;
	double partial = 0;
	// vlny
	long wave_frame = 0;
	int earned = 0, spent = 0;
	double far = 0;
	int wave = 0, extra = 0;
	double countdown = -1, gap = 0, pay = 1, carry = 0;
	vector<Stream> streams;
	int lane_wave = -1, lane_share = 5;
	vector<std::pair<int, string>> visits;
	vector<int> lanes;
	// noc
	bool full = false;
	double dark_left = 0;
	vector<std::pair<int, double>> pending;
	double moon = 1;
	bool dark = false;
	double geyser_in = 0;
	vector<Enemy *> fallen;
	std::map<int, int> line_steps;

	Game(const Rules &rules, const MapDef &m, uint64_t seed, double delta) : d(rules.d), R(rules), map(m), bot_rng(seed * 31 + 7), dt(delta) {
		dice.number = (uint32_t)(seed % 1000003);
		lives = d.config.base_lives;
		food = (int)d.config.start_food;
		for (int c : m.free_cells) free_[c] = true;
		for (int c : m.trap_cells) trapable[c] = true;
		for (int c : m.path_cells) path[c] = true;
		for (int c : m.ford) ford[c] = true;
		for (int c : m.tar) tar[c] = true;
		for (int c : m.tunnel) tunnel[c] = true;
		path_list = m.path_cells;
		geyser_in = m.geyser_every;
		actors.reserve(4096);
		all.reserve(512);
		// hosté (vzácný orel): kolikrát a ve kterých vlnách přijdou
		for (auto &g : map.seldom) {
			vector<int> open_waves;
			for (int w = g.from; w <= g.to; w++) open_waves.push_back(w);
			dice.mix(19, open_waves);
			int count = g.least + dice.i(20, 0, g.most - g.least + 1);
			for (int n = 0; n < count && n < (int)open_waves.size(); n++) visits.push_back({open_waves[n], g.name});
		}
	}

	template <class T> T *make() {
		T *p = new T();
		store.emplace_back(p);
		return p;
	}
	static V2 center(int cell) { return V2((cell % COLS + 0.5f) * TILE, (cell / COLS + 0.5f) * TILE); }
	template <class T> static void erase(vector<T> &v, T x) {
		auto it = std::find(v.begin(), v.end(), x);
		if (it != v.end()) v.erase(it);
	}
	bool can_place_unit(int c) const { return free_[c] && !occupied[c]; }
	bool can_place_trap(int c) const { return trapable[c] && !occupied[c]; }

	// ----- jednotky: hodnoty -----
	double reach_of(const Unit &u) const { return R.reach_of(*u.data, u.level, u.stars); }
	double attack_range(const Unit &u) const {
		double r = reach_of(u);
		return dark ? std::max(r * 0.5, std::min(r, 1.5)) : r;
	}
	int steps(const Unit &u) const { return u.stars * u.data->max_level + u.level - 1; }
	double damage(const Unit &u) const {
		double bonus = u.data->projectile_speed <= 0 && d.config.sharp > 0 ? 1.2 : 1.0;
		return u.data->damage * R.power(u.data->id, steps(u)) * bonus;
	}
	double rate(const Unit &u) const { return (u.frenzy > 0 ? 2.0 : 1.0) * R.haste_of(*u.data, u.level, u.stars); }
	static bool can_upgrade(const Unit &u) { return u.data->max_level > 1 && u.stars < 3; }
	static bool star_next(const Unit &u) { return can_upgrade(u) && u.level >= u.data->max_level; }
	int upgrade_price(const Unit &u) const {
		if (d.config.star_club != 1 && (u.stars > 0 || u.level >= u.data->max_level) && u.data->id == d.unit_id.at("club"))
			return (int)(R.price(u.data->id, steps(u)) * d.config.star_club);
		if (d.config.star_gate > 0 && u.level >= u.data->max_level && wave < 2 + 4 * (u.stars + 1)) return 1000000000;
		return R.price(u.data->id, steps(u));
	}
	bool can_evolve(const Unit &u) const { return u.data->evolves_to >= 0 && wave >= u.data->evolve_wave && u.level >= u.data->max_level && u.stars == 0; }
	static bool can_upgrade(const Trap &t) { return t.level <= (int)t.data->upgrade_costs.size() && t.level < 3; }

	void upgrade(Unit &u) {
		if (!can_upgrade(u)) return;
		act("up", "-", u.cell);
		if (u.paid > 0) u.paid += upgrade_price(u);
		if (u.level < u.data->max_level) u.level++;
		else { u.stars++; u.level = 1; }
	}
	void evolve(Unit &u) {
		act("ev", "-", u.cell);
		if (u.paid > 0) u.paid += u.data->evolve_cost;
		u.data = &d.units[u.data->evolves_to];
		u.level = 1; u.stars = 0; u.attacks = 0; u.kills = 0; u.frenzy = 0; u.whirl = 0; u.loading = 0; u.since = 99;
	}

	// ----- stavění -----
	bool spend(int n) {
		if (food < n) return false;
		food -= n;
		return true;
	}
	bool build_unit(int type, int cell) {
		if (!can_place_unit(cell) || !spend(R.build[type])) return false;
		act("unit", d.units[type].name, cell);
		Unit *u = make<Unit>();
		u->data = &d.units[type];
		u->cell = cell;
		u->pos = center(cell);
		u->paid = R.build[type];
		u->look_in = dice.f(1, cell) * 0.12;
		u->angle = u->pos.y < ROWS * TILE / 2.0f ? PI_F / 2 : -PI_F / 2;
		occupied[cell] = true;
		actors.push_back(u);
		units.push_back(u);
		unit_at[cell] = u;
		return true;
	}
	static int nice_price(int v) {
		if (v <= 0) return v;
		int last = v % 10, tens = v - last;
		return std::max(tens + (last <= 3 ? 0 : last <= 7 ? 5 : 10), 5);
	}
	bool move_unit(int from, int to) {
		Unit *u = unit_at[from];
		if (!u || !can_place_unit(to) || !spend(nice_price((u->paid * 15 + 99) / 100))) return false;
		u->away = 0;
		act("move", std::to_string(from), to);
		occupied[from] = false; unit_at[from] = nullptr;
		occupied[to] = true; unit_at[to] = u;
		u->cell = to; u->pos = center(to);
		return true;
	}
	bool sell(int cell) {
		Unit *u = unit_at[cell];
		Trap *t = trap_at[cell];
		if (!u && !t) return false;
		act("sell", "-", cell);
		occupied[cell] = false;
		if (u) { food += nice_price(u->paid * 7 / 10); unit_at[cell] = nullptr; u->gone = true; erase(units, u); }
		else { food += nice_price(t->paid * 7 / 10); trap_at[cell] = nullptr; t->gone = true; erase(traps, t); if (t->data->slow > 0) erase(muds, t); }
		return true;
	}
	bool build_trap(int type, int cell) {
		if (!can_place_trap(cell) || !spend(d.traps[type].cost)) return false;
		act("trap", d.traps[type].name, cell);
		Trap *t = make<Trap>();
		t->data = &d.traps[type];
		t->paid = t->data->cost;
		t->cell = cell;
		t->pos = center(cell);
		occupied[cell] = true;
		actors.insert(actors.begin(), t);
		traps.push_back(t);
		trap_at[cell] = t;
		if (t->data->slow > 0) muds.push_back(t);
		return true;
	}
	bool upgrade_trap(Trap &t) {
		if (!can_upgrade(t) || !spend(t.data->upgrade_costs[t.level - 1])) return false;
		t.paid += t.data->upgrade_costs[t.level - 1];
		t.level++;
		act("up", "-", t.cell);
		return true;
	}
	static double strength(const Trap &t) { return t.data->slow > 0 ? t.data->slows[t.level - 1] : 0.0; }

	// ----- evoluce celé řady (main.gd) -----
	struct Line { bool unit; int base, now, price; bool open; };
	int line_now(bool unit, int base) const {
		auto it = line_steps.find(unit ? base : 1000 + base);
		int at = base;
		int n = it == line_steps.end() ? 0 : it->second;
		for (int i = 0; i < n; i++) {
			int next = unit ? d.units[at].evolves_to : d.traps[at].evolves_to;
			if (next >= 0) at = next;
		}
		return at;
	}
	vector<Line> lines() const {
		vector<Line> out;
		for (int base : d.unit_order) {
			const UnitType &now = d.units[line_now(true, base)];
			if (now.evolves_to < 0 || wave < d.units[base].unlock_wave) continue;
			int up = now.upgrade_cost * (now.max_level * (now.max_level - 1) / 2);
			out.push_back({true, base, now.id, 3 * (R.build[now.id] + up + now.evolve_cost), wave >= now.evolve_wave});
		}
		for (int base : d.trap_order) {
			if (d.traps[base].evolves_to < 0) continue;
			const TrapType &now = d.traps[line_now(false, base)];
			if (now.evolves_to < 0) continue;
			int up = 0;
			for (int p : now.upgrade_costs) up += p;
			out.push_back({false, base, now.id, 3 * (now.cost + up + now.evolve_cost), wave >= now.evolve_wave});
		}
		return out;
	}
	bool evolve_line(bool unit, int base) {
		for (const Line &l : lines()) {
			if (l.unit != unit || l.base != base || !l.open) continue;
			if (!spend(l.price)) return false;
			line_steps[unit ? base : 1000 + base]++;
			if (unit) {
				int target = d.units[l.now].evolves_to;
				for (Unit *u : units) {
					for (int step = base; step >= 0 && step != target; step = d.units[step].evolves_to) {
						if (u->data->id != step) continue;
						if (u->stars == 0) {
							int keep = u->paid;
							while (u->data->id != target && u->data->evolves_to >= 0) evolve(*u);
							u->paid = keep;
						}
						break;
					}
				}
			} else {
				for (Trap *t : traps) {
					if (t->data->id != base) continue;
					if (t->data->slow > 0) erase(muds, t);
					t->data = &d.traps[t->data->evolves_to];
					t->level = 1;
					if (t->data->slow > 0) muds.push_back(t);
				}
			}
			return true;
		}
		return false;
	}

	// ----- zvířata -----
	static V2 half_body(const EnemyType &t) {
		return t.body.x != 0 || t.body.y != 0 ? V2(t.body.x / 2, t.body.y / 2) : V2(t.radius * 1.5, t.radius);
	}
	float body_toward(const Enemy &e, V2 from) const {
		V2 way = (from - e.pos).rotated(-e.angle).normalized();
		V2 h = half_body(*e.data);
		return V2(h.x * way.x, h.y * way.y).len();
	}
	double mud_here(const Enemy &e) const {
		double best = 0;
		if (e.data->flying || e.data->mud_proof || e.airborne || muds.empty()) return best;
		V2 h = half_body(*e.data) * 0.8f;
		float reach = std::max(h.x, h.y) + 0.01f;
		for (Trap *m : muds) {
			V2 spot(std::clamp(e.pos.x, m->pos.x - 32.0f, m->pos.x + 32.0f), std::clamp(e.pos.y, m->pos.y - 32.0f, m->pos.y + 32.0f));
			V2 off = spot - e.pos;
			if (std::fabs(off.x) > reach || std::fabs(off.y) > reach) continue;
			V2 near = off.rotated(-e.angle);
			if ((near / h).len2() <= 1.0f) best = std::max(best, strength(*m));
		}
		return best;
	}
	void leave(Enemy *e) {
		erase(all, e);
		if (e->data->herd_boost > 0 || !leaders.empty()) erase(leaders, e);
		if (!stinkers.empty()) erase(stinkers, e);
		if (!held.empty()) erase(held, e);
	}
	void setup_enemy(Enemy &e, int type, vector<V2> points, double mult) {
		e.data = &d.enemies[type];
		e.max_hp = e.data->max_hp * mult;
		e.hp = e.max_hp;
		e.multiplier = mult;
		e.bounty = e.data->reward;
		// past_edge
		int last = (int)points.size() - 1;
		if (last >= 1) {
			V2 end = points[last], size(COLS * TILE, ROWS * TILE);
			bool inside = end.x > 1 && end.x < size.x - 1 && end.y > 1 && end.y < size.y - 1;
			bool outside = end.x < -1 || end.x > size.x + 1 || end.y < -1 || end.y > size.y + 1;
			if (!inside && !outside)
				points[last] = end + points[last - 1].dir(end) * (float)(std::max((double)e.data->body.x, e.data->radius * 2.0) / 2.0 + 8.0);
		}
		e.pts = std::move(points);
		e.pos = e.pts[0];
	}
	void add_enemy(Enemy *e) {
		e->id = ++next_id;
		actors.push_back(e);
		all.push_back(e);
		if (e->data->herd_boost > 0) leaders.push_back(e);
	}
	void join(Enemy &e, const Enemy &leader, int number) {
		float ring = leader.data->boss ? (float)leader.data->radius + 22.0f : 34.0f;
		e.pos = leader.pos + from_angle(number * TAU_F / leader.data->summon_count) * ring;
		e.travelled = std::max(leader.travelled - number * 6.0, 0.0);
		e.next = leader.next;
		e.angle = leader.angle;
	}
	std::function<void(const Enemy &, bool)> gone_hook;
	void die(Enemy &e) {
		if (gone_hook) gone_hook(e, false);
		e.alive = false;
		e.gone = true;
		leave(&e);
		food += e.bounty;
		if (e.data->every <= 1 && e.data->raises == 0 && e.bounty > 0) {
			fallen.push_back(&e);
			if (fallen.size() > 8) fallen.erase(fallen.begin());
		}
	}
	int source = 0; // 0 zblízka a ostatní, 1 lehká střela, 2 těžký stroj
	void take_damage(Enemy &e, double amount) {
		if (source > 0 && e.data->hide > 0) amount *= 1.0 - e.data->hide * (source == 2 ? 0.4 : 1.0);
		if (!e.alive || e.covered || e.guard > 0 || e.intro >= 0) return;
		amount *= 1.0 - e.data->armor;
		e.hp -= amount;
		if (e.data->sprint > 0 && !e.sprinted && e.hp > 0 && e.hp < e.max_hp * 0.6 && mud_here(e) <= 0) {
			e.sprinted = true;
			e.sprint = 2.5;
		}
		if (e.hp <= 0 && e.data->becomes >= 0) { shed(e); return; }
		if (e.hp <= 0) die(e);
	}
	void shed(Enemy &e) {
		bool one = e.data->one_more_hit;
		if (e.data->name.rfind("turtle", 0) == 0) e.hatch = 1.5;
		bool was_leader = e.data->herd_boost > 0;
		e.data = &d.enemies[e.data->becomes];
		(void)was_leader;
		e.max_hp = e.data->max_hp * e.multiplier;
		e.hp = one ? 1.0 : e.max_hp;
		e.trap_taken = 0;
		e.bounty = e.data->reward;
		e.guard = std::max(0.35, e.hatch);
	}
	void apply_terrain(Enemy &e, int x, int y) {
		if (e.data->flying) return;
		bool in = x >= 0 && y >= 0 && x < COLS && y < ROWS;
		int c = y * COLS + x;
		bool wet = in && ford[c];
		e.pace = wet ? (e.data->water_speed > 0 ? e.data->water_speed : 0.6) : in && tar[c] ? 0.5 : 1.0;
		if (e.data->dives) e.under = wet;
		e.covered = in && tunnel[c];
	}
	void enter(Enemy &e) {
		int x = (int)std::floor(e.pos.x / TILE), y = (int)std::floor(e.pos.y / TILE);
		int key = y * 1000 + x;
		if (key == e.cell) return;
		e.cell = key;
		apply_terrain(e, x, y);
		if (x >= 0 && y >= 0 && x < COLS && y < ROWS) {
			Trap *t = trap_at[y * COLS + x];
			if (t && !e.data->flying) affect(*t, e);
		}
	}
	void affect(Trap &t, Enemy &e) {
		if (t.data->share.empty()) return;
		double left = e.max_hp * t.data->most - e.trap_taken;
		double hit = std::min(e.hp * t.data->share[t.level - 1], left);
		if (hit <= 0) return;
		e.trap_taken += hit;
		if (d.config.poison > 0) {
			double sting = std::min(hit * 0.75, left - hit);
			if (sting > 0) {
				e.trap_taken += sting;
				afflict(e, false, sting, 4.0);
			}
		}
		take_damage(e, hit / (1.0 - e.data->armor));
	}
	static void afflict(Enemy &e, bool fire, double total, double time) {
		if (fire) { e.burn_t = time; e.burn_r = total / time; }
		else { e.poison_t = time; e.poison_r = total / time; }
	}
	void walk(Enemy &e, double step) {
		while (e.alive && step > 0 && e.next < (int)e.pts.size()) {
			double moved = std::min(std::min(step, (double)e.pos.dist(e.pts[e.next])), 32.0);
			e.pos = e.pos.toward(e.pts[e.next], moved);
			e.travelled += moved;
			step -= moved;
			if (approx(e.pos, e.pts[e.next])) e.next++;
			enter(e);
		}
	}
	void walk_back(Enemy &e, double step) {
		while (e.alive && step > 0 && e.next > 0) {
			V2 goal = e.pts[e.next - 1];
			if (e.pos.dist(goal) < 0.01f) {
				if (e.next <= 1) break;
				e.next--;
				continue;
			}
			double moved = std::min(std::min(step, (double)e.pos.dist(goal)), 32.0);
			e.pos = e.pos.toward(goal, moved);
			e.travelled = std::max(e.travelled - moved, 0.0);
			step -= moved;
			enter(e);
		}
	}
	double step_of(Enemy &e) {
		double step = e.data->speed * TILE * dt * e.pace;
		double mud = mud_here(e);
		if (mud > 0) { e.mired = true; e.sprint = 0; }
		step *= hurry(e);
		double brake = mud;
		if (e.slow_left > 0) brake = std::max(brake, e.slow);
		step *= 1.0 - brake;
		if (e.slow_left > 0) {
			e.slow_left -= dt;
			if (e.slow_left <= 0) { erase(stinkers, &e); e.sickly = false; }
		}
		for (Enemy *o : stinkers)
			if (o != &e && !e.data->flying && !o->data->flying && o->travelled > e.travelled)
				step = std::min(step, std::max(o->travelled - e.travelled - 34.0, 0.0));
		if (!e.data->flying && (!stones.empty() || !held.empty())) step = behind_stone(e, step);
		return step;
	}
	double hurry(Enemy &e) {
		double faster = 1.0;
		if (e.sprint > 0) { e.sprint -= dt; faster = e.data->sprint; }
		if (e.rush > 0 && !e.mired) faster = std::max(faster, 1.5);
		if (!e.mired && !e.data->flying && e.data->herd_boost <= 0) {
			for (Enemy *l : leaders)
				if (l != &e && e.pos.dist(l->pos) <= 384.0f) { faster = std::max(faster, l->data->herd_boost); break; }
		}
		if (e.data->pack_boost > 0 && !e.mired) {
			int mates = 0;
			for (Enemy *o : all)
				if (o != &e && o->data == e.data && e.pos.dist(o->pos) <= 3.0f * TILE && ++mates >= 2) break;
			if (mates >= 2) faster = std::max(faster, e.data->pack_boost);
		}
		return faster * moon;
	}
	bool aim_jump(Enemy &e) {
		double far = e.data->jump_tiles * TILE, left = far;
		V2 at = e.pos;
		int n = e.pts.size();
		for (int i = e.next; i < n; i++) {
			float len = at.dist(e.pts[i]);
			if (len >= left) {
				if (i == n - 1 && len - left < TILE) return false;
				e.jump_from = e.pos;
				e.jump_to = at.toward(e.pts[i], left);
				e.jump_next = i;
				e.jump_length = far;
				e.angle = (e.jump_to - e.pos).angle();
				return true;
			}
			left -= len;
			at = e.pts[i];
		}
		return false;
	}
	bool jumps(Enemy &e) {
		const double CROUCH = 0.35, JUMP = 0.75;
		if (e.jump_t <= 0) {
			e.jump_in -= dt;
			if (e.jump_in > 0 || !aim_jump(e)) return false;
			e.jump_t = CROUCH + JUMP;
			return true;
		}
		e.jump_t -= dt;
		double flight = JUMP - e.jump_t;
		if (flight < 0) return true;
		if (!e.airborne) {
			e.airborne = true;
			if (!held.empty()) erase(held, &e);
		}
		e.pos = e.jump_from + (e.jump_to - e.jump_from) * (float)std::clamp(flight / JUMP, 0.0, 1.0);
		if (e.jump_t > 0) return true;
		e.airborne = false;
		e.pos = e.jump_to;
		e.next = e.jump_next;
		e.travelled += e.jump_length;
		e.jump_t = 0;
		e.jump_in = e.data->jump_every;
		e.angle = (e.pts[e.next] - e.pos).angle();
		enter(e);
		return false;
	}
	double behind_stone(Enemy &e, double step) {
		double room = INFINITY;
		if (e.next < (int)e.pts.size() && !stones.empty()) {
			V2 way = e.pos.dir(e.pts[e.next]);
			for (Pile *s : stones) {
				V2 to = s->pos - e.pos;
				if (to.dot(way) > 0 && std::fabs(to.cross(way)) < 30) room = std::min(room, (double)to.dot(way) - 30.0 - e.data->radius * 1.5);
			}
			for (Enemy *o : held) {
				V2 to = o->pos - e.pos;
				if (o != &e && o->travelled > e.travelled && to.dot(way) > 0 && std::fabs(to.cross(way)) < 30)
					room = std::min(room, (double)to.len() - (o->data->radius + e.data->radius) * 1.35);
			}
		}
		if (room <= step + 0.5) {
			if (std::find(held.begin(), held.end(), &e) == held.end()) held.push_back(&e);
			return std::max(room, 0.0);
		}
		if (!held.empty()) erase(held, &e);
		return step;
	}
	void clear_of(Enemy &e, V2 stone) {
		if (e.data->flying || e.next >= (int)e.pts.size()) return;
		V2 way = e.pos.dir(e.pts[e.next]);
		V2 to = stone - e.pos;
		double edge = 30.0 + e.data->radius * 1.5;
		if (to.dot(way) > 0 && to.dot(way) < edge && std::fabs(to.cross(way)) < 30) e.shove = std::max(e.shove, (double)(edge - to.dot(way)));
	}
	bool knock_back(Enemy &e, double pixels) {
		if (e.shove_rest > 0 || e.data->boss || e.jump_t > 0) return false;
		e.shove = pixels;
		e.shove_rest = 3.0;
		e.dizzy = 1.3;
		return true;
	}
	V2 point_ahead(const Enemy &e, float distance) const {
		V2 at = e.pos;
		for (int i = e.next; i < (int)e.pts.size(); i++) {
			float len = at.dist(e.pts[i]);
			if (len >= distance) return at.toward(e.pts[i], distance);
			distance -= len;
			at = e.pts[i];
		}
		return at;
	}
	void slow_thrown(Enemy &e, double amount, double time) {
		e.sickly = false;
		e.slow = amount;
		e.slow_left = time;
		if (std::find(stinkers.begin(), stinkers.end(), &e) == stinkers.end()) stinkers.push_back(&e);
	}
	void sicken(Enemy &e, double amount, double time, double per_second) {
		if (!e.alive || e.covered) return;
		if (e.slow_left <= 0 || e.sickly || e.slow < amount) {
			if (e.slow_left <= 0) e.sickly = true;
			e.slow = std::max(amount, e.slow_left > 0 ? e.slow : 0.0);
			e.slow_left = std::max(e.slow_left, time);
		}
		double r = std::max(per_second, e.poison_t > 0 ? (double)e.poison_r : 0.0);
		e.poison_t = (float)std::max((double)e.poison_t, time);
		e.poison_r = r;
	}
	bool spits(Enemy &e) {
		if (e.spit > 0) {
			e.spit -= dt;
			if (e.spit <= 0 && e.spit_at >= 0) {
				Spit *s = make<Spit>();
				s->unit = e.spit_at;
				actors.push_back(s);
			}
			return true;
		}
		e.spit_in -= dt;
		if (e.spit_in > 0) return false;
		float best = 166.4f;
		e.spit_at = -1;
		for (int i = 0; i < (int)units.size(); i++)
			if (units[i]->blind <= 0 && e.pos.dist(units[i]->pos) <= best) { best = e.pos.dist(units[i]->pos); e.spit_at = i; }
		if (e.spit_at < 0) { e.spit_in = 0.3; return false; }
		e.spit_in = e.data->spit_every;
		e.spit = 0.45;
		e.angle = (units[e.spit_at]->pos - e.pos).angle();
		return true;
	}
	// ----- příchod aligátora (prichod.gd): po cestě jde starý hroch, zranit se nedá -----
	static constexpr double INTRO_LUNGE = 5.4, INTRO_END = 8.8, LEAP_STUN = 4.0, LEAP_REACH = 90.0;
	static V2 lair_home(const Enemy &e) { return e.pts[0] + (e.pts[1] - e.pts[0]).normalized() * (float)e.travelled; }
	static V2 hippo_at(const Enemy &e, double t) {
		V2 home = lair_home(e);
		double enter = -home.x - 80.0, k = std::clamp(t / INTRO_LUNGE, 0.0, 1.0);
		return home + V2(enter * (1.0 - k) * (1.0 + k * 0.25), 0);
	}
	// Aligátor vyrazil z tůňky: jednotky, přes které proskočí, jsou omráčené.
	void leap_stun(const Enemy &e) {
		V2 from = map.pool, to = lair_home(e) + V2(26, 2);
		V2 end = to + (from - to).normalized() * 32.0f;
		V2 way = end - from;
		for (Unit *u : units) {
			V2 off = u->pos - from;
			float k = std::clamp((off.x * way.x + off.y * way.y) / (way.x * way.x + way.y * way.y), 0.0f, 1.0f);
			if (u->pos.dist(from + way * k) <= LEAP_REACH) u->blind = std::max(u->blind, LEAP_STUN);
		}
	}
	void ambush_tick(Enemy &e) {
		double before = e.intro;
		e.intro += dt;
		if (before < INTRO_LUNGE && e.intro >= INTRO_LUNGE) leap_stun(e);
		e.pos = hippo_at(e, e.intro);
		e.covered = e.intro >= INTRO_LUNGE || e.pos.x < 0;
		if (e.intro >= INTRO_END) {
			e.intro = -1;
			e.covered = false;
			e.slow_left = 0;
			e.burn_t = e.burn_r = e.poison_t = e.poison_r = 0;
			erase(stinkers, &e);
		}
	}
	// ----- nosorožec: rozzuří se, v zatáčce nezabočí a vrazí do strany (enemy.gd _charging, _rouse) -----
	bool rouse(Enemy &e) {
		if (e.judged == e.next || e.next < 1 || e.next >= (int)e.pts.size() - 1) return false;
		V2 corner = e.pts[e.next], way = (corner - e.pts[e.next - 1]).normalized(), turn = (e.pts[e.next + 1] - corner).normalized();
		if (std::fabs(way.dot(turn)) > 0.5) return false;
		double far = e.pos.dist(corner);
		if (far > 2.4 * TILE) return false;
		e.judged = e.next;
		V2 hub(INFINITY, INFINITY);
		for (const V2 &p : *route("main")) {
			V2 at = p * (float)TILE;
			if (at.dist2(corner) < hub.dist2(corner)) hub = at;
		}
		auto is_path = [&](V2 at) { int x = (int)std::floor(at.x / TILE), y = (int)std::floor(at.y / TILE); return x >= 0 && y >= 0 && x < COLS && y < ROWS && path[y * COLS + x]; };
		V2 edge = hub;
		while (is_path(edge + way * 4.0f)) edge = edge + way * 4.0f;
		edge = edge + way * 4.0f;
		e.edge = edge;
		e.to = edge - way * (float)(half_body(*e.data).x - 6.0);
		if ((e.to - e.pos).dot(way) < 24.0f) e.to = e.pos + way * 24.0f;
		e.corner_at = e.travelled + far;
		e.fury = 1;
		e.fury_t = 0;
		e.angle = way.angle();
		return true;
	}
	bool charging(Enemy &e) {
		if (e.fury == 0) return rouse(e);
		e.fury_t += dt;
		V2 way = (e.pts[e.next] - e.pts[e.next - 1]).normalized();
		if (e.fury == 1) {
			if (e.fury_t >= 1.3) { e.fury = 2; e.fury_t = 0; e.from = e.pos; }
			return true;
		}
		if (e.fury == 2) {
			double k = std::min(e.fury_t / 0.55, 1.0);
			V2 next = e.from + (e.to - e.from) * (float)(k * k);
			e.travelled = std::min(e.travelled + e.pos.dist(next), e.corner_at);
			e.pos = next;
			enter(e);
			if (k >= 1.0) {
				e.fury = 3;
				e.fury_t = 0;
				V2 middle = (e.edge + way * (float)TILE) / V2(TILE, TILE);
				middle = V2(std::round(middle.x) * TILE, std::round(middle.y) * TILE);
				for (Unit *u : units)
					if (std::fabs(u->pos.x - middle.x) < TILE && std::fabs(u->pos.y - middle.y) < TILE) u->blind = std::max(u->blind, 2.5);
			}
			return true;
		}
		V2 corner = e.pts[e.next];
		double far = e.pos.dist(corner);
		e.pos = e.pos.toward(corner, (float)std::max(far * dt / std::max(0.45 - e.fury_t + dt, dt), 0.0));
		enter(e);
		if (e.fury_t < 0.45) return true;
		e.pos = corner;
		e.travelled = e.corner_at;
		e.fury = 0;
		return false;
	}
	void enemy_tick(Enemy &e) {
		if (!e.alive) return;
		if (e.intro >= 0) { ambush_tick(e); return; }
		e.shove_rest = std::max(e.shove_rest - dt, 0.0);
		if (e.next < (int)e.pts.size() && e.shove <= 0) {
			float wanted = (e.pts[e.next] - e.pos).angle();
			if (std::fabs(angle_difference(e.angle, wanted)) > 0.01) e.angle = lerp_angle(e.angle, wanted, std::min(dt * 10.0, 1.0));
		}
		e.guard = std::max(e.guard - dt, 0.0);
		if (e.data->raises > 0 && e.raise_left > 0) {
			e.raise_in -= dt;
			if (e.raise_in <= 0) { e.raise_in = 6.0; raise(e); }
		}
		// jed a hoření
		double loss = 0;
		if (e.burn_t > 0) { e.burn_t -= dt; loss += e.burn_r * dt; }
		if (e.poison_t > 0) { e.poison_t -= dt; loss += e.poison_r * dt; }
		if (loss > 0) {
			if (e.hp <= loss) take_damage(e, loss);
			else e.hp -= loss;
		}
		if (!e.alive) return;
		e.rush = std::max(e.rush - dt, 0.0);
		if (e.data->trumpet_every > 0) {
			e.toot_in -= dt;
			if (e.toot_in <= 0) {
				e.toot_in = e.data->trumpet_every;
				for (Enemy *o : all)
					if (o != &e && e.pos.dist(o->pos) <= 384.0f) o->rush = 3.0;
			}
		}
		if (e.rising > 0) {
			e.rising -= dt;
			e.pos.x += std::sin((float)e.rising * 34.0f) * 40.0f * dt;
			return;
		}
		if (e.hatch > 0) { e.hatch -= dt; return; }
		if (e.shove > 0) {
			double back = std::min(e.shove, 260.0 * dt);
			e.shove -= back;
			walk_back(e, back);
			return;
		}
		if (e.data->jump_tiles > 0 && jumps(e)) return;
		if (e.data->rams && charging(e)) return;
		if (e.data->screech > 0) {
			// SCREECH_TIME 1.2 s, SCREECH_REACH 5 polí (enemy.gd)
			if (e.screeching > 0) {
				e.screeching -= dt;
				if (e.screeching <= 0)
					for (auto &u : units)
						if (e.pos.dist(u->pos) <= 5.0f * TILE) u->blind = std::max(u->blind, e.data->screech);
				return;
			}
			if (e.screeches < 2 && e.hp < e.max_hp * (2 - e.screeches) / 3.0) { e.screeches++; e.screeching = 1.2; return; }
		}
		if (e.data->spit_every > 0 && spits(e)) return;
		if (e.data->summons >= 0) {
			if (e.calling > 0) {
				e.calling -= dt;
				if (e.calling <= 0) summon(e);
				return;
			}
			e.call_in -= dt;
			if (e.call_in <= 0) { e.call_in = e.data->summon_every; e.calling = 1.5; return; }
		}
		walk(e, step_of(e));
		if (e.alive && e.next >= (int)e.pts.size()) {
			if (gone_hook) gone_hook(e, true);
			e.alive = false;
			e.gone = true;
			leave(&e);
			lives = std::max(lives - e.data->base_damage, 0.0);
			if (lives <= 0) over = true;
		}
	}
	double mult_now() const { return last_mult; }
	void raise(Enemy &ghost) {
		int raised = 0;
		while (raised < ghost.data->raises && !fallen.empty()) {
			Enemy *body = fallen.back();
			fallen.pop_back();
			Enemy *e = make<Enemy>();
			setup_enemy(*e, body->data->id, ghost.pts, mult_now());
			e->hp = e->max_hp * 0.5;
			e->bounty = 0;
			add_enemy(e);
			join(*e, ghost, raised);
			raised++;
		}
		if (raised > 0) ghost.raise_left--;
	}
	void summon(Enemy &leader) {
		for (int i = 0; i < leader.data->summon_count; i++) {
			Enemy *e = make<Enemy>();
			setup_enemy(*e, leader.data->summons, leader.pts, mult_now());
			add_enemy(e);
			join(*e, leader, i);
		}
	}

	// ----- jednotky: boj -----
	bool can_hit(const Unit &u, const Enemy &e) const { return u.data->projectile_speed > 0 ? !e.under : !e.data->flying && !e.airborne; }
	double reach_to(const Unit &u, const Enemy &e) const {
		double reach = attack_range(u) * TILE;
		if (u.data->projectile_speed > 0) return reach + e.data->radius;
		return reach + body_toward(e, u.pos) / 2.0f;
	}
	bool in_reach(const Unit &u, const Enemy &e) const {
		return e.alive && !e.covered && can_hit(u, e) && u.pos.dist(e.pos) <= reach_to(u, e);
	}
	void around(V2 c, double tiles, vector<Enemy *> &out) const {
		out.clear();
		double r = tiles * TILE, r2 = r * r * 1.0001;
		for (Enemy *e : all)
			if (e->alive && !e->covered && c.dist2(e->pos) <= r2 && c.dist(e->pos) <= r) out.push_back(e);
	}
	Enemy *find_target(const Unit &u) const {
		Enemy *best = nullptr;
		bool shooter = u.data->projectile_speed > 0, best_flies = false;
		double range = attack_range(u) * TILE;
		for (Enemy *e : all) {
			if (!e->alive || e->covered || !can_hit(u, *e)) continue;
			float far = range + 64.0f;  // víc než poloměr i půl těla
			float d2 = u.pos.dist2(e->pos);
			if (d2 > (far + 64.0f) * (far + 64.0f)) continue;
			if (std::sqrt(d2) > reach_to(u, *e)) continue;
			bool flies = shooter && e->data->flying;
			if (!best || (flies && !best_flies) || (flies == best_flies && e->travelled > best->travelled)) { best = e; best_flies = flies; }
		}
		return best;
	}
	int volley_size(const Unit &u) {
		const UnitType &t = *u.data;
		double roll = dice.f(4, u.cell);
		for (size_t i = 0; i < t.volley_chances.size(); i++) {
			roll -= t.volley_chances[i];
			if (roll < 0) return t.volley_min + (int)i;
		}
		return t.volley_min;
	}
	static int shot_kind(const string &s) { return s == "stone" ? 1 : s == "boulder" ? 2 : s == "rocket" ? 3 : s == "ball" ? 4 : 0; }
	void shoot(Unit &u, Enemy *target, double hit, bool special, const string &skill) {
		const UnitType &t = *u.data;
		vector<Enemy *> near;
		around(target->pos, 1.2, near);
		V2 ahead = from_angle(u.angle);
		V2 mouth = ahead * (float)(t.muzzle > 0 ? t.muzzle : t.draw_size * 0.35);
		int count = volley_size(u);
		if (skill == "twin") {
			count = 2;
			if (near.size() > 1) erase(near, target);
		}
		if (skill == "boulder") hit *= 1.5;
		for (int i = 0; i < count; i++) {
			Shot *p = make<Shot>();
			Enemy *aim = i == 0 || near.empty() ? target : near[dice.i(5, u.cell, near.size())];
			p->target = aim;
			p->damage = hit;
			p->speed = t.projectile_speed * TILE;
			p->aim = aim->pos;
			p->kind = shot_kind(t.shot);
			p->fire = (t.shot == "arrow" || t.shot == "bolt") && d.config.fire > 0;
			p->splash = t.splash;
			p->pierce = t.pierce;
			p->reach = (attack_range(u) + 1.0) * TILE + aim->data->radius;
			if (special) { p->slow = t.special_slow; p->slow_time = t.special_slow_time; }
			if (t.volley_min > 1 && t.splash > 0 && t.shot == "stone" && i > 0) p->scatter = from_angle(i * 2.4f + u.angle) * (TILE * 0.7f);
			V2 jit;
			if (i != 0) { float jx = dice.span(6, u.cell, -18, 18), jy = dice.span(6, u.cell, -18, 18); jit = V2(jx, jy); }
			p->pos = u.pos + mouth + jit;
			if (t.shot == "rocket") {
				p->delay = i * 0.07;
				float sx = dice.span(7, u.cell, -16, 16), sy = dice.span(7, u.cell, -16, 16);
				p->scatter = V2(sx, sy);
			}
			if (skill == "twin") p->delay = i * 0.14;
			else if (skill == "knock") p->knock = 2.0 * TILE;
			else if (skill == "blast") p->blast = true;
			else if (skill == "carcass" || skill == "boulder") {
				double flight = u.pos.dist(aim->pos) / (t.projectile_speed * TILE);
				double lead = aim->data->speed * TILE * flight + (skill == "boulder" ? TILE * 0.9 : TILE * 0.4);
				p->drop = skill == "boulder" ? 2 : 1;
				p->fixed = true;
				p->aim = point_ahead(*aim, (float)lead);
			}
			if (t.skill == "frenzy") p->archer = &u;
			actors.push_back(p);
		}
	}
	vector<Enemy *> in_line(const Unit &u, V2 way) const {
		V2 end = u.pos + way * (3.0f * TILE);
		vector<Enemy *> out;
		for (Enemy *e : all)
			if (e->alive && !e->covered && can_hit(u, *e) && closest_on_segment(e->pos, u.pos, end).dist(e->pos) <= e->data->radius + 12.0) out.push_back(e);
		return out;
	}
	void thrust(Unit &u, Enemy *target, double hit) {
		V2 way = u.pos.dir(target->pos);
		vector<Enemy *> best = in_line(u, way), near;
		around(u.pos, attack_range(u), near);
		for (Enemy *e : near) {
			if (!can_hit(u, *e)) continue;
			V2 other = u.pos.dir(e->pos);
			vector<Enemy *> got = in_line(u, other);
			if (got.size() > best.size()) { best = got; way = other; }
		}
		if (best.empty()) best.push_back(target);
		u.hold = 0.4;
		u.angle = way.angle();
		for (Enemy *e : best) take_damage(*e, hit);
	}
	int in_cone(const Unit &u, float heading) const {
		vector<Enemy *> near;
		around(u.pos, 4.5, near);
		int n = 0;
		for (Enemy *e : near) {
			V2 to = e->pos - u.pos;
			if (std::fabs(angle_difference(heading, to.angle())) <= 0.45f + std::atan2((float)e->data->radius, std::max(to.len(), 1.0f))) n++;
		}
		return n;
	}
	void canister(Unit &u, Enemy *target) {
		u.angle = (target->pos - u.pos).angle();
		int best = in_cone(u, u.angle);
		vector<Enemy *> near;
		around(u.pos, 4.5, near);
		for (Enemy *e : near) {
			float to = (e->pos - u.pos).angle();
			for (float turn : {0.0f, -0.3f, 0.3f}) {
				int got = in_cone(u, to + turn);
				if (got > best) { best = got; u.angle = to + turn; }
			}
		}
		u.hold = 0.55;
		Canister *k = make<Canister>();
		k->heading = u.angle;
		k->damage = damage(u);
		k->pos = u.pos + from_angle(u.angle) * (float)u.data->muzzle;
		actors.push_back(k);
	}
	bool skill_ready(Unit &u) {
		if (u.data->skill_chance > 0) return dice.f(3, u.cell) < u.data->skill_chance;
		if (u.data->skill_every <= 0) return false;
		if (++u.attacks < u.data->skill_every) return false;
		u.attacks = 0;
		return true;
	}
	void attack(Unit &u, Enemy *target) {
		const UnitType &t = *u.data;
		u.cooldown = t.cooldown / rate(u) + std::min(u.cooldown, 0.0);
		u.since = 0;
		static const string none;
		const string *skill = skill_ready(u) ? &t.skill : &none;
		if (*skill == "canister") {
			vector<Enemy *> near;
			around(u.pos, std::min(4.5, attack_range(u)), near);
			Enemy *close = nullptr;
			for (Enemy *e : near)
				if (!close || u.pos.dist2(e->pos) < u.pos.dist2(close->pos)) close = e;
			if (close) { canister(u, close); return; }
			u.attacks = t.skill_every - 1;
			skill = &none;
		}
		if (*skill == "whirl") {
			u.whirl = 1.5;
			u.whirl_hits = 0;
			u.cooldown = 1.7;
			return;
		}
		bool special = dice.f(2, u.cell) < t.special_chance;
		double hit = damage(u) * (special ? t.special_damage : 1.0);
		if (t.projectile_speed > 0) shoot(u, target, hit, special, *skill);
		else if (*skill == "thrust") thrust(u, target, hit);
		else if (special && t.special_radius > 0) {
			vector<Enemy *> near;
			around(target->pos, t.special_radius, near);
			for (Enemy *e : near)
				if (can_hit(u, *e)) take_damage(*e, hit);
		} else {
			if (*skill == "double") { u.cross = 0.5; u.second = target; }
			if (t.skill == "backstab" && std::fabs(angle_difference(target->angle, (u.pos - target->pos).angle())) > PI_F / 2 + 0.2f) hit *= 1.3;
			take_damage(*target, hit);
		}
	}
	void unit_tick(Unit &u) {
		if (u.away >= 0 || u.gone) return;
		if (u.blind > 0) {
			u.blind -= dt;
			u.since += dt;
			return;
		}
		u.since += dt;
		// schopnosti
		u.frenzy = std::max(u.frenzy - dt, 0.0);
		u.hold = std::max(u.hold - dt, 0.0);
		if (u.cross > 0) {
			double before = u.cross;
			u.cross = std::max(u.cross - dt, 0.0);
			if (before > 0.3 && u.cross <= 0.3) {
				Enemy *target = u.second && u.second->alive && in_reach(u, *u.second) ? u.second : find_target(u);
				if (target) { u.since = 0; take_damage(*target, damage(u)); }
			}
		}
		if (u.whirl > 0) {
			u.whirl = std::max(u.whirl - dt, 0.0);
			int due = 1 + (int)((1.5 - u.whirl) / (1.5 / 5));
			while (u.whirl_hits < std::min(due, 5)) {
				u.whirl_hits++;
				vector<Enemy *> near;
				around(u.pos, attack_range(u), near);
				for (Enemy *e : near)
					if (can_hit(u, *e)) take_damage(*e, damage(u) * 0.5);
			}
		}
		u.look_in -= dt;
		if (u.look_in <= 0 || !u.seen || !in_reach(u, *u.seen)) {
			u.look_in = 0.12;
			u.seen = find_target(u);
		}
		if (u.seen && u.hold <= 0) {
			float wanted = (u.seen->pos - u.pos).angle();
			if (std::fabs(angle_difference(u.angle, wanted)) > 0.01) u.angle = lerp_angle(u.angle, wanted, std::min(dt * 12.0, 1.0));
		}
		fight(u);
	}
	void fight(Unit &u) {
		if (u.whirl > 0) return;
		u.cooldown -= dt;
		if (u.loading > 0) {
			u.loading -= dt;
			if (u.loading <= 0) {
				u.seen = find_target(u);
				if (u.seen) { u.cooldown = u.loading; attack(u, u.seen); }
				u.loading = 0;
			}
			return;
		}
		if (u.cooldown > 0) return;
		if (u.seen) u.seen = find_target(u);
		if (!u.seen) { u.cooldown = 0; return; }
		if (u.data->loads) {
			u.loading = 0.5 / rate(u) + std::max(u.cooldown, -(double)dt);
			u.cooldown = 0;
			return;
		}
		u.cooldown = std::max(u.cooldown, -(double)dt);
		attack(u, u.seen);
	}
	void on_kill(Unit &u) {
		if (u.data->skill != "frenzy") return;
		if (++u.kills < 3) return;
		u.kills = 0;
		if (u.frenzy <= 0) u.cooldown /= 2.0;
		u.frenzy = 3.5;
	}

	// ----- střely -----
	void shot_tick(Shot &p) {
		if (p.delay > 0) { p.delay -= dt; return; }
		if (p.pierce > 0) { fly_through(p); return; }
		if (p.target && p.target->alive && !p.fixed) p.aim = p.target->pos + p.scatter;
		p.pos = p.pos.toward(p.aim, (float)(p.speed * dt));
		if (approx(p.pos, p.aim)) { land(p); p.gone = true; }
	}
	void land(Shot &p) {
		bool alive = p.target && p.target->alive && !p.target->under;
		if (p.slow > 0 && alive) slow_thrown(*p.target, p.slow, p.slow_time);
		if (p.drop) leave_behind(p);
		if (p.blast) explode(p);
		else if (p.splash > 0) {
			vector<Enemy *> copy = all;
			double r = p.splash * TILE;
			for (Enemy *e : copy)
				if (e->alive && !e->under && p.pos.dist(e->pos) <= r) take_damage(*e, p.damage);
		} else if (p.target && p.target->alive && !p.target->under) {
			Enemy &v = *p.target;
			if (p.fire) afflict(v, true, p.damage * 0.5, 3.0);
			take_damage(v, p.damage);
			if (!v.alive) {
				if (p.archer) on_kill(*p.archer);
			} else if (p.knock > 0) knock_back(v, p.knock);
		}
	}
	void explode(Shot &p) {
		vector<Enemy *> copy = all;
		for (Enemy *e : copy) {
			if (!e->alive || e->covered || e->under || (e != p.target && p.pos.dist(e->pos) > (float)TILE)) continue;
			if (p.fire && e == p.target) afflict(*e, true, p.damage * 0.5, 3.0);
			take_damage(*e, p.damage * (e == p.target ? 2.0 : 0.5));
		}
	}
	void leave_behind(Shot &p) {
		Pile *pile = make<Pile>();
		pile->rock = p.drop == 2;
		pile->power = p.damage;
		pile->pos = p.pos;
		actors.insert(actors.begin() + std::min(traps.size(), actors.size()), pile);
		if (pile->rock) {
			stones.push_back(pile);
			vector<Enemy *> copy = all;
			for (Enemy *e : copy) clear_of(*e, pile->pos);
		}
	}
	void fly_through(Shot &p) {
		auto was_hit = [&](Enemy *e) { return std::find(p.hit.begin(), p.hit.end(), e) != p.hit.end(); };
		if (p.target && p.target->alive && !p.target->under && !was_hit(p.target)) p.dir = p.pos.dir(p.target->pos);
		else if (p.dir.x == 0 && p.dir.y == 0) p.dir = p.pos.dir(p.aim);
		if (p.dir.x == 0 && p.dir.y == 0) { p.gone = true; return; }
		V2 from = p.pos;
		p.pos = p.pos + p.dir * (float)p.speed * (float)dt;
		p.flown += p.speed * dt;
		vector<Enemy *> copy = all;
		for (Enemy *e : copy) {
			if (!e->alive || e->covered || e->under || was_hit(e)) continue;
			if (closest_on_segment(e->pos, from, p.pos).dist(e->pos) > e->data->radius + 8.0) continue;
			p.hit.push_back(e);
			if (p.fire) afflict(*e, true, p.damage * 0.5, 3.0);
			take_damage(*e, p.damage);
			if (--p.pierce <= 0) { p.gone = true; return; }
		}
		if (p.flown >= p.reach) p.gone = true;
	}
	void pile_tick(Pile &p) {
		p.age += dt;
		if (p.age >= (p.rock ? 5.0 : 6.0)) {
			p.gone = true;
			return; // ve hře zmizí až na konci snímku, do té doby cestu drží
		}
		if (!p.rock) {
			p.tick -= dt;
			if (p.tick <= 0) {
				p.tick = 0.2;
				vector<Enemy *> copy = all;
				for (Enemy *e : copy)
					if (e->alive && !e->data->flying && !e->airborne && e->pos.dist(p.pos) <= 46.0f) sicken(*e, 0.4, 0.5, p.power * 0.08);
			}
		}
	}
	void canister_tick(Canister &k) {
		k.age += dt;
		const double length = 4.5 * TILE;
		double front = std::min(k.age * 620.0, length);
		vector<Enemy *> copy = all;
		for (Enemy *e : copy) {
			if (!e->alive || e->covered || e->under || std::find(k.hit.begin(), k.hit.end(), e) != k.hit.end()) continue;
			V2 to = e->pos - k.pos;
			float far = to.len();
			if (far > front + e->data->radius) continue;
			if (std::fabs(angle_difference((float)k.heading, to.angle())) > 0.45f + std::atan2((float)e->data->radius, std::max(far, 1.0f))) continue;
			k.hit.push_back(e);
			take_damage(*e, k.damage);
		}
		if (k.age * 620.0 > length / 0.82 + 40.0) k.gone = true;
	}

	// ----- vlny -----
	bool spawning() const { return !streams.empty(); }
	bool busy() const { return spawning() || !all.empty(); }
	int last_wave() const { return won ? 0 : map.goal; }
	bool can_send() const {
		if (last_wave() > 0 && wave >= last_wave()) return false;
		if (last_wave() == 0 && wave >= map.goal) return true;
		return extra < d.config.extra_waves || !busy();
	}
	vector<int> regular(int wave, double &bonus) {
		vector<int> queue;
		for (int id : d.enemy_order) {
			const EnemyType &e = d.enemies[id];
			int first = map.only ? 0 : e.first_wave;
			for (auto &w : map.waves)
				if (w.first == e.name) first = w.second;
			if (first == 0 || wave < first || (wave - first) % std::max(e.every, 1) != 0) continue;
			int count = e.base_count + (int)(e.count_per_wave * (wave - first));
			if (e.appear < 1.0 && dice.f(8) > e.appear) continue;
			for (int i = 0; i < count; i++) {
				queue.push_back(e.rare >= 0 && wave > first && dice.f(9) < e.rare_chance ? e.rare : id);
				for (int j = 0; j < e.escort_count; j++) queue.push_back(e.escort);
			}
		}
		for (auto &g : map.rare)
			if (wave >= g.from && dice.f(10) < g.chance) queue.insert(queue.begin() + dice.i(11, 0, queue.size() + 1), d.enemy(g.name));
		for (auto &v : visits)
			if (v.first == wave) queue.insert(queue.begin() + dice.i(11, 0, queue.size() + 1), d.enemy(v.second));
		// vyřazení vlků a divočáků v pozdních vlnách
		vector<int> keep;
		int lost = 0, kept = 0;
		for (int id : queue) {
			auto it = d.config.retire.find(d.enemies[id].name);
			if (it != d.config.retire.end() && it->second > 0 && wave >= it->second) lost += d.enemies[id].reward;
			else { keep.push_back(id); kept += d.enemies[id].reward; }
		}
		if (!keep.empty() && kept != 0) { queue = keep; bonus = 1.0 + (double)lost / kept; }
		return queue;
	}
	vector<int> endless(double &bonus) {
		vector<std::pair<int, int>> pool;
		for (int id : d.enemy_order) {
			const EnemyType &e = d.enemies[id];
			int first = map.only ? 0 : e.first_wave;
			for (auto &w : map.waves) if (w.first == e.name) first = w.second;
			if (!e.boss && first > 0 && first <= map.goal) pool.push_back({id, first});
		}
		std::sort(pool.begin(), pool.end(), [&](auto &a, auto &b) { return d.enemies[a.first].max_hp > d.enemies[b.first].max_hp; });
		vector<vector<int>> groups;
		for (size_t p = 0; p < pool.size() && p < 5; p++) {
			const EnemyType &e = d.enemies[pool[p].first];
			int n = std::max(e.base_count + (int)(e.count_per_wave * (map.goal - pool[p].second)), 1);
			for (int i = 0; i < n; i++) { vector<int> g{e.id}; for (int j = 0; j < e.escort_count; j++) g.push_back(e.escort); groups.push_back(g); }
		}
		double pay_full = 1.0;
		int full_size = regular(map.goal, pay_full).size();
		dice.mix(12, groups);
		int size = (int)std::lround(full_size * std::min(std::max(map.b_first + map.b_step * (wave - map.goal - 1), 0.3), 1.0));
		vector<vector<int>> picked;
		int have = 0;
		for (size_t n = 0; !groups.empty() && have < size; n++) { picked.push_back(groups[n % groups.size()]); have += picked.back().size(); }
		dice.mix(13, picked);
		vector<int> queue;
		for (auto &g : picked) for (int id : g) queue.push_back(id);
		return queue;
	}
	double base_threat(const vector<int> &q, bool only_scaled) const {
		double t = 0;
		for (int id : q) { auto &e = d.enemies[id]; if (e.boss) continue; if (e.scales || !only_scaled) t += e.max_hp / (1 - e.armor) * e.speed * e.threat; }
		return t;
	}
	double budget(int n) const {
		double at = std::min(1.0, (n - 1.0) / (map.goal - 1.0));
		double beat = 1;
		int every = (int)map.b_beat;
		if (every > 0 && n < map.goal && n > 1) beat = n % every == 0 ? map.b_peak : n % every == 1 ? map.b_rest : 1;
		double x = at * 5; int i = std::min(4, (int)x);
		return beat * map.k[i] * std::pow(map.k[i + 1] / map.k[i], x - i) * std::pow(map.b_more, std::max(0, n - map.goal));
	}
	int from_wave_now = 0;
	string boss_name() const { return map.chief; }
	int last_full = 1;
	double last_mult = 1;
	void start_next_wave() {
		if (!can_send()) return;
		extra = busy() ? extra + 1 : 0;
		if (wave > 0) {
			double saved = countdown >= 0 ? countdown : d.config.wave_pause;
			if (saved > 0) food += (int)std::llround(saved * d.config.food_per_second);
		}
		wave++;
		wave_frame = frame;
		countdown = -1;
		vector<int> queue;
		double bonus = 1.0;
		if (wave > map.goal) queue = endless(bonus);
		else queue = regular(wave, bonus);
		if (!map.boss.empty() && (wave == map.goal || (wave > map.goal && (wave - map.goal - 1) % 3 == 0))) queue.push_back(d.enemy(map.boss));
		if (!queue.empty()) {
			Stream s;
			s.queue.assign(queue.begin(), queue.end());
			s.wave = wave;
			s.pay = bonus;
			{
				double size = wave > map.goal ? std::min(1.0, map.b_first + map.b_step * (wave - map.goal - 1)) : 1.0;
				s.mult = map.hp * budget(wave) * size / std::max(1.0, base_threat(queue, true));
				last_mult = s.mult;
				if (map.food[0] > 0) {
					double at = std::min(1.0, (wave - 1.0) / (map.goal - 1.0)) * 5; int i = std::min(4, (int)at);
					double want = (map.food[i] + (map.food[i + 1] - map.food[i]) * (at - i)) * size, have = 0;
					for (int id : queue) if (!d.enemies[id].boss && !d.enemies[id].fixed_meat) have += d.enemies[id].reward;
					if (have > 0) s.pay = want / have;
					if (map.dur[0] > 0) {
						double need = (map.dur[i] + (map.dur[i + 1] - map.dur[i]) * (at - i)) * size, takes = 0; int quick = 0;
						for (int id : queue) { auto &e = d.enemies[id]; if (e.boss) continue; if (e.escort_count) quick = e.escort_count + 1; takes += quick > 1 ? d.config.escort_gap : e.spawn_interval; quick = std::max(0, quick - 1); }
						if (takes > 0) s.tempo = need / takes;
					}
				}
			}
			streams.push_back(std::move(s));
		}
		// wave_started
		if (map.night) {
			full = wave % 5 == 0;
			if (full) {
				double delay = 2.0;
				for (int k = 0; k < std::min(1 + wave / 15, 3); k++)
					for (int cell : map.grave) { pending.push_back({cell, delay}); delay += 1.2; }
			} else if (wave % 5 == 3) dark_left = 20.0;
		}
		flooded = false;
		for (auto &r : map.routes)
			if (r.first == "bridge") flooded = wave % 4 == 0;
		running = true;
	}
	const vector<V2> *route(const char *name) const {
		for (auto &r : map.routes)
			if (r.first == name) return &r.second;
		return nullptr;
	}
	vector<V2> lane_points(int lane, const vector<V2> &way, float jitter) const {
		float offset = (lane == 0 ? -0.5f : 0.5f) + jitter;
		vector<V2> pts;
		int n = way.size();
		for (int i = 0; i < n; i++) {
			V2 shift;
			if (i > 0) shift = shift + (way[i] - way[i - 1]).normalized().orthogonal();
			if (i < n - 1) {
				V2 normal = (way[i + 1] - way[i]).normalized().orthogonal();
				if (!approx(shift, normal)) shift = shift + normal;
			}
			pts.push_back((way[i] + shift * offset) * (float)TILE);
		}
		return pts;
	}
	int next_lane() {
		if (wave != lane_wave) {
			lane_wave = wave;
			vector<int> choices = {3, 4, 5, 6, 7};
			erase(choices, lane_share);
			lane_share = choices[dice.i(16, 0, choices.size())];
			lanes.clear();
		}
		if (lanes.empty()) {
			for (int i = 0; i < 10; i++) lanes.push_back(i < lane_share ? 0 : 1);
			dice.mix(17, lanes);
		}
		int lane = lanes.back();
		lanes.pop_back();
		return lane;
	}
	void spawn(int type, double mult_wave) {
		const EnemyType &t = d.enemies[type];
		const vector<V2> *way = route("main");
		if (route("second")) way = dice.f(14) < 0.5 ? route("second") : route("main");
		else if (route("cave") && wave >= 10 && !t.flying && dice.f(14) < 0.2) way = route("cave");
		else if (route("bridge") && (flooded || dice.f(14) < 0.3)) way = route("bridge");
		int lane = next_lane();
		float jitter = dice.span(15, 0, -0.18, 0.18);
		Enemy *e = make<Enemy>();
		double m = t.scales ? mult_wave : 1.0;
		// Boss z tůňky jde prostředkem cesty a začíná kousek za krajem.
		bool ambush = t.boss && map.lair > 0;
		setup_enemy(*e, type, lane_points(ambush ? 0 : lane, *way, ambush ? 0.5f : jitter), m);
		if (map.boss_hp > 0 && t.name == boss_name() && (from_wave_now == map.goal || (t.boss && from_wave_now > map.goal))) { e->max_hp = map.boss_hp * std::pow(map.b_more, std::max(0, from_wave_now - map.goal)); e->hp = e->max_hp; }
		if (ambush) {
			e->travelled = map.lair * 64.0;
			e->intro = 0;
			e->covered = true;
			e->angle = (e->pts[1] - e->pts[0]).angle();
			e->pos = hippo_at(*e, 0);
		}
		double exact = t.fixed_meat ? t.reward + carry : t.reward * pay + carry;
		int whole = (int)std::floor(exact + 0.001);
		carry = std::max(exact - whole, 0.0);
		e->bounty = whole;
		add_enemy(e);
	}
	void waves_tick() {
		if (spawning()) {
			gap -= dt;
			Stream *due = nullptr;
			for (auto &s : streams) {
				s.timer -= dt;
				if (s.timer <= 0 && (!due || s.timer < due->timer)) due = &s;
			}
			if (!due || gap > 0) return;
			int type = due->queue.front();
			due->queue.pop_front();
			const EnemyType &t = d.enemies[type];
			int quick = due->quick;
			due->quick = t.escort_count > 0 ? t.escort_count : std::max(quick - 1, 0);
			due->timer = due->quick > 0 ? d.config.escort_gap : t.spawn_interval * due->tempo;
			gap = d.config.gap;
			int w = due->wave;
			double p = due->pay, mm = due->mult;
			if (due->queue.empty()) streams.erase(streams.begin() + (due - streams.data()));
			else if (d.enemies[due->queue.front()].boss) due->timer = 5.0; // BOSS_WAIT
			pay = p;
			from_wave_now = w;
			spawn(type, mm);
			pay = 1.0;
		} else if (countdown >= 0) {
			countdown -= dt;
			if (countdown <= 0) {
				countdown = 0;
				start_next_wave();
			}
		} else if (wave > 0 && all.empty() && (last_wave() == 0 || wave < last_wave())) {
			countdown = d.config.wave_pause;
			extra = 0;
		}
	}
	void grave(int cell) {
		V2 from = center(cell);
		float best = INFINITY, walked = 0;
		vector<V2> way;
		for (auto &r : map.routes) {
			int which = next_lane();
			float jitter = dice.span(15, 0, -0.18, 0.18);
			vector<V2> lane = lane_points(which, r.second, jitter);
			float gone = 0;
			for (size_t i = 0; i + 1 < lane.size(); i++) {
				V2 at = closest_on_segment(from, lane[i], lane[i + 1]);
				if (from.dist(at) < best) {
					best = from.dist(at);
					way = {from, at};
					way.insert(way.end(), lane.begin() + i + 1, lane.end());
					walked = gone + lane[i].dist(at) - best;
				}
				gone += lane[i].dist(lane[i + 1]);
			}
		}
		Enemy *z = make<Enemy>();
		setup_enemy(*z, d.enemy("zombie"), way, mult_now());
		z->travelled = walked;
		add_enemy(z);
		z->rising = 1.1;
	}
	void night_tick() {
		if (!map.night) return;
		dark_left = std::max(dark_left - dt, 0.0);
		for (int i = (int)pending.size() - 1; i >= 0; i--) {
			pending[i].second -= dt;
			if (pending[i].second > 0) continue;
			int cell = pending[i].first;
			pending.erase(pending.begin() + i);
			grave(cell);
		}
		if (full && pending.empty() && all.empty() && !spawning()) full = false;
		moon = full ? 1.3 : 1.0;
		dark = dark_left > 0;
	}

	// ----- jeden snímek -----
	// ----- zápis bitvy pro porovnání se hrou -----
	long seen_id = 0;
	void note() {
		if (!trace) return;
		for (Enemy *e : all) if (e->id > seen_id) {
			char b[160]; snprintf(b, sizeof b, "S\t%ld\t%s\t%.2f\t%.1f\n", frame, e->data->name.c_str(), e->max_hp, e->pos.y); *trace << b;
		}
		seen_id = next_id;
		static const char *span = getenv("DETAIL"); // "od-do": každé zvíře a jednotka v každém snímku
		static const long from = span ? atol(span) : 1 << 30, to = span ? atol(strchr(span, '-') + 1) : 0;
		if (frame >= from && frame <= to) {
			char b[200];
			for (Enemy *e : all) { snprintf(b, sizeof b, "E\t%ld\t%ld\t%s\t%.3f\t%.3f\t%.3f\t%.4f\t%.3f\t%.4f\t%.4f\t%.4f\n", frame, e->id, e->data->name.c_str(), e->pos.x, e->pos.y, e->travelled, e->hp, e->angle, std::max(e->poison_t, 0.0f), std::max(e->burn_t, 0.0f), std::max(e->slow_left, 0.0)); *trace << b; }
			for (Unit *u : units) { snprintf(b, sizeof b, "U\t%ld\t%d\t%s\t%.4f\t%.3f\t%.4f\t%ld\n", frame, u->cell, u->data->name.c_str(), u->cooldown, u->angle, u->look_in, u->seen && u->seen->alive ? u->seen->id : 0); *trace << b; }
		}
		if (frame % 20 == 0) {
			double hp = 0, gone = 0;
			for (Enemy *e : all) { hp += e->hp; gone += e->travelled; }
			char b[160]; snprintf(b, sizeof b, "H\t%ld\t%zu\t%.1f\t%.1f\t%d\n", frame, all.size(), hp, gone, (int)food); *trace << b;
		}
	}
	long next_id = 0;
	void step() {
		frame++;
		if (!won && wave >= map.goal && !spawning() && all.empty() && lives > 0) won = true;
		if (map.geyser) {
			geyser_in -= dt;
			if (geyser_in <= 0) {
				geyser_in = map.geyser_every;
				V2 at(map.geyser_x * TILE, map.geyser_y * TILE);
				vector<Enemy *> copy = all;
				for (Enemy *e : copy)
					if (e->alive && !e->data->flying && !e->airborne && e->pos.dist(at) <= map.geyser_reach * TILE) take_damage(*e, 30.0 + wave * 6.0);
			}
		}
		// Uzly přidané během snímku se hýbou až od příštího (jako v Godotu).
		static thread_local vector<Actor *> now;
		now = actors;
		for (Actor *a : now) {
			switch (a->kind) {
				case Actor::UNIT: unit_tick(*static_cast<Unit *>(a)); break;
				case Actor::ENEMY: enemy_tick(*static_cast<Enemy *>(a)); break;
				case Actor::SHOT: if (!a->gone) { Shot &sh = *static_cast<Shot *>(a); source = sh.splash > 0 ? 2 : 1; shot_tick(sh); source = 0; } break;
				case Actor::PILE: if (!a->gone) pile_tick(*static_cast<Pile *>(a)); break;
				case Actor::CANISTER: if (!a->gone) { source = 2; canister_tick(*static_cast<Canister *>(a)); source = 0; } break;
				case Actor::SPIT: {
					Spit &s = *static_cast<Spit *>(a);
					if (s.gone) break;
					s.age += dt;
					if (s.age >= 0.45 && !s.hit) { s.hit = true; units[s.unit]->blind = 2.5; }
					if (s.age >= 0.8) s.gone = true;
					break;
				}
				default: break;
			}
		}
		if (over) return;
		stones.erase(std::remove_if(stones.begin(), stones.end(), [](Pile *p) { return p->gone; }), stones.end());
		for (Unit *u : units) if (u->away >= 0 && (u->away += dt) >= 0.7) u->away = -1;
		night_tick();
		if (running) {
			partial += d.config.food_per_second * dt;
			if (partial >= 1.0) {
				int whole = (int)partial;
				partial -= whole;
				food += whole;
			}
		}
		waves_tick();
		actors.erase(std::remove_if(actors.begin(), actors.end(), [](Actor *a) { return a->gone; }), actors.end());
	}
};

// ---------- taktiky (jako bot2.gd) ----------
// Rozmístění jednotek: 0 = dobré (co nejvíc cesty v dosahu), 1 = náhodné u cesty, 2 = špatné (skoro nic v dosahu).
static int g_place = 0;
static bool g_verbose = false;

struct Bot {
	Game &g;
	const Data &d;
	const Rules &R;
	string style;
	int club, stone, stake, mud;
	Rng &r;
	vector<Action> *log = nullptr;
	Bot(Game &game, const string &s) : g(game), d(game.d), R(game.R), style(s), r(game.bot_rng) {
		club = d.unit_id.at("club");
		stone = d.unit_id.at("stone");
		stake = d.trap_id.at("stake");
		mud = d.trap_id.at("mud");
	}
	double reach_tiles(int cell, double reach) const {
		int n = 0;
		int cx = cell % COLS, cy = cell / COLS;
		double r2 = reach * reach + 1e-4;
		for (int t : g.path_list) {
			double dx = t % COLS - cx, dy = t / COLS - cy;
			if (dx * dx + dy * dy <= r2) n++;
		}
		return std::min(n, 22);
	}
	double worth(const UnitType &u, int count, int cell) const {
		double salvo = R.salvo(u);
		double hits = 1.0 + std::min(u.pierce * 0.3, 1.0) + u.splash * 0.5;
		return u.damage * R.power(u.id, count) / u.cooldown * hits * (salvo > 1.0 ? salvo * 0.6 : 1.0) * reach_tiles(cell, u.attack_range);
	}
	int random_cell() { int x = r.i(COLS), y = r.i(ROWS); return y * COLS + x; }
	int poor_cell(double reach) {
		int best = -1, worst = 1000;
		for (int i = 0, seen = 0; i < 400 && seen < (g_place == 2 ? 30 : 1); i++) {
			int c = random_cell();
			if (!g.can_place_unit(c)) continue;
			int s = (int)reach_tiles(c, reach);
			if (s == 0) continue;
			seen++;
			if (s < worst) { worst = s; best = c; }
		}
		return best;
	}
	int good_cell(double reach, int tries) {
		if (g_place) return poor_cell(reach);
		int best = -1;
		double v = -1;
		for (int i = 0; i < tries; i++) {
			int c = random_cell();
			if (!g.can_place_unit(c)) continue;
			double s = reach_tiles(c, reach) + r.f() * 0.1;
			if (s > v) { v = s; best = c; }
		}
		return best;
	}
	int any_cell() {
		for (int i = 0; i < 200; i++) {
			int c = random_cell();
			if (g.can_place_unit(c) && reach_tiles(c, 1.5) > 0) return c;
		}
		return -1;
	}
	bool place(int type, int cell) {
		if (!g.build_unit(type, cell)) return false;
		if (log) log->push_back({g.frame, g.wave, "unit", d.units[type].name, "", cell % COLS, cell / COLS});
		return true;
	}
	bool make(int type, bool random_place = false) {
		const UnitType &u = d.units[type];
		if (g.food < u.cost) return false;
		int c = random_place ? any_cell() : good_cell(u.attack_range, 30);
		if (c < 0) return false;
		place(type, c);
		return true;
	}
	int count() const { return g.units.size(); }
	bool do_upgrade(Unit &u) {
		int p = g.upgrade_price(u);
		if (!g.spend(p)) return false;
		g.upgrade(u);
		if (log) log->push_back({g.frame, g.wave, "up", "", "", u.cell % COLS, u.cell / COLS});
		return true;
	}
	bool do_evolve(Unit &u) {
		if (!g.spend(u.data->evolve_cost)) return false;
		g.evolve(u);
		if (log) log->push_back({g.frame, g.wave, "ev", "", "", u.cell % COLS, u.cell / COLS});
		return true;
	}
	bool improve(bool evolve = true, bool pick_random = false) {
		int food = g.food;
		vector<Unit *> list = g.units;
		if (pick_random) r.shuffle(list);
		for (Unit *u : list) {
			if (evolve && g.can_evolve(*u)) {
				if (food >= u->data->evolve_cost) { do_evolve(*u); return true; }
				return false;
			}
			if (Game::can_upgrade(*u) && !Game::star_next(*u) && food >= g.upgrade_price(*u)) { do_upgrade(*u); return true; }
		}
		return false;
	}
	bool star(int only = -1) {
		for (Unit *u : g.units)
			if ((only < 0 || (only == club) == (u->data->projectile_speed <= 0)) && Game::can_upgrade(*u) && Game::star_next(*u) && g.food >= g.upgrade_price(*u)) { do_upgrade(*u); return true; }
		return false;
	}
	bool trap(int type, int limit) {
		if ((int)g.traps.size() >= limit || g.food < d.traps[type].cost) return false;
		vector<int> tiles = g.path_list;
		r.shuffle(tiles);
		for (int t : tiles)
			if (g.can_place_trap(t)) {
				if (g.build_trap(type, t) && log) log->push_back({g.frame, g.wave, "trap", d.traps[type].name, "", t % COLS, t / COLS});
				return true;
			}
		return false;
	}
	bool line() {
		for (const Game::Line &l : g.lines())
			if (l.open && l.unit && g.food >= l.price) {
				if (g.evolve_line(true, l.base) && log) log->push_back({g.frame, g.wave, "line", d.units[l.base].name, ""});
				return true;
			}
		return false;
	}
	int shooters() const {
		int n = 0;
		for (Unit *u : g.units)
			if (u->data->projectile_speed > 0) n++;
		return n;
	}
	bool clever() {
		double best = 0;
		int what = 0, type = 0, cell = 0, price = 0;
		Unit *who = nullptr;
		int food = g.food, wave = g.wave;
		if (style != "nove") {
			for (Unit *u : g.units) {
				double now = worth(*u->data, g.steps(*u), u->cell);
				if (u->stars == 0 && u->data->evolves_to >= 0 && wave >= u->data->evolve_wave) {
					int cost = 0;
					for (int i = u->level - 1; i < u->data->max_level - 1; i++) cost += R.price(u->data->id, i);
					cost += u->data->evolve_cost;
					double gain = (worth(d.units[u->data->evolves_to], 0, u->cell) - now) / cost;
					if (gain > best) {
						best = gain;
						who = u;
						if (u->level < u->data->max_level) { price = g.upgrade_price(*u); what = 1; }
						else { price = u->data->evolve_cost; what = 2; }
					}
				}
				if (Game::can_upgrade(*u) && (!Game::star_next(*u) || u->data->evolves_to < 0)) {
					double gain = (worth(*u->data, g.steps(*u) + 1, u->cell) - now) / g.upgrade_price(*u);
					if (gain > best) { best = gain; who = u; price = g.upgrade_price(*u); what = 1; }
				}
			}
		}
		if (style != "male" || count() < 6) {
			for (int id : d.unit_order) {
				const UnitType &u = d.units[id];
				if (wave < u.unlock_wave) continue;
				for (int i = 0; i < 10; i++) {
					int c = random_cell();
					if (!g.can_place_unit(c)) continue;
					double gain = worth(u, 0, c) / u.cost;
					if (u.projectile_speed > 0 && shooters() * 3 < count()) gain *= 3.0;
					if (gain > best) { best = gain; price = u.cost; what = 3; type = id; cell = c; }
				}
			}
		}
		if (best > 0 && food >= price) {
			if (what == 1) do_upgrade(*who);
			else if (what == 2) do_evolve(*who);
			else {
				if (g_place) cell = poor_cell(d.units[type].attack_range);
				if (cell < 0) return false;
				place(type, cell);
			}
			return true;
		}
		return false;
	}
	// Zkušební taktika "x:počet:šetřit:složení:cíle[:stropy[:kolik]]", např. x:8:1:m:axe:spear+sling:2
	// stropy = dál se ostatní jednotky řady neevolvují; kolik = jen tolik jednotek z řady jde na cíl (0 = všechny).
	// složení m = kyj a kámen napůl, r = jen kámen; cíle = jednotky, které se už neevolvují a dostanou hvězdy (- = žádné).
	int line_base(int type) const {
		for (int id : d.unit_order) {
			if (d.units[id].cost <= 0) continue;
			for (int t = id, n = 0; t >= 0 && n < 12; t = d.units[t].evolves_to, n++)
				if (t == type) return id;
		}
		return -1;
	}
	bool buy_x() {
		vector<string> part;
		std::stringstream in(style);
		for (string x; std::getline(in, x, ':');) part.push_back(x);
		int want = std::stoi(part[1]);
		bool save = part[2] == "1", mix = part[3] == "m";
		vector<int> targets;
		std::stringstream list(part[4]);
		for (string x; std::getline(list, x, '+');)
			if (x != "-") targets.push_back(d.unit_id.at(x));
		vector<int> caps;
		if (part.size() > 5) {
			std::stringstream cl(part[5]);
			for (string x; std::getline(cl, x, '+');)
				if (x != "-") caps.push_back(d.unit_id.at(x));
		}
		int how_many = part.size() > 6 ? std::stoi(part[6]) : 0;
		// 8. pole: kolik kůlů postavit hned na začátek cesty a vylepšit na plno.
		int spikes = part.size() > 7 ? std::stoi(part[7]) : 0;
		if (spikes > 0 && count() >= 6 && g.wave >= 3) {
			if ((int)g.traps.size() < spikes) {
				if (g.food < d.traps[stake].cost) return false;
				vector<int> tiles = g.path_list;
				std::sort(tiles.begin(), tiles.end(), [](int a, int b) { return a % COLS != b % COLS ? a % COLS < b % COLS : a < b; });
				for (int t : tiles)
					if (t % COLS >= 1 && g.can_place_trap(t) && g.build_trap(stake, t)) return true;
			}
			for (Trap *t : g.traps)
				if (Game::can_upgrade(*t)) {
					if (g.food < t->data->upgrade_costs[t->level - 1]) return false;
					if (g.upgrade_trap(*t)) return true;
				}
		}
		auto base_unit = [&](int i) { return mix && i % 2 == 0 ? club : stone; };
		int basics = 0;
		for (Unit *u : g.units)
			if (line_base(u->data->id) == club || line_base(u->data->id) == stone) basics++;
		if (basics < want) return make(base_unit(basics));
		bool waiting = false;
		// Cíle z jiné řady (stroje) se musí nejdřív postavit: tři kusy od každé.
		for (int t : targets) {
			int b = line_base(t);
			if (b == club || (b == stone && true)) continue;
			int have = 0;
			for (Unit *u : g.units)
				if (line_base(u->data->id) == b) have++;
			if (have >= 3 || g.wave < d.units[b].unlock_wave) continue;
			if (make(b)) return true;
			waiting = true;
		}
		vector<Unit *> order;
		auto chosen = [&](Unit *u) {
			for (int t : targets)
				if (line_base(t) == line_base(u->data->id)) {
					if (how_many <= 0) return t;
					int before = 0;
					for (Unit *o : g.units) {
						if (o == u) break;
						if (line_base(o->data->id) == line_base(t)) before++;
					}
					return before < how_many ? t : -1;
				}
			return -1;
		};
		auto capped = [&](Unit *u) {
			for (int c : caps)
				if (c == u->data->id) return true;
			return false;
		};
		for (Unit *u : g.units) if (chosen(u) >= 0) order.push_back(u);
		for (Unit *u : g.units) if (chosen(u) < 0) order.push_back(u);
		for (Unit *u : order) {
			if (save && waiting) return false;
			bool target = chosen(u) == u->data->id;
			bool stop = chosen(u) < 0 && capped(u);
			if (!target && !stop && g.can_evolve(*u)) {
				if (g.food >= u->data->evolve_cost) return do_evolve(*u);
				waiting = true;
				continue;
			}
			if (Game::can_upgrade(*u) && (target || !Game::star_next(*u))) {
				if (g.food >= g.upgrade_price(*u)) return do_upgrade(*u);
				waiting = true;
			}
		}
		if (save && waiting) return false;
		return count() < 30 && make(base_unit(basics));
	}
	bool buy() {
		size_t at = style.find('@');
		if (at != string::npos) {
			string full = style;
			int n = std::stoi(full.substr(at + 1));
			if (count() >= 6 && g.wave >= 3) {
				if ((int)g.traps.size() < n) {
					if (g.food < d.traps[stake].cost) return false;
					vector<int> tiles = g.path_list;
					std::sort(tiles.begin(), tiles.end(), [](int a, int b) { return a % COLS != b % COLS ? a % COLS < b % COLS : a < b; });
					for (int t : tiles)
						if (t % COLS >= 1 && g.can_place_trap(t) && g.build_trap(stake, t)) return true;
				}
				for (Trap *t : g.traps)
					if (Game::can_upgrade(*t)) {
						if (g.food < t->data->upgrade_costs[t->level - 1]) return false;
						if (g.upgrade_trap(*t)) return true;
					}
			}
			style = full.substr(0, at);
			bool done = buy();
			style = full;
			return done;
		}
		// Varianty vylepšení "v:kyj:kamen": kam se která řada vyvine, než začne sbírat hvězdy ("-" = až nakonec, bez hvězd).
		if (style.rfind("v:", 0) == 0) {
			size_t mid = style.find(':', 2);
			string near = style.substr(2, mid - 2), far = style.substr(mid + 1);
			if (count() < 8) return make(count() % 2 == 0 ? club : stone);
			int food = g.food;
			for (Unit *u : g.units) {
				const string &stop = line_base(u->data->id) == club ? near : far;
				bool there = stop != "-" && u->data->id == d.unit_id.at(stop);
				if (!there && g.can_evolve(*u)) {
					if (food >= u->data->evolve_cost) return do_evolve(*u);
					return false;
				}
				if (Game::can_upgrade(*u) && (there || !Game::star_next(*u)) && food >= g.upgrade_price(*u)) return do_upgrade(*u);
			}
			return make(count() % 3 == 0 ? club : stone);
		}
		if (style.rfind("x:", 0) == 0) return buy_x();
		if (style == "male") return clever();
		if (style == "vetsinou_zblizka") {
			if (count() < 8) return make(count() % 3 == 2 ? stone : club);
			return improve() || make(count() % 3 == 2 ? stone : club);
		}
		if (style == "zblizka") {
			if (count() < 8) return make(club);
			return improve() || make(club);
		}
		if (style == "strelci") {
			if (count() < 8) return make(stone);
			return improve() || make(stone);
		}
		if (style == "jen_kyj") return make(club);
		if (style == "jen_kamen") return make(stone);
		if (style == "pul_napul" || style == "lenoch") return make(count() % 2 == 0 ? club : stone);
		if (style == "malo_kyju") {
			if (count() < 4) return make(club);
			return improve() || star();
		}
		if (style == "sest_kamenu") {
			if (count() < 6) return make(stone);
			return improve() || star();
		}
		if (style == "vyvazene") {
			if (count() < 8) return make(count() % 2 == 0 ? club : stone);
			return improve() || make(count() % 3 == 0 ? club : stone);
		}
		if (style == "nahodne") {
			int roll = r.i(3);
			if (roll == 0 || count() < 3) return make(r.i(2) == 0 ? club : stone, true);
			return improve(true, true);
		}
		if (style == "sirka_pak_sipky") {
			if (count() < 14) return make(count() % 2 == 0 ? club : stone);
			return improve();
		}
		if (style == "kyj_na_sekery") {
			if (count() < 5) return make(club);
			return improve() || (g.wave > 6 && make(club));
		}
		if (style == "kamen_na_praky") {
			if (count() < 7) return make(stone);
			return improve() || make(stone);
		}
		if (style == "pasti") {
			if (g.traps.size() < 6 && count() >= 3)
				if (trap(g.traps.size() % 2 == 0 ? stake : mud, 6)) return true;
			if (count() < 8) return make(count() % 2 == 0 ? club : stone);
			return improve() || make(stone);
		}
		if (style == "cela_rada") {
			if (line()) return true;
			if (count() < 10) return make(count() % 2 == 0 ? club : stone);
			return improve(false) || (count() < 16 && make(stone));
		}
		if (style == "hvezdy") {
			if (count() < 6) return make(count() % 2 == 0 ? club : stone);
			return star() || improve(false) || make(stone);
		}
		if (style == "hvezdy_kyj" || style == "hvezdy_kamen") {
			if (count() < 6) return make(count() % 2 == 0 ? club : stone);
			return star(style == "hvezdy_kyj" ? club : stone) || improve(false) || make(stone);
		}
		if (style == "mistr") {
			if (g.traps.size() < 8 && count() >= 6 + (int)g.traps.size() * 2) return trap(g.traps.size() % 2 == 0 ? stake : mud, 8);
			for (Trap *t : g.traps)
				if (Game::can_upgrade(*t) && g.food >= t->data->upgrade_costs[t->level - 1] * 3) {
					int cell = t->cell;
					if (g.upgrade_trap(*t) && log) log->push_back({g.frame, g.wave, "uptrap", "", "", cell % COLS, cell / COLS});
				}
			return clever();
		}
		if (style == "nej" || style == "nove") return clever();
		fprintf(stderr, "Neznámá taktika %s\n", style.c_str());
		exit(2);
	}
};

static const char *ALL_STYLES[] = {"mistr", "nej", "hvezdy", "strelci", "kamen_na_praky", "vyvazene", "vetsinou_zblizka", "pasti",
	"pul_napul", "sirka_pak_sipky", "male", "cela_rada", "nahodne", "zblizka", "kyj_na_sekery"};

static Result finish(Game &g, vector<int> lives_at, std::chrono::steady_clock::time_point t0) {
	if (getenv("SIM_ARMY")) { // vypíše armádu na konci hry
		std::map<string, int> army;
		for (Unit *u : g.units) army[u->data->name + string(u->stars, '*') + (u->stars ? "" : std::to_string(u->level))]++;
		string out = "ARMADA";
		for (auto &p : army) out += " " + std::to_string(p.second) + "x" + p.first;
		fprintf(stderr, "%s\n", out.c_str());
	}
	// Dohraná mapa: životy po poslední vlně (skutečná hra je zapíše při další vlně).
	if (g.won && (int)lives_at.size() < g.map.goal) lives_at.push_back((int)g.lives);
	Result res;
	res.wave = g.wave;
	res.food = g.food;
	res.lives = (int)g.lives;
	res.won = !g.over && (g.won || g.wave > g.map.goal);
	res.lives_at = std::move(lives_at);
	for (Unit *u : g.units) res.kinds[u->data->name + std::to_string(u->level) + string(u->stars, '*')]++;
	res.seconds = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
	return res;
}

static Result play(const Rules &R, const MapDef &m, const string &style, uint64_t seed, double dt, vector<Action> *log) {
	auto t0 = std::chrono::steady_clock::now();
	Game g(R, m, seed, dt);
	Bot bot(g, style);
	bot.log = log;
	for (int i = 0; i < 6; i++)
		if (!bot.buy()) break;
	g.start_next_wave();
	vector<int> lives_at;
	int wave = 1;
	long frame = 0;
	// Stejně jako bot ve hře: nakupuje po půl vteřině.
	long every = std::max(1L, std::lround((style == "lenoch" ? 5.0 : 0.5) / dt));
	long limit = std::lround(3000.0 / dt);
	while (!g.over && !g.won && g.wave <= m.goal && frame < limit) {
		frame++;
		if (frame % every == 0)
			for (int k = 0; k < 6; k++)
				if (!bot.buy()) break;
		g.step();
		if (g.wave != wave) {
			lives_at.push_back((int)g.lives);
			wave = g.wave;
		}
	}
	return finish(g, lives_at, t0);
}

// Přehrání zapsaných tahů: stejné nákupy ve stejný čas (a když zrovna nejsou peníze, hned jak budou).

static double route_len(const Enemy &e) { double n = 0; for (size_t i = 0; i + 1 < e.pts.size(); i++) n += e.pts[i].dist(e.pts[i + 1]); return n; }
static double d_wait(const Game &g) { return g.d.config.wave_pause - 1.5; }
// ---------- plánovač: hráč, který přemýšlí (šetří na evoluce, vybírá místa podle délky cesty v dosahu) ----------
static const char *PNAME[] = {"club", "stone", "net", "gastra", "splash", "pierce", "star", "overkill", "muds", "mudwave", "stakes", "stakewave", "deep", "maxunits", "startclub", "startstone", "minmelee", "evolvebias", "front", "spread"};
static const int PN = 20;
typedef std::array<double, 20> Params;
static Params DEFAULT_P = {1, 1, 1, 1, 0.5, 0.3, 0.6, 1, 4, 8, 2, 8, 2, 24, 2, 2, 3, 1.2, 0, 0};
struct Planner {
	Game &g; const Data &d; const Rules &R; Params p;
	vector<V2> samples; double sample_w;
	std::map<int, vector<float>> cov;  // dosah*10 -> pokrytí na políčko
	int club, stone, net, gastra, stake, mud;
	vector<double> along;
	std::map<string, double> paid_kind;
	Planner(Game &game, const Params &pp) : g(game), d(game.d), R(game.R), p(pp) {
		club = d.unit_id.at("club"); stone = d.unit_id.at("stone"); net = d.unit_id.at("net"); gastra = d.unit_id.at("gastraphetes");
		stake = d.trap_id.at("stake"); mud = d.trap_id.at("mud");
		int n = 0;
		for (auto &r : g.map.routes) {
			bool cave = r.first == "cave";
			if (!cave) n++;
			for (int lane = 0; lane < 2; lane++) {
				auto pts = g.lane_points(lane, r.second, 0);
				double len = 0, total = 0;
				for (size_t i = 0; i + 1 < pts.size(); i++) total += pts[i].dist(pts[i + 1]);
				for (size_t i = 0; i + 1 < pts.size(); i++) {
					double l = pts[i].dist(pts[i + 1]);
					int k = std::max(1, (int)(l / 16));
					for (int j = 0; j < k; j++) {
						V2 at = pts[i] + (pts[i + 1] - pts[i]) * (float)((j + 0.5) / k);
						int cx = at.x / TILE, cy = at.y / TILE;
						if (cx >= 0 && cy >= 0 && cx < COLS && cy < ROWS && g.tunnel[cy * COLS + cx]) continue;
						if (cave && (j % 2)) continue;
						samples.push_back(at);
						along.push_back((len + l * (j + 0.5) / k) / total);
					}
					len += l;
				}
			}
		}
		sample_w = 0.25 / 2 / std::max(1, n);
	}
	float coverage(int cell, double reach) {
		int key = (int)std::lround(reach * 10);
		auto it = cov.find(key);
		if (it == cov.end()) {
			vector<float> v(NCELL, 0);
			for (int c = 0; c < NCELL; c++) {
				V2 at = Game::center(c);
				float r = key / 10.0f * TILE + 14, sum = 0;
				for (size_t i = 0; i < samples.size(); i++)
					if (at.dist2(samples[i]) <= r * r) sum += 1.0 + p[18] * (0.5 - along[i]);
				v[c] = sum * sample_w;
			}
			it = cov.emplace(key, v).first;
		}
		return it->second[cell];
	}
	int base_of(int type) const {
		for (int id : d.unit_order) for (int t = id; t >= 0; t = d.units[t].evolves_to) if (t == type) return id;
		return type;
	}
	double weight(int base) const { return base == club ? p[0] : base == stone ? p[1] : base == net ? p[2] : p[3]; }
	double hp_now = 60, hide_now = 0; int hide_wave = -1;
	void look_hide(int wave) {
		if (hide_wave == wave) return;
		hide_wave = wave;
		double a = 0, b = 0;
		for (int id : d.enemy_order) {
			const EnemyType &e = d.enemies[id];
			int first = g.map.only ? 0 : e.first_wave;
			for (auto &w : g.map.waves) if (w.first == e.name) first = w.second;
			if (first == 0 || first > wave + 1) continue;
			double n = (e.base_count + e.count_per_wave * std::max(0, wave - first)) / std::max(1, e.every) * e.max_hp * e.speed;
			b += n; a += n * e.hide;
		}
		hide_now = b > 0 ? a / b : 0;
	}
	double value(int type, int count, int cell) {
		const UnitType &u = d.units[type];
		int level = count % u.max_level + 1, stars = std::min(count / u.max_level, 3);
		if (count >= 3 * u.max_level) level = 1;
		double hit = u.damage * R.power(type, count);
		double salvo = R.salvo(u);
		double eff = 1.0;
		if (p[7] > 0) eff = std::min(1.0, std::pow(hp_now * 1.5 / std::max(hit, 1e-3), 0.5 * p[7]));
		double hits = 1.0 + std::min(u.pierce, 4) * p[5] + u.splash * p[4];
		double dps = hit * eff * salvo / u.cooldown * R.haste_of(u, level, stars) * Rules::ability_worth(u) * hits;
		if (u.projectile_speed <= 0) dps *= 0.8;
		else if (hide_now > 0) dps *= 1.0 - hide_now * (u.splash > 0 ? 0.4 : 1.0);
		return dps * coverage(cell, R.reach_of(u, level, stars));
	}
	int best_cell(int base, bool final_reach) {
		int type = base;
		if (final_reach) for (int k = 0; k < 2 && d.units[type].evolves_to >= 0; k++) type = d.units[type].evolves_to;
		double reach = d.units[type].attack_range;
		int best = -1; double v = 0.01;
		for (int c = 0; c < NCELL; c++) {
			if (!g.can_place_unit(c)) continue;
			double s = coverage(c, reach) + g.bot_rng.f() * 0.15;
			if (s > v) { v = s; best = c; }
		}
		return best;
	}
	struct Step { int what = 0; Unit *u = nullptr; int type = -1, cell = -1, price = 0; };
	// jeden nákup; false = nic (šetří nebo nejsou peníze)
	int need = 0, need_wave = -1;
	std::map<int, int> cells_cache; size_t cache_units = 99999, cache_traps = 0;
	int cell_for(int base) {
		if (cache_units != g.units.size()) { cells_cache.clear(); cache_units = g.units.size(); }
		auto it = cells_cache.find(base);
		if (it != cells_cache.end()) return it->second;
		return cells_cache[base] = best_cell(base, base != club);
	}
	bool buy() {
		if (g.wave == need_wave && g.food < need) return false;
		need = 0;
		int wave = std::max(g.wave, 1);
		double m = g.mult_now();
		look_hide(wave);
		hp_now = m * (40 + 12 * std::min(wave, 25));
		int melee = 0, n = g.units.size(), stones_ = 0;
		for (Unit *u : g.units) { if (u->data->projectile_speed <= 0) melee++; if (base_of(u->data->id) == stone) stones_++; }
		if (g.wave == 0) {
			if (melee < (int)p[14]) { int c = best_cell(club, false); return c >= 0 && g.build_unit(club, c); }
			if (stones_ < (int)p[15]) { int c = best_cell(stone, false); return c >= 0 && g.build_unit(stone, c); }
		}
		// pasti
		int muds = 0, stakes = 0;
		for (Trap *t : g.traps) (t->data->slow > 0 ? muds : stakes)++;
		if (wave >= p[9] && muds < (int)p[8] && g.food >= d.traps[mud].cost) { if (place_trap(mud)) return true; }
		if (wave >= p[11] && stakes < (int)p[10] && g.food >= d.traps[stake].cost) { if (place_trap(stake)) return true; }
		if (wave >= p[9] + 4) for (Trap *t : g.traps) if (Game::can_upgrade(*t) && g.food >= 3 * t->data->upgrade_costs[t->level - 1]) return g.upgrade_trap(*t);
		if (wave >= p[11] + 6) for (Trap *t : g.traps) if (!Game::can_upgrade(*t) && t->data->evolves_to >= 0 && wave >= t->data->evolve_wave && g.food >= 3 * t->data->evolve_cost) {
			g.food -= t->data->evolve_cost; t->paid += t->data->evolve_cost; t->data = &d.traps[t->data->evolves_to]; t->level = 1; g.act("ev", "-", t->cell); return true; }
		// HVEZDA_KONEC=N: hráč na posledním stupni nejdřív našetří na N hvězd, až pak dělá cokoli dalšího s jednotkami.
		static const char *fin_env = getenv("HVEZDA_KONEC");
		if (fin_env) for (Unit *u : g.units) {
			int ml = u->data->max_level;
			if (u->data->evolves_to >= 0 || !Game::can_upgrade(*u) || g.steps(*u) < ml - 1 || g.steps(*u) >= atoi(fin_env) * ml + ml - 1) continue;
			int pr = g.upgrade_price(*u);
			if (g.food < pr) { need_wave = g.wave; need = pr; return false; }
			g.spend(pr); g.upgrade(*u); return true;
		}
		double best = 0; Step step;
		auto consider = [&](Unit *u, int type, int count, int cell, double now, double spent, Step first, double w) {
			// projde řetěz kroků dopředu a zapamatuje si nejlepší poměr zisk/cena
			double cost = spent;
			int t = type, c = count, evolutions = 0;
			for (int k = 0; k < 14; k++) {
				const UnitType &ut = d.units[t];
				if (cost > 0) {
					double gain = (value(t, c, cell) - now) / cost * w * (evolutions > 0 ? p[17] : 1.0);
					if (gain > best) { best = gain; step = first; }
				}
				bool full = c == ut.max_level - 1;
				// HVEZDY=club,sling: tyhle jednotky se dál nevyvíjejí a berou hvězdy (rozbor kombinací).
				static const char *hv_env = getenv("HVEZDY");
				static const string hv = hv_env ? "," + string(hv_env) + "," : "";
				bool stays = !hv.empty() && hv.find("," + ut.name + ",") != string::npos;
				// PODPORA=atlatl,catapult: od každé z nich si hráč nechá 2 kusy kvůli schopnosti, zbytek vyvíjí dál.
				static const char *su_env = getenv("PODPORA");
				static const string su = su_env ? "," + string(su_env) + "," : "";
				if (!stays && !su.empty() && su.find("," + ut.name + ",") != string::npos) { int same = 0; for (Unit *o : g.units) same += o->data->name == ut.name; stays = same <= 2; }
				if (!stays && full && ut.evolves_to >= 0 && wave >= ut.evolve_wave && evolutions < (int)p[12]) {
					if (first.what == 0) first = {2, u, t, cell, ut.evolve_cost};
					cost += ut.evolve_cost; t = ut.evolves_to; c = 0; evolutions++;
				} else {
					if (c >= 3 * ut.max_level || (stays && full && p[6] < 0.001)) break;
					static const bool nostar = getenv("BEZ_HVEZD") != nullptr;
					if (nostar && c >= ut.max_level - 1) break;
					if (!stays && full && ut.evolves_to >= 0 && wave < 40) break; // hvězdy až na konci řady
					if (c >= ut.max_level - 1) w = w * (c == ut.max_level - 1 ? (stays ? (p[6] < 0.001 ? p[6] : 2.0) : p[6]) : 1.0);
					int pr = R.price(t, c);
					if (first.what == 0) first = {1, u, t, cell, pr};
					cost += pr; c++;
				}
			}
		};
		for (Unit *u : g.units) {
			int c = g.steps(*u);
			if (u->stars >= 3) continue;
			consider(u, u->data->id, c, u->cell, value(u->data->id, c, u->cell), 0, Step(), weight(base_of(u->data->id)));
		}
		if (n < (int)p[13]) for (int base : d.unit_order) {
			if (wave < d.units[base].unlock_wave) continue;
			if (weight(base) <= 0.05) continue;
			int c = cell_for(base);
			if (c < 0) continue;
			double w = weight(base);
			if (base == club && melee < (int)p[16]) w *= 2;
			consider(nullptr, base, 0, c, 0, R.build[base], {3, nullptr, base, c, R.build[base]}, w);
		}
		if (step.what == 0 || g.food < step.price) {
			need_wave = g.wave; need = step.what == 0 ? 1 << 30 : step.price;
			int low = 1 << 30;
			if (wave >= p[9] && muds < (int)p[8]) low = d.traps[mud].cost;
			if (wave >= p[11] && stakes < (int)p[10]) low = std::min(low, d.traps[stake].cost);
			need = std::min(need, std::max(low, g.food + 15));
			return false;
		}
		if (step.what == 1) { if (!g.spend(g.upgrade_price(*step.u))) return false; g.upgrade(*step.u); return true; }
		if (step.what == 2) { if (!g.spend(step.u->data->evolve_cost)) return false; g.evolve(*step.u); return true; }
		return g.build_unit(step.type, step.cell);
	}
	bool place_trap(int type) {
		int best = -1; double v = -1;
		for (int c : g.path_list) {
			if (!g.can_place_trap(c)) continue;
			double s = 0; V2 at = Game::center(c);
			if (type == stake) s = 20 - (c % COLS) + g.bot_rng.f();
			else for (Unit *u : g.units) { double r = g.reach_of(*u) * TILE; if (u->pos.dist2(at) <= r * r) s += value(u->data->id, g.steps(*u), u->cell); }
			if (s > v) { v = s; best = c; }
		}
		return best >= 0 && g.build_trap(type, best);
	}
};
// Vymyšlený hráč: každý má svůj styl.
static Params random_player(Rng &r) {
	Params p = DEFAULT_P;
	for (int i = 0; i < 4; i++) p[i] = std::exp((r.f() * 2 - 1) * 1.1);
	p[4] = r.f() * 1.2; p[5] = r.f() * 1.2; p[6] = 0.2 + r.f(); p[7] = 0.3 + r.f() * 1.1; p[8] = r.i(9); p[9] = 2 + r.i(14); p[10] = r.i(8); p[11] = 3 + r.i(14);
	p[12] = 1 + r.i(3); p[13] = 8 + r.i(22); p[14] = r.i(5); p[15] = 4 - p[14]; p[16] = r.i(6); p[17] = 0.8 + r.f() * 1.2; p[18] = (r.f() - 0.4) * 1.5;
	return p;
}
static vector<Params> make_people(int n) { Rng r(4242); vector<Params> v; for (int i = 0; i < n; i++) v.push_back(random_player(r)); return v; }
struct PRes { int wave = 0; bool won = false; double lives = 0; vector<double> far, food, lv; string army; double secs = 0; vector<int> dmg_by; int left = 0; double boss_far = -1; bool boss_got = false; };
static PRes plan_play(const Rules &R, const MapDef &m, const Params &p, uint64_t seed, double dt, std::ostream *trace = nullptr, vector<string> *acts = nullptr, bool restless = false) {
	Game g(R, m, seed, dt);
	g.trace = trace; g.acts = acts;
	Planner bot(g, p);
	for (int i = 0; i < 8; i++) if (!bot.buy()) break;
	g.act("send", "-", 0);
	g.start_next_wave();
	PRes out;
	string bn = g.boss_name();
	g.gone_hook = [&](const Enemy &e, bool reached) { if (g.wave >= m.goal && !g.won && e.data->name == bn) { out.boss_far = std::max(out.boss_far, reached ? 1.0 : (double)e.travelled / route_len(e)); out.boss_got |= reached; if (getenv("BOSSHP")) fprintf(stderr, "HP %.0f\n", e.max_hp); } };
	int wave = 0, told = 0; long frame = 0; double far = 0;
	if (trace) { auto before = g.gone_hook; g.gone_hook = [&, before](const Enemy &e, bool reached) { before(e, reached); char b[120]; snprintf(b, sizeof b, "%c\t%ld\t%s\t%.0f\n", reached ? 'R' : 'D', g.frame - 1, e.data->name.c_str(), e.travelled); *trace << b; }; }
	long every = std::lround(1.0 / dt);
	while (!g.over && frame < (long)(40000 / dt)) {
		if (!g_endless && g.won) break;
		if (g.wave >= g_until && g.all.empty() && !g.spawning()) break;
		frame++;
		if (frame % every == 0) for (int k = 0; k < 10; k++) if (!bot.buy()) break;
		if (g.wave != wave) { if (wave > 0) out.far.push_back(far); far = 0; wave = g.wave; out.food.push_back(g.food); out.lv.push_back(g.lives); }
		// Neposeda (jen pro porovnání se hrou): občas něco přesune nebo prodá.
		if (restless && frame % 170 == 0 && !g.units.empty()) {
			Unit *u = g.units[g.bot_rng.i(g.units.size())];
			if (g.bot_rng.i(4) == 0) g.sell(g.bot_rng.i(3) == 0 && !g.traps.empty() ? g.traps[g.bot_rng.i(g.traps.size())]->cell : u->cell);
			else g.move_unit(u->cell, bot.best_cell(bot.base_of(u->data->id), true));
			bot.cache_units = 99999;
		}
		// po vyčištění pole hned další vlna (jako hráč)
		if (g.countdown >= 0 && g.countdown < d_wait(g) && g.wave < g_until) { g.act("send", "-", 0); g.start_next_wave(); }
		g.note();
		if (trace && g.wave != told) { told = g.wave; *trace << "W\t" << g.frame << "\t" << g.wave << "\t" << (int)g.food << "\t" << (int)g.lives << "\n"; }
		g.step();
		if (frame % 10 == 0) for (Enemy *e : g.all) if (e->alive) far = std::max(far, e->travelled / route_len(*e));
	}
	g.note();
	if (trace) *trace << "K\t" << g.frame << "\t" << g.wave << "\t" << (int)g.lives << "\t" << g.won << "\n";
	out.far.push_back(g.over ? 1.0 : far);
	out.wave = g.wave; out.won = g.won; out.lives = g.lives; out.left = g.food; out.secs = frame * dt;
	std::map<string, int> army;
	for (Unit *u : g.units) army[u->data->name + string(u->stars, '*')]++;
	for (Trap *t : g.traps) army[t->data->name]++;
	for (auto &a : army) out.army += std::to_string(a.second) + "x" + a.first + " ";
	return out;
}

// ---------- přehrání hráčova záznamu (hry.txt ze hry) ----------
struct HAct { int t; char what; int x = 0, y = 0, x2 = 0, y2 = 0; string name; int v = 0; };
struct HGame { string map; int seed = 0; string head; vector<int> m, z, far; vector<vector<HAct>> acts; vector<double> start; };
static vector<HGame> read_human(const string &path) {
	std::ifstream in(path);
	vector<HGame> out;
	string line;
	while (std::getline(in, line)) {
		if (line.rfind("# ", 0) == 0) {
			HGame h; h.head = line;
			auto w = split(line, ' ');
			h.map = w[2]; h.seed = atoi(w[3].c_str() + 1);
			out.push_back(h);
			continue;
		}
		if (out.empty() || line.empty()) continue;
		HGame &h = out.back();
		auto parts = split(line, ' ');
		vector<HAct> acts;
		int m = 0, z = 0, far = -1;
		for (size_t i = 0; i < parts.size(); i++) {
			string p = parts[i];
			if (p.empty()) continue;
			if (i == 0) continue;
			if (p[0] == 'm' && isdigit(p[1])) { m = atoi(p.c_str() + 1); continue; }
			if (p[0] == 'z') { z = atoi(p.c_str() + 1); continue; }
			if (p[0] == '!') { far = atoi(p.c_str() + 1); continue; }
			if (!isdigit(p[0])) continue;
			size_t k = 0;
			while (k < p.size() && isdigit(p[k])) k++;
			HAct a; a.t = atoi(p.substr(0, k).c_str()); a.what = p[k];
			string rest = p.substr(k + 1);
			auto cell = [](const string &c, int &x, int &y) { sscanf(c.c_str(), "%d.%d", &x, &y); };
			if (a.what == 's') a.v = atoi(rest.c_str());
			else if (a.what == '+') { size_t q = 0; while (q < rest.size() && !isdigit(rest[q])) q++; a.name = rest.substr(0, q); cell(rest.substr(q), a.x, a.y); }
			else if (a.what == 'E') { auto w = split(rest, '>'); a.name = w[0]; }
			else if (a.what == 'e') { auto w = split(rest, '>'); cell(w[0], a.x, a.y); a.name = w[1]; }
			else if (a.what == 'm') { auto w = split(rest, '>'); cell(w[0], a.x, a.y); cell(w[1], a.x2, a.y2); }
			else cell(rest, a.x, a.y);
			acts.push_back(a);
		}
		h.acts.push_back(acts); h.m.push_back(m); h.z.push_back(z); h.far.push_back(far);
	}
	return out;
}
struct HTrace { vector<double> lives, food, far; int wave = 0; bool won = false; int left = 0; string army; };
static HTrace human(const Rules &R, const MapDef &m, const HGame &h, uint64_t seed, double dt, bool rich, double speedup) {
	const Data &d = R.d;
	Game g(R, m, seed, dt);
	HTrace out;
	struct Todo { int wave; HAct a; };
	std::deque<Todo> buy;
	std::map<std::pair<int, int>, long> clearing;
	int blocked = 0;
	auto apply = [&](const HAct &a) -> int { // 1 = hotovo, 0 = čeká na maso, -1 = nejde
		int cell = a.y * COLS + a.x;
		if (a.what == '+') {
			if (d.trap_id.count(a.name)) {
				int type = d.trap_id.at(a.name);
				if (!g.can_place_trap(cell)) return -1;
				return g.build_trap(type, cell) ? 1 : 0;
			}
			int type = d.unit_id.at(a.name);
			if (!g.can_place_unit(cell)) { if (!clearing.empty()) return 0; return -1; }
			return g.build_unit(type, cell) ? 1 : 0;
		}
		if (a.what == 'x') { if (!g.spend(30)) return 0; clearing[{a.x, a.y}] = g.frame + (long)(10 / dt); return 1; }
		if (a.what == '^') {
			if (Unit *u = g.unit_at[cell]) {
				if (!Game::can_upgrade(*u)) return -1;
				if (!g.spend(g.upgrade_price(*u))) return 0;
				g.upgrade(*u); return 1;
			}
			if (Trap *t = g.trap_at[cell]) { if (!Game::can_upgrade(*t)) return -1; return g.upgrade_trap(*t) ? 1 : 0; }
			return -1;
		}
		if (a.what == 'e') {
			if (Unit *u = g.unit_at[cell]) {
				if (u->data->evolves_to < 0) return -1;
				if (g.wave < u->data->evolve_wave) return 0;
				if (!g.spend(u->data->evolve_cost)) return 0;
				g.evolve(*u); return 1;
			}
			if (Trap *t = g.trap_at[cell]) {
				if (t->data->evolves_to < 0) return -1;
				if (!g.spend(t->data->evolve_cost)) return 0;
				t->paid += t->data->evolve_cost; t->data = &d.traps[t->data->evolves_to]; t->level = 1; return 1;
			}
			return -1;
		}
		if (a.what == '-') return g.sell(cell) ? 1 : -1;
		if (a.what == 'm') {
			int to = a.y2 * COLS + a.x2;
			if (!g.unit_at[cell] || !g.can_place_unit(to)) return -1;
			return g.move_unit(cell, to) ? 1 : 0;
		}
		if (a.what == 'E') { int base = d.unit_id.at(a.name); return g.evolve_line(true, base) ? 1 : -1; }
		return -1;
	};
	auto run_buys = [&]() {
		while (!buy.empty()) {
			Todo &t = buy.front();
			if (t.wave > g.wave || (t.wave == g.wave && (g.frame - g.wave_frame) * dt < t.a.t)) return;
			int r = rich ? (g.food += 1000000, apply(t.a)) : apply(t.a);
			if (r == 0) { blocked++; return; }
			buy.pop_front();
		}
	};
	vector<vector<int>> sends(h.acts.size());
	for (size_t w = 0; w < h.acts.size(); w++)
		for (auto &a : h.acts[w]) {
			if (a.what == 's') sends[w].push_back(a.t);
			else buy.push_back({(int)w, a});
		}
	for (auto &t : buy) if (t.wave == 0) t.a.t = 0;
	run_buys();
	g.start_next_wave();
	int wave = 0;
	long frame = 0;
	double far = 0;
	while (!g.over && g.wave < g_until && frame < (long)(20000 / dt)) {
		frame++;
		for (auto it = clearing.begin(); it != clearing.end();) {
			if (g.frame >= it->second) { g.free_[it->first.second * COLS + it->first.first] = true; it = clearing.erase(it); } else ++it;
		}
		run_buys();
		if (g.wave != wave) {
			if (wave > 0) out.far.push_back(far);
			far = 0;
			wave = g.wave;
			out.lives.push_back(g.lives); out.food.push_back(g.food);
		}
		if (g.wave < (int)h.acts.size() && !sends[g.wave].empty() && (g.frame - g.wave_frame) * dt >= sends[g.wave][0] * speedup && g.can_send() && (g.wave != m.goal || g.won)) {
			sends[g.wave].erase(sends[g.wave].begin());
			g.start_next_wave();
		} else if (g.wave >= (int)h.acts.size() - 1 && (g.frame - g.wave_frame) * dt >= 3 && g.won) g.start_next_wave();
		g.step();
		if (frame % 10 == 0) for (Enemy *e : g.all) if (e->alive) far = std::max(far, e->travelled / route_len(*e));
	}
	out.far.push_back(g.over ? 1.0 : far);
	out.wave = g.wave; out.won = g.won; out.left = buy.size();
	if (getenv("KONEC")) { int low = g.wave; for (auto &x : g.streams) low = std::min(low, x.wave); fprintf(stderr, "konec na vlne %d, nejstarsi jeste vybihajici vlna %d, na poli %zu, celkem %.0f s\n", g.wave, low, g.all.size(), frame * dt); }
	return out;
}

// ---------- sonda: jedno rozestavění, osud každého zvířete ----------
static void probe(const Rules &R, const MapDef &m, const string &layout, int runs, int waves, double dt) {
	const Data &d = R.d;
	for (int r = 0; r < runs; r++) {
		Game g(R, m, r + 1, dt);
		g.food = 10000000;
		g.lives = 100000;
		for (auto &part : split(layout, ';')) {
			auto p = split(part, ' ');
			int cell = atoi(p[2].c_str()) * COLS + atoi(p[1].c_str());
			bool ok = d.trap_id.count(p[0]) ? g.build_trap(d.trap_id.at(p[0]), cell) : g.build_unit(d.unit_id.at(p[0]), cell);
			if (!ok) { fprintf(stderr, "Nejde postavit %s\n", part.c_str()); exit(2); }
			if (p.size() > 4) { // "jednotka x y stupeň hvězdy"
				Unit *u = g.units.back();
				int want = atoi(p[4].c_str()) * u->data->max_level + atoi(p[3].c_str()) - 1;
				double before = g.food;
				while (g.steps(*u) < want && Game::can_upgrade(*u)) { g.food -= g.upgrade_price(*u); g.upgrade(*u); }
				if (r == 0) fprintf(stderr, "CENA %s %.0f\n", p[0].c_str(), before - g.food + u->paid - (u->paid > R.build[u->data->id] ? u->paid - R.build[u->data->id] : 0));
			}
		}
		g.gone_hook = [&](const Enemy &e, bool reached) {
			auto &b = g.born[&e];
			printf("%d\t%s\t%d\t%.1f\t%ld\t%d\n", r, e.data->name.c_str(), b.second, e.travelled, g.frame - b.first, reached ? 1 : 0);
		};
		g.start_next_wave();
		long frame = 0;
		while (g.wave <= waves && frame < 30000) {
			frame++;
			for (Enemy *e : g.all)
				if (!g.born.count(e)) g.born[e] = {g.frame + 1, g.wave};
			g.step();
		}
	}
}

// ---------- běh a výpis ----------
struct Summary {
	int games = 0, wins = 0;
	vector<int> waves;
	double lives_won = 0;
	std::map<int, std::pair<double, int>> lives_at;  // index vlny -> součet, počet
	double cpu = 0;
	void add(const Result &r) {
		games++;
		waves.push_back(r.wave);
		if (r.won) { wins++; lives_won += r.lives; }
		for (size_t i = 0; i < r.lives_at.size(); i++) { lives_at[i].first += r.lives_at[i]; lives_at[i].second++; }
		cpu += r.seconds;
	}
	double q(double p) const {
		vector<int> v = waves;
		std::sort(v.begin(), v.end());
		return v.empty() ? 0 : v[std::min(v.size() - 1, (size_t)(p * v.size()))];
	}
};

static void parallel(int n, int threads, const std::function<void(int)> &job) {
	std::atomic<int> next(0);
	vector<std::thread> pool;
	for (int t = 0; t < threads; t++)
		pool.emplace_back([&] {
			for (int i; (i = next++) < n;) job(i);
		});
	for (auto &t : pool) t.join();
}

static int check(const Data &d, const Rules &R) {
	int bad = 0;
	for (auto &c : d.checks) {
		int id = d.unit_id.at(c.name);
		const UnitType &u = d.units[id];
		int level = c.count % u.max_level + 1, stars = c.count / u.max_level;
		double dmg = u.damage * R.power(id, c.count);
		int price = c.count < 12 ? R.price(id, c.count) : 0;
		if (std::fabs(dmg - c.damage) > 1e-3 * c.damage || price != c.price || std::fabs(R.reach_of(u, level, stars) - c.reach) > 1e-4 ||
				std::fabs(R.haste_of(u, level, stars) - c.haste) > 1e-6 || R.build[id] != c.build) {
			if (bad++ < 10)
				printf("NESEDÍ %s stupeň %d: poškození %.4f/%.4f cena %d/%d stavba %d/%d\n", c.name.c_str(), c.count, dmg, c.damage, price, c.price, R.build[id], c.build);
		}
	}
	printf("Kontrola vzorců jednotek: %zu položek, nesedí %d\n", d.checks.size(), bad);
	return bad ? 1 : 0;
}

int main(int argc, char **argv) {
	if (argc < 2) {
		printf("sim run|lide|dvojce|hrac|check --data data.tsv [--map udoli] [--tactics a,b|vse] [--games N] [--set k=v] [--mul k=v] [--dt 0.05] [--log soubor] [--threads N] [--seed N] [--tsv] [--rozmisteni dobre|nahodne|spatne]\n");
		return 2;
	}
	string cmd = argv[1], data_path = "data.tsv", map_id = "udoli", tactics = "vse", log_path, layout;
	int waves = 5, map_seed = 5;
	int games = 100, threads = std::max(1u, std::thread::hardware_concurrency());
	uint64_t seed = 1;
	double dt = 0.05;
	bool tsv = false, detail = false;
	vector<std::pair<string, string>> sets;
	vector<std::pair<string, double>> muls;
	for (int i = 2; i < argc; i++) {
		string a = argv[i];
		auto value = [&]() -> string {
			if (i + 1 >= argc) { fprintf(stderr, "Chybí hodnota za %s\n", a.c_str()); exit(2); }
			return argv[++i];
		};
		auto pair = [&]() {
			string v = value();
			size_t eq = v.find('=');
			if (eq == string::npos) { fprintf(stderr, "Chybí = v %s\n", v.c_str()); exit(2); }
			return std::make_pair(v.substr(0, eq), v.substr(eq + 1));
		};
		if (a == "--data") data_path = value();
		else if (a == "--map") map_id = value();
		else if (a == "--tactics") tactics = value();
		else if (a == "--games") games = atoi(value().c_str());
		else if (a == "--threads") threads = atoi(value().c_str());
		else if (a == "--seed") seed = strtoull(value().c_str(), nullptr, 10);
		else if (a == "--dt") dt = atof(value().c_str());
		else if (a == "--log") log_path = value();
		else if (a == "--layout") layout = value();
		else if (a == "--waves") waves = atoi(value().c_str());
		else if (a == "--map-seed") map_seed = atoi(value().c_str());
		else if (a == "--rozmisteni") { string v = value(); g_place = v == "nahodne" ? 1 : v == "spatne" ? 2 : 0; }
		else if (a == "--tsv") tsv = true;
		else if (a == "--endless") g_endless = true;
		else if (a == "--until") g_until = atoi(value().c_str());
		else if (a == "--detail") detail = true;
		else if (a == "--set") sets.push_back(pair());
		else if (a == "--sady") { std::ifstream sf(value()); string l; while (std::getline(sf, l)) { size_t eq = l.find('='); if (l.empty() || l[0] == '#' || eq == string::npos) continue; if (l[0] == '*') muls.push_back({l.substr(1, eq - 1), atof(l.c_str() + eq + 1)}); else sets.push_back({l.substr(0, eq), l.substr(eq + 1)}); } }
		else if (a == "--mul") { auto p = pair(); muls.push_back({p.first, atof(p.second.c_str())}); }
		else { fprintf(stderr, "Neznámá volba %s\n", a.c_str()); return 2; }
	}
	Data d;
	load(d, data_path, sets, muls);
	Rules R(d);
	if (cmd == "check") return check(d, R);
	if (cmd == "dvojce") { // bitvy chytrých hráčů i s tahy, aby je šlo přehrát ve skutečné hře (dvojce.gd)
		vector<const MapDef *> maps;
		for (auto &m : d.maps) if (m.id == map_id && m.seed <= 60) maps.push_back(&m);
		vector<Params> people = make_people(400);
		vector<int> like; { std::ifstream f(getenv("SIM_TY") ? getenv("SIM_TY") : "nastroje/sim/jako_ty.txt"); int x; while (f >> x) like.push_back(x); }
		parallel(games, threads, [&](int i) {
			int n = seed + i;
			const MapDef &m = *maps[n % maps.size()];
			std::ostringstream out; vector<string> acts;
			// Dva ze tří hrají jako skutečný hráč, třetí je kdokoliv.
			const Params &p = people[n % 3 == 2 ? (n * 37) % 400 : like[(n * 5) % like.size()]];
			plan_play(R, m, p, 1000 + n, dt, &out, &acts, n % 4 == 0);
			string base = log_path + "/" + map_id + "_" + std::to_string(n);
			std::ofstream a(base + ".tahy"); a << "mapa\t" << map_id << "\t" << m.seed << "\t" << 1000 + n << "\t" << (g_endless ? g_until : 0) << "\n"; for (auto &x : acts) a << x << "\n";
			std::ofstream(base + ".sim") << out.str();
		});
		return 0;
	}
	if (cmd == "krivka") {
		for (auto &m : d.maps) if (m.seed == 1) {
			printf("%s sila vlny (zivoty x rychlost) / maso za vlnu / kusu / delka vybihani\n", m.id.c_str());
			double total = 200;
			for (int w = 1; w <= m.goal + (g_endless ? 40 : 0); w++) {
				double th = 0, pay = 0, cnt = 0, dur = 0;
				for (int k = 0; k < 40; k++) {
					Game g(R, m, k + 1, 0.05f); g.wave = w; double b = 1; auto q = w > m.goal ? g.endless(b) : g.regular(w, b);
					double mu = g.budget(w) / std::max(1.0, g.base_threat(q, true));
					for (int id : q) { auto &e = d.enemies[id]; th += e.max_hp * (e.scales ? mu : 1) / (1 - e.armor) * e.speed; pay += e.reward * b; cnt++; dur += e.spawn_interval; }
				}
				total += pay / 40 + 1.2 * 20;
				printf(" %d:%.0f/%.0f/%.0f/%.0f", w, th / 40, pay / 40, cnt / 40, dur / 40);
			}
			printf("\n  maso celkem %.0f\n", total);
		}
		return 0;
	}
	if (cmd == "zver") { // cenovka zvířat: kolikrát těžší je zastavit samotný druh proti obyčejnému (stejné životy x rychlost)
		vector<const MapDef *> maps;
		for (auto &m : d.maps) if ((m.id == "brod" || m.id == "soutez" || m.id == "udoli") && m.seed <= 4) maps.push_back(&m);
		vector<std::pair<string, int>> army = {{"catapult", 1}, {"bow", 2}, {"balista", 1}, {"dagger", 2}, {"spear", 1}, {"sling", 1}, {"catapult_small", 1}};
		double ref = 0; vector<std::pair<double, string>> list;
		for (auto &e : d.enemies) {
			if (e.name.find("_bare") != string::npos) continue;
			auto through = [&](double T) {
				vector<double> got(maps.size());
				parallel(maps.size(), threads, [&](int i) {
					MapDef m = *maps[i]; m.boss = "";
					Game g(R, m, 100 + i, dt); g.food = 100000000; g.lives = 1e9; g.won = false;
					Planner b(g, DEFAULT_P);
					for (auto &a : army) for (int j = 0; j < a.second; j++) { int t = d.unit_id.at(a.first), c = -1; double v = 0; for (int q = 0; q < NCELL; q++) if (g.can_place_unit(q)) { double x = b.coverage(q, R.reach_of(d.units[t], 4, 0)); if (x > v) { v = x; c = q; } } if (c >= 0) { g.build_unit(t, c); g.units.back()->level = 4; } }
					// 30 s vybíhání, celkem životy x rychlost = T
					int n = std::max(1, std::min(30, (int)std::lround(30 / std::max(0.3, e.spawn_interval))));
					double hp = T / n / e.speed * (1 - e.armor);
					double all = hp * n, passed = 0;
					g.gone_hook = [&](const Enemy &x, bool reached) { if (reached && x.data->id == e.id) passed += x.hp; };
					Stream s; for (int k = 0; k < n; k++) s.queue.push_back(e.id);
					s.wave = 14; s.mult = hp / e.max_hp; g.wave = 14; g.streams.push_back(s);
					long f = 0; while (f++ < 9000 && (g.spawning() || !g.all.empty())) g.step();
					got[i] = passed / all;
				});
				double x = 0; for (double v : got) x += v; return x / got.size();
			};
			double lo = 1000, hi = 3e6;
			for (int it = 0; it < 12; it++) { double mid = std::sqrt(lo * hi); (through(mid) > 0.1 ? hi : lo) = mid; }
			if (e.name == "bear") ref = lo;
			list.push_back({lo, e.name});
		}
		std::sort(list.begin(), list.end());
		for (auto &x : list) printf("%s=%.2f ", x.second.c_str(), ref / x.first);
		printf("\n");
		return 0;
	}
	if (cmd == "lavice") { // síla za stejné maso: kolikrát silnější vlnu jednotky za daný rozpočet zastaví
		double budget = games; int w = waves;
		vector<const MapDef *> maps;
		for (auto &m : d.maps) if (m.id == map_id && m.seed <= 60) maps.push_back(&m);
		printf("%s, rozpocet %.0f, vlna %d (plne sipky, bez hvezd)\n", map_id.c_str(), budget, w);
		for (int base : d.unit_order) for (int t = base; t >= 0; t = d.units[t].evolves_to) {
			const UnitType &u = d.units[t];
			double cost = R.build[t];
			for (int s2 = base; s2 != t; s2 = d.units[s2].evolves_to) for (int a = 0; a < 3; a++) cost += R.price(s2, a);
			double alone = cost; for (int a = 0; a < 3; a++) cost += R.price(t, a);
			(void)alone;
			int n = std::max(1, (int)std::lround(budget / cost));
			auto through = [&](double k) {
				vector<double> got(12);
				parallel(12, threads, [&](int i) {
					MapDef m = *maps[i % maps.size()]; m.hp *= k; m.boss = "";
					Game g(R, m, 100 + i, dt); g.food = 100000000; g.lives = 1e9;
					Planner b(g, DEFAULT_P);
					for (int j = 0; j < n; j++) { int c = -1; double v = 0; for (int q = 0; q < NCELL; q++) if (g.can_place_unit(q)) { double x = b.coverage(q, R.reach_of(u, 4, 0)) + g.bot_rng.f() * 0.2; if (x > v) { v = x; c = q; } } if (c >= 0) { g.build_unit(t, c); g.units.back()->level = u.max_level; } }
					double total = 0, passed = 0;
					g.gone_hook = [&](const Enemy &e, bool reached) { if (u.projectile_speed <= 0 && e.data->flying) return; total += e.max_hp; if (reached) passed += e.hp; else return; };
					g.wave = w - 1; g.start_next_wave();
					long f = 0; while (f++ < 12000 && (g.spawning() || !g.all.empty())) g.step();
					got[i] = total > 0 ? passed / total : 0;
				});
				double x = 0; for (double v : got) x += v; return x / 12;
			};
			double lo = 0.01, hi = 60;
			for (int it = 0; it < 14; it++) { double mid = std::sqrt(lo * hi); (through(mid) > 0.1 ? hi : lo) = mid; }
			printf("  %-15s cena kusu %6.0f  kusu %2d  zvladne %.2fx  (na presne maso %.2f)\n", u.name.c_str(), cost, n, lo, lo * budget / (n * cost));
		}
		return 0;
	}
	if (cmd == "plan" || cmd == "hledej" || cmd == "lide" || cmd == "nekonecno") {
		vector<const MapDef *> maps;
		for (auto &m : d.maps) if (m.id == map_id && m.seed <= 60) maps.push_back(&m);
		Params base = DEFAULT_P;
		if (!layout.empty()) { auto v = nums(layout); for (size_t i = 0; i < v.size() && i < base.size(); i++) base[i] = v[i]; }
		auto measure = [&](const Params &p, int n, uint64_t sd, vector<PRes> *all) {
			vector<PRes> res(n);
			parallel(n, threads, [&](int i) { res[i] = plan_play(R, *maps[(i + sd) % maps.size()], p, sd * 1000003ULL + i, dt); });
			double score = 0;
			for (auto &r : res) score += (g_endless ? r.wave : (r.won ? 1.0 + r.lives / 100.0 : 0.7 * r.wave / maps[0]->goal));
			if (all) *all = res;
			return score / n;
		};
			string ban = getenv("ZAKAZ") ? getenv("ZAKAZ") : "";
		auto fix = [&](Params &p) {
			if (ban == "zblizka") { p[0] = 0; p[14] = 0; p[15] = 4; p[16] = 0; }
			if (ban == "strelci") { p[1] = p[2] = p[3] = 0; p[14] = 4; p[15] = 0; p[0] = 1; }
			if (ban == "hvezdy") p[6] = 1e-4;
			if (ban == "pasti") { p[8] = p[10] = 0; }
			if (ban == "jensit") { p[0] = p[1] = p[3] = 0.05; p[2] = 1; p[14] = 2; p[15] = 2; p[16] = 0; }
			if (ban == "bezsite") p[2] = 0;
			if (ban == "bezkamene") p[1] = 0.06;
			if (ban == "bezbalisty") p[3] = 0;
			if (getenv("KAPACITA")) p[13] = atoi(getenv("KAPACITA")); // nekonečno: silnější hráči, stavějí víc jednotek
		};
		if (cmd == "nekonecno") { // silné strategie (P=... na řádek) v nekonečných vlnách: kolik vln navíc po výhře
			std::ifstream f(getenv("SILNI")); string line; vector<int> extra; int games_all = 0;
			while (std::getline(f, line)) {
				auto parts = split(line, ','); if ((int)parts.size() < 18) continue;
				Params p = DEFAULT_P; for (size_t i = 0; i < parts.size() && (int)i < PN; i++) p[i] = atof(parts[i].c_str());
				fix(p);
				vector<PRes> all; measure(p, games, seed, &all);
				for (auto &x : all) { games_all++; if (x.won) extra.push_back(x.wave - maps[0]->goal); }
			}
			std::sort(extra.begin(), extra.end()); int n = extra.size();
			printf("%d %d %d %d %d\n", n ? 100 * n / games_all : 0, n ? extra[n / 10] : 0, n ? extra[n / 2] : 0, n ? extra[n * 9 / 10] : 0, n ? extra[n - 1] : 0);
			return 0;
		}
		if (cmd == "lide") { // 100 různých hráčů: každý má svůj styl, výsledek = jak často vyhrávají
			int people = getenv("LIDI") ? atoi(getenv("LIDI")) : 100; Rng r(4242);
			vector<std::pair<double, double>> out; vector<double> ends;
			vector<char> like(5000, 0); { std::ifstream f(getenv("SIM_TY") ? getenv("SIM_TY") : "nastroje/sim/jako_ty.txt"); int x; while (f >> x) like[x] = 1; }
			vector<double> bf; int bgot = 0, bdead = 0;
			double dead[2][4] = {}, tot[2] = {}; vector<double> lost(400, 0), alive(400, 0), left_t(1, 0);
			bool only_ty = getenv("JEN_TY") != nullptr;
			for (int k = 0; k < people; k++) {
				Params p = random_player(r);
				if (only_ty && !like[k]) continue;
				fix(p);
				vector<PRes> all; measure(p, games, seed, &all);
				int w = 0; double e = 0; for (auto &x : all) { w += x.won; e += x.wave; if (g_endless && x.won) ends.push_back(x.wave - maps[0]->goal);
					for (int q = 0; q < 2; q++) if (q == 0 || like[k]) { tot[q]++; dead[q][x.won ? 3 : std::min(2, (x.wave - 1) * 3 / maps[0]->goal)]++; }
					if (like[k] && x.boss_far >= 0) { bf.push_back(x.boss_far); bgot += x.boss_got; bdead += x.boss_got && !x.won; }
					if (like[k]) { for (size_t i = 0; i + 1 < x.lv.size(); i++) lost[i] += x.lv[i] - x.lv[i + 1]; if (!x.lv.empty()) lost[x.lv.size() - 1] += x.lv.back() - x.lives; for (size_t i = 0; i < x.lv.size(); i++) alive[i]++; left_t[0] += x.won ? x.left : 0; }
				}
				out.push_back({100.0 * w / all.size(), e / all.size()});
				// ARMADA=1: s jakou armádou hra skončila (na rozbor vítězných taktik).
				if (getenv("ARMADA")) for (auto &x : all) fprintf(stderr, "AR %d %d %s\n", k, (int)x.won, x.army.c_str());
				if (getenv("PARAMY")) { fprintf(stderr, "PP"); for (int i = 0; i < 19; i++) fprintf(stderr, " %.4g", p[i]); fprintf(stderr, " %.4g %.4g\n", (double)w / all.size(), e / all.size() / maps[0]->goal); }
			}
			if (tsv) { for (auto &o : out) printf("%.0f\t%.1f\n", o.first, o.second); return 0; }
			std::sort(out.begin(), out.end());
			if (detail) { printf("   ztraty zivotu po vlnach (hraci jako ty):"); for (int i = 0; i < maps[0]->goal; i++) printf(" %.1f", alive[i] ? lost[i] / alive[i] : 0); printf("\n"); }
			if (g_endless) { std::sort(ends.begin(), ends.end()); int n = ends.size(); printf("%-7s po dohrani jeste vln (10/50/90/max): %.0f/%.0f/%.0f/%.0f z %d her, maso na konci %.0f\n", map_id.c_str(), ends[n / 10], ends[n / 2], ends[n * 9 / 10], ends[n - 1], n, left_t[0] / std::max(1.0, dead[1][3])); return 0; }
			if (!bf.empty()) { std::sort(bf.begin(), bf.end()); printf("   boss: utkani %zu, dosel nejdal (median/80.) %.0f/%.0f %%, prosel %.0f %%\n", bf.size(), 100 * bf[bf.size() / 2], 100 * bf[bf.size() * 4 / 5], 100.0 * bgot / bf.size()); }
			if (only_ty) { printf("%-7s jako ty: vyhra %3.0f %%, konec v 1./2./3. tretine %2.0f/%2.0f/%2.0f %%, zbylo masa %.0f\n", map_id.c_str(), 100 * dead[1][3] / tot[1], 100 * dead[1][0] / tot[1], 100 * dead[1][1] / tot[1], 100 * dead[1][2] / tot[1], left_t[0] / std::max(1.0, dead[1][3])); return 0; }
			double mean = 0; for (auto &o : out) mean += o.first;
			printf("%-7s prumer %3.0f %%  slaby(20.) %3.0f  stredni(50.) %3.0f  dobry(80.) %3.0f  vyborny(95.) %3.0f  nejlepsi %3.0f  vlna stredniho %.0f | vsichni konec 1/2/3 tretina %2.0f/%2.0f/%2.0f | jako ty %3.0f %% (%2.0f/%2.0f/%2.0f) zbylo %.0f\n", map_id.c_str(), mean / people, out[people / 5].first, out[people / 2].first, out[people * 4 / 5].first, out[people * 95 / 100].first, out[people - 1].first, out[people / 2].second, 100 * dead[0][0] / tot[0], 100 * dead[0][1] / tot[0], 100 * dead[0][2] / tot[0], 100 * dead[1][3] / tot[1], 100 * dead[1][0] / tot[1], 100 * dead[1][1] / tot[1], 100 * dead[1][2] / tot[1], left_t[0] / std::max(1.0, dead[1][3]));
			return 0;
		}
		if (cmd == "hledej") {
			Rng r(seed);
			fix(base);
			struct Cand { Params p; double s; };
			vector<Cand> pool{{base, measure(base, 24, 1, nullptr)}};
			for (int it = 0; it < waves * 10; it++) {
				Params p = pool[r.i(std::min<int>(pool.size(), 6))].p;
				int changes = 1 + r.i(4);
				if (it < waves * 3) changes = 8;
				for (int k = 0; k < changes; k++) {
					int i = r.i(18);
					double u = r.f();
					if (i <= 3) p[i] = 0.05 + std::pow(u, 1.2) * 2.5; else if (i == 4 || i == 5) p[i] = u * 1.5; else if (i == 6) p[i] = 0.2 + u * 1.5; else if (i == 7) p[i] = u * 1.5;
					else if (i == 8) p[i] = (int)(u * 11); else if (i == 9) p[i] = 1 + (int)(u * 16); else if (i == 10) p[i] = (int)(u * 9); else if (i == 11) p[i] = 1 + (int)(u * 16);
					else if (i == 12) p[i] = 1 + (int)(u * 4); else if (i == 13) p[i] = 5 + (int)(u * 26); else if (i == 14) { p[14] = (int)(u * 5); p[15] = 4 - p[14]; } else if (i == 15) p[18] = (u - 0.4) * 2; else if (i == 16) p[i] = (int)(u * 6); else p[17] = 0.7 + u * 1.6;
				}
				fix(p);
				double sc = measure(p, 24, 1, nullptr);
				if (sc > pool.back().s * 0.98 || pool.size() < 12) {
					if (sc > pool[0].s * 0.97) sc = (sc * 24 + measure(p, 72, 2, nullptr) * 72) / 96;
					pool.push_back({p, sc});
					std::sort(pool.begin(), pool.end(), [](auto &a, auto &b) { return a.s > b.s; });
					if (pool.size() > 12) pool.resize(12);
				}
			}
			for (int k = 0; k < 3; k++) {
				vector<PRes> all; measure(pool[k].p, 200, 77 + k, &all);
				int w = 0; for (auto &x : all) w += x.won;
				string ps; char b[32]; for (int i = 0; i < PN; i++) { snprintf(b, sizeof b, "%.3g", pool[k].p[i]); ps += (i ? "," : "") + string(b); }
				printf("%s vyhry %.1f %%  P=%s  | %s\n", map_id.c_str(), 100.0 * w / all.size(), ps.c_str(), all[0].army.c_str());
			}
			return 0;
		}
		vector<PRes> all; measure(base, games, seed, &all);
		int w = 0; double lv = 0, left = 0, secs = 0; vector<int> ends;
		for (auto &x : all) { w += x.won; if (x.won) lv += x.lives; ends.push_back(x.wave); left += x.left; secs += x.secs; }
		std::sort(ends.begin(), ends.end());
		printf("%s vyhry %.1f %%  zivoty %.1f  konec %d/%d/%d  zbylo masa %.0f  min %.0f | %s\n", map_id.c_str(), 100.0 * w / games, w ? lv / w : 0, ends[games / 10], ends[games / 2], ends[games * 9 / 10], left / games, secs / games / 60, all[0].army.c_str());
		if (detail) {
			for (int k = 0; k < g_until; k++) {
				double f = 0, l = 0, a = 0; int n = 0;
				vector<double> fs;
				for (auto &x : all) if ((int)x.far.size() > k) { fs.push_back(x.far[k]); f += x.food[k]; l += x.lv[k]; n++; }
				if (!n) break;
				std::sort(fs.begin(), fs.end());
				(void)a;
				printf("  vlna %3d: her %4d  zivoty %4.1f  maso %6.0f  nejdal %3.0f/%3.0f %%\n", k + 1, n, l / n, f / n, 100 * fs[n / 2], 100 * fs[n * 9 / 10]);
			}
		}
		return 0;
	}
	if (cmd == "hrac") {
		auto list = read_human(log_path);
		for (auto &h : list) {
			if (!map_id.empty() && h.map != map_id) continue;
			const MapDef *mp = nullptr;
			for (auto &m : d.maps) if (m.id == h.map && m.seed == h.seed) mp = &m;
			if (!mp) { fprintf(stderr, "chybí mapa %s %d\n", h.map.c_str(), h.seed); continue; }
			vector<HTrace> res(games);
			parallel(games, threads, [&](int i) { res[i] = human(R, *mp, h, seed + i * 7919, dt, false, 1.0); });
			vector<int> ends; int won = 0; double left = 0;
			for (auto &r : res) { ends.push_back(r.wave); won += r.won; left += r.left; }
			std::sort(ends.begin(), ends.end());
			printf("%s\n  sim: výhry %d/%d, konec vlna %d / %d / %d, neprovedeno %.1f\n", h.head.c_str(), won, games, ends[games / 10], ends[games / 2], ends[games * 9 / 10], left / games);
			if (detail) for (int w = 1; w < (int)h.acts.size(); w++) {
				double l = 0, f = 0, a = 0; int n = 0, k = 0;
				for (auto &r : res) { if ((int)r.lives.size() >= w) { l += r.lives[w - 1]; f += r.food[w - 1]; n++; } if ((int)r.far.size() >= w) { a += r.far[w - 1]; k++; } }
				printf("  %2d  životy %2d/%4.1f  maso %5d/%6.0f  nejdál %3d/%3.0f  (běží %d)\n", w, h.z[w], n ? l / n : 0, h.m[w], n ? f / n : 0, h.far[w], k ? 100 * a / k : 0, n);
			}
		}
		return 0;
	}
	if (cmd == "probe") {
		for (auto &m : d.maps)
			if (m.id == map_id && m.seed == map_seed) probe(R, m, layout, games, waves, dt);
		return 0;
	}
	auto t0 = std::chrono::steady_clock::now();
	// run
	vector<const MapDef *> maps;
	for (auto &m : d.maps)
		if (m.id == map_id) maps.push_back(&m);
	if (maps.empty()) { fprintf(stderr, "Neznámá mapa %s\n", map_id.c_str()); return 2; }
	vector<string> styles;
	if (tactics == "vse") styles.assign(std::begin(ALL_STYLES), std::end(ALL_STYLES));
	else styles = split(tactics, ',');
	vector<Summary> sums(styles.size());
	vector<Result> res(styles.size() * games);
	parallel(styles.size() * games, threads, [&](int i) {
		int s = i / games, k = i % games;
		// Stejné číslo hry = stejná mapa i náhoda u všech variant, ať se dají porovnávat.
		uint64_t game_seed = seed * 1000003ULL + k;
		res[i] = play(R, *maps[(k + seed) % maps.size()], styles[s], game_seed, dt, nullptr);
	});
	for (size_t i = 0; i < res.size(); i++) sums[i / games].add(res[i]);
	int goal = maps[0]->goal;
	if (tsv) printf("taktika\thry\tvyhry\tvlna10\tvlna50\tvlna90\n");
	else printf("%-18s %7s %18s %22s\n", "taktika", "výhry", "vlna (10/50/90 %)", "životy po vlně 10/15");
	int can_win = 0, total_wins = 0;
	for (size_t s = 0; s < styles.size(); s++) {
		Summary &m = sums[s];
		total_wins += m.wins;
		if (m.wins * 10 >= m.games) can_win++;
		auto at = [&](int w) { auto it = m.lives_at.find(w - 1); return it == m.lives_at.end() ? -1.0 : it->second.first / it->second.second; };
		if (tsv) printf("%s\t%d\t%d\t%.0f\t%.0f\t%.0f\n", styles[s].c_str(), m.games, m.wins, m.q(0.1), m.q(0.5), m.q(0.9));
		else printf("%-18s %5.0f %% %8.0f /%3.0f /%3.0f %14.0f /%3.0f\n", styles[s].c_str(), 100.0 * m.wins / m.games, m.q(0.1), m.q(0.5), m.q(0.9), std::max(at(10), 0.0), std::max(at(15), 0.0));
	}
	double wall = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
	double cpu = 0;
	for (auto &m : sums) cpu += m.cpu;
	if (!tsv)
		printf("\nVýhry celkem %.0f %%, taktik s aspoň 10 %% výher: %d z %zu. Cíl mapy: vlna %d.\n%zu her za %.1f s (%.0f her/s, jedna hra %.0f ms).\n",
				100.0 * total_wins / std::max<size_t>(1, res.size()), can_win, styles.size(), goal, res.size(), wall, res.size() / wall, 1000.0 * cpu / res.size());
	return 0;
}
