extends Node2D

# Render-only companion. Never write back simulation positions or attack times.
const TIMELINE=["Lynx","Tiger","Marten","BlackBear","BrownBear"]
const SEGMENTS=[[0,179],[180,67],[248,83],[332,36],[368,89],[538,43],[458,79]]
# Zero-based frame ranges in the approved 60 Hz Blender reels.
const MOUNTAIN = {
	"Marten":[[0,179],[180,67],[248,83],[],[],[412,43],[332,79]],
	"BlackBear":SEGMENTS,
	"BrownBear":[[0,179],[180,67],[248,137],[386,116],[502,89],[672,43],[592,79]]
}
var mountain_skin:Skeleton3D
var duration=1.4
var reel=""
var previous_move=""
var blend_from=[]
var blend_clock=0.
var mountain_vfx
var chief_wave
var wind_light
var marked_cast:=false
# Blender reel ranges in 60 Hz frames. Simulation owns contact, duration and recoil.
const RIVER = {
	"Archer":[[[265,303,335]],[360,451,514],[615,685]],
	"Spearman":[[[265,303,335]],[360,451,514],[615,685]],
	"Shield":[[[265,303,335]],[360,451,501],[615,685]],
	"Captain":[[[265,309,359],[369,413,470]],[480,603,684],[840,923]],
	"Chief":[[[265,309,359],[369,413,470],[480,526,572]],[600,723,804],[960,1043]]
}
var swing_index := -1
var swing_age := INF
const FOREST = {
	"Archer":[.89,82.,.92,"ffc48a"],
	"Shield":[.94,82.,.98,"ffca77"],
	"Captain":[1.08,87.,1.11,"55daff"],
	"Chief":[1.18,90.,1.24,"ff712f"],
	"Spearman":[.89,82.,.92,"ffc48a"],
	"Lynx":[1.04,80.,.89,"90f4cd"],
	"Tiger":[1.53,86.,1.21,"90f4cd"],
	"BlackBear":[1.19,77.,1.02,"90f4cd"],
	"BrownBear":[1.54,90.,1.28,"90f4cd"],
	"Marten":[1.09,66.,.74,"90f4cd"],
	"Weasel":[1.48,49.016379,.648,"fff0a6"],
	"ForestFox":[1.27,77.651728,.735,"90f4cd"],
	"RedFox":[1.27,77.651728,.735,"ff873e"],
	"Boar":[1.40,76.683629,.99,"ff701a"],
	"Wolf":[1.94,124.795600,1.21,"27afff"]
}
const PROGRAMS = {
	"polish":preload("polish.gdshader"), "spark":preload("spark.gdshader"),
	"vanish":preload("vanish.gdshader")
}
var track_data
var indices=[]
var d={}
var holder
var player
var clips=[]
var saved=[]
var walk_start=-INF
var last_clock=-1.
var recoil_at=-INF
var impact_at=-INF
var impact_point=Vector2.ZERO
var skid=Vector2.ZERO
var skid_entry := Vector2.ZERO
var boss_skid := false
var origin=Vector2.ZERO
var dust_age=INF
var gone=false
var enabled_fx=true

func quad(prog,z):
	var panel=ColorRect.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.material=ShaderMaterial.new()
	panel.material.shader=PROGRAMS[prog]
	panel.z_index=z-z_index
	add_child(panel)
	panel.hide()
	return panel

