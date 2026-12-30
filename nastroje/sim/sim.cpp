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
static float angle_difference(float from, float to) {
	float d = std::fmod(to - from, TAU_F);
	return std::fmod(2.0f * d, TAU_F) - d;
}
static float lerp_angle(float from, float to, float w) { return from + angle_difference(from, to) * w; }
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
	bool scales = true, one_more_hit = false, flying = false, boss = false, dives = false, mud_proof = false;
	double water_speed = 0, pack_boost = 0, jump_tiles = 0, jump_every = 0;
	double screech = 0;
	V2 body;
	int becomes = -1, escort = -1, summons = -1, rare = -1, id = -1;
};
struct MapDef {
	string id;
	int seed = 0, goal = 20;
	double hp = 1, growth = -1, late_growth = -1;
	bool only = false, night = false;
	string boss;
	double lair = 0; // o kolik polí dál vyrazí boss z tůňky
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
	double start_food = 200, food_per_second = 1.2, base_lives = 22, wave_pause = 20, hp_growth_per_wave = 0.07, late_wave = 8, hp_late_growth = 0.03;
	double enemy_mult = 1.3, gap = 0.3, escort_gap = 0.45, extra_waves = 2;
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
			m->id = f[1]; m->seed = (int)num(f[2]); m->goal = (int)num(f[3]); m->hp = num(f[4]); m->growth = num(f[5]); m->late_growth = num(f[6]);
			m->only = num(f[7]) != 0; m->night = num(f[8]) != 0; m->camp_x = num(f[9]); m->camp_y = num(f[10]);
		} else if (k == "mboss") m->boss = f[1];
		else if (k == "mlair") m->lair = num(f[1]);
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
				double *v = p[2] == "hp" ? &mp.hp : p[2] == "growth" ? &mp.growth : p[2] == "late_growth" ? &mp.late_growth : nullptr;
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
				if (cur < 0 && p[2] == "growth") cur = num(config["config"]["hp_growth_per_wave"]);
				if (cur < 0 && p[2] == "late_growth") cur = num(config["config"]["hp_late_growth"]);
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
			if (!row.second.count(p[2])) { fprintf(stderr, "Neznámé pole %s\n", key.c_str()); exit(2); }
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
	cg("hp_growth_per_wave", c.hp_growth_per_wave); cg("late_wave", c.late_wave); cg("hp_late_growth", c.hp_late_growth); cg("enemy_mult", c.enemy_mult);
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
		e.dives = num(f["dives"]) != 0; e.mud_proof = num(f["mud_proof"]) != 0; e.water_speed = num(f["water_speed"]);
		e.pack_boost = num(f["pack_boost"]); e.jump_tiles = num(f["jump_tiles"]); e.jump_every = num(f["jump_every"]);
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
	float travelled = 0, angle = 0, pace = 1;
	bool alive = true, covered = false, mired = false, sprinted = false, sickly = false;
	int bounty = 0, next = 1, cell = -1000000, raise_left = 2;
	double guard = 0, raise_in = 4, shove = 0, hatch = 0, dizzy = 0, toot_in = 3, rush = 0, spit_in = 2, spit = 0, shove_rest = 0;
	double screeching = 0;
	int screeches = 0;
	double slow = 0, slow_left = 0, call_in = 3, calling = 0, sprint = 0, rising = 0;
	double burn_t = 0, burn_r = 0, poison_t = 0, poison_r = 0;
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
	double cooldown = 0, since = 99, loading = 0, look_in = 0, frenzy = 0, whirl = 0, hold = 0, cross = 0, blind = 0;
	int attacks = 0, kills = 0, whirl_hits = 0;
	float angle = 0;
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

struct Stream { std::deque<int> queue; double timer = 0; int wave = 0, quick = 0; double pay = 1; };

struct Result {
	int wave = 0, food = 0, lives = 0;
	bool won = false;
	vector<int> lives_at;  // životy na konci každé vlny (jako bot)
	std::map<string, int> kinds;
	double seconds = 0;
	int left = 0;
};

struct Action { long frame; int wave; string what, a, b; int x = -1, y = -1; };

struct Game {
	const Data &d;
	const Rules &R;
	const MapDef &map;
	Rng rng, bot_rng;
	float dt;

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
	int wave = 0, extra = 0;
	double countdown = -1, gap = 0, pay = 1, carry = 0;
	vector<Stream> streams;
	int lane_wave = -1, lane_share = 0;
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

