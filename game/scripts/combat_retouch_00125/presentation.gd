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
	var basic_rate=1.0
	var source:WeakRef
	func _ground_heading(camera,vector):return source.get_ref()._ground_heading(camera,vector)
var context=Context.new()
var basic=preload("res://scripts/saebom83/fx44.gd").new()
var pose=preload("res://scripts/combat_retouch_00125/basic_pose.gd").new()
var general=preload("res://scripts/retouch170/gold40.gd").new()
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
	preload("res://scripts/combat_retouch_00125/ribbon.gd").prepare(8)
	preload("res://scripts/combat_retouch_00125/ribbon.gd").prepare(6)
	source=weakref(b);context.source=source
	context.campaign_saebom=b.campaign_saebom;context.paint=b.paint;context.ally_slots=b.ally_slots
	basic.battle=context;general.battle=context
	if context.campaign_saebom.uses_v3():
		var rig=context.campaign_saebom.v3_adapter.rig
		general.bind_pose(rig)
		floor_y=_foot_height(rig)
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
	context.elapsed=b.elapsed;context.missiles=b.missiles
	# Only the caster's local attack clock is adjusted for the visual pass.
	context.units=b.units.duplicate()
	context.units[2]=b.units[2].duplicate()
	var u=context.units[2]
	active=u.hp>0 and not u.get("story_dormant",false) and not b.ended
	if not active:
		general.started=-1.;basic.events.clear();was_skill=false
		ground.hide();ground.queue_redraw()
		# A pending cast is cancelled; a completed buff on surviving recipients
		# still follows their real expiry even when its caster subsequently dies.
		if b.ended:b.rally_veil.cancel_presentation()
		return
	ground.visible=b.effect_level<2
	var skill=u.move=="skill" and not u.get("bom_near_skill",false)
	if skill and (not was_skill or float(u.age)<general.last_age-.05):
		general.started=context.elapsed-float(u.age);general.home=u.feet
		general.prey=b.units[int(u.victim)].feet
		general.current_ground=u.feet
	var redraw_ground=skill or was_skill or not ground.visible
	was_skill=skill
	if skill:
		general.frame35=clampi(floori(u.age*30.+.00001),0,63)
		general.update()
		general.pose35()
		var ring=b.units[2].ring
		if ring is Line2D and b.ring_project.is_valid():
			ring.position=Vector2.ZERO;ring.points=b.ring_project.call(u.actor.preview,general.current_ground)
		else:ring.position=general.current_ground
		ring.visible=true
	basic.style=b.campaign_saebom.v3_adapter.style
	if u.move=="attack":u.age=float(u.age)/b._action_rate(u)
	basic.update()
	_update_landing(b,u)
	if redraw_ground:ground.queue_redraw()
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
			# 00133: body landing no longer owns the parry reward clock.
		if floor_y==INF:floor_y=foot
		if foot>floor_y+.09:airborne=true
		if airborne and landing_clock==-INF and foot<=floor_y+.025:
			landing_clock=now
		last_chain_age=float(u.age)
	elif airborne and landing_clock==-INF:
		if last_chain_age>=float(u.actor.duration)-.10:
			landing_clock=now
		else:landing_clock=-INF
		airborne=false
	elif u.move!="chain":airborne=false
func _foot_height(rig:Skeleton3D)->float:
	return minf(rig.to_global(rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin).y,rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightFoot")).origin).y)