func setup(v,rig,id,grade,solo=false):
	var tint
	z_index=0 if solo else 3
	if FOREST.has(id):
		var spec=FOREST[id]
		tint=Color(spec[3])
		var scene=load("res://roles25/Archer.scn" if id=="Archer" else "res://assets/animals/forest164/"+id+".glb").instantiate()
		holder=Node3D.new()
		rig.pivot.get_parent().add_child(holder)
		holder.add_child(scene)
		if RIVER.has(id):scene.position.y=.95
		holder.scale=Vector3.ONE*spec[0]
		player=scene.find_child("AnimationPlayer",true,false)
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if not RIVER.has(id):
			if id in TIMELINE:
				for anim in player.get_animation_list():
					if anim!="RESET":reel=anim;break
			mountain_skin=scene.find_children("*","Skeleton3D",true,false)[0]
			for joint in ["neck","neck1","neck2","head"]:
				neck_index=mountain_skin.find_bone(joint)
				if neck_index>=0:break
			if id=="BrownBear":
				mountain_vfx=preload("mountain.gd").new()
				add_child(mountain_vfx)
				mountain_vfx.z_index=582
		if id in ["Chief","Captain"]:
			mountain_vfx=preload("mountain.gd").new()
			add_child(mountain_vfx)
			mountain_vfx.z_index=582
			mountain_vfx.chief=id=="Chief"
			if id=="Chief":
				chief_wave=preload("chief_wave.gd").new()
				add_child(chief_wave)
				chief_wave.attach(scene)
			if id=="Captain":mountain_vfx.modulate=Color(.38,.86,1.)
		if id in ["BrownBear","Captain"]:
			wind_light=preload("wind_light.gd").new()
			add_child(wind_light)
			wind_light.setup(scene,id=="BrownBear")
		var prefix={"RedFox":"redfox_","ForestFox":"forestfox_"}.get(id,"enemy_")
		for suffix in ["idle","walk","bite","charge","gust","fall","recoil"]:clips.append(prefix+suffix)
		if id=="Weasel":clips=["req046_idle","walk","req046_basic_attack","req046_skill_anticipation","req046_skill_execute","req046_common_death","parry_recoil"]
		rig.pivot.hide()
		if id not in TIMELINE and grade==0:grade=2 if id=="Wolf" else (1 if id=="Boar" else 0)
	else:
		tint=Color({"adult":"ff8432","juvenile":"ffbb56","forest":"8aefd1","stag":"9ddffe"}[id])
		track_data=JSON.parse_string(FileAccess.get_file_as_string("res://data/wildlife164_"+id+".json"))
		for bone in track_data.bones:indices.append(rig.skeleton.find_bone(bone))
	var ring=quad("polish",-4 if solo else 4)
	var arc=quad("polish",-1 if solo else (580 if id in TIMELINE or RIVER.has(id) else 30))
	var light=quad("spark",17 if solo else 587)
	ring.material.set_shader_parameter("ring",true)
	ring.material.set_shader_parameter("underfoot",true)
	ring.material.set_shader_parameter("tint",tint)
	light.material.set_shader_parameter("tone",tint)
	arc.material.set_shader_parameter("tint",tint)
	arc.material.set_shader_parameter("ice",id=="Wolf")
	if id=="Spearman":arc.material.set_shader_parameter("thrust",true)
	arc.material.set_shader_parameter("heavy",grade>0)
	d={"id":id,"v":v,"rig":rig,"sk":null if FOREST.has(id) else rig.skeleton,"ring":ring,"light":light,"arc":arc,"last":v.position,"step":.06,"move":"","prev":[],"mix":1.,"grade":grade}
	var shade=Node2D.new()
	add_child(shade)
	shade.z_index=-3 if solo else 2
	shade.draw.connect(_shade)
	d.shade=shade

func _shade():
	d.shade.draw_set_transform(Vector2.ZERO,-.10,Vector2(1,.32))
	for k in range(1,10):d.shade.draw_circle(Vector2.ZERO,k*(3.6+1.15*d.grade),Color(.18,.065,.02,.028))

func _slide_fraction(age:float) -> float:
	if BEATS.has(d.id):
		var flight:=clampf(age/.44,0.,1.)
		return .90*(1.-(1.-flight)*(1.-.48*flight))+.10*smoothstep(.37,.62,age)
	return 1.-pow(1.-clampf(age/.667,0.,1.),3.)

func _draw_boss_skid():
	var t=_slide_fraction(dust_age)
	if t<=0.:return
	var fade=1.-smoothstep(1.12,2.48,dust_age)
	if fade<=0.:return
	var axis=skid.normalized()
	var side=axis.orthogonal()
	for foot in [-1,1]:
		var base=origin+side*foot*(8. if d.grade==1 else 9.)
		if not RIVER.has(d.id):base-=axis*14.
		var trace=PackedVector2Array()
		var edge=PackedVector2Array()
		var smear=PackedColorArray()
		var tint=PackedColorArray()
		var rim=PackedColorArray()
		for i in 33:
			var u=minf(i/32.,t)
			var p=base+skid*u+side*(.35*sin(i*1.7+foot))
			var k=smoothstep(.01,.15,u)*(1.-smoothstep(.83,1.,u))*fade
			var w=k*(.68+.24*sin(i*3.7+foot)+.08*cos(31.*u))
			trace.append(p)
			edge.append(p+side*foot*2.1)
			tint.append(Color(.31,.135,.052,.53*w))
			smear.append(Color(.50,.23,.073,.21*w))
			rim.append(Color(1.,.81,.47,.23*w))
			if u>=t:break
		if trace.size()>1:
			draw_polyline_colors(trace,smear,6.8,true)
			draw_polyline_colors(trace,smear,4.2,true)
			draw_polyline_colors(trace,tint,2.1,true)
			draw_polyline_colors(edge,rim,1.15,true)
		for j in 19:
			var u=(j+.5)/20.
			if u>t:break
			var age=dust_age-.667*(1.-pow(1.-u,1./3.))
			var p=base+skid*u
			var seed_angle=j*15.17+foot*5.71
			var s=sin(seed_angle)
			var dir=side*foot
			var power=sin(PI*u)
			var fleck=p+dir*(3.+s*2.1)+axis*cos(seed_angle)*2.
			draw_line(fleck,fleck+axis*(1.7+s),Color(.31,.15,.055,.52*fade*power),1.35,true)
			if age>=.54:continue
			var a=age/.54
			var plume=p+dir*(3.+a*(10.+7.*s))+axis*(a*12.)-Vector2(0.,a*(10.+6.*s))
			var opacity=power*(1.-a)*(1.-a)
			for l in 3:
				draw_circle(plume,(4.+8.*a+s)*(1.+l*.4),Color(.98,.74,.42,.17*opacity),true,-1.,true)
			if age<.34:
				var k=age/.34
				var c=p+dir*(6.+s*11.)*k+axis*(8.+s*13.)*k-Vector2(0.,(10.+s*6.)*4.*k*(1.-k))
				draw_line(c,c+axis*2.,Color(.4,.19,.08,.8*(1.-k)),1.65,true)

