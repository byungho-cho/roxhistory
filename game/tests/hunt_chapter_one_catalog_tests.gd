extends SceneTree

const CATALOG := preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + title)


func run() -> void:
	var expected := [["forest"], ["stag"], ["stag", "forest"],
		["stag", "forest", "forest"], ["juvenile"], ["juvenile", "forest"],
		["juvenile", "forest", "forest"], ["juvenile", "stag", "forest"],
		["juvenile", "stag", "stag"], ["adult"]]
	var meat := [10, 20, 30, 40, 30, 40, 50, 60, 70, 90]
	var best_meat := 0
	for i in range(10):
		var stage := CATALOG.encounter(i + 1)
		check(stage.prey == expected[i] and stage.prey.size() <= 3, "roster %s" % stage.key)
		check(stage.party == (["han"] if i < 2 else ["han", "uram"] if i == 2 else ["han", "uram", "saebom"]), "party %s" % stage.key)
		check(stage.base_meat == meat[i] and stage.seconds == (120 if i == 4 else 150 if i == 9 else 90), "reward/time %s" % stage.key)
		best_meat += int(stage.base_meat) * 2
	check(CATALOG.encounter(3).opening_party == ["han"] and CATALOG.encounter(3).story_join == ["uram"], "1-3 follows Han with Uram only")
	check(CATALOG.encounter(4).opening_party == ["han", "uram"] and CATALOG.encounter(4).story_join == ["saebom"], "1-4 follows Han and Uram with Saebom")
	check(best_meat == 880, "Figma base three-star total")
	var levels := [1,1,1,1,2,2,3,3,4,4]
	for i in range(levels.size()):
		var row := CATALOG.encounter(i+1)
		var level: int = levels[i]
		check(row.prey_level == level, "configured enemy level %s" % row.key)
		for kind: String in row.prey:
			var stats := CATALOG.prey_stats(i+1,kind)
			var baseline: Array = {"forest":[278,3,25], "stag":[334,4,33], "juvenile":[1650,4,32] if i == 4 else [417,5,42], "adult":[3800,8,40]}[kind]
			var growth := 1.0 if i in [4,9] else 1.0 + .10 * (level - 1)
			var hp := roundi(baseline[0]*growth)
			if kind == "stag" and i == 3: hp = 401
			if kind == "juvenile" and i in [6,7,8]: hp = 434 if i == 8 else 400
			var attack := 3 if kind == "stag" and i == 1 else 4 if kind == "stag" and i in [7,8] else roundi(baseline[1]*growth)
			check(stats == {"level": level, "hp": hp, "attack": attack, "skill": roundi(baseline[2]*growth), "power": roundi(baseline[0]*baseline[1]*growth)}, "linear independent stats %s %s" % [row.key,kind])
	check(CATALOG.prey_stats(5, CATALOG.JUVENILE).hp == 1650 and CATALOG.prey_stats(10, CATALOG.ADULT).hp == 3800, "boss HP matches the two stage targets")
	check(CATALOG.prey_stats(10, "adult", 170, 11, 23, 1870) == {"level":4,"hp":221,"attack":14,"skill":30,"power":2431}, "final boss uses its custom baseline at Lv.4")
	check(CATALOG.encounter(0).is_empty() and CATALOG.encounter(CATALOG.ALL_KEYS.size()+1).is_empty(), "invalid numbers aren't stages")
	check(CATALOG.prey_stats_at_level(20)=={"level":20,"hp":290,"attack":9,"skill":67,"power":870} and CATALOG.prey_stats_at_level(0).level==1 and CATALOG.prey_stats_at_level(99).level==20,"linear range reaches Lv.20 and does not leak beyond it")
	for id in ["uram","gahui","bau"]:
		var base: Array = {"uram":[102,3], "gahui":[77,3], "bau":[77,5]}[id]
		var stats := HeroGrowth.stats_at(id,1)
		check([stats.hp,stats.attack] == base,"level 1 stats "+id)
		check(HeroGrowth.stats_at(id,2).hp == roundi(base[0]*1.3),"preserve growth "+id)
	check(HeroGrowth.cap({}) == 5 and HeroGrowth.cap({"hunt_entered_chapter":5},"han") == 20 and HeroGrowth.MAX_LEVEL == 30, "preserve chapter cap")
	var han_skill := {1:93, 5:266, 10:811}
	for level: int in han_skill:
		check(HeroGrowth.stats_at("han", level).skill == han_skill[level], "Han 2SP at Lv.%d" % level)
	check(CATALOG.victory_stars(20.0,60.0)==3 and CATALOG.victory_stars(20.001,60.0)==2, "three-star threshold is inclusive")
	check(CATALOG.victory_stars(25.0,50.0)==2 and CATALOG.victory_stars(25.001,50.0)==1, "two-star threshold is inclusive")
	check(CATALOG.victory_stars(89.999,90.0)==1 and CATALOG.victory_stars(90.0,90.0)==0, "timeout has no victory stars")
	check(CATALOG.encounter(1).lesson == "han_manual_2sp" and CATALOG.encounter(1).first_clear_stars == 3, "shipped 1-1 override")
	var demo := CATALOG.encounter(6)
	check(demo.lesson.is_empty() and CATALOG.encounter(5).lesson == "uram_parry_only", "last lesson is 1-5")
	demo.prey.clear()
	check(CATALOG.encounter(6).prey.size() == 2, "caller cannot mutate catalog")
	var fresh := CATALOG.completion_view(0)
	check(CATALOG.next_number(fresh) == 1 and CATALOG.is_unlocked(1, fresh) and not CATALOG.is_unlocked(2, fresh), "fresh")
	var old_four := CATALOG.completion_view(4)
	check(CATALOG.next_number(old_four) == 5 and CATALOG.is_unlocked(5, old_four) and not CATALOG.is_unlocked(10, old_four), "old 1–4 only")
	var old_boss_open := CATALOG.completion_view(5)
	check(not old_boss_open.has("ch1-10") and CATALOG.is_unlocked(6, old_boss_open), "old midboss clear does not fake boss clear")
	var old_ch2 := CATALOG.completion_view(12)
	check(old_ch2.size() == 6 and old_ch2.get("ch1-10") and not old_ch2.has("ch1-06") and CATALOG.next_number(old_ch2) == 6, "chapter 2 never fakes 6–9 clears")
	check(CATALOG.is_unlocked(10, old_ch2) and CATALOG.is_unlocked(6, old_ch2) and not CATALOG.is_unlocked(7, old_ch2), "boss replay preserved while later new stages gate")
	check(CATALOG.legacy_display_number(5) == 10 and CATALOG.legacy_display_number(6) == 0, "legacy IDs never relabel chapter 2")
	var merged := CATALOG.completion_view(12, {"ch1-06": true, "ch1-07": true, "garbage": true, "ch1-09": false})
	check(CATALOG.next_number(merged) == 8 and CATALOG.is_unlocked(8, merged) and not merged.has("garbage"), "new flags merge independent of legacy")
	var finished := CATALOG.completion_view(12, {"ch1-06": true, "ch1-07": true, "ch1-08": true, "ch1-09": true})
	check(CATALOG.next_number(finished) == 0, "all ten clears recognized")
	print("CATALOG ", checks, " checks, ", failures, " failures")
	quit(failures)
