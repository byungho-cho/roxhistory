extends Node2D
## Approved v25 trails/contact dust, driven only by live combat state.
var b
var earth: Node2D
var start:=0.0
var last_start:=-INF
var spawned:Dictionary={}
var sweeps:Array[Dictionary]=[]
var hand_paths:Array[Dictionary]=[]
var stamp_layer:ColorRect
var stamp_source:=-INF
var stamp_cued:=false
var lab_suppress_guard_ground_sound:=false
func _ready():
	z_index=600
	earth=load("res://scripts/uram_ultimate_earthbreak.gd").new()
	earth.z_index=-340
	add_child(earth)
	earth.b=b
	stamp_layer=ColorRect.new()
	stamp_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stamp_layer.size=Vector2(800,420)
	stamp_layer.z_index=-350
	var stamp_material:=ShaderMaterial.new()
	stamp_material.shader=load("res://scripts/uram_plant_impact.gdshader")
	stamp_layer.material=stamp_material
	stamp_layer.hide()
	add_child(stamp_layer)
func sync() -> void:
	if not is_instance_valid(b): return
	visible=b.effect_level<2 and b.units[1].hp>0
	earth.visible=b.effect_level==0
	earth.queue_redraw()
	stamp_layer.hide()
	var unit:Dictionary=b.units[1]
	var slam:bool=bool(unit.get("uram_ultimate_active",false))
	var guarding:bool=unit.has("uram_parry_ready_at") and (unit.move=="chain" or not bool(unit.get("uram_parry_attempted",false)))
	if slam or guarding:
		var source:float=unit.uram_slam_at if slam else unit.uram_parry_ready_at
		if source!=stamp_source:stamp_source=source;stamp_cued=false
		var hit_age:float=(b.elapsed-source)*(b._action_rate(unit) if slam else 1.0)-(1.62 if slam else 1.65)
		var plate=unit.actor.preview.combat_art.shield
		if hit_age>=0. and hit_age<1.28 and plate.has_meta("review_ground_point"):
			var point:Vector2=b._project_actor_point(unit.actor.preview,plate.get_meta("review_ground_point"))
			stamp_layer.scale=Vector2.ONE*(1.25 if slam else 1.)
			stamp_layer.position=point-Vector2(400,260)*stamp_layer.scale
			stamp_layer.visible=b.effect_level==0
			(stamp_layer.material as ShaderMaterial).set_shader_parameter("age",hit_age)
		if not stamp_cued and hit_age>=0.:
			stamp_cued=true
			if slam or not lab_suppress_guard_ground_sound:
				b.story_contact_audio.emit("campaign_uram_ground",2)
	if b.uram_basic_v6!=null:
		sweeps.clear();hand_paths.clear();queue_redraw();return
	var age:float=unit.age*1.15
	start=float(b.uram_res072.basic.get("at",b.elapsed-float(unit.age)))
	if start!=last_start:spawned.clear();last_start=start
	if unit.move=="attack":
		for i in 2:
			var release:float=[.30,.60][i]
			var side:String=["RightHand","LeftHand"][i]
			var view=unit.actor.preview
			var sk:Skeleton3D=view.combat_art.skeleton
			var point:Vector2=b._project_actor_point(view,sk.to_global(sk.get_bone_global_pose(sk.find_bone(side)).origin))
			if age>=release and not spawned.has(i):
				spawned[i]=true
				var target:int=unit.victim
				if target>=b.ally_slots and target<b.units.size():sweeps.append({"at":start+release/1.15/b._action_rate(unit),"origin":point,"target":b.units[target].feet-Vector2(0,27),"side":i,"tempo":b._action_rate(unit)})
			if age>=release-.14 and age<=release+.08:hand_paths.append({"at":b.elapsed,"i":i,"p":point})
	else:
		sweeps.clear();hand_paths.clear();spawned.clear()
	while not hand_paths.is_empty() and b.elapsed-float(hand_paths[0].at)>.16/1.15:hand_paths.pop_front()
	while not sweeps.is_empty() and b.elapsed-float(sweeps[0].at)>.30/1.15:sweeps.pop_front()
	queue_redraw()

func clear() -> void:
	sweeps.clear();hand_paths.clear();spawned.clear()
	stamp_source=-INF;stamp_cued=false;last_start=-INF
	if is_instance_valid(stamp_layer):stamp_layer.hide()
	if is_instance_valid(earth):earth.queue_redraw()
	queue_redraw()