func parried(clock,feet,away):
	recoil_at=clock
	boss_skid=false
	skid_entry=Vector2.ZERO
	var distance=82.+13.*d.grade
	if d.grade>0 and away.length_squared()>.0001:
		# The charge advances only the rendered feet. Recoil starts at the last
		# rendered contact and ends at the usual offset from the simulation anchor.
		var axis=away.normalized()
		skid_entry=axis*minf((d.last-feet).dot(axis),0.)
		origin=feet+skid_entry
		skid=axis*distance-skid_entry
		boss_skid=true
		return
	origin=feet+Vector2(-22,7)
	skid=Vector2(signf(away.x) if absf(away.x)>.01 else 1.,clampf(away.y,-.22,.22)).normalized()*distance

func landed(clock,point):
	impact_at=clock
	impact_point=point

func _draw():
	if not enabled_fx or dust_age>=2.8:return
	if boss_skid:
		_draw_boss_skid()
		return
	var t=_slide_fraction(dust_age)
	var fade=1.-smoothstep(2.,2.8,dust_age)
	for side in [-1,1]:
		var start=origin+Vector2(0,7)*side
		for j in 18:
			var u=j/18.
			if u>=t:break
			var at=start+skid*u
			draw_line(at,start+skid*minf(t,u+.056),Color(.29,.12,.04,.42*fade),2.4,true)
			var age=dust_age-.667*(1.-pow(1.-u,1./3.))
			if age<.65:
				draw_circle(at+Vector2(sin(j*27.)*7.,-26.+8.*side)*age,2.+age*11.,Color(.99,.76,.43,.38*(1.-age/.65)),true,-1.,true)

func restore():
	for j in saved.size():d.sk.set_bone_pose(j,saved[j])
	saved.clear()

func pose(d,key,t,strength=1.):
	var track=track_data;var sk=d.sk
	var seq=track[key];var sample=clampf(t,0.,1.)*(seq.size()-1)
	var f=floori(sample);var weight=sample-f
	var live=key in ["swing","gather"]
	if not live:sk.reset_bone_poses()
	for a in range(1,5 if live else track.bones.size()):
		var ix=indices[a]
		var x=seq[f][a];var y=seq[mini(f+1,seq.size()-1)][a]
		var rot=Quaternion(x[3],x[4],x[5],x[6]).normalized().slerp(Quaternion(y[3],y[4],y[5],y[6]).normalized(),weight)
		if live:
			var bend=sk.get_bone_global_pose(ix)
			var delta=rot.get_euler().x
			if a in [2,3]:delta-=seq[f][a-1][3]*2.
			bend.basis=Basis(Vector3.RIGHT,delta*strength)*bend.basis
			sk.set_bone_global_pose(ix,bend)
		else:
			var pos=Vector3(x[0],x[2],-x[1]).lerp(Vector3(y[0],y[2],-y[1]),weight)
			sk.set_bone_global_pose(ix,Transform3D(Basis(rot)*sk.get_bone_global_rest(ix).basis,pos))

# Contact frames in the existing authored clips. Preserve the simulation clock.
# Columns: strike, release, start of release before impact, turn rate (rad/s), recoil strength.
const BEATS={
	"Weasel":[16.,11.,.16,7.5,1.],
	"RedFox":[30.,6.,.12,6.8,.94],
	"Boar":[34.,36.,.37,4.6,.65],
	"Wolf":[40.,30.,.34,5.4,.77],
	"ForestFox":[32.,20.,.31,6.9,.96],
	"Lynx":[30.,26.,.36,6.4,.86],
	"Tiger":[30.,26.,.37,5.,.72],
	"Marten":[32.,32.,.3,7.,1.],
	"BlackBear":[29.,24.,.39,4.7,.66],
	"BrownBear":[85.,24.,.40,4.,.55]
}
var neck_index:=-1
var last_pose_clock:=-1.
var last_clip_index:=-1
var last_struck:=-INF
var impact_accents:=-INF
var turn_initialized:=false
var blend_seconds:=.1
var last_action_age:=-1.
var base_neck:=Transform3D.IDENTITY
var neck_applied:=false

