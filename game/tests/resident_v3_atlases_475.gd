extends SceneTree
const Resident := preload("res://scripts/resident_sprite.gd")
const Training := preload("res://scripts/training_hunter.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var states := ["idle", "stretch", "listen", "speak", "cheer", "walk", "wood", "stone", "grain", "carry_wood", "carry_stone", "carry_grain"]
	for female in [false, true]:
		var actor := Resident.new()
		actor.variant = "female" if female else "sturdy_male"
		root.add_child(actor)
		var expected_scale := 2.18592 if female else 2.34784
		for state in states:
			var track: Vector3i = Resident.APPROVED_ROWS[state]
			var all_in_bounds := true
			var same_scale := true
			var grounded := true
			var seen := {}
			for sample in track.y:
				for direction in 4:
					actor.direction_index = direction
					actor._pose_approved(state, (sample + .5) / track.y)
					var region: Rect2 = actor.region_rect
					all_in_bounds = all_in_bounds and Rect2(Vector2.ZERO, actor.texture.get_size()).encloses(region)
					same_scale = same_scale and absf(actor.scale.x * 2. - expected_scale) < .00001
					var canvas_scale := 1.5 if state.begins_with("carry_") else 1.0
					var tile := (track.x + sample) * 4 + direction
					var origin := Resident.APPROVED_FLOOR * canvas_scale * 2. - actor.anchors[tile]
					grounded = grounded and (actor.position + origin * actor.scale).length() < .0001 and region.has_area()
					var rect := actor.frames[tile]
					all_in_bounds = all_in_bounds and region == Rect2(rect.x, rect.y, rect.z, rect.w)
					seen[str(region.position)] = true
			check(all_in_bounds, actor.variant + " " + state + " all sample/direction rectangles in bounds")
			check(same_scale and grounded, actor.variant + " " + state + " same body scale and feet anchored")
			check(seen.size() == track.y * 4, actor.variant + " " + state + " unique frames for every sample/direction")
		actor._pose_approved("walk", 1.0)
		check(actor.texture.resource_path.ends_with("-walk96-hq.res") and actor.frames[383].x == actor.region_rect.position.x and actor.frames[383].y == actor.region_rect.position.y, "walk endpoint clamps to final dedicated frame")
		var cargo_origins := []
		for kind in ["wood", "stone", "grain"]:
			actor._pose_approved("carry_" + kind, 0.0)
			cargo_origins.append(actor.region_rect.position)
		check(cargo_origins[0]!=cargo_origins[1] and cargo_origins[0]!=cargo_origins[2] and cargo_origins[1]!=cargo_origins[2], "three non-overlapping 64-sample cargo clips")
		var duplicate := Resident.new()
		duplicate.variant = actor.variant
		root.add_child(duplicate)
		for state in states:
			actor._pose_approved(state, .42)
			duplicate._pose_approved(state, .42)
			check(actor.texture == duplicate.texture, "shared texture instances " + actor.variant + " " + state)
		actor.approved_walk_cycle = 0.0
		var distance := (211.0 if female else 218.0) * 1.5 * 1.1
		actor.advance_walk(distance * .25)
		check(is_equal_approx(actor.approved_walk_cycle, .25), "distance-based gait includes approved 1.1 size adjustment")
		actor.advance_walk(distance * .75)
		check(is_zero_approx(actor.approved_walk_cycle), "distance-based gait wraps exactly once")
		actor.free()
		duplicate.free()
	check(is_equal_approx(Resident.gesture_duration("walk"), 3.2), "walk duration unchanged")
	check(is_equal_approx(Resident.gesture_duration("wood"), 73.0 / 30.0) and Resident.CONTACTS.wood == [35.0 / 30.0, 65.0 / 30.0], "wood duration and contact frames unchanged")
	check(Resident.gesture_duration("stone") == 1.0 and Resident.CONTACTS.stone == [25.0 / 30.0], "stone duration and contact frame unchanged")
	check(Resident.GRAIN_HARVEST_SECONDS == 1.2, "grain harvest duration unchanged")
	var trainee := Training.new(1)
	root.add_child(trainee)
	check(is_equal_approx(trainee.visual.scale.x * 2., 2.1344), "separate training actor scale unchanged")
	check(trainee.visual.texture.resource_path.ends_with("training-hq.res"), "paired V3 training sheet")
	trainee.free()
	print("RESIDENT475 RESULT ", checks, " checks ", failures, " failures")
	quit(int(failures > 0))
