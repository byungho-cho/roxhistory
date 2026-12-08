extends "res://scripts/hunt_duel_local_squad.gd"
## D0090 disposable 1-5 fixture. No production factory instantiates this subclass.
const ANGER := preload("res://assets/ui/d0090/anger_ground.png")
const ANGER_HEAD := preload("res://assets/ui/d0090/anger_head.svg")
const TARGET := preload("res://assets/ui/d0090/target_ground.svg")
const TARGET_HEAD := preload("res://assets/ui/d0090/target_head.png")
const VEIL := preload("res://assets/ui/d0090/target_veil.svg")
var markers := Node2D.new()
var lab_counter_count := 0
var counter_records: Array[Dictionary] = []
var percentage_counter := false

func install_lab_rules() -> void:
	for unit in units:
		unit.max_hp = int(unit.max_hp)*10
		unit.hp = unit.max_hp
	markers.z_index = 602
	add_child(markers)
	markers.draw.connect(_paint_lab_marks)
	story_entry_done = true
	story_first_charge_resolved = true
	han_entry_draw_at = INF
	var column_height:=HUD.RIGHT_ROW_HEIGHT+maxi(0,huds.size()-1)*HUD.RIGHT_ROW_PITCH
	var column_top:=(540.-column_height)*.5
	for i in huds.size():huds[i].place_right_combat_hud(Vector2(920,column_top+i*HUD.RIGHT_ROW_PITCH))
	_draw_pose(0.0)

func _begin_uram_spirit_parry(fallback: int) -> void:
	if _squad_guard_candidate() < 0 and _pending_uram_skill()<0:
		_begin_uram_slam(fallback)
		return
	super._begin_uram_spirit_parry(fallback)

func _advance_uram_spirit_parry() -> void:
	percentage_counter = uram_res072 != null and uram_res072.parry.has("hit_at")
	super._advance_uram_spirit_parry()
	percentage_counter = false

func _apply_uram_story_counter(primary: int) -> void:
	if not percentage_counter:
		super._apply_uram_story_counter(primary)
		return
	lab_counter_count += 1
	for index in range(3,units.size()):
		var enemy: Dictionary = units[index]
		if enemy.hp <= 0: continue
		var before := int(enemy.hp)
		# REVIEW PROPOSAL only: existing integer floor convention, no minimum.
		# D0090 explicitly leaves percentage rounding/minimum damage undecided.
		var amount := floori(before*.10)
		_damage(1,index,amount,"d0090_remaining_hp_counter")
		counter_records.append({"target":index,"before":before,"damage":amount,"after":enemy.hp,"at":elapsed,"rounding":"review: floor, minimum 0"})
		if enemy.hp > 0:
			_play(enemy,"hit")
			enemy.next = maxf(float(enemy.next),elapsed+5.0)
			enemy.uram_splash_stun_until = elapsed+5.0
			squad_stuns[index] = elapsed

func _sample_chapter_charge(unit: Dictionary, view: HybridCharacter) -> void:
	super._sample_chapter_charge(unit,view)
	# The lab's ring begins its first visible contraction at the real input window.
	# Keep native spirit/trail/impact above the replacement ground cue.
	unit.charge_fx._ground.hide()
	markers.queue_redraw()

func _picture(texture: Texture2D, at: Vector2, extent: Vector2, alpha := 1.0) -> void:
	markers.draw_texture_rect(texture,Rect2(at-extent*.5,extent),false,Color(1,1,1,alpha))

func _paint_lab_marks() -> void:
	if ended: return
	for index in range(3,units.size()):
		var enemy: Dictionary = units[index]
		var victim := int(enemy.victim)
		if enemy.hp <= 0 or enemy.move != "skill" or victim < 0 or victim >= 3 or enemy.contact < 0: continue
		if units[victim].hp <= 0: continue
		var remaining := float(enemy.contact)-float(enemy.age)
		if remaining <= 0: continue
		var transfer := smoothstep(1.0,1.7,float(enemy.age))
		var enemy_foot: Vector2 = enemy.ring.position
		var ally_foot: Vector2 = units[victim].feet
		var enemy_head := _squad_hp_anchor(enemy)+Vector2(0,28)
		var ally_head := _squad_hp_anchor(units[victim])+Vector2(0,28)
		_picture(ANGER,enemy_foot.lerp(enemy_head,transfer),Vector2(80,48).lerp(Vector2(25,25),transfer))
		_picture(TARGET,ally_foot.lerp(ally_head,transfer),Vector2(70,42).lerp(Vector2(24,24),transfer),1.0-transfer)
		_picture(TARGET_HEAD,ally_head,Vector2(24,24),transfer)
		_picture(VEIL,ally_foot-Vector2(0,36),Vector2(64,80),.6*(1.0-transfer))
		if transfer > 0.0: _picture(ANGER_HEAD,enemy_head,Vector2(25,25),transfer)
		var shrink := 1.0
		if remaining < URAM_GUARD_EARLIEST:
			shrink = lerpf(.68,.25,clampf((URAM_GUARD_EARLIEST-remaining)/(URAM_GUARD_EARLIEST-URAM_GUARD_LATEST),0,1))
		markers.draw_set_transform(enemy_foot,0,Vector2(1,.38))
		markers.draw_arc(Vector2.ZERO,48*shrink,0,TAU,64,Color("ef6747"),2.2,true)
		markers.draw_set_transform(Vector2.ZERO)
