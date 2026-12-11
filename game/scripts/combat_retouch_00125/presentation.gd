extends RefCounted
## Approved drawing/pose clock adapter. Never edits the owning simulation clock,
## unit feet/HP/SP, global audio settings, effect level or save state.
class Context extends RefCounted:
	var elapsed=0.0
	var units=[]
	var missiles=[]
	var campaign_saebom
	var paint
	var ally_slots=3
	var basic_rate=1.25
	var source:WeakRef
	func _ground_heading(camera,vector):return source.get_ref()._ground_heading(camera,vector)
var context=Context.new()
var basic=preload("res://scripts/combat_retouch_00125/basic_fx.gd").new()
var pose=preload("res://scripts/combat_retouch_00125/basic_pose.gd").new()
var general=preload("res://scripts/combat_retouch_00125/general.gd").new()
var source:WeakRef
var active=false
var was_skill=false
var cast=-INF
var floor_y=INF
var airborne=false
var last_chain_age=0.0
var landing_clock=-INF
var ground:Node2D
func install(b):
	source=weakref(b);context.source=source
	b.rally_veil.approved_mode=true
	context.campaign_saebom=b.campaign_saebom;context.paint=b.paint;context.ally_slots=b.ally_slots
	basic.battle=context;general.battle=context
	if context.campaign_saebom.uses_v3():floor_y=_foot_height(context.campaign_saebom.v3_adapter.rig)
	ground=Node2D.new();ground.name="ApprovedSaebomGround";ground.z_index=-1;b.add_child(ground)
	ground.draw.connect(draw_ground.bind(ground))
func restore():
	pose.restore();general.restore()
func end_presentation():
	restore()
	active=false;was_skill=false;general.started=-1.;basic.events.clear()
	if is_instance_valid(ground):ground.hide();ground.queue_redraw()
	var b=source.get_ref()
	if b!=null:b.paint.queue_redraw()
func sync():
	var b=source.get_ref()
	if b==null or b.campaign_saebom==null:return
	context.elapsed=b.elapsed;context.missiles=b.missiles;context.units=[]
	for unit in b.units:context.units.append(unit.duplicate())
	var u=context.units[2]
	active=u.hp>0 and not u.get("story_dormant",false) and not b.ended
	if not active:
		general.started=-1.;basic.events.clear();was_skill=false
		ground.hide();ground.queue_redraw()
		# A pending cast is cancelled; a completed buff on surviving recipients
		# still follows their real expiry even when its caster subsequently dies.
		if b.ended or not is_finite(b.rally_veil.landed_at):b.rally_veil.cancel_presentation()
		return
	ground.visible=b.effect_level<2
	var skill=u.move=="skill" and not u.get("bom_near_skill",false)
	if skill and (not was_skill or float(u.age)<general.last_age-.05):
		general.started=context.elapsed-float(u.age);general.home=u.feet
		general.prey=b.units[int(u.victim)].feet
		general.charge_leg_pose.clear()
	was_skill=skill
	if skill:
		general.update()
		var ring=b.units[2].ring
		if ring is Line2D and b.ring_project.is_valid():
			ring.position=Vector2.ZERO;ring.points=b.ring_project.call(u.actor.preview,general.current_ground)
		else:ring.position=general.current_ground
		ring.visible=true
	elif u.move=="attack":pose.apply(context)
	basic.update()
	_update_landing(b,u)
	ground.queue_redraw()
func draw():
	if not active:return
	var b=source.get_ref()
	if b==null or b.ended or b.effect_level>=2:return
	if was_skill:general.motion()
	else:basic.motion()
func draw_ground(layer):
	var b=source.get_ref()
	if b==null or b.ended or b.effect_level>=2:return
	if active and was_skill:
		general.ground_effect(layer);general.contact_shadow(layer)
func _update_landing(b,u):
	var d=b.campaign_saebom
	if not d.uses_v3():return
	var rig=d.v3_adapter.rig
	var foot=_foot_height(rig)
	var now=float(b.elapsed)
	if u.move!="chain" and not airborne:floor_y=foot
	if u.move=="chain":
		if cast!=float(b.rally_silver_cast_at):
			cast=float(b.rally_silver_cast_at);airborne=false;landing_clock=-INF
			b.rally_veil.begin_cast()
		if floor_y==INF:floor_y=foot
		if foot>floor_y+.09:airborne=true
		if airborne and landing_clock==-INF and foot<=floor_y+.025:
			landing_clock=now;b.rally_veil.land(now)
		last_chain_age=float(u.age)
	elif airborne and landing_clock==-INF:
		if last_chain_age>=float(u.actor.duration)-.10:
			landing_clock=now;b.rally_veil.land(now)
		else:b.rally_veil.cancel_presentation()
		airborne=false
	elif u.move!="chain":airborne=false
func _foot_height(rig:Skeleton3D)->float:
	return minf(rig.to_global(rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin).y,rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightFoot")).origin).y)
