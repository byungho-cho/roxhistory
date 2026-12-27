class_name HuntChapterOneCatalog
extends RefCounted
## Basic Chapter 1 encounter contract, not a combat implementation.
## C30000 / node 3610:379. Stage 1 keeps the later shipped v0.2.306 input policy.
## Stable keys decouple slot order from the old six-encounter save counter.

const Expansion = preload("res://scripts/hunt_expansion.gd")
const CLEARS_KEY := "hunt_ch1_completed"
const BEST_STARS_KEY := "hunt_ch1_best_stars"
const FIRST_BATTLE_STARTED_KEY := "hunt_ch1_01_started"
const INTRO_SEEN_KEY := "hunt_ch1_intro_seen"
const INTRO_HAND_AXE_KEY := "hunt_ch1_intro_hand_axe"
const CODEX_READ_KEY := "relic_codex_read"
const INTRO_VIDEO_PATH := "res://assets/video/chapter-one/intro.ogv"
const RECRUITS_KEY := "hunt_ch1_recruited"
const ALLY_HAN := "han"
const ALLY_URAM := "uram"
const ALLY_SAEBOM := "saebom"
const FLOWER := "forest"
const STAG := "stag"
const JUVENILE := "juvenile"
const ADULT := "adult"
const SOLO := [ALLY_HAN]
const TEAM := [ALLY_HAN, ALLY_URAM, ALLY_SAEBOM]
const STAGE_KEYS := ["ch1-01", "ch1-02", "ch1-03", "ch1-04", "ch1-05", "ch1-06", "ch1-07", "ch1-08", "ch1-09", "ch1-10"]
# Keep all existing runtime stage ids. New 1-6..1-9 occupy the unused ids
# after both old chapters, not the old Chapter 2's ids 6..11.
const ROUTE_IDS := [0, 1, 2, 3, 4, 12, 13, 14, 15, 5]
const ALL_KEYS = ["ch1-01","ch1-02","ch1-03","ch1-04","ch1-05","ch1-06","ch1-07","ch1-08","ch1-09","ch1-10","ch2-01","ch2-02","ch2-03","ch2-04","ch2-05","ch2-06","ch2-07","ch2-08","ch2-09","ch2-10","ch3-01","ch3-02","ch3-03","ch3-04","ch3-05","ch3-06","ch3-07","ch3-08","ch3-09","ch3-10","ch4-01","ch4-02","ch4-03","ch4-04","ch4-05","ch4-06","ch4-07","ch4-08","ch4-09","ch4-10","ch5-01","ch5-02","ch5-03","ch5-04","ch5-05","ch5-06","ch5-07","ch5-08","ch5-09","ch5-10","ch6-01","ch6-02","ch6-03","ch6-04","ch6-05","ch6-06","ch6-07","ch6-08","ch6-09","ch6-10"]
const LEGACY_KEYS := ["ch1-01", "ch1-02", "ch1-03", "ch1-04", "ch1-05", "ch1-10"]
# Chapter 1 prey progression in display order, independent of runtime route IDs.
const PREY_LEVELS := [1, 1, 1, 1, 2, 2, 3, 3, 4, 4]
const SQUAD_PREY_BASIC := 11
const FIRST_STAGE_SECONDS := 60
const PREY_BASE_STATS := {
	FLOWER: {"hp": 278, "attack": 3, "skill": 25},
	STAG: {"hp": 334, "attack": 4, "skill": 33},
	JUVENILE: {"hp": 417, "attack": 5, "skill": 42},
	"juvenile_midboss": {"hp": 1650, "attack": 4, "skill": 32},
	ADULT: {"hp": 3800, "attack": 8, "skill": 40},
}
const ROWS := [
	{"party": SOLO, "prey": [FLOWER], "enemy_skill": "none", "lesson": "han_manual_2sp", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 10, "first_clear_stars": 3},
	{"party": SOLO, "prey": [STAG], "enemy_skill": "none", "lesson": "han_ground_thrust", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 20},
	{"party": [ALLY_HAN, ALLY_URAM], "opening_party": SOLO, "prey": [STAG, FLOWER], "enemy_skill": "none", "lesson": "uram_taunt", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 30, "story_join": [ALLY_URAM]},
	{"party": TEAM, "opening_party": [ALLY_HAN, ALLY_URAM], "story_join": [ALLY_SAEBOM], "prey": [STAG, FLOWER, FLOWER], "enemy_skill": "none", "lesson": "saebom_dagger", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 40},
	{"party": TEAM, "opening_party": TEAM, "prey": [JUVENILE], "enemy_skill": "juvenile_charge", "lesson": "uram_parry_only", "rank": "midboss", "seconds": 80, "base_meat": 30},
	{"party": TEAM, "prey": [JUVENILE, FLOWER], "enemy_skill": "juvenile_charge", "lesson": "", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 40},
	{"party": TEAM, "prey": [JUVENILE, FLOWER, FLOWER], "enemy_skill": "juvenile_charge", "lesson": "", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 50},
	{"party": TEAM, "prey": [JUVENILE, STAG, FLOWER], "enemy_skill": "juvenile_charge", "lesson": "", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 60},
	{"party": TEAM, "prey": [JUVENILE, STAG, STAG], "enemy_skill": "juvenile_charge", "lesson": "", "rank": "normal", "seconds": FIRST_STAGE_SECONDS, "base_meat": 70},
	{"party": TEAM, "prey": [ADULT], "enemy_skill": "adult_successive_charge", "lesson": "", "rank": "finalboss", "seconds": 100, "base_meat": 90},
]


