extends SceneTree

var failures: Array[String] = []
var checks := 0

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures.append(description)
		push_error(description)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var dir := "user://tests/state_%s" % Time.get_ticks_usec()
	var store := SaveStore.new(dir)
	var model := GameState.new(store)
	check(model.state.is_empty(),"Fresh installation has no continue state")
	check(not model.gather("wood_1"),"Collection before starting a game is rejected")
	check(model.start_new({"debug_unlimited_buildings":false}),"Create new saved game")
	check(model.state.wood==0 and model.state.stone==0 and model.chief_level()==0,"New game starts without stock or chief")
	var empty_inventory:=model.state.duplicate(true);empty_inventory.chief_level=1;model.prepare_resource_positions(empty_inventory);model.commit(empty_inventory)
	check(not model.build(),"Insufficient resources cannot build")
	check(not model.claim_reward(),"Cannot claim before construction")
	check(not model.gather("missing"),"Unknown resource IDs rejected")
	check(model.building_cost("hut")=={"wood":20,"stone":10},"Hut cost is twenty wood and ten stone")
	check(model.gather("wood_1"),"One wood gathering succeeds")
	check(not model.can_build(),"Wood alone cannot build")
	check(model.gather("stone_1"),"One stone gathering succeeds")
	check(model.state.wood == 10 and model.state.stone == 10 and not model.can_build(),"One strike gives ten, below cost")
	check(model.gather("wood_1") and model.can_build(),"Two wood strikes and one stone strike unlock construction")
	check(model.build(),"Minimal demo construction succeeds")
	check(model.state.wood == 0 and model.state.stone == 0,"Construction deducts the exact hut price")
	check(model.start_new({"debug_unlimited_buildings":false}),"Reset before resource exhaustion checks")
	empty_inventory=model.state.duplicate(true);empty_inventory.chief_level=1;model.prepare_resource_positions(empty_inventory);model.commit(empty_inventory)
	check(model.home_limit()==1,"HQ1 starts with one home slot")
	var tier_fixture:=model.state.duplicate(true);tier_fixture.chief_level=2
	check(model.commit(tier_fixture) and model.home_limit()==2,"HQ2 permits two home slots")
	tier_fixture=model.state.duplicate(true);tier_fixture.chief_level=3
	model.prepare_resource_positions(tier_fixture)
	check(model.commit(tier_fixture) and model.home_limit()==3,"HQ3 permits three home slots")
	var expected:={"wood":0,"stone":0}
	for n in model.nodes():
		expected[n.kind]+=int(n.charges)*int(DemoConfig.get_data().gather_yield)
		for i in int(n.charges):
			check(model.gather(n.id),"Collect charge %s %d" % [n.id,i])
		var before: int = model.state[n.kind]
		for i in 30:
			check(not model.gather(n.id),"Rapid repeated exhausted-node collection rejected")
		check(model.state[n.kind] == before,"No duplicate resource credit")
	check(model.can_build(),"All resources meet build cost")
	check(model.build(),"Construction succeeds")
	check(model.state.wood == expected.wood-20 and model.state.stone == expected.stone-10,"Construction deducts exact cost from excess inventory")
	check(model.build() and model.build(),"Two additional homes can be built")
	check(model.pending_construction_count("hut")==3 and model.finish_constructions(Time.get_unix_time_from_system()+60) and model.built_count()==3 and model.state.wood==expected.wood-60 and model.state.stone==expected.stone-30,"Three homes deduct exactly three material pairs")
	check(DemoConfig.MAX_RESIDENT_HOMES==3,"New construction has absolute cap of three")
	for i in 30:
		check(not model.build(),"Repeated construction rejected")
	check(not model.claim_reward(),"Retired seed reward is disabled")
	for i in 30:
		check(not model.claim_reward(),"Repeated reward rejected")
	check(model.state.tokens == 0,"No retired tokens issued")
	check(model.save_position(Vector2(1024,1110)),"Position checkpoint saves")
	var restored := GameState.new(SaveStore.new(dir))
	# JSON reload changes numeric/key Variant types; compare every saved value.
	var expected_restored:Dictionary=JSON.parse_string(JSON.stringify(model.state))
	var restored_matches:=restored.state.size()==expected_restored.size()
	for key in expected_restored:
		restored_matches=restored_matches and restored.state.has(key) and restored.state[key]==expected_restored[key]
	check(restored_matches,"All state restored by new instance")
	var file := FileAccess.open(dir.path_join("save.json"),FileAccess.WRITE)
	file.store_string("broken write")
	file.close()
	var recovered_store := SaveStore.new(dir)
	var recovered := GameState.new(recovered_store)
	check(recovered_store.recovered and not recovered.state.is_empty(),"Corruption recovers valid backup")
	check(recovered.save_position(Vector2(1000,1050)),"Recovered save can safely checkpoint")
	check(not recovered_store._read(dir.path_join("save.backup.json")).is_empty(),"Valid backup not replaced by corrupt primary")
	for name in ["save.json","save.backup.json"]:
		file = FileAccess.open(dir.path_join(name),FileAccess.WRITE)
		file.store_string("unreadable")
		file.close()
	var locked := GameState.new(SaveStore.new(dir))
	check(locked.store.blocked,"Both corrupt files block implicit overwrite")
	check(not locked.commit(DemoConfig.fresh()),"Automatic overwrite blocked")
	check(FileAccess.get_file_as_string(dir.path_join("save.json")) == "unreadable","Corrupt original preserved")
	check(locked.start_new(),"Explicit confirmed new game can reset")
	check(not FileAccess.file_exists(dir.path_join("save.backup.json")),"New game archives previous campaign backup")
	file = FileAccess.open(dir.path_join("save.json"),FileAccess.WRITE)
	file.store_string("interrupted new save")
	file.close()
	var restarted := GameState.new(SaveStore.new(dir))
	check(restarted.state.is_empty() and restarted.store.blocked,"Corrupt new campaign cannot revive an older campaign")
	var invalid := DemoConfig.fresh()
	invalid.position = [NAN,0]
	check(not store.valid(invalid),"Non-finite position rejected")
	invalid = DemoConfig.fresh()
	invalid.wood = -1
	check(not store.valid(invalid),"Negative inventory rejected")
	invalid = DemoConfig.fresh()
	invalid.reward_claimed = true
	check(not store.valid(invalid),"Reward without construction rejected")
	var badstore := SaveStore.new(dir.path_join("unwritable"))
	var badmodel := GameState.new(badstore)
	check(badmodel.start_new(),"Failure test initial save")
	badstore.directory = dir.path_join("missing/not_created")
	var original := badmodel.state.duplicate(true)
	check(not badmodel.gather("wood_1"),"Write failure rejects collection")
	check(badmodel.state == original,"Write failure does not credit resources")
	# Only remove files from this test's unique fixture directory.
	for name in DirAccess.get_files_at(dir.path_join("unwritable")):
		DirAccess.remove_absolute(dir.path_join("unwritable").path_join(name))
	DirAccess.remove_absolute(dir.path_join("unwritable"))
	for name in DirAccess.get_files_at(dir):DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)
	var report := {"checks":checks,"failed":failures,"engine":Engine.get_version_info().string,"utc":Time.get_datetime_string_from_system(true)}
	DirAccess.make_dir_recursive_absolute("res://reports")
	file = FileAccess.open("res://reports/state-tests.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
