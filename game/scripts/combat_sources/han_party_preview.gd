extends Control
## The party picker uses the same approved live model as hunting.
const DISPLAY_HEIGHT:=407.0
const Frontline=preload("res://scripts/hunt_production_frontline_rig.gd")
const Viewer=preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const Grip=preload("res://scripts/han_hunt_motion/hip_blade_draw.gd")
var can_animate:Callable=func():return true
var actor:HybridCharacter
var viewer
var grip
var clock:=0.0
var swing_age:=INF
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	actor=Frontline.create("hangyeol");add_child(actor);actor.set_enabled(true)
	viewer=Viewer.new();viewer.duel_binding=true;viewer.tune_duel_attacks=true;actor.add_child(viewer)
	if not viewer.bind_duel(actor.pivot,null,actor.camera):push_error("Approved Han picker model unavailable");return
	grip=Grip.new(viewer,actor.camera)
	Grip.ordinary_idle(viewer,0.)
	var height:float=load("res://scripts/deer_hunt_screen.gd").projected_body_height(actor)
	actor.scale*=DISPLAY_HEIGHT/maxf(.001,height)
	actor.pivot.rotation.y=deg_to_rad(160.)
func place_at(feet:Vector2,factor:float)->void:
	position=feet;scale=Vector2.ONE*factor
func play_swing()->void:swing_age=0.
func stop()->void:
	set_process(false)
	if actor!=null:actor.set_enabled(false)
func _process(delta:float)->void:
	if grip==null:return
	if not can_animate.call():actor.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED;return
	clock+=delta
	if is_finite(swing_age):
		swing_age+=delta*1.2
		grip.show_single_cut(clampf(swing_age/1.3,0.,1.),clock)
		if swing_age>=1.3:swing_age=INF
	else:Grip.ordinary_idle(viewer,clock)
	actor.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
