class_name HeroGrowth
extends RefCounted

const Story := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Duel := preload("res://scripts/deer_hunt_rules.gd")

const SAVE_KEY := "hero_growth"
const HEROES := [Story.ALLY_HAN, Story.ALLY_URAM, Story.ALLY_SAEBOM, "gahui", "bau"]
const HAN_CHAIN_DAMAGE := 120
const STATS := ["hp", "attack", "skill"]
const BASE_STATS := {
	"han": {"hp": 85, "attack": 5, "skill": 93},
	"uram": {"hp": 102, "attack": 3, "skill": 70},
	"saebom": {"hp": 77, "attack": 4, "skill": 79},
	"gahui": {"hp": 77, "attack": 3, "skill": 84},
	"bau": {"hp": 77, "attack": 5, "skill": 102},
}

# S40700 provisional rules for the 0.313.314 review.
const XP_PER_MEAT := 1
const MAX_LEVEL := 30
const FAST_FEED_FRACTION := 0.10
const XP_TO_NEXT := [10,20,35,55,75,95,120,150,185,210,230,250,270,290,310,330,350,370,390,500,600,700,800,900,1100,1300,1500,1700,1900]

const Manuals=preload("res://scripts/awakening87/manuals.gd")
const BREAK_COST=Manuals.COST
static func has_breakthrough(state:Dictionary,id:String)->bool:
	var flags=state.get("hero_breakthroughs",{})
	return Manuals.eligible(id) and flags is Dictionary and flags.get(id,0)==1

static func can_breakthrough(state:Dictionary,id:String)->bool:
	if not state.get("hero_breakthroughs",{}) is Dictionary or not state.get("dungeon_books",{}) is Dictionary:return false
	var stock=state.get("dungeon_books",{}).get(Manuals.key(id),0)
	if not BuildingRules.valid_number(stock,0,BuildingRules.MAX_RESOURCE,true):return false
	return Manuals.eligible(id) and not has_breakthrough(state,id) and GameState.gate_ready(state) and id in Story.replay_opening_party(state.get(Story.CLEARS_KEY,{}),state.get(Story.RECRUITS_KEY,[])) and read(state,id).level==20 and int(state.get("dungeon_books",{}).get(Manuals.key(id),0))>=BREAK_COST

static func preview_breakthrough(state:Dictionary,id:String)->Dictionary:
	var s=state.duplicate(true)
	var flags:Dictionary=s.get("hero_breakthroughs",{})
	flags[id]=1
	s.hero_breakthroughs=flags
	return equipped(s,id,20)

static func try_breakthrough(model,id:String)->bool:
	if model.busy or not can_breakthrough(model.state,id):return false
	var s:Dictionary=model.state.duplicate(true)
	s.dungeon_books[Manuals.key(id)]-=BREAK_COST
	var flags:Dictionary=s.get("hero_breakthroughs",{})
	flags[id]=1
	s.hero_breakthroughs=flags
	model.busy=true
	var ok:bool=model.commit(s)
	model.busy=false
	return ok

static func cap(state:Dictionary,id:String="")->int:
	if has_breakthrough(state,id):return 30
	return 5*clampi(int(state.get("hunt_entered_chapter",1)),1,4)

static func owns(state: Dictionary, id: String) -> bool:
	# A founder can be owned before a playable combat kit is available.
	if id=="dangun":
		var retained:Variant=state.get(Story.RECRUITS_KEY,[])
		return retained is Array and id in retained
	var raw: Variant = state.get(Story.CLEARS_KEY, {})
	var clears: Dictionary = raw if raw is Dictionary else {}
	var actual := Story.replay_opening_party(clears, state.get(Story.RECRUITS_KEY, []))
	var policy = preload("res://scripts/hunt_formation_policy.gd")
	return id in policy.roster(actual, clears, policy.review_enabled())

static func read(state: Dictionary, id: String) -> Dictionary:
	var heroes: Dictionary = state.get(SAVE_KEY, {})
	var saved: Dictionary = heroes.get(id, {})
	return {"level": int(saved.get("level", 1)), "xp": int(saved.get("xp", 0))}