func _split_phase(age:float,contact:float,end:float,peak:float)->float:
	if age<=contact:return peak*clampf(age/maxf(contact,.001),0.,1.)
	return lerpf(peak,1.,clampf((age-contact)/maxf(.001,end-contact),0.,1.))


# Animal telegraphs use the authored stride or a short, planted hop.
# The fight still owns contact time, range and damage.
const HEAVY_STEPS = ["BrownBear", "BlackBear"]
var step_pixels := 0.0
var step_started := false
var planted_pose: Array[Transform3D]=[]

func _step_time(contact:float) -> float:
	return minf(.72 if d.id in HEAVY_STEPS else .48, contact*.46)

func _retreat_phase(age:float,contact:float) -> float:
	var t := clampf(age/maxf(.01,_step_time(contact)),0.,1.)
	if d.id in HEAVY_STEPS:
		# Trapezoidal speed with a brief ease at the two planted ends.
		if t<.12:return t*t/.2112
		if t>.88:return 1.-(1.-t)*(1.-t)/.2112
		return (t-.06)/.88
	return smoothstep(.22,.88,t)

func _flight(t:float) -> float:
	var q:=clampf((t-.22)/.66,0.,1.)
	return 4.*q*(1.-q)

func charge_path(b,view,toward:Vector2,age:float,contact:float,reach:float) -> Vector2:
	var forward:=toward.normalized()
	var bear:bool=d.id in HEAVY_STEPS
	var heavy:bool=d.id=="BrownBear"
	if not step_started:
		step_started=true
		if bear:
			# One reverse cycle. Project the stance-foot travel into this camera.
			var yaw:float=b._ground_heading(view.camera,forward)
			var along:=Vector3(sin(yaw),0.,cos(yaw))
			var unit_px:float=b._project_actor_point(view,along).distance_to(b._project_actor_point(view,Vector3.ZERO))
			step_pixels=clampf(unit_px*(1.05 if heavy else .89),12.,58.)
		else:
			step_pixels=56. if d.grade>0 else 38.
	var release:=.25 if bear else .29
	var back:=minf(step_pixels,toward.length())*_retreat_phase(age,contact)
	var plant:=smoothstep(contact-release,contact,age)
	var follow:=smoothstep(contact-.14,contact,age)
	# Keep the hands down through the strike instead of bouncing back on contact.
	var settle:=1.-smoothstep(contact+(.31 if heavy else .05),contact+(.67 if heavy else .28),age)
	var drive:=minf(reach,5. if heavy else 24.)*follow*settle
	return forward*(drive-back*(1.-plant))

# Keep both planted wrists fixed while the chest settles between the shoulders.
# Solve arm and forearm as rigid segments. Preserve the original elbow plane.
func _bear_plant(drop:float,pin:float) -> void:
	var sk:=mountain_skin
	for ix in sk.get_bone_count():planted_pose.append(sk.get_bone_pose(ix))
	var root_bone:=sk.find_bone("back")
	var hips:=sk.find_bone("hips")
	var old_hips:=sk.get_bone_global_pose(hips)
	var chest:=sk.get_bone_global_pose(root_bone)
	var offset:=Vector3.DOWN*drop
	chest.origin+=offset
	sk.set_bone_global_pose(root_bone,chest)
	sk.set_bone_global_pose(hips,old_hips)
	for side in [".L",".R"]:
		var a:=sk.find_bone("arm"+side)
		var e:=sk.find_bone("fore"+side)
		var p:=sk.find_bone("mitt"+side)
		var arm:=sk.get_bone_global_pose(a)
		var elbow:=sk.get_bone_global_pose(e)
		var hand:=sk.get_bone_global_pose(p)
		var upper:=elbow.origin-arm.origin
		var lower:=hand.origin-elbow.origin
		var target:=hand.origin-offset
		# Flat part of the authored slam, in BrownBear skeleton space.
		if pin>0.:
			target.y=lerpf(target.y,.123,pin)
			target.z=lerpf(target.z,.556,pin)
		var axis:=(target-arm.origin).normalized()
		var pole:=upper.slide(axis)
		if pole.length_squared()<.000001:continue
		var span:=clampf(target.distance_to(arm.origin),absf(upper.length()-lower.length())+.00001,upper.length()+lower.length()-.00001)
		var reach:=(upper.length_squared()-lower.length_squared()+span*span)/(2.*span)
		var bend:=sqrt(maxf(0.,upper.length_squared()-reach*reach))
		var hinge:=arm.origin+axis*reach+pole.normalized()*bend
		arm.basis=Basis(Quaternion(upper.normalized(),(hinge-arm.origin).normalized()))*arm.basis
		elbow.basis=Basis(Quaternion(lower.normalized(),(target-hinge).normalized()))*elbow.basis
		elbow.origin=hinge
		hand.origin=arm.origin+axis*span
		sk.set_bone_global_pose(a,arm)
		sk.set_bone_global_pose(e,elbow)
		sk.set_bone_global_pose(p,hand)

