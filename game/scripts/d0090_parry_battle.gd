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
const LAB_KNOCKDOWN_SECONDS := 1.0
var input_records: Array[Dictionary] = []

func install_lab_rules() -> void:
	if uram_res072!=null:uram_res072.lab_contact_counter_v1=true
	if is_instance_valid(uram_combat_effects):uram_combat_effects.lab_suppress_guard_ground_sound=true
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
	var committed := _squad_guard_candidate()
	var source := _pending_uram_skill()
	input_records.append({"at":elapsed,"source":source,"remaining":float(units[source].contact)-float(units[source].age) if source>=ally_slots else INF,"parry":committed>=ally_slots})
	if committed < ally_slots:
		# An early/late press is the ordinary paid slam, never a pending parry.
		_begin_uram_slam(fallback)
		return
	super._begin_uram_spirit_parry(fallback)
	uram_res072.parry.charge_started = units[committed].get("uram_threat_at",elapsed-float(units[committed].age))

func _squad_guard_candidate(lead:=0.0)->int:
	# Keep the existing strict .07 < remaining < .62 input window. The same
	# clock drives the shrinking ring; only this fixture's specified charge qualifies.
	var index := ally_slots
	if index>=units.size() or not _valid_drill_charge(index):return -1
	var enemy:Dictionary=units[index]
	var remaining:=float(enemy.contact)-float(enemy.age)
	return index if enemy.id in ["juvenile","adult"] and remaining>URAM_GUARD_LATEST and remaining<URAM_GUARD_EARLIEST+lead else -1

func _free_to_cast(index:int)->bool:
	return not (index==1 and _lab_knocked_down()) and super._free_to_cast(index)

func _lab_knocked_down()->bool:
	return units.size()>1 and elapsed<float(units[1].get("lab_knockdown_until",-INF))

func _damage(i:int,j:int,amount:int,key:String,stone_impact:=Vector2.INF)->void:
	if j!=1:
		super._damage(i,j,amount,key,stone_impact)
		return
	var uram:Dictionary=units[1]
	var charge:bool=i==ally_slots and units[i].id in ["juvenile","adult"] and units[i].move=="skill" and key=="skill" and int(units[i].victim)==1
	var cast:Dictionary=uram_res072.parry if uram_res072!=null else {}
	var same_charge:bool=charge and cast.has("charge_started") and is_equal_approx(float(cast.charge_started),float(units[i].get("uram_threat_at",-INF)))
	if uram.hp>0 and same_charge and uram.move=="chain" and not uram.get("guarded",false) and int(uram.get("guard_source",-1))==i:
		# Snapshot the accepted input, rather than reclassifying it after fixed-step
		# rounding at contact. One cast cancels exactly this one charge.
		uram.guarded=true
		if wildlife_audio!=null:wildlife_audio.cancel(i)
		if units[i].has("charge_fx"):units[i].charge_fx.clear()
		hits.append({"from":i,"target":j,"type":key,"result":"parried"})
		cast.hit_at=elapsed;cast.source=i;cast.contact_point=_uram_spirit_shield()
		cast.wave_origin=Vector2(uram.feet).lerp(units[i].feet,.60)
		_play(units[i],"idle");units[i].contact=-1.;units[i].next=maxf(float(units[i].next),elapsed+UramRes072.PARRY_SHOVE)
		uram.actor.duration=float(uram.age)+1.72
		story_contact_audio.emit("campaign_uram_parry",3)
		return
	var before:=int(uram.hp)
	var previous_source:=int(uram.get("guard_source",-1))
	# No generic attack or a different charge can inherit this lab commitment.
	uram.guard_source=-1
	super._damage(i,j,amount,key,stone_impact)
	uram.guard_source=previous_source
	if charge and int(uram.hp)<before and uram.hp>0:
		_play(uram,"hit")
		uram.lab_knockdown_at=elapsed;uram.lab_knockdown_until=elapsed+LAB_KNOCKDOWN_SECONDS
		uram.actor.duration=LAB_KNOCKDOWN_SECONDS
		uram.next=maxf(float(uram.next),float(uram.lab_knockdown_until))
		uram.erase("uram_parry_ready_at");uram.erase("uram_parry_attempted")
		uram_res072.parry_hint.clear()

func _step(dt:float)->void:
	super._step(dt)
	if units.size()>1 and units[1].has("lab_knockdown_until") and not _lab_knocked_down():
		units[1].erase("lab_knockdown_at");units[1].erase("lab_knockdown_until")