func _draw():
	if not b:return
	if (b.units[1].move=="chain" and b.units[1].has("uram_parry_ready_at")) or bool(b.units[1].get("uram_ultimate_active",false)):
		var view=b.units[1].actor.preview
		var plate=view.combat_art.shield
		var is_slam:bool=bool(b.units[1].get("uram_ultimate_active",false))
		var t:float=(b.elapsed-float(b.units[1].uram_slam_at if is_slam else b.units[1].uram_parry_ready_at))*(b._action_rate(b.units[1]) if is_slam else 1.0)
		var impact:=1.62 if is_slam else 1.65
		var since_hit:float=t-impact if is_slam else b.elapsed-float(b.uram_res072.parry.get("hit_at",INF))
		var ground_hold:=smoothstep(impact-.03,impact+.01,t)
		if is_slam:ground_hold*=1.-smoothstep(2.22,2.91,t)
		elif is_finite(since_hit):ground_hold*=1.-smoothstep(1.12,1.68,since_hit)
		elif bool(b.units[1].get("uram_parry_attempted",false)) and b.units[1].move=="idle":ground_hold=0.
		if plate.has_meta("review_ground_point") and ground_hold>.001:
			var p:Vector2=b._project_actor_point(view,plate.get_meta("review_ground_point"))
			draw_set_transform(p+Vector2(0,1.5),0.,Vector2(1.,.30))
			for shell in range(5,0,-1):draw_circle(Vector2.ZERO,float(shell)*2.3,Color(.19,.10,.035,.075*ground_hold))
			draw_set_transform(Vector2.ZERO)
			_draw_plant_debris(p,t-impact)
	for i in 2:
		var points:=PackedVector2Array()
		var colors:=PackedColorArray()
		for mark in hand_paths:
			if int(mark.i)!=i:continue
			points.append(mark.p)
			colors.append(Color(1.,.55,.16,.65*clampf(1.-(b.elapsed-float(mark.at))*1.15/.16,0.,1.)))
		if points.size()>1:draw_polyline_colors(points,colors,5.5,true)
	for wave in sweeps:
		var age:float=(b.elapsed-float(wave.at))*1.15*float(wave.get("tempo",1.0))
		var origin:Vector2=wave.origin
		var ray:Vector2=Vector2(wave.target)-origin
		var reach:=ray.length()
		if reach<1.:continue
		var direction:=ray/reach
		var normal:=Vector2(-direction.y,direction.x)*(.48 if int(wave.side)==0 else -.48)
		var head:=minf(reach+70.,reach*age/.06)
		var tail:=maxf(0.,head-125.)
		var opacity:float=(1.-smoothstep(.09,.29,age))*smoothstep(0.,.025,age)
		var points:=PackedVector2Array()
		var glow:=PackedColorArray()
		var core:=PackedColorArray()
		for j in 23:
			var t:=j/22.
			var distance:=lerpf(tail,head,t)
			points.append(origin+direction*distance+normal*12.*sin(PI*distance/(reach+70.)))
			var taper:=sin(PI*t)
			glow.append(Color(1.,.30,.055,opacity*taper*.38))
			core.append(Color(1.,.66,.25,opacity*taper))
		draw_polyline_colors(points,glow,15.,true)
		draw_polyline_colors(points,core,5.2,true)


func _draw_plant_debris(center:Vector2,age:float)->void:
	if age<0. or age>1.15:return
	var opacity:=smoothstep(0.,.025,age)*(1.-smoothstep(.60,1.15,age))
	for i in 21:
		var t:=maxf(0.,age-float(i%5)*.012)
		var angle:=float(i)*2.39996
		var travel:=(37.+float(i%7)*8.)*t
		var height:=(30.+float(i%4)*8.)*sin(PI*clampf(t/.72,0.,1.))
		var p:=center+Vector2(cos(angle)*travel,sin(angle)*travel*.37-height)
		var size:=1.2+float(i%4)*.6
		var a:=opacity*(1.-smoothstep(.46,.83,t))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-size,0),p+Vector2(-size*.2,-size*.8),p+Vector2(size,0),p+Vector2(.3,size*.5)]),Color(.43+.035*float(i%4),.28,.12,a))