# Crouch the limbs in flight, with a short lead for the near leg.
func _fold_legs(t:float) -> void:
	if t<=.22 or t>=.88:return
	var sk:=mountain_skin
	for ix in sk.get_bone_count():planted_pose.append(sk.get_bone_pose(ix))
	var cat:bool=d.id=="Tiger" or d.id=="Lynx"
	for side in [".L",".R"]:
		var onset:=.22 if side==".L" else .26
		var amount:=smoothstep(onset,.54,t)*(1.-smoothstep(.54,.88,t))
		var keys:=["arm","fore","thigh","shin"] if cat else ["frontUpr","frontLwr","rearLeg","rearLwr"]
		for j in 4:
			var name:String=keys[j]+side
			if j==2 and not cat:name+="_01"
			var i:=sk.find_bone(name)
			if i<0:continue
			var pose:=sk.get_bone_global_pose(i)
			pose.basis=Basis(Vector3.RIGHT,float([.27,-.14,-.28,.17][j])*amount)*pose.basis
			sk.set_bone_global_pose(i,pose)

func _body_weight(method:String,age:float,contact:float) -> void:
	var lift:=0.
	if method=="skill" and d.id not in HEAVY_STEPS:
		var t:=age/maxf(.01,_step_time(contact))
		if d.id in ["Wolf","Tiger","Lynx"]:_fold_legs(t)
		lift=_flight(t)*(.335 if d.grade>0 else .245)
	if method=="brace":
		var t:=clampf(age/.44,0.,1.)
		lift=4.*t*(1.-t)*(.13 if d.id in HEAVY_STEPS else .32)
	holder.position.y=lift
	d.shade.scale=Vector2.ONE*(1.-lift*.6)
	if d.id!="BrownBear" or method not in ["attack","skill"]:return
	var land:=age-contact-(.205 if method=="attack" else 0.)
	var depth:=.048 if method=="attack" else .074
	var load:=smoothstep(.0,.075,land)*(1.-smoothstep(.105,.305,land))
	var pin:=smoothstep(.012,.045,land)*(1.-smoothstep(.27,.31,land)) if method=="skill" else 0.
	if load>.0001 or pin>0.:_bear_plant(depth*load,pin)