func _sample_uram_spirit(unit:Dictionary,view:HybridCharacter,age:float)->bool:
	if unit.hp>0 and unit.has("lab_knockdown_at") and unit.move=="hit":
		var t:=clampf(elapsed-float(unit.lab_knockdown_at),0.,LAB_KNOCKDOWN_SECONDS)
		var clip:="15_Knockdown" if t<.55 else "16_Stand"
		var progress:=t/.55 if t<.55 else (t-.55)/.45
		view.combat_art.sample_authored(clip,progress*view.combat_art.authored_length(clip))
		return true
	return super._sample_uram_spirit(unit,view,age)

func _sync_skill_huds(dt:float)->void:
	super._sync_skill_huds(dt)
	if _lab_knocked_down():
		var unit:Dictionary=units[1]
		huds[1].sync(unit.sp,unit.hp,unit.max_hp,unit.hp>0,false,0.,false,{"incapacitated":true,"charge_rate":hud_charge_rate*hud_clock_scale})

func _advance_uram_spirit_parry() -> void:
	percentage_counter = uram_res072 != null and uram_res072.parry.has("hit_at")
	super._advance_uram_spirit_parry()
	percentage_counter = false

func _apply_uram_story_counter(primary: int) -> void:
	if percentage_counter:lab_counter_count += 1
	var percent:=10 if percentage_counter else 5
	var stun:=5.0 if percentage_counter else 3.0
	for index in range(ally_slots,units.size()):
		var enemy: Dictionary = units[index]
		if enemy.hp <= 0: continue
		var before := int(enemy.hp)
		# Retain this fixture's existing floor/minimum-zero integer convention.
		var amount := floori(before*percent/100.0)
		_damage(1,index,amount,"d0090_remaining_hp_counter" if percentage_counter else "d0109_remaining_hp_slam")
		counter_records.append({"target":index,"before":before,"damage":amount,"after":enemy.hp,"at":elapsed,"percent":percent,"stun":stun,"rounding":"floor, minimum 0"})
		if enemy.hp > 0:
			_play(enemy,"hit")
			enemy.next = maxf(float(enemy.next),elapsed+stun)
			enemy.uram_splash_stun_until = elapsed+stun
			squad_stuns[index] = elapsed

func _paint()->void:
	# The production painter has a fixed three-second star lifetime. Keep this
	# fixture's five-second stars in sync with the actual per-target deadline.
	var stuns:=squad_stuns
	squad_stuns={}
	super._paint()
	squad_stuns=stuns
	for index in stuns:
		var enemy:Dictionary=units[index]
		if enemy.hp<=0 or not enemy.has("uram_splash_stun_until"):continue
		var head:=aim.bone_point(enemy.actor,"head")
		if enemy.id in ["juvenile","adult"]:
			var view:HybridCharacter=enemy.actor.preview
			head=_project_actor_point(view,BoarChargeView.head_anchor(view.skeleton,view.camera,enemy.id=="adult",true))
		story_uram_stun_art.draw_stars(paint,story_ground_art.soft,head,elapsed-float(stuns[index]),float(enemy.uram_splash_stun_until)-float(stuns[index]))

func _sample_chapter_charge(unit: Dictionary, view: HybridCharacter) -> void:
	super._sample_chapter_charge(unit,view)
	# The lab's ring begins its first visible contraction at the real input window.
	# Keep native spirit/trail/impact above the replacement ground cue.
	unit.charge_fx._ground.hide()
	markers.queue_redraw()

func _picture(texture: Texture2D, at: Vector2, extent: Vector2, alpha := 1.0) -> void:
	markers.draw_texture_rect(texture,Rect2(at-extent*.5,extent),false,Color(1,1,1,alpha))

func _lab_ring_scale(remaining:float)->float:
	if remaining>=URAM_GUARD_EARLIEST:return 1.0
	return lerpf(.68,.25,clampf((URAM_GUARD_EARLIEST-remaining)/(URAM_GUARD_EARLIEST-URAM_GUARD_LATEST),0,1))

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
		var shrink := _lab_ring_scale(remaining)
		markers.draw_set_transform(enemy_foot,0,Vector2(1,.38))
		markers.draw_arc(Vector2.ZERO,48*shrink,0,TAU,64,Color("ef6747"),2.2,true)
		markers.draw_set_transform(Vector2.ZERO)