	Game(const Rules &rules, const MapDef &m, uint64_t seed, float delta) : d(rules.d), R(rules), map(m), rng(seed), bot_rng(seed * 31 + 7), dt(delta) {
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
			bot_rng.shuffle(open_waves);
			int count = g.least + bot_rng.i(g.most - g.least + 1);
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
		if (u.paid > 0) u.paid += upgrade_price(u);
		if (u.level < u.data->max_level) u.level++;
		else { u.stars++; u.level = 1; }
	}
	void evolve(Unit &u) {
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
		Unit *u = make<Unit>();
		u->data = &d.units[type];
		u->cell = cell;
		u->pos = center(cell);
		u->paid = R.build[type];
		u->look_in = rng.f() * 0.12;
		u->angle = u->pos.y < ROWS * TILE / 2.0f ? PI_F / 2 : -PI_F / 2;
		occupied[cell] = true;
		actors.push_back(u);
		units.push_back(u);
		unit_at[cell] = u;
		return true;
	}
	bool build_trap(int type, int cell) {
		if (!can_place_trap(cell) || !spend(d.traps[type].cost)) return false;
		Trap *t = make<Trap>();
		t->data = &d.traps[type];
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
		t.level++;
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
		actors.push_back(e);
		all.push_back(e);
		if (e->data->herd_boost > 0) leaders.push_back(e);
	}
	void join(Enemy &e, const Enemy &leader, int number) {
		float ring = leader.data->boss ? (float)leader.data->radius + 22.0f : 34.0f;
		e.pos = leader.pos + from_angle(number * TAU_F / leader.data->summon_count) * ring;
		e.travelled = std::max(leader.travelled - number * 6.0f, 0.0f);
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
	void take_damage(Enemy &e, double amount) {
		if (!e.alive || e.covered || e.guard > 0) return;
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
		e.pace = wet ? (e.data->water_speed > 0 ? (float)e.data->water_speed : 0.6f) : in && tar[c] ? 0.5f : 1.0f;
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
	void walk(Enemy &e, float step) {
		while (e.alive && step > 0 && e.next < (int)e.pts.size()) {
			float moved = std::min(std::min(step, e.pos.dist(e.pts[e.next])), 32.0f);
			e.pos = e.pos.toward(e.pts[e.next], moved);
			e.travelled += moved;
			step -= moved;
			if (approx(e.pos, e.pts[e.next])) e.next++;
			enter(e);
		}
	}
	void walk_back(Enemy &e, float step) {
		while (e.alive && step > 0 && e.next > 0) {
			V2 goal = e.pts[e.next - 1];
			if (e.pos.dist(goal) < 0.01f) {
				if (e.next <= 1) break;
				e.next--;
				continue;
			}
			float moved = std::min(std::min(step, e.pos.dist(goal)), 32.0f);
			e.pos = e.pos.toward(goal, moved);
			e.travelled = std::max(e.travelled - moved, 0.0f);
			step -= moved;
			enter(e);
		}
	}
	float step_of(Enemy &e) {
		float step = (float)(e.data->speed * TILE * dt * e.pace);
		double mud = mud_here(e);
		if (mud > 0) { e.mired = true; e.sprint = 0; }
		step *= (float)hurry(e);
		double brake = mud;
		if (e.slow_left > 0) brake = std::max(brake, e.slow);
		step *= (float)(1.0 - brake);
		if (e.slow_left > 0) {
			e.slow_left -= dt;
			if (e.slow_left <= 0) { erase(stinkers, &e); e.sickly = false; }
		}
		for (Enemy *o : stinkers)
			if (o != &e && !e.data->flying && !o->data->flying && o->travelled > e.travelled)
				step = std::min(step, std::max(o->travelled - e.travelled - 34.0f, 0.0f));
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
		float far = (float)e.data->jump_tiles * TILE, left = far;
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
		e.travelled += (float)e.jump_length;
		e.jump_t = 0;
		e.jump_in = e.data->jump_every;
		e.angle = (e.pts[e.next] - e.pos).angle();
		enter(e);
		return false;
	}
	float behind_stone(Enemy &e, float step) {
		float room = INFINITY;
		if (e.next < (int)e.pts.size() && !stones.empty()) {
			V2 way = e.pos.dir(e.pts[e.next]);
			for (Pile *s : stones) {
				V2 to = s->pos - e.pos;
				if (to.dot(way) > 0 && std::fabs(to.cross(way)) < 30) room = std::min(room, to.dot(way) - 30.0f - (float)e.data->radius * 1.5f);
			}
			for (Enemy *o : held) {
				V2 to = o->pos - e.pos;
				if (o != &e && o->travelled > e.travelled && to.dot(way) > 0 && std::fabs(to.cross(way)) < 30)
					room = std::min(room, to.len() - (float)(o->data->radius + e.data->radius) * 1.35f);
			}
		}
		if (room <= step + 0.5f) {
			if (std::find(held.begin(), held.end(), &e) == held.end()) held.push_back(&e);
			return std::max(room, 0.0f);
		}
		if (!held.empty()) erase(held, &e);
		return step;
	}
	void clear_of(Enemy &e, V2 stone) {
		if (e.data->flying || e.next >= (int)e.pts.size()) return;
		V2 way = e.pos.dir(e.pts[e.next]);
		V2 to = stone - e.pos;
		float edge = 30.0f + (float)e.data->radius * 1.5f;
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
		double r = std::max(per_second, e.poison_t > 0 ? e.poison_r : 0.0);
		e.poison_t = std::max(e.poison_t, time);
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
	void enemy_tick(Enemy &e) {
		if (!e.alive) return;
		e.shove_rest = std::max(e.shove_rest - dt, 0.0);
		if (e.next < (int)e.pts.size() && e.shove <= 0) {
			float wanted = (e.pts[e.next] - e.pos).angle();
			if (std::fabs(angle_difference(e.angle, wanted)) > 0.01f) e.angle = lerp_angle(e.angle, wanted, std::min(dt * 10.0f, 1.0f));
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
			walk_back(e, (float)back);
			return;
		}
		if (e.data->jump_tiles > 0 && jumps(e)) return;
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
	double mult_now() const { return hp_multiplier(wave) * map.hp * d.config.enemy_mult; }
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
	float reach_to(const Unit &u, const Enemy &e) const {
		float reach = (float)(attack_range(u) * TILE);
		if (u.data->projectile_speed > 0) return reach + (float)e.data->radius;
		return reach + body_toward(e, u.pos) / 2.0f;
	}
	bool in_reach(const Unit &u, const Enemy &e) const {
		return e.alive && !e.covered && can_hit(u, e) && u.pos.dist(e.pos) <= reach_to(u, e);
	}
	void around(V2 c, double tiles, vector<Enemy *> &out) const {
		out.clear();
		float r = (float)(tiles * TILE), r2 = r * r * 1.0001f;
		for (Enemy *e : all)
			if (e->alive && !e->covered && c.dist2(e->pos) <= r2 && c.dist(e->pos) <= r) out.push_back(e);
	}
	Enemy *find_target(const Unit &u) const {
		Enemy *best = nullptr;
		bool shooter = u.data->projectile_speed > 0, best_flies = false;
		float range = (float)(attack_range(u) * TILE);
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
	int volley_size(const UnitType &t) {
		double roll = rng.f();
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
		int count = volley_size(t);
		if (skill == "twin") {
			count = 2;
			if (near.size() > 1) erase(near, target);
		}
		if (skill == "boulder") hit *= 1.5;
		for (int i = 0; i < count; i++) {
			Shot *p = make<Shot>();
			Enemy *aim = i == 0 || near.empty() ? target : near[rng.i(near.size())];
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
			if (i != 0) { float jx = rng.range(-18, 18), jy = rng.range(-18, 18); jit = V2(jx, jy); }
			p->pos = u.pos + mouth + jit;
			if (t.shot == "rocket") {
				p->delay = i * 0.07;
				float sx = rng.range(-16, 16), sy = rng.range(-16, 16);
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
		if (u.data->skill_chance > 0) return rng.f() < u.data->skill_chance;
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
		bool special = rng.f() < t.special_chance;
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
			if (std::fabs(angle_difference(u.angle, wanted)) > 0.01f) u.angle = lerp_angle(u.angle, wanted, std::min(dt * 12.0f, 1.0f));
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
			float r = (float)(p.splash * TILE);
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
		p.pos = p.pos + p.dir * (float)p.speed * dt;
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
			if (p.rock) erase(stones, &p);
			return;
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
		return extra < d.config.extra_waves || !busy();
	}
	double hp_multiplier(int n) const {
		double late = std::max(n - d.config.late_wave, 0.0);
		double each = map.growth >= 0 ? map.growth : d.config.hp_growth_per_wave;
		double more = map.late_growth >= 0 ? map.late_growth : d.config.hp_late_growth;
		return 1.0 + each * (n - 1) + more * late * late;
	}
	void start_next_wave() {
		if (!can_send()) return;
		extra = busy() ? extra + 1 : 0;
		if (wave > 0) {
			double saved = countdown >= 0 ? countdown : d.config.wave_pause;
			if (saved > 0) food += (int)std::llround(saved * d.config.food_per_second);
		}
		wave++;
		countdown = -1;
		vector<int> queue;
		for (int id : d.enemy_order) {
			const EnemyType &e = d.enemies[id];
			int first = map.only ? 0 : e.first_wave;
			for (auto &w : map.waves)
				if (w.first == e.name) first = w.second;
			if (first == 0 || wave < first || (wave - first) % std::max(e.every, 1) != 0) continue;
			int count = e.base_count + (int)(e.count_per_wave * (wave - first));
			if (e.appear < 1.0 && rng.f() > e.appear) continue;
			for (int i = 0; i < count; i++) {
				queue.push_back(e.rare >= 0 && wave > first && rng.f() < e.rare_chance ? e.rare : id);
				for (int j = 0; j < e.escort_count; j++) queue.push_back(e.escort);
			}
		}
		for (auto &v : visits)
			if (v.first == wave) queue.insert(queue.begin() + rng.i(queue.size() + 1), d.enemy(v.second));
		for (auto &g : map.rare)
			if (wave >= g.from && rng.f() < g.chance) queue.insert(queue.begin() + rng.i(queue.size() + 1), d.enemy(g.name));
		// vyřazení vlků a divočáků v pozdních vlnách
		vector<int> keep;
		int lost = 0, kept = 0;
		for (int id : queue) {
			auto it = d.config.retire.find(d.enemies[id].name);
			if (it != d.config.retire.end() && it->second > 0 && wave >= it->second) lost += d.enemies[id].reward;
			else { keep.push_back(id); kept += d.enemies[id].reward; }
		}
		double bonus = 1.0;
		if (!keep.empty() && kept != 0) { queue = keep; bonus = 1.0 + (double)lost / kept; }
		if (!map.boss.empty() && wave == map.goal) queue.push_back(d.enemy(map.boss));
		if (!queue.empty()) {
			Stream s;
			s.queue.assign(queue.begin(), queue.end());
			s.wave = wave;
			s.pay = bonus;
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
			lane_share = choices[rng.i(choices.size())];
			lanes.clear();
		}
		if (lanes.empty()) {
			for (int i = 0; i < 10; i++) lanes.push_back(i < lane_share ? 0 : 1);
			rng.shuffle(lanes);
		}
		int lane = lanes.back();
		lanes.pop_back();
		return lane;
	}
	void spawn(int type, double mult_wave) {
		const EnemyType &t = d.enemies[type];
		const vector<V2> *way = route("main");
		if (route("second")) way = rng.f() < 0.5 ? route("second") : route("main");
		else if (route("cave") && wave >= 10 && !t.flying && rng.f() < 0.2) way = route("cave");
		else if (route("bridge") && (flooded || rng.f() < 0.3)) way = route("bridge");
		int lane = next_lane();
		float jitter = rng.range(-0.18f, 0.18f);
		Enemy *e = make<Enemy>();
		double m = t.scales ? mult_wave * map.hp * d.config.enemy_mult : 1.0;
		// Boss z tůňky jde prostředkem cesty a začíná kousek za krajem.
		bool ambush = t.boss && map.lair > 0;
		setup_enemy(*e, type, lane_points(ambush ? 0 : lane, *way, ambush ? 0.5f : jitter), m);
		if (ambush) {
			V2 way_on = e->pts[1] - e->pts[0];
			float far = (float)(map.lair * 64.0);
			e->pos = e->pts[0] + way_on * (far / way_on.len());
			e->travelled = far;
		}
		double exact = t.reward * pay + carry;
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
			due->timer = due->quick > 0 ? d.config.escort_gap : t.spawn_interval;
			gap = d.config.gap;
			int w = due->wave;
			double p = due->pay;
			if (due->queue.empty()) streams.erase(streams.begin() + (due - streams.data()));
			else if (d.enemies[due->queue.front()].boss) due->timer = 5.0; // BOSS_WAIT
			pay = p;
			spawn(type, hp_multiplier(w));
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
			float jitter = rng.range(-0.18f, 0.18f);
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
				case Actor::SHOT: if (!a->gone) shot_tick(*static_cast<Shot *>(a)); break;
				case Actor::PILE: if (!a->gone) pile_tick(*static_cast<Pile *>(a)); break;
				case Actor::CANISTER: if (!a->gone) canister_tick(*static_cast<Canister *>(a)); break;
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

static Result play(const Rules &R, const MapDef &m, const string &style, uint64_t seed, float dt, vector<Action> *log) {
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
static Result replay(const Rules &R, const MapDef &m, const vector<Action> &acts, uint64_t seed, float dt) {
	auto t0 = std::chrono::steady_clock::now();
	Game g(R, m, seed, dt);
	const Data &d = R.d;
	size_t at = 0;
	auto apply = [&](const Action &a) -> bool {
		int cell = a.y * COLS + a.x;
		if (a.what == "unit") {
			int type = d.unit_id.at(a.a);
			if (g.food < R.build[type]) return false;
			g.build_unit(type, cell);
			return true;
		}
		if (a.what == "trap") {
			int type = d.trap_id.at(a.a);
			if (g.food < d.traps[type].cost) return false;
			g.build_trap(type, cell);
			return true;
		}
		if (a.what == "up") {
			Unit *u = g.unit_at[cell];
			if (!u || !Game::can_upgrade(*u)) return true;
			if (!g.spend(g.upgrade_price(*u))) return false;
			g.upgrade(*u);
			return true;
		}
		if (a.what == "ev") {
			Unit *u = g.unit_at[cell];
			if (!u || u->data->evolves_to < 0) return true;
			if (g.wave < u->data->evolve_wave) return false;
			if (!g.spend(u->data->evolve_cost)) return false;
			g.evolve(*u);
			return true;
		}
		if (a.what == "uptrap") {
			Trap *t = g.trap_at[cell];
			if (!t || !Game::can_upgrade(*t)) return true;
			return g.upgrade_trap(*t);
		}
		if (a.what == "line") {
			int base = d.unit_id.at(a.a);
			for (const Game::Line &l : g.lines())
				if (l.unit && l.base == base && l.open) return g.evolve_line(true, base);
			return false;
		}
		return true;
	};
	while (at < acts.size() && acts[at].wave == 0) {
		if (!apply(acts[at])) break;
		at++;
	}
	g.start_next_wave();
	vector<int> lives_at;
	int wave = 1;
	long frame = 0, limit = std::lround(3000.0 / dt);
	double step_ratio = dt / 0.05;
	while (!g.over && !g.won && g.wave <= m.goal && frame < limit) {
		frame++;
		while (at < acts.size() && acts[at].frame <= (long)(frame * step_ratio) && apply(acts[at])) at++;
		g.step();
		if (g.wave != wave) {
			lives_at.push_back((int)g.lives);
			wave = g.wave;
		}
	}
	Result res = finish(g, lives_at, t0);
	res.left = (int)(acts.size() - at);
	return res;
}

// ---------- sonda: jedno rozestavění, osud každého zvířete ----------
static void probe(const Rules &R, const MapDef &m, const string &layout, int runs, int waves, float dt) {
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
		printf("sim run|replay|check --data data.tsv [--map udoli] [--tactics a,b|vse] [--games N] [--set k=v] [--mul k=v] [--dt 0.05] [--log soubor] [--threads N] [--seed N] [--tsv] [--rozmisteni dobre|nahodne|spatne]\n");
		return 2;
	}
	string cmd = argv[1], data_path = "data.tsv", map_id = "udoli", tactics = "vse", log_path, layout;
	int waves = 5, map_seed = 5;
	int games = 100, threads = std::max(1u, std::thread::hardware_concurrency());
	uint64_t seed = 1;
	float dt = 0.05f;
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
		else if (a == "--detail") detail = true;
		else if (a == "--set") sets.push_back(pair());
		else if (a == "--mul") { auto p = pair(); muls.push_back({p.first, atof(p.second.c_str())}); }
		else { fprintf(stderr, "Neznámá volba %s\n", a.c_str()); return 2; }
	}
	Data d;
	load(d, data_path, sets, muls);
	Rules R(d);
	if (cmd == "check") return check(d, R);
	if (cmd == "probe") {
		for (auto &m : d.maps)
			if (m.id == map_id && m.seed == map_seed) probe(R, m, layout, games, waves, dt);
		return 0;
	}
	auto t0 = std::chrono::steady_clock::now();
	if (cmd == "replay") {
		// Soubor od záznamníku: řádky map/route/cells jedné mapy, pak "act" a "end" za každou hru skutečné hry.
		struct Recorded { MapDef map; vector<Action> acts; string style; int wave = 0; bool won = false; vector<int> lives; };
		std::ifstream in(log_path);
		if (!in) { fprintf(stderr, "Nejde otevřít %s\n", log_path.c_str()); return 2; }
		vector<Recorded> list;
		string line;
		while (std::getline(in, line)) {
			auto f = split(line, '\t');
			if (f[0] == "game") {
				list.emplace_back();
				list.back().style = f[1];
				for (auto &m : d.maps)
					if (m.id == f[2]) { list.back().map = m; break; }
			} else if (list.empty()) continue;
			else if (f[0] == "route") {
				vector<V2> pts;
				for (auto &p : split(f[2], ' ')) { auto xy = split(p, ','); pts.push_back(V2(num(xy[0]), num(xy[1]))); }
				bool found = false;
				for (auto &r : list.back().map.routes)
					if (r.first == f[1]) { r.second = pts; found = true; }
				if (!found) list.back().map.routes.push_back({f[1], pts});
			} else if (f[0] == "cells") {
				MapDef &m = list.back().map;
				auto cl = cell_list(f.size() > 2 ? f[2] : "");
				if (f[1] == "free") m.free_cells = cl;
				else if (f[1] == "trap") m.trap_cells = cl;
				else if (f[1] == "path") m.path_cells = cl;
				else if (f[1] == "ford") m.ford = cl;
				else if (f[1] == "tar") m.tar = cl;
				else if (f[1] == "tunnel") m.tunnel = cl;
				else if (f[1] == "grave") m.grave = cl;
			} else if (f[0] == "act") {
				Action a{atol(f[1].c_str()), atoi(f[2].c_str()), f[3], f[4], "", atoi(f[5].c_str()), atoi(f[6].c_str())};
				list.back().acts.push_back(a);
			} else if (f[0] == "end") {
				list.back().wave = atoi(f[1].c_str());
				list.back().won = atoi(f[2].c_str()) != 0;
				if (f.size() > 3 && !f[3].empty())
					for (auto &v : split(f[3], ',')) list.back().lives.push_back(atoi(v.c_str()));
			}
		}
		printf("%-18s %18s %34s\n", "taktika", "skutečná hra", "simulátor (stejné tahy)");
		double err = 0, bias = 0;
		int win_real = 0;
		double win_sim = 0;
		for (size_t k = 0; k < list.size(); k++) {
			Recorded &rec = list[k];
			vector<Result> res(games);
			parallel(games, threads, [&](int i) { res[i] = replay(R, rec.map, rec.acts, seed + i * 7919 + k, dt); });
			Summary s;
			for (auto &r : res) s.add(r);
			double mean = 0;
			for (int w : s.waves) mean += w;
			mean /= std::max(1, s.games);
			printf("%-18s vlna %2d %-8s     vlna %5.1f (%2.0f–%2.0f), výhry %3.0f %%\n", rec.style.c_str(), rec.wave, rec.won ? "výhra" : "prohra", mean, s.q(0.1), s.q(0.9), 100.0 * s.wins / s.games);
			err += std::fabs(mean - rec.wave);
			bias += mean - rec.wave;
			win_real += rec.won;
			win_sim += (double)s.wins / s.games;
			if (detail) {
				// Životy po každé vlně: ve hře / průměr simulátoru; (kolik tahů zbylo neprovedených).
				printf("   životy");
				for (size_t w = 0; w < rec.lives.size(); w++) {
					auto it = s.lives_at.find(w);
					double sim = it == s.lives_at.end() ? 0 : it->second.first / it->second.second;
					printf(" %d/%.0f", rec.lives[w], sim);
				}
				double left = 0;
				for (auto &r : res) left += r.left;
				printf("  (neprovedeno %.1f z %zu)\n", left / res.size(), rec.acts.size());
			}
		}
		if (!list.empty())
			printf("\nHer: %zu. Průměrná odchylka dosažené vlny %.2f (posun %+.2f). Výhry: skutečná hra %d, simulátor %.1f.\n",
					list.size(), err / list.size(), bias / list.size(), win_real, win_sim);
		return 0;
	}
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