static func encounter(number: int) -> Dictionary:
	if number in range(11,ALL_KEYS.size()+1):return Expansion.encounter(number)
	if number < 1 or number > ROWS.size():
		return {}
	var row: Dictionary = ROWS[number - 1].duplicate(true)
	row.number = number
	row.key = ALL_KEYS[number - 1]
	row.prey_level = prey_level(number)
	return row


static func prey_level(number: int) -> int:
	if number in range(11,ALL_KEYS.size()+1):return Expansion.DATA[number-11][0]
	if number < 1 or number > PREY_LEVELS.size(): return 1
	return PREY_LEVELS[number - 1]


static func _prey_base_stats(number: int, species: String) -> Dictionary:
	var key := "juvenile_midboss" if species == JUVENILE and encounter(number).get("rank") == "midboss" else species
	return PREY_BASE_STATS.get(key, {})


const Early = preload("res://scripts/hunt_early_curve.gd")
static func prey_stats(number: int, species: String, base_hp: int = -1, base_attack: int = -1, base_skill: int = -1, base_power: int = -1) -> Dictionary:
	var stats:=_base_prey_stats(number,species,base_hp,base_attack,base_skill,base_power)
	if number>10 or base_hp>=0 or base_attack>=0 or base_skill>=0 or base_power>=0:return stats
	return Early.tune(number,stats)

# Preserve tutorial HP through both joins and reduce only 1-4 free replay downtime.
static func field_stats(number:int, species:String, replay:bool) -> Dictionary:
	var stats:=prey_stats(number,species)
	if number==4 and replay:
		stats.hp=roundi(stats.hp*.74)
		stats.power=Early.rating(stats)
	return stats

static func _base_prey_stats(number:int,species:String,base_hp:int,base_attack:int,base_skill:int,base_power:int)->Dictionary:
	if number in range(11,ALL_KEYS.size()+1):
		var row:=encounter(number)
		var idx:int=row.forest_species.find(species)
		return Expansion.stats(number,idx if idx>=0 else maxi(0,row.prey.find(species)))
	var base := _prey_base_stats(number, species)
	if base.is_empty(): return {}
	var hp := int(base.hp) if base_hp < 0 else base_hp
	var attack := int(base.attack) if base_attack < 0 else base_attack
	var skill := int(base.skill) if base_skill < 0 else base_skill
	# Shipped boss values are final. Explicit simulation overrides remain level-scaled.
	if base_hp < 0 and base_attack < 0 and base_skill < 0 and ((number == 5 and species == JUVENILE) or (number == 10 and species == ADULT)):
		return {"level": prey_level(number), "hp": hp, "attack": attack, "skill": skill, "power": hp * attack if base_power < 0 else base_power}
	# Power scales once, alongside the three combat stats.
	var stats := prey_stats_at_level(prey_level(number), hp, attack, skill, hp * attack if base_power < 0 else base_power)
	# Temporary HP cushion for the second charge in 1-4.
	if base_hp < 0 and number == 4 and species == STAG:
		stats.hp = roundi(stats.hp * 1.2)
	if base_hp < 0 and species == JUVENILE and number in [7, 8, 9]:
		stats.hp = roundi(stats.hp * 0.8)
	if base_attack < 0 and species == STAG and number == 2:
		stats.attack -= 1
	if base_attack < 0 and species == STAG and number in [8, 9]:
		stats.attack = 4
	return stats


static func shared_damage(total: int, count: int, rank: int) -> int:
	if total <= 0 or count <= 0 or rank < 0 or rank >= count:
		return 0
	return floori(float(total) / count) + int(rank < (total % count))


static func prey_stats_at_level(requested_level:int,base_hp:int=100,base_attack:int=3,base_skill:int=23,base_power:int=300)->Dictionary:
	var level := clampi(requested_level,1,20)
	var percent := 100 + (level - 1) * 10
	return {"level": level, "hp": scale_base_stat(base_hp, percent), "attack": scale_base_stat(base_attack, percent), "skill": scale_base_stat(base_skill, percent), "power": scale_base_stat(base_power, percent)}