func _animal_pose(method:String,age:float,clock:float,contact:float,dist:float,direction:Vector2,b)->void:
	if method!="skill":step_started=false
	var beat:Array=BEATS[d.id]
	var dt:=clampf(clock-last_pose_clock,0.,.08334) if last_pose_clock>=0. else 0.
	last_pose_clock=clock
	if b!=null and method!="settle":
		var heading:float=d.rig.pivot.rotation.y
		if method in ["skill","attack"] and direction.length_squared()>.01:
			heading=b._ground_heading(d.rig.camera,-direction)
		if not turn_initialized:
			holder.rotation.y=heading
			turn_initialized=true
		elif dt>0.:
			holder.rotation.y=rotate_toward(holder.rotation.y,heading,float(beat[3])*dt)
	var index:=0
	var phase:=0.
	var timeline:bool=d.id in TIMELINE
	var change:bool=method!=previous_move or (method in ["attack","skill"] and age+.01<last_action_age)
	last_action_age=age
	var hit_at:=maxf(contact,.01)
	var wind:float=minf(beat[2],hit_at*.72)
	if method=="walk":
		index=1
		if dt>0. and dist<45.:
			d.step=fposmod(d.step+dist/float(FOREST[d.id][1]),1.)
		phase=d.step
	elif method=="settle":
		index=5
		phase=age/.736
	elif method=="brace":
		index=6
		phase=age/1.33
	elif method=="attack" or (method=="skill" and d.id=="Marten"):
		index=2
	elif method=="skill":
		index=3 if age<hit_at-wind else 4
		if index==3:
			var step_end:=_step_time(hit_at)
			if d.id in HEAVY_STEPS and age<step_end:
				index=1
				phase=1.-_retreat_phase(age,hit_at)
			else:
				var start:=step_end if d.id in HEAVY_STEPS else 0.
				phase=maxf(0.,age-start)/maxf(.001,hit_at-wind-start)
	if change or index!=last_clip_index:
		blend_from.clear()
		if previous_move!="":
			for bone in mountain_skin.get_bone_count():
				blend_from.append(mountain_skin.get_bone_pose(bone))
		blend_clock=clock
		blend_seconds=.11 if d.grade>0 else .085
		if index==4:blend_seconds=minf(.055,wind*.5)
		if index in [5,6]:blend_seconds=.066
		if index==2:blend_seconds=minf(.09,hit_at*.4)
		if method=="hit":impact_accents=clock
		previous_move=method
		last_clip_index=index
	if not planted_pose.is_empty():
		for ix in planted_pose.size():mountain_skin.set_bone_pose(ix,planted_pose[ix])
		planted_pose.clear()
	if neck_applied:
		mountain_skin.set_bone_pose(neck_index,base_neck)
		neck_applied=false
	var seq:Array=[]
	var span:=0.
	if timeline:
		seq=MOUNTAIN.get(d.id,SEGMENTS)[index]
		span=seq[1]
		if not player.is_playing():player.play(reel,0.)
	else:
		var clip:String=clips[index]
		if player.current_animation!=clip:player.play(clip,0.)
		span=player.current_animation_length*60.
	if index==0:
		var cycle:=3. if timeline else maxf(1.,span/60.)
		phase=fposmod(clock,cycle)/cycle
	elif index==2:
		phase=_split_phase(age,hit_at,duration,beat[0]/span)
	elif index==4:
		phase=_split_phase(age-hit_at+wind,wind,duration-hit_at+wind,beat[1]/span)
	if d.id=="Tiger" and method=="walk" and index==1 and clock-recoil_at>=1.83 and clock-recoil_at<2.8:
		seq=[582,57]
		span=57.
		phase=(clock-recoil_at-1.83)/.97
	var at:float=((float(seq[0]) if timeline else 0.)+span*clampf(phase,0.,1.))/60.
	player.seek(at,true)
	if not blend_from.is_empty():
		var weight:=smoothstep(0.,blend_seconds,clock-blend_clock)
		if weight>=1.:blend_from.clear()
		else:
			for bone in blend_from.size():
				mountain_skin.set_bone_pose(bone,blend_from[bone].interpolate_with(mountain_skin.get_bone_pose(bone),weight))
	_body_weight(method,age,hit_at)
	# A localized flinch on a confirmed hit. Never restart a committed cast.
	if neck_index>=0 and method in ["hit","idle","walk","attack"]:
		var t:float=clock-impact_accents
		if t>=0. and t<.23:
			var pulse:=smoothstep(0.,.046,t)*(1.-smoothstep(.046,.23,t))
			if index==2:pulse*=.34*smoothstep(.0,.18,absf(age-hit_at))
			base_neck=mountain_skin.get_bone_pose(neck_index)
			var neck=mountain_skin.get_bone_global_pose(neck_index)
			var axis:Vector3=mountain_skin.global_basis.inverse()*holder.global_basis.x
			neck.basis=Basis(axis.normalized(),-pulse*.14*float(beat[4]))*neck.basis
			mountain_skin.set_bone_global_pose(neck_index,neck)
			neck_applied=true
	d.rig.pivot.hide()

func forest_pose(method,age,clock,contact,dist,direction,b):
	if BEATS.has(d.id):
		_animal_pose(method,age,clock,contact,dist,direction,b)
		return
	var spec=FOREST[d.id]
	var index=0
	var phase=fposmod(clock,2.6)/2.6
	if method=="walk":
		index=1
		if dist<45.:d.step=fposmod(d.step+dist/spec[1],1.)
		phase=d.step
	elif method=="settle":
		index=5
		phase=age/.74
	elif method=="brace":
		index=6
		phase=age/1.33
	elif method=="attack":
		index=2
		phase=.54*age/contact
	elif method=="skill":
		index=3 if age<contact-.14 else 4
		phase=age/maxf(.01,contact-.14) if index==3 else (age-contact+.14)/.56
	if direction.length_squared()>.01:holder.rotation.y=b._ground_heading(d.rig.camera,-direction)
	if RIVER.has(d.id):
		var ranges:Array=RIVER[d.id]
		var frame:=180.+fposmod(clock,1.4)*60.
		if index==1:frame=60.+60.*phase
		if index==2 and age<swing_age:
			swing_index=(swing_index+1)%ranges[0].size()
		swing_age=age if index==2 else INF
		if index in [2,3,4]:
			var span:Array=ranges[0][maxi(swing_index,0)] if index==2 else ranges[1]
			if age<=contact:frame=lerpf(span[0],span[1],clampf(age/maxf(contact,.001),0.,1.))
			else:frame=lerpf(span[1],span[2],clampf((age-contact)/maxf(duration-contact,.01),0.,1.))
		elif index==6:frame=lerpf(ranges[2][0],ranges[2][1],clampf(phase,0.,1.))
		if not player.is_playing():player.play("Guard")
		if throw_frame>=0.:frame=throw_frame
		player.seek(frame/60.,true)
		d.rig.pivot.hide()
		return