static func valid_save(value: Variant) -> bool:
	if not value is Dictionary: return false
	for id in value:
		if (id not in HEROES and id != "dangun") or not value[id] is Dictionary: return false
		var hero: Dictionary = value[id]
		if not BuildingRules.valid_number(hero.get("level"), 1, BuildingRules.MAX_RESOURCE, true): return false
		if not BuildingRules.valid_number(hero.get("xp"), 0, BuildingRules.MAX_RESOURCE, true): return false
	return true

static func secondary_effect_multiplier(level: int) -> float:
	# Legacy combat and separate effects such as Saebom's wind retain their tuning.
	return (19 + clampi(level, 1, 20)) / 20.0

static func stats_at(id: String, level: int, passed:bool=false) -> Dictionary:
	var base: Dictionary = BASE_STATS.get(id, {})
	if base.is_empty(): return {}
	# Compute from Lv.1; only round the final value. Feeding still stops at MAX_LEVEL.
	var steps := clampi(level, 1, 20) - 1
	var factor := pow(1.30, mini(4, steps)) * pow(1.25, clampi(steps-4,0,5))
	for lv in range(11,steps+2):factor *= (133-lv)/100.0
	if passed and level>=20:factor*=Manuals.BONUS*pow(1.04,clampi(level-20,0,10))
	var stats := {}
	for key in STATS:
		stats[key] = roundi(base[key] * factor)
	if id == Story.ALLY_HAN: stats.chain = roundi(HAN_CHAIN_DAMAGE * factor)
	if id == Story.ALLY_URAM:
		stats.chain = stats.skill
		stats.damage_taken_bp = 7000 - 5 * steps
	return stats

static func equipped(state:Dictionary,id:String,level:int)->Dictionary:
	var stats:=stats_at(id,level,has_breakthrough(state,id))
	var n:=mini(clampi(level,0,8),int(state.get("gear_ranks",{}).get(id,0)))
	if stats.is_empty() or n<=0:return stats
	if id=="saebom":stats.wind_bonus=n
	if id=="uram":stats.taunt=roundi(float(stats.skill)*.5)+n
	stats.attack+=n
	stats.skill+=n
	if stats.has("chain"):stats.chain+=n
	return stats

static func needed_at(level: int) -> int:
	return XP_TO_NEXT[level - 1] if level > 0 and level < MAX_LEVEL else 0

static func can_feed(state: Dictionary, id: String) -> bool:
	return int(state.get("meat", 0)) > 0 and id in HEROES and owns(state, id) and int(read(state, id).level) < cap(state,id)

## Planned fast-repeat batch is based on the current level's full XP cost.
static func fast_feed_cap(level: int) -> int:
	return maxi(1, floori(float(needed_at(level)) * FAST_FEED_FRACTION / XP_PER_MEAT))

## Never cross a level boundary or spend more than the inventory in one tick.
static func feed_cost(state: Dictionary, id: String, requested: int) -> int:
	if requested < 1 or not can_feed(state, id): return 0
	var progress := read(state, id)
	var remaining := needed_at(progress.level) - int(progress.xp)
	var until_level := ceili(float(remaining) / XP_PER_MEAT)
	return mini(requested, mini(int(state.get("meat", 0)), maxi(0, until_level)))

static func after_feed(state: Dictionary, id: String, requested: int = 1) -> Dictionary:
	var amount := feed_cost(state, id, requested)
	if amount == 0: return {}
	var progress := read(state, id)
	progress.xp += XP_PER_MEAT * amount
	while progress.level < cap(state,id):
		var required := needed_at(progress.level)
		if progress.xp < required: break
		progress.xp -= required
		progress.level += 1
	if progress.level == cap(state,id): progress.xp = 0
	return progress

static func gahui_heal(max_hp:int, level:int) -> int:
	# Half percentage points preserve exact rounding at the boundary.
	return roundi(float(max_hp * (40 + clampi(level - 1, 0, 20))) / 200.0)
