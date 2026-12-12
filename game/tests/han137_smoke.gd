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
	assert((ring.scale*ring.texture.get_size()/1.9).is_equal_approx(bounds.size*1.3))
	assert(ring.material == Rings.team_material(true))
	assert(ring.material != Rings.team_material(false))
	ring.free()
	var model := Model.instantiate()
	var player = model.find_children("*","AnimationPlayer",true,false)[0]
	for name in ["HanBasicA","HanBasicB","HanGuard","HanSkill","HanUltimate"]:
		assert(player.has_animation(name))
	assert(model.find_children("Base_StoneBlade","MeshInstance3D",true,false).size()==1)
	model.free()
	print("Han137 PASS")
	quit()