var throw_frame=-1.
var stand_in=false
func squad(b,u):
	var clock=b._effect_clock()
	var victim=int(u.victim)
	var dst=b.units[victim].feet if victim>=0 else u.feet-Vector2(100,0)
	if d.id=="Archer" and b.line21.active:
		stand_in=true
		throw_frame=b.line21.draw_throw(u.feet,dst,u.age,u.get("visual_contact",.3),u.actor.duration,u.move)

	var off=Vector2.ZERO
	var age=clock-recoil_at
	var method=u.move
	if player!=null:duration=u.actor.duration
	if BEATS.has(d.id):
		var tap:float=u.get("tap_at",-INF)
		if tap>last_struck:
			last_struck=tap
			impact_accents=clock
	if age<2.8 and not b.ended and not (method in ["attack","skill"]):
		off=(skid_entry+skid*_slide_fraction(age))*(1.-smoothstep(1.83,2.8,age))
		method="brace" if age<1.4 else ("idle" if age<1.83 else "walk")
	u.visual_offset=off
	d.v.position+=off
	u.ring.position+=off
	u.ring.z_index=8
	if player!=null:
		u.ring.scale=Vector2.ONE*FOREST[d.id][2] if u.ring.position!=Vector2.ZERO else Vector2.ONE
	for key in ["jade","tusk_fx"]:
		if u.has(key):
			u[key].z_index=32
			u[key].sweep.modulate.a=.54
			if player!=null:u[key].hide()
	if u.has("charge_fx"):
		u.charge_fx._ground.z_index=4
		u.charge_fx.fx.shell.modulate.a=0. if player!=null else (.84 if d.grade==2 else .69)
	marked_cast=method=="skill" and u.get("delayed_blow",false)
	sample(clock,method,u.age,u.get("visual_contact",.3),dst,b.effect_level<2 and not b.ended,b)

func sample(clock,method,age,contact,dst,fx,b=null):
	var dt=maxf(0.,clock-last_clock)
	last_clock=clock
	enabled_fx=fx
	if dust_age<2.8 or clock-recoil_at<2.8:
		dust_age=clock-recoil_at
		queue_redraw()
	var feet=d.v.position
	var distance=feet.distance_to(d.last)
	if method in ["run","approach"]:method="walk"
	if method!=d.move:
		if method=="walk":walk_start=clock
		d.move=method
		d.mix=0.
		d.start=d.prev
	if player!=null:
		forest_pose(method,clock-recoil_at if method=="brace" else age,clock,contact,distance,feet-dst,b)
	else:
		var sk=d.sk
		saved.clear()
		for j in sk.get_bone_count():saved.append(sk.get_bone_pose(j))
		if method=="walk":
			var org=sk.to_global(Vector3.ZERO)
			var axis=sk.to_global(Vector3.FORWARD)
			var span=((d.rig.camera.unproject_position(axis)-d.rig.camera.unproject_position(org))*d.rig.display.scale*d.v.scale).length()
			if b!=null:span=b._project_actor_point(d.v,org).distance_to(b._project_actor_point(d.v,axis))
			if distance<45.:d.step=fposmod(d.step+distance/maxf(1.,span*track_data.stride),1.)
			pose(d,"walk",d.step)
		elif method=="idle":pose(d,"idle",fposmod(clock/2.6+d.step,1.))
		elif method=="brace":pose(d,"recoil",(clock-recoil_at)/1.33)
		elif method=="settle":pose(d,"settle",age/.733)
		elif method in ["attack","skill"]:
			pose(d,"gather" if method=="skill" else "swing",age/maxf(.15,contact*(1. if method=="skill" else 1.85)),.82)
		d.mix=minf(1.,d.mix+dt*(14.4 if method in ["attack","skill","walk"] else 8.7))
		d.prev=[]
		for j in sk.get_bone_count():
			var p=sk.get_bone_pose(j)
			if d.mix<1. and d.start.size()>j:
				p=d.start[j].interpolate_with(p,smoothstep(0.,1.,d.mix))
				sk.set_bone_pose(j,p)
			d.prev.append(p)
		sk.force_update_all_bone_transforms()
	d.rig.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	d.shade.position=feet
	d.shade.visible=fx and d.v.visible
	d.last=feet
	d.light.hide()
	d.ring.hide()
	d.arc.hide()
	if mountain_vfx!=null:
		mountain_vfx.sample(method if fx else "",age,contact,feet,dst,clock-impact_at,impact_point)
	if wind_light!=null:
		wind_light.sync(b,d.v,fx and not gone and method=="skill" and marked_cast,age,contact)
	if chief_wave!=null:
		chief_wave.sync(b,d.v,clock,method,age,contact,fx and not gone,impact_at,impact_point,recoil_at,method=="skill" and marked_cast)
	if fx:effects(clock,method,age,contact,dst,feet)

