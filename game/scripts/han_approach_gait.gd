extends RefCounted

const WALK := "walk_native"
const RUN := "run_native"
const RUN_PHASE_OFFSET := .9375 # Support-foot match measured on the two approved clips.
var phase := 0.0
var previous := Vector2.INF
var support := -1
var pinned := Vector2.ZERO
var run_weight := 0.0

static func blend(distance: float, walk_speed: float) -> float:
	return smoothstep(.70,.96,maxf(0.,distance)/walk_speed)

static func speed(distance: float, walk_speed: float) -> float:
	var brake := lerpf(.46,1.,smoothstep(0.,.22,distance/walk_speed))
	return walk_speed * brake * lerpf(1.,2.10,blend(distance,walk_speed))

func reset() -> void:
	phase=.04
	previous=Vector2.INF
	support=-1
	run_weight=0.

func sample(model, feet:Vector2, remaining:float, walk_speed:float, project:Callable) -> void:
	var sk:Skeleton3D=model.rig
	var projected:Vector2=project.call(Vector3.ZERO)
	var dx:Vector2=project.call(Vector3.RIGHT)-projected
	var dz:Vector2=project.call(Vector3.BACK)-projected
	var axes:=Transform2D(dx,dz,Vector2.ZERO)
	if absf(axes.determinant())<.00001:return
	var inverse:=axes.affine_inverse()
	run_weight=blend(remaining,walk_speed)
	var stride:float=lerpf(model.GAIT_TRAVEL[WALK].back().y,model.GAIT_TRAVEL[RUN].back().y,run_weight)*model.model_display_scale
	if previous.is_finite():
		phase=fposmod(phase+(inverse*(feet-previous)).length()/stride,1.)
	previous=feet
	model.sample_han_clip(WALK,phase*model.ap.get_animation(WALK).length)
	if run_weight>.0001:
		var walk_pose:Array[Transform3D]=[]
		if run_weight<.9999:
			for b in sk.get_bone_count():walk_pose.append(sk.get_bone_pose(b))
		model.sample_han_clip(RUN,fposmod(phase+RUN_PHASE_OFFSET,1.)*model.ap.get_animation(RUN).length,walk_pose,run_weight if not walk_pose.is_empty() else 1.)
	var toes:Array[Vector3]=[]
	for side in ["Left","Right"]:
		toes.append(model.bone_world(sk.find_bone(side+"ToeBase")).origin)
	var lower:=0 if toes[0].y<=toes[1].y else 1
	if support>=0 and toes[support].y<=toes[lower].y+.012*model.model_display_scale:lower=support
	var point:=toes[lower]
	var flat:Vector2=project.call(Vector3(point.x,0.,point.z))
	if run_weight>.8 and point.y>.12*model.model_display_scale:
		support=-1
		return
	if lower!=support:
		support=lower
		pinned=flat
		return
	var fix:=inverse*(pinned-flat)
	var name:String=["Left","Right"][lower]
	var boot:Transform3D=model.bone_world(sk.find_bone(name+"Foot"))
	boot.origin+=Vector3(fix.x,0.,fix.y).limit_length(.085*model.model_display_scale)
	model._plant_duel_boot(name,boot)