static func scale_base_stat(base: int, percent: int) -> int:
	# Scale the Lv.1 value once, rounding half points up.
	return floori((base * percent + 50) / 100.0)


## S40420 / 3600:313: score by the fraction of the battle limit remaining.
static func star_threshold(limit:float,target:int)->float:
	if target not in [2,3]:return limit
	if limit==60.:return 25. if target==3 else 40.
	if limit==80.:return 35. if target==3 else 55.
	if limit==100.:return 45. if target==3 else 70.
	return limit/float(target)

static func victory_stars(elapsed: float, limit: float) -> int:
	if limit<=0. or elapsed>=limit-0.000001:return 0
	if elapsed<=star_threshold(limit,3)+0.000001:return 3
	if elapsed<=star_threshold(limit,2)+0.000001:return 2
	return 1


static func legacy_display_number(old_stage_id: int) -> int:
	if old_stage_id < 0 or old_stage_id >= LEGACY_KEYS.size():
		return 0
	return STAGE_KEYS.find(LEGACY_KEYS[old_stage_id]) + 1


static func completion_view(old_cleared_count: int, persisted: Dictionary = {}) -> Dictionary:
	# Pure view over both formats. Do not rewrite hunt_cleared, which also owns Ch. 2.
	var completed := {}
	for key: String in ALL_KEYS:
		if persisted.get(key, false) == true:
			completed[key] = true
	for i in range(clampi(old_cleared_count, 0, LEGACY_KEYS.size())):
		completed[LEGACY_KEYS[i]] = true
	return completed


static func is_unlocked(number: int, completed: Dictionary) -> bool:
	if number < 1 or number > ALL_KEYS.size():
		return false
	if number == 1 or completed.get(ALL_KEYS[number - 1], false) == true:
		return true
	return completed.get(ALL_KEYS[number - 2], false) == true


## A saved victory recruits each story ally. Growth can also use ownership retained by a hunt-only reset.
static func replay_opening_party(completed: Dictionary, retained: Variant = []) -> Array:
	var recruited: Array = retained.duplicate() if retained is Array else []
	for i in range(ROWS.size()):
		if completed.get(STAGE_KEYS[i],false) == true:
			recruited.append_array(ROWS[i].get("story_join",[]))
	if completed.get("ch2-10",false):recruited.append("gahui")
	if completed.get("ch3-10",false):recruited.append("bau")
	var party := SOLO.duplicate()
	for id in [ALLY_URAM, ALLY_SAEBOM, "gahui", "bau"]:
		if id in recruited: party.append(id)
	return party


## Only 1-1 through 1-5 use a fixed story party until the first victory.
static func playable_encounter(number: int, completed: Dictionary, verified_clears: Dictionary) -> Dictionary:
	var row:=encounter(number)
	if row.is_empty():return row
	row.first_visit=completed.get(row.key,false)!=true
	if preload("res://scripts/hunt_formation_policy.gd").free_selection(number,completed):
		# Replay deployment follows this run's recorded wins, even when a reset retains hero ownership.
		var unlocked := replay_opening_party(verified_clears).slice(0,3)
		row.party = unlocked
		row.opening_party = unlocked.duplicate()
		row.erase("story_join")
		row.free_formation=true
		if not row.first_visit: row.free_replay=true
	return row

static func next_number(completed: Dictionary) -> int:
	for number in range(1, STAGE_KEYS.size() + 1):
		if completed.get(ALL_KEYS[number - 1], false) != true:
			return number
	return 0

static func route_id(number: int) -> int:
	if number in range(11,ALL_KEYS.size()+1):return 100+number
	return ROUTE_IDS[number - 1] if number >= 1 and number <= ROUTE_IDS.size() else -1


static func story_number(route: int) -> int:
	if route in range(111,101+ALL_KEYS.size()):return route-100
	return ROUTE_IDS.find(route) + 1


static func after_first_win(number: int, completed: Dictionary) -> Dictionary:
	if not is_unlocked(number, completed):
		return {}
	var key: String = ALL_KEYS[number - 1]
	if completed.get(key, false) == true:
		return {}
	var next := completed.duplicate(true)
	next[key] = true
	return next


static func legacy_prefix(completed: Dictionary) -> int:
	var done := 0
	for key: String in LEGACY_KEYS:
		if completed.get(key, false) != true:
			break
		done += 1
	return done

## Display rank follows the actual encounter's boss variant, not its ability
## to charge: ordinary juvenile boars also permit parries.
static func prey_grade(number:int,species:String)->String:
	var row:=encounter(number)
	if row.get("rank")=="finalboss" and species==ADULT:return "boss"
	if row.get("rank")=="midboss" and species==JUVENILE:return "strong"
	return "normal"