func effects(clock,method,time,contact,dst,feet):
	var power=d.grade
	var skill=method=="skill"
	var delta=time-contact
	var source=feet+feet.direction_to(dst)*(32.+power*7)-Vector2(0,22)
	dst-=Vector2(0,37)
	if method in ["attack","skill"]:
		if skill:
			var gain=smoothstep(0.,.23,time)*(1.-smoothstep(-.29,-.04,delta))
			disk(d,feet,gain,Vector2(122,55)*(1.+power*.21),time*.27)
		if player!=null:
			if d.id=="Spearman":
				var t:=clampf(1.+delta/.14,0.,1.)
				var fade:=0. if stand_in else smoothstep(-.14,-.025,delta)*(1.-smoothstep(.0,.15,delta))
				if fade>.001:
					var line:Vector2=dst-source
					d.arc.rotation=line.angle()
					d.arc.size=Vector2(maxf(24.,line.length())*t,32. if skill else 19.)
					d.arc.position=source-Vector2(0,d.arc.size.y*.5).rotated(d.arc.rotation)
					d.arc.material.set_shader_parameter("power",fade)
					d.arc.material.set_shader_parameter("phase",t)
					d.arc.show()
			elif d.id=="BrownBear" and not skill and time<contact*.81:
				forest_arc(source,dst,time-contact*53./85.,false)
			else:forest_arc(source,dst,delta,skill)
		elif not skill and delta>=-.235 and delta<.26:
			var t=clampf((delta+.235)/.235,0.,1.)
			var age=maxf(delta/.26,0.)
			var dir=(dst-source).normalized()
			var at=source.lerp(dst,t*(.62+.38*t))+dir.orthogonal()*sin(PI*t)*8.
			var span=Vector2(71,84)*(1.+power*.21)*(.74+.26*t+.12*age)
			d.arc.size=span;d.arc.rotation=dir.angle()-.17
			d.arc.position=at-(span*.5).rotated(d.arc.rotation)
			d.arc.material.set_shader_parameter("phase",t+age)
			d.arc.material.set_shader_parameter("power",(.78+.17*power)*smoothstep(0.,.29,t)*(1.-age*age))
			d.arc.material.set_shader_parameter("t",age);d.arc.show()

	var t=(clock-impact_at)/(.233 if player!=null else .178)
	if t>=0. and t<1.:
		d.light.size=Vector2(72,64)*(.89+.23*power)*(.7+.59*t)
		d.light.position=impact_point-Vector2(0,37)-d.light.size*.5
		d.light.material.set_shader_parameter("age",t)
		d.light.show()
		disk(d,impact_point,.43*(1.-t),Vector2(105,50)*(.38+sqrt(t)),t*.58)

func forest_arc(origin_point,target,delta,big):
	var flight=.333 if big else (.166 if d.id=="ForestFox" else .233)
	if delta< -flight or delta>=.433:return
	var dir=(target-origin_point).normalized()
	var u=clampf(1.+delta/flight,0.,1.)
	var t=maxf(delta/.433,0.)
	var arc=d.arc
	arc.material.set_shader_parameter("phase",u+t)
	arc.material.set_shader_parameter("heavy",big)
	var cold=d.id=="Wolf"
	var sz=Vector2(121,136)*(1.32 if big else 1.)*(1.13 if cold else 1.)*(.72+.28*u+.13*t)
	var at=origin_point.lerp(target,u*(.83+.17*u))+dir*((10. if cold else 3.)*(1.-u)+12.*t-.135*sz.x)
	arc.size=sz
	arc.rotation=dir.angle()+(.29 if cold else .17)*(1.-u)-(.28 if cold else .05)
	arc.position=at-(sz*.5).rotated(arc.rotation)
	arc.material.set_shader_parameter("t",t)
	arc.material.set_shader_parameter("power",smoothstep(0.,.23,u)*(1.-t*t)*1.16)
	arc.show()

func death(age,drop,b=null):
	if wind_light!=null:wind_light.hide()
	if chief_wave!=null:chief_wave.hide()
	if not gone:
		gone=true
		d.dead_clock=last_clock
		var mat=ShaderMaterial.new()
		mat.shader=PROGRAMS.vanish
		for param in ["foot_origin","visual_scale","ally_presentation_scale","focus_scale"]:
			if d.rig.display.material!=null:
				var value=d.rig.display.material.get_shader_parameter(param)
				if value!=null:mat.set_shader_parameter(param,value)
		d.rig.display.material=mat
	d.v.position=d.last
	d.v.visible=age<.80
	d.v.modulate.a=1.-smoothstep(.50,.80,age)
	d.rig.display.material.set_shader_parameter("t",smoothstep(.267,.80,age))
	if age<.8 or visible:
		sample(d.dead_clock+age,"settle",age,1.,d.last,false,b)
		visible=age<.8
	drop.position=d.last
	drop.sample(age-.467)

func disk(d,at,alpha,sz,t):
	if alpha<.01:return
	d.ring.size=sz;d.ring.position=at-sz*.5
	d.ring.material.set_shader_parameter("power",alpha);d.ring.material.set_shader_parameter("t",t);d.ring.show()
