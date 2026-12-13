extends SceneTree

const Rings = preload("res://scripts/han137/rings.gd")
const Dust = preload("res://scripts/han137/dust.gd")
const Model = preload("res://scripts/han137/combat.scn")

class Squad extends "res://scripts/hunt_duel_local_squad.gd":
	var events := []
	func _damage(i:int,j:int,amount:int,key:String,_impact:=Vector2.INF)->void:
		events.append([i,j,amount,key])

func _initialize():
	var battle := Squad.new()
	var han := {"move":"chain","single_lock":4,"single_done":false,"victim":3,"rally":-1.}
	battle.units.assign([han,{},{},{"hp":100},{"hp":100},{"hp":100}])
	battle._resolve_story_han_cast(han)
	battle._resolve_story_han_cast(han)
	assert(battle.events == [[0,4,120,"chain"]])
	han.single_done = false
	battle.units[4].hp = 0
	battle._resolve_story_han_cast(han)
	assert(battle.events.size() == 1 and han.single_done)
	# This unit test does not run setup(), which normally parents these nodes.
	battle.rally_veil.free()
	battle.damage_numbers.free()
	battle.free()
	assert(absf(Dust.progress[30]-.68)<.015)
	assert(absf(Dust.progress[60]-.93)<.015)
	assert(is_equal_approx(Dust.progress[103],1.))
	var ring := Rings.create(true)
	var bounds := Rect2(-28,-10,56,20)
	Rings.place(ring,bounds)
	assert(ring.position == bounds.get_center())
	assert((ring.scale*ring.texture.get_size()/1.9).is_equal_approx(bounds.size*1.3*1.2))
	assert(ring.material == Rings.team_material(true))
	assert(ring.material != Rings.team_material(false))
	ring.free()
	var model := Model.instantiate()
	var body: Mesh = model.find_child("Mesh_0",true,false).mesh
	var triangles := 0
	for surface in body.get_surface_count():
		triangles += body.surface_get_array_index_len(surface) / 3
	assert(triangles == 11992)
	var player = model.find_children("*","AnimationPlayer",true,false)[0]
	for name in ["HanBasicA","HanBasicB","HanGuard","HanSkill","HanUltimate"]:
		assert(player.has_animation(name))
	assert(model.find_children("Base_StoneBlade","MeshInstance3D",true,false).size()==1)
	var rig = model.find_children("*","Skeleton3D",true,false)[0]
	assert(rig.get_bone_count()==30)
	for name in player.get_animation_list():
		var clip = player.get_animation(name)
		for i in clip.get_track_count():
			var path = clip.track_get_path(i)
			if path.get_subname_count()==1 and str(path.get_concatenated_names())==str(model.get_path_to(rig)):
				assert(rig.find_bone(path.get_subname(0))>=0, str(name, " missing bone ",path))
	model.free()
	print("Han137 PASS")
	quit()
