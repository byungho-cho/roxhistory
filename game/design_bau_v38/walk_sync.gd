extends RefCounted
## Keep authored stride, animation phase and world movement on one clock.
const WALK_SECONDS:=1.8
const RAMP:=.18
const AUTHORED_SPEED:=1.4102*.93*.79
const STOP_SECONDS:=.45
var lab
var clip_length:=1.07526886463165
var start_poses:Dictionary={}
var stop_poses:Dictionary={}
var direction:=Vector3.ZERO
var start_position:=Vector3.ZERO
func configure(owner_lab):
	lab=owner_lab;direction=lab.actor.basis.z.normalized()
	lab._set_pose("Bau_Walk",0.)
	clip_length=lab.animator.get_animation(lab.animator.assigned_animation).length
	lab._set_pose("Bau_Idle",0.);start_poses=snapshot()
	lab._set_pose("Bau_Walk",fposmod(clock(WALK_SECONDS),clip_length));stop_poses=snapshot()
	start_position=-direction*AUTHORED_SPEED*clock(WALK_SECONDS)
func clock(t:float)->float:
	t=clampf(t,0.,WALK_SECONDS)
	if t<RAMP:return .5*t-.5*RAMP/PI*sin(PI*t/RAMP)
	if t>WALK_SECONDS-RAMP:
		var remaining:=WALK_SECONDS-t
		return WALK_SECONDS-RAMP-(.5*remaining-.5*RAMP/PI*sin(PI*remaining/RAMP))
	return t-RAMP*.5
func snapshot()->Dictionary:
	var poses:={}
	for bone in lab.rig.get_bone_count():poses[String(lab.rig.get_bone_name(bone))]=lab.rig.get_bone_pose(bone)
	return poses
func blend_from(poses:Dictionary,weight:float):
	for bone in lab.rig.get_bone_count():
		var key:String=lab.rig.get_bone_name(bone)
		if poses.has(key):lab.rig.set_bone_pose(bone,poses[key].interpolate_with(lab.rig.get_bone_pose(bone),weight))
	lab.rig.force_update_all_bone_transforms()
func walk(t:float):
	var phase:=clock(t)
	lab.rig.reset_bone_poses()
	lab._set_pose("Bau_Walk",fposmod(phase,clip_length))
	blend_from(start_poses,smoothstep(0.,RAMP,t))
	lab.actor.position=start_position+direction*(AUTHORED_SPEED*phase)
func stop(t:float):
	lab._set_pose("Bau_Idle",maxf(0.,t))
	blend_from(stop_poses,smoothstep(0.,STOP_SECONDS,t))
	lab.actor.position=Vector3.ZERO
