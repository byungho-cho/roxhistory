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
var king183:=false
var king_skin:Skeleton3D
var king_staff:=-1
var king_hand:=-1
var king_dt:=0.
var king_distance:=0.
var king_heading:=0.
var king_turn_valid:=false
var king_walk_end:=-INF
var king_end_phase:=0.

var trial_fx
var archer183:=false
var gate181:=false
var gate_fx
var guard_art
var guard_checked:=false
var swing_index := -1
var swing_age := INF
const FOREST = {
	# Rear archer uses a different preview rig. Match projected standing height to the front line.
	"Archer":[1.335,82.,.92,"ffc48a"],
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

# Both preparation and live combat must resolve the same model before setup.
func configure_story(number:int,species:String)->void:
	king183=number==60 and species=="Chief"
	gate181=number==55 and species=="Captain"
	archer183=number>=51 and number<=60 and species=="Archer"

func setup(v,rig,id,grade,solo=false):
	var tint
	z_index=0 if solo else 3
	if FOREST.has(id):
		var spec=FOREST[id]
		tint=Color(spec[3])
		var scene=load("res://scripts/King183.scn" if king183 else "res://scripts/Guard181.scn" if gate181 else "res://roles25/Archer.scn" if id=="Archer" else "res://assets/animals/forest164/"+id+".glb").instantiate()
		holder=Node3D.new()
		rig.pivot.get_parent().add_child(holder)
		holder.add_child(scene)
		if RIVER.has(id):scene.position.y=.95
		holder.scale=Vector3.ONE*(1.31 if king183 else 1.31 if gate181 else .96 if archer183 else spec[0])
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
		if king183:
			king_skin=scene.find_children("*","Skeleton3D",true,false)[0]
			king_staff=king_skin.find_bone("Staff")
			king_hand=king_skin.find_bone("RHand")
			trial_fx=preload("trial183.gd").new()
			add_child(trial_fx)
			trial_fx.z_index=571
			player.play("Trial")
		elif id in ["Chief","Captain"]:
			mountain_vfx=preload("mountain.gd").new()
			add_child(mountain_vfx)
			mountain_vfx.z_index=582
			mountain_vfx.chief=id=="Chief"
			if id=="Chief":
				chief_wave=preload("chief_wave.gd").new()
				add_child(chief_wave)
				chief_wave.attach(scene)
			if id=="Captain":mountain_vfx.modulate=Color(1.,.78,.43) if gate181 else Color(.38,.86,1.)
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
	if DRIVE.has(id):
		normal_material=arc.material
		normal_z=arc.z_index
		strike_material=ShaderMaterial.new()
		strike_material.shader=preload("paw328.gdshader")
		strike_material.set_shader_parameter("ink",Color("86ceff") if id=="Wolf" else Color("ffc477"))
		strike_material.set_shader_parameter("claw",id in ["Tiger","Lynx","BlackBear","BrownBear"])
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
	if guard_art!=null:return guard_art.retreat(age)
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
	if king183:
		skid=Vector2.ZERO
		return
	var distance=82.+13.*d.grade
	if guard_art!=null:distance=guard_art.kit[5]
	if (d.grade>0 or guard_art!=null) and away.length_squared()>.0001:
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
# Forward reach, rise, lateral arc, contact dwell, duration of the drive.
const DRIVE={
	"Weasel":[98.,.17,8.,.042,.42],"RedFox":[87.,.18,24.,.046,.64],
	"Boar":[71.,.06,3.,.065,.61],"Wolf":[81.,.23,6.,.055,.59],
	"ForestFox":[89.,.19,26.,.045,.64],"Lynx":[83.,.245,10.,.05,.56],
	"Tiger":[68.,.32,7.,.062,.68],"Marten":[97.,.16,13.,.043,.45],
	"BlackBear":[65.,.05,8.,.068,.72],"BrownBear":[31.,0.,3.,.074,.88]
}
# Only the added basic-attack travel is scaled. Parry, walk and clip timing stay independent.
const TRAVEL := .25
const PLANT := ["BlackBear","BrownBear"]
var planted_hind: Array[Vector2]=[]
var ground_offset:=Vector2.ZERO
var in_squad:=false
var strike_material:ShaderMaterial
var normal_material:ShaderMaterial
var contact_tip:=Vector2.ZERO
var trail_root:=Vector2.ZERO
var last_basic:=false
var normal_z:=0
var attack_side:=-1.
var crowd:=Vector2.ZERO
var crowd_tick:=-INF
var drive_dir:=Vector2.LEFT
var extension:=0.
var flank:=1.
var lane:=Vector2.ZERO
var slide_back:=Vector2.ZERO
# The interrupted move relinquishes combat immediately. Only its last rendered
# pose, height and offset are retained for the short recovery.
var release_at:=-INF
var release_span:=.26
var release_lift:=0.
var release_age:=INF
var release_full:=false
var swing_span:=0.
var rest_phase:=0.
var slot_phase_set:=false
var accents:Dictionary={}
var joints:Dictionary={}

func _finish_step(clock:float,method:String,active:bool)->Vector2:
	if not active or method not in ["idle","hit"]:
		release_at=-INF
		release_age=INF
		return Vector2.ZERO
	if previous_move=="attack" and last_action_age+.025<swing_span:
		release_at=clock
		release_span=.285 if d.id in PLANT else .245
		release_lift=holder.position.y
		release_full=slide_back.length_squared()>2.25
	release_age=clock-release_at
	if release_age>=release_span:
		release_at=-INF
		release_age=INF
		return Vector2.ZERO
	return slide_back*(1.-smoothstep(.12,.94,release_age/release_span))

func _accent(key:String,pitch:float,yaw:float=0.,roll:float=0.)->void:
	if absf(pitch)+absf(yaw)+absf(roll)<.0001:return
	var sk:=mountain_skin
	if not joints.has(key):joints[key]=sk.find_bone(key)
	var i:int=joints[key]
	if i<0:return
	if not accents.has(i):accents[i]=sk.get_bone_pose(i)
	var p:=sk.get_bone_global_pose(i)
	var frame:Basis=(sk.global_basis.inverse()*holder.global_basis).orthonormalized()
	p.basis=frame*Basis.from_euler(Vector3(pitch,yaw,roll))*frame.transposed()*p.basis
	sk.set_bone_global_pose(i,p)

func _rest_detail(clock:float)->void:
	# Keep the authored breathing tempo. No gameplay RNG or accumulated transforms.
	var delay:=blend_seconds if blend_seconds>=.2 else .0
	var fade:=smoothstep(delay,delay+.14,clock-blend_clock)
	if fade<=.001:return
	var phi:=TAU*rest_phase
	var breath:=sin(clock*2.94+phi)*fade
	var look:=sin(clock*1.78+phi*1.73)*fade
	var tick:=fposmod(clock+rest_phase*3.7,2.8)
	var flick:=(smoothstep(.0,.06,tick)-smoothstep(.06,.185,tick))*fade
	var ear:="ear.R" if rest_phase<.5 else "ear.L"
	var tail:=sin(clock*4.15+phi)*fade
	match d.id:
		"BlackBear","BrownBear":
			_accent("neck",breath*.033,look*.038)
			_accent(ear,-.13*flick,.085*flick)
		"Boar":
			_accent("neck",breath*.045+.045*flick,look*.032)
			_accent("tail",0.,tail*.13)
		"Lynx","Marten":
			_accent("neck",breath*.038,look*.055)
			_accent(ear,-.19*flick,.09*flick)
			_accent("bob",tail*.05,tail*.10)
			if d.id=="Marten":_accent("tail",breath*.052,tail*.12)
		"Weasel":
			_accent("head",breath*.05,look*.09)
			_accent("tail1",breath*.10,tail*.16)
			_accent("tail3",tail*.08,look*.11)
		_:
			_accent("neck1",breath*.033,look*.042)
			_accent(ear,-.21*flick,.08*flick)
			_accent("tail2",breath*.04,tail*(.085 if d.id=="Wolf" else .154))
			_accent("tail4",tail*.048,look*.09)

func _return_detail(t:float)->void:
	if t<=0. or t>=1.:return
	var pull:=smoothstep(.05,.34,t)*(1.-smoothstep(.34,.76,t))
	var settle:=smoothstep(.48,.76,t)*(1.-smoothstep(.76,1.,t))
	var side:=".L" if attack_side>0. else ".R"
	match d.id:
		"BlackBear","BrownBear":
			# Leave the authored double strike and the second forepaw plant intact.
			if d.id=="BlackBear":
				_accent("arm"+side,-.105*pull)
				_accent("fore"+side,.16*pull)
			_accent("neck",-.036*pull+.062*settle,attack_side*.025*pull)
		"Boar":
			var check:=smoothstep(.02,.21,t)*(1.-smoothstep(.24,.54,t))
			var rise:=smoothstep(.27,.55,t)*(1.-smoothstep(.58,.91,t))
			var snort:=sin((t-.14)*TAU*1.26)*sin(PI*t)
			# Body leads, muzzle follows. Rotate the shoulder girdle only in flight.
			var shoulder:=smoothstep(.22,.41,t)*(1.-smoothstep(.44,.63,t))
			_accent("trunk",.036*shoulder,0.,-.022*attack_side*shoulder)
			_accent("neck",.077*check-.084*rise+.037*settle,.085*snort)
			_accent("head",.047*pull-.039*rise,0.,-.042*snort)
		"Lynx","Marten":
			_accent("arm"+side,-.14*pull)
			_accent("fore"+side,.19*pull)
			_accent("neck",.11*settle-.047*pull)
			_accent("bob",-.09*pull,attack_side*.075*settle)
		"Weasel":
			_accent("head",.083*settle,-.047*pull)
			_accent("tail2",-.16*pull,.084*settle)
		_:
			_accent("neck1",-.12*pull+.075*settle)
			_accent("head",.073*pull,-.045*settle*attack_side)
			for foot in [".L",".R"]:
				var f:=t-(.085 if foot==side else 0.)
				var step:=smoothstep(.14,.36,f)*(1.-smoothstep(.4,.66,f))
				_accent("frontUpr"+foot,-.107*step)
				_accent(("frontLwr" if d.id=="Wolf" else "frontHorselink")+foot,.154*step)

var impact_dir:=Vector2.ZERO
var impact_size:=0.

func receive(clock:float,dir:Vector2,strength:float)->void:
	if guard_art!=null:
		guard_art.struck(clock,dir,strength)
		return
	if not DRIVE.has(d.id) or clock-impact_accents<.094:return
	impact_dir=dir
	impact_accents=clock
	impact_size=.56*strength*float(BEATS[d.id][4])

func _stroke(age:float,contact:float)->float:
	var profile:Array=DRIVE[d.id]
	if d.id!="Tiger" and d.id not in PLANT:
		# Lift before the launch, finish the short step before the paws meet the ground.
		var push:=minf(.20,contact*.43)
		var release:=contact+float(profile[3])+.044
		var finish:=minf(duration-.064,release+.202)
		var progress:=clampf(inverse_lerp(contact-push,contact-.024,age),0.,1.)
		if age>=contact:progress=1.-clampf(inverse_lerp(release,maxf(release+.04,finish),age),0.,1.)
		return lerpf(progress,smoothstep(0.,1.,progress),.62)
	var t:=age/maxf(contact,.001)
	if t<=1.:
		# Plant during the anticipation. Put most of the travel inside the push.
		var a:=1.-float(profile[4])*.84
		return smoothstep(a,.985,t)
	var pause:=.28 if d.id=="BrownBear" else float(profile[3])
	var end:float=duration-.037
	return 1.-smoothstep(minf(end-.08,contact+pause+.022),end,age)

func _crowd(b,u,clock:float,active:bool)->Vector2:
	var dt:=clampf(clock-crowd_tick,0.,.067)
	crowd_tick=clock
	var spread:=Vector2.ZERO
	var tangent:=Vector2(.55,.835)
	if active:
		for i in range(b.ally_slots,b.units.size()):
			var o=b.units[i]
			if i==u.slot or o.hp<=0:continue
			var gap:Vector2=u.feet-o.feet
			if gap.length_squared()>225.*225.:continue
			var side:=gap.dot(tangent)
			var sign_side:=signf(side) if absf(side)>3. else (1. if i<u.slot else -1.)
			var w:=(1.-smoothstep(12.,133.,absf(side)))*(1.-smoothstep(65.,165.,absf(gap.dot(tangent.orthogonal()))))
			spread+=tangent*sign_side*w*12.
	crowd=crowd.lerp(spread.limit_length(16.),1.-exp(-12.*dt))
	return crowd

func _drive(b,u,clock:float,contact:float,dst:Vector2)->Vector2:
	var profile:Array=DRIVE[d.id]
	if previous_move!="attack" or u.age+.01<last_action_age:
		var line:=dst-Vector2(u.feet)-crowd
		drive_dir=line.normalized()
		extension=minf(float(profile[0]),maxf(0.,line.length()-63.))
		flank=1. if u.feet.y<dst.y else -1.
		lane=Vector2.ZERO
		for i in range(b.ally_slots,b.units.size()):
			var peer=b.units[i]
			if i==u.slot or peer.hp<=0 or peer.victim!=u.victim:continue
			var aside:=drive_dir.orthogonal()
			var side:float=(u.feet-peer.feet).dot(aside)
			if absf(side)<140.:
				lane+=aside*(signf(side) if absf(side)>2. else (1. if i<u.slot else -1.))*(1.-smoothstep(68.,140.,absf(side)))*32.
		lane=lane.limit_length(31.)
	var swing:=_stroke(u.age,contact)
	var arc:=sin(PI*maxf(0.,swing))*float(profile[2])*flank
	if u.age>contact:arc*=.35
	if d.id=="Tiger":return ((drive_dir*extension+lane)*swing+drive_dir.orthogonal()*arc)*.5
	return ((drive_dir*extension+lane)*swing+drive_dir.orthogonal()*arc*.34)*TRAVEL

# Pick up the paws during recovery, then extend toward the landing.
func _tuck_return(arch:float,t:float)->void:
	if arch<=.001:return
	var sk:=mountain_skin
	if planted_pose.is_empty():
		for ix in sk.get_bone_count():planted_pose.append(sk.get_bone_pose(ix))
	for side in ["L","R"]:
		var joints:=["arm."+side,"fore."+side,"thigh."+side,"shin."+side]
		match d.id:
			"Weasel":joints=["F"+side+"upper","F"+side+"shin","H"+side+"upper","H"+side+"shin"]
			"RedFox","ForestFox":joints=["frontUpr."+side,"frontHorselink."+side,"rearUpr."+side,"rearLwr."+side]
			"Wolf":joints=["frontUpr."+side,"frontLwr."+side,"rearLeg."+side+"_01","rearLwr."+side]
			"Boar":joints=["front_upper."+side,"front_shin."+side,"hind_upper."+side,"hind_shin."+side]
		var step:=arch*(.76+.24*t if side=="L" else 1.-.24*t)
		for j in 4:
			var index:=sk.find_bone(joints[j])
			if index<0:continue
			var pose:=sk.get_bone_global_pose(index)
			var axis:Vector3=sk.global_basis.inverse()*holder.global_basis.x
			var pitch:=float([.27,-.31,-.32,.27][j])+.18*(t-.5)
			pose.basis=Basis(axis.normalized(),pitch*step)*pose.basis
			sk.set_bone_global_pose(index,pose)

func _other_paw(age:float,contact:float)->void:
	var sk:=mountain_skin
	var w:=smoothstep(.0,contact*.59,age)*(1.-smoothstep(contact+.07,duration,age))
	if w<.0001:return
	var reflect:=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
	for ix in sk.get_bone_count():planted_pose.append(sk.get_bone_pose(ix))
	var orig:={}
	for arm in ["arm","fore","mitt"]:
		for side in [".L",".R"]:
			var key:String=arm+side
			orig[key]=sk.get_bone_global_pose(sk.find_bone(key))
	for arm in ["arm","fore","mitt"]:
		for side in [".L",".R"]:
			var key:String=arm+side
			var other:String=arm+(".R" if side==".L" else ".L")
			var i:=sk.find_bone(key)
			var source:Transform3D=orig[other]
			var rest:=sk.get_bone_global_rest(sk.find_bone(other))
			var mirror:=reflect*source.basis*rest.basis.inverse()*reflect*sk.get_bone_global_rest(i).basis
			var start:Transform3D=orig[key]
			var pose:=start.interpolate_with(Transform3D(mirror,reflect*source.origin),w)
			var parent:=sk.get_bone_global_pose(sk.get_bone_parent(i))
			pose.origin=parent*planted_pose[i].origin
			sk.set_bone_global_pose(i,pose)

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
	if planted_pose.is_empty():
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
	if method=="attack":
		var t:=maxf(_stroke(age,contact),0.)
		lift=4.*t*(1.-t)*float(DRIVE[d.id][1])*.66
		if d.id in ["Lynx","Tiger","BlackBear"] and attack_side<0.:_other_paw(age,contact)
		if d.id in PLANT:
			lift=0.
		elif d.id!="Tiger":
			var light:bool=d.id in ["Marten","Weasel","RedFox","ForestFox"]
			var lead:=minf(.20,contact*.43)
			var release:=contact+float(DRIVE[d.id][3])+.044
			var finish:=minf(duration-.064,release+.202)
			var takeoff:=contact-lead-.032 if age<=contact else release-.035
			var landing:=contact if age<=contact else finish+.041
			var p:=clampf(inverse_lerp(takeoff,landing,age),0.,1.)
			var up:=4.*p*(1.-p)
			var height:=.128 if d.id=="Boar" else (.185 if light else .204)
			lift=height*up*(1. if age<=contact else .76)
			var foot_t:=smoothstep(.04,.41,p)*(1.-smoothstep(.52,.94,p))
			if foot_t>.001:_tuck_return(foot_t*(.45 if age<=contact else .78),1.-p)
		elif age>contact:
			var arch:=4.*t*(1.-t)
			lift=arch*(.087 if d.id in ["BlackBear","Boar"] else .155)
			_tuck_return(arch*.73,t)
	if in_squad and method=="brace":
		if d.id=="BrownBear":
			var sink:=smoothstep(.325,.46,age)*(1.-smoothstep(.50,.81,age))
			if sink>.001:_bear_plant(.057*sink,0.)
		elif d.id=="Wolf":
			var tuck:=smoothstep(.03,.18,age)*(1.-smoothstep(.21,.425,age))
			if tuck>.001:_tuck_return(.47*tuck,1.-clampf(age/.44,0.,1.))
	if method=="attack" and d.id=="BlackBear" and age>contact:
		var x:float=(age-contact)/maxf(duration-contact,.01)
		var load:=smoothstep(.47,.74,x)*(1.-smoothstep(.74,.99,x))
		if load>.001:_bear_plant(.034*load,0.)
	if release_age<release_span and release_full and d.id not in PLANT:
		var x:=release_age/release_span
		var retreat:=smoothstep(.12,.94,x)
		var rebound:=4.*retreat*(1.-retreat)
		lift=release_lift*(1.-smoothstep(0.,.24,x))+.125*rebound
		if rebound>.001:_tuck_return(.50*rebound,1.-retreat)
	holder.position.y=lift
	d.shade.scale=Vector2.ONE*(1.-lift*.6)
	if d.id!="BrownBear" or method not in ["attack","skill"]:return
	var land:=age-contact-(.205 if method=="attack" else 0.)
	var depth:=.048 if method=="attack" else .074
	var load:=smoothstep(.0,.075,land)*(1.-smoothstep(.105,.305,land))
	var pin:=smoothstep(.012,.045,land)*(1.-smoothstep(.27,.31,land)) if method=="skill" else 0.
	if load>.0001 or pin>0.:_bear_plant(depth*load,pin)

# Use the same camera basis as the displayed creature. Pin the two rear
# paws through the swat. The pelvis follows only as far as limb lengths allow.
func _brace_hind(b,change:bool,age:float)->void:
	var sk:=mountain_skin
	if change:planted_hind.clear()
	var origin:Vector2=b._project_actor_point(d.v,sk.global_position)
	var dx:Vector2=b._project_actor_point(d.v,sk.to_global(Vector3.RIGHT))-origin
	var dz:Vector2=b._project_actor_point(d.v,sk.to_global(Vector3.BACK))-origin
	if absf(dx.cross(dz))<.001:return
	var from_screen:=Transform2D(dx,dz,Vector2.ZERO).affine_inverse()
	var lock_weight:=smoothstep(.0,.098,age)*(1.-smoothstep(duration-.091,duration,age))
	if release_age<release_span:lock_weight=1.-smoothstep(.76,1.,release_age/release_span)
	if planted_pose.is_empty():
		for i in sk.get_bone_count():planted_pose.append(sk.get_bone_pose(i))
	var hip:=sk.find_bone("hips")
	var pelvis:=sk.get_bone_global_pose(hip)
	var ends:Array[Vector3]=[]
	var legs:Array[int]=[]
	var drift:=Vector3.ZERO
	for side in [".L",".R"]:
		var thigh:=sk.find_bone("thigh"+side)
		var ankle:=sk.find_bone("hock"+side)
		var paw:=sk.get_bone_global_pose(sk.find_bone("paw"+side))
		var pt:Vector2=b._project_actor_point(d.v,sk.to_global(paw.origin))
		if planted_hind.size()<=legs.size():planted_hind.append(pt)
		var shift:=from_screen*((planted_hind[legs.size()]-pt)*lock_weight)
		var off:=Vector3(shift.x,0.,shift.y).limit_length(.46)
		drift+=off*.5
		ends.append(sk.get_bone_global_pose(ankle).origin+off)
		legs.append(thigh)
	# Keep the hock angle and solve the two links without stretching either.
	var carry:=drift*.35
	for j in 2:
		var a:=legs[j]
		var p:=sk.get_bone_global_pose(a).origin
		var q:=sk.get_bone_global_pose(sk.find_bone("shin.L" if j==0 else "shin.R")).origin
		var h:=sk.get_bone_global_pose(sk.find_bone("hock.L" if j==0 else "hock.R")).origin
		var limit:=p.distance_to(q)+q.distance_to(h)
		var reach:=ends[j]-p-carry
		if reach.length()>limit:carry+=reach-reach.limit_length(limit)
	pelvis.origin+=carry.limit_length(.24)
	sk.set_bone_global_pose(hip,pelvis)
	for j in 2:
		var a:=legs[j]
		var k:=sk.find_bone("shin.L" if j==0 else "shin.R")
		var h:=sk.find_bone("hock.L" if j==0 else "hock.R")
		var thigh:=sk.get_bone_global_pose(a)
		var knee:=sk.get_bone_global_pose(k)
		var ankle:=sk.get_bone_global_pose(h)
		var up:=knee.origin-thigh.origin
		var low:=ankle.origin-knee.origin
		var delta:=ends[j]-thigh.origin
		var axis:=delta.normalized()
		var pole:=up.slide(axis)
		if pole.length_squared()<.0000001:continue
		var length:=clampf(delta.length(),absf(up.length()-low.length())+.00001,up.length()+low.length()-.00001)
		var along:=(up.length_squared()-low.length_squared()+length*length)/(2.*length)
		var bend:=sqrt(maxf(0.,up.length_squared()-along*along))
		var link:=axis*along+pole.normalized()*bend
		thigh.basis=Basis(Quaternion(up.normalized(),link.normalized()))*thigh.basis
		knee.origin=thigh.origin+link
		knee.basis=Basis(Quaternion(low.normalized(),(axis*length-link).normalized()))*knee.basis
		ankle.origin=thigh.origin+axis*length
		sk.set_bone_global_pose(a,thigh)
		sk.set_bone_global_pose(k,knee)
		sk.set_bone_global_pose(h,ankle)

# The first sample (180) in the grizzly reel is a neutral stance.
# Samples 181 and 247 are two ticks apart across the 68-tick cyclic gait.
var grizzly_first:Array[Transform3D]=[]
func _sample_grizzly(phase:float)->void:
	var tick:=fposmod(phase*68.-1.,68.)
	if tick<=66.:
		player.seek((181.+tick)/60.,true)
		return
	if grizzly_first.is_empty():
		player.seek(181./60.,true)
		for bone in mountain_skin.get_bone_count():
			grizzly_first.append(mountain_skin.get_bone_pose(bone))
	player.seek(247./60.,true)
	for bone in grizzly_first.size():
		var last:=mountain_skin.get_bone_pose(bone)
		mountain_skin.set_bone_pose(bone,last.interpolate_with(grizzly_first[bone],(tick-66.)*.5))

# Stance travel in holder space, measured from the planted hind and fore toes.
# Project the stride with the same scene camera as the combatants.
func _step_span(b)->float:
	var dir:=Vector3(sin(holder.rotation.y),0.,cos(holder.rotation.y))
	var stride:=1.092 if d.id=="BrownBear" else 1.95
	var line:Vector2=b._project_actor_point(d.v,dir*stride)-b._project_actor_point(d.v,Vector3.ZERO)
	return maxf(line.length(),8.)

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
			var turn:=smoothstep(.54,.97,release_age/release_span) if release_age<release_span else 1.
			holder.rotation.y=rotate_toward(holder.rotation.y,heading,float(beat[3])*dt*turn)
	var index:=0
	var phase:=0.
	var local_bear:float=age
	var timeline:bool=d.id in TIMELINE
	var change:bool=method!=previous_move or (method in ["attack","skill"] and age+.01<last_action_age)
	if change and method=="attack":attack_side=-attack_side
	last_action_age=age
	var hit_at:=maxf(contact,.01)
	var wind:float=minf(beat[2],hit_at*.72)
	if method=="walk":
		index=1
		if dt>0. and dist<45.:
			var span_px:=float(FOREST[d.id][1])
			if in_squad and b!=null and d.id in ["BrownBear","Wolf"] and clock-recoil_at<2.8:
				span_px=_step_span(b)
				if change:d.step=.105 if d.id=="BrownBear" else .875
			d.step=fposmod(d.step+dist/span_px,1.)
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
		if release_age<release_span:blend_seconds=release_span
		if method=="hit":impact_accents=clock
		previous_move=method
		last_clip_index=index
	if not accents.is_empty():
		for i in accents:mountain_skin.set_bone_pose(i,accents[i])
		accents.clear()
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
		if method=="idle" and d.id!="Tiger":phase=fposmod(phase+rest_phase,1.)
	elif index==2:
		var local:=age
		if method=="attack" and duration>hit_at+.1:
			var hold:float=DRIVE[d.id][3]
			if age>hit_at:
				local=hit_at+maxf(0.,age-hit_at-hold)*(duration-hit_at)/(duration-hit_at-hold)
			elif d.id!="BrownBear":
				var t:=age/hit_at
				local=age*(.84+.16*t)
		local_bear=local
		phase=_split_phase(local,hit_at,duration,beat[0]/span)
	elif index==4:
		phase=_split_phase(age-hit_at+wind,wind,duration-hit_at+wind,beat[1]/span)
	if d.id=="Tiger" and method=="walk" and index==1 and clock-recoil_at>=1.83 and clock-recoil_at<2.8:
		seq=[582,57]
		span=57.
		phase=(clock-recoil_at-1.83)/.97
	var at:float=((float(seq[0]) if timeline else 0.)+span*clampf(phase,0.,1.))/60.
	if d.id=="BrownBear" and index==1:_sample_grizzly(phase)
	else:player.seek(at,true)
	if not blend_from.is_empty():
		var weight:=smoothstep(0.,blend_seconds,clock-blend_clock)
		if weight>=1.:blend_from.clear()
		else:
			for bone in blend_from.size():
				mountain_skin.set_bone_pose(bone,blend_from[bone].interpolate_with(mountain_skin.get_bone_pose(bone),weight))
	_body_weight(method,local_bear if method=="attack" and d.id=="BrownBear" else age,hit_at)
	if method=="attack" and d.id in PLANT and in_squad and b!=null:
		_brace_hind(b,change,age)
	elif release_age<release_span and d.id in PLANT and in_squad and b!=null and planted_hind.size()==2:
		_brace_hind(b,false,age)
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
	if d.id!="Tiger" and in_squad:
		if method=="attack" and age>hit_at:_return_detail((age-hit_at)/maxf(.01,duration-hit_at))
		elif method=="idle":_rest_detail(clock)
		elif method=="brace":
			if d.id=="Wolf":
				var catch:=smoothstep(.33,.43,age)*(1.-smoothstep(.44,.635,age))
				_accent("neck1",.103*catch)
				_accent("tail2",-.13*catch)
			elif d.id=="BrownBear":
				var settle:=smoothstep(.35,.50,age)*(1.-smoothstep(.52,.85,age))
				_accent("neck",.085*settle)
		elif method=="walk" and clock-recoil_at<2.8 and d.id in ["Wolf","BrownBear"]:
			var progress:=clampf((clock-recoil_at-1.83)/.97,0.,1.)
			var w:=smoothstep(.01,.19,progress)*(1.-smoothstep(.78,.99,progress))
			var stride:=sin(TAU*(d.step-.18))*w
			if d.id=="Wolf":
				_accent("neck1",.044*sin(TAU*(d.step*2.-.24))*w)
				_accent("tail2",0.,-.11*stride)
			else:
				_accent("neck",.037*sin(TAU*(d.step*2.-.13))*w,.049*stride)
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
	if king183:
		var f:=fposmod(clock*60.,119.)
		# Project stride on the actual camera plane, independently of screen and zoom.
		var yaw:float=holder.rotation.y
		if index==1 and dist<45. and dist>.001 and b!=null:
			var travel:Vector2=d.v.position-d.last
			yaw=b._ground_heading(d.rig.camera,travel)
			holder.rotation.y=yaw
			var origin2:Vector2=b._project_actor_point(d.v,holder.global_position)
			var front2:Vector2=b._project_actor_point(d.v,holder.to_global(Vector3.BACK))
			if is_equal_approx(walk_start,clock):king_distance=0.
			king_distance+=dist/maxf(1.,front2.distance_to(origin2))
			king_end_phase=fposmod(king_distance/.953,1.)
			king_walk_end=clock
			f=540.+36.*king_end_phase
		elif index==2:
			if age<swing_age:swing_index=(swing_index+1)%3
			f=120.+maxi(swing_index,0)*70.+minf(66.,60.*age)
		elif index in [3,4]:f=330.+minf(145.,age*60.)
		elif index==6:f=480.+minf(59.,age*60.)
		elif index==5:f=498.+minf(14.,age*60.)
		elif clock-king_walk_end<.12 and king_end_phase>.75:
			f=540.+36.*lerpf(king_end_phase,1.,smoothstep(0.,.12,clock-king_walk_end))
		if king_turn_valid and index==0 and direction.is_equal_approx(Vector2(100,0)):
			yaw=king_heading
		if king_turn_valid and index!=1:
			yaw=rotate_toward(king_heading,yaw,6.5*king_dt)
		king_heading=yaw
		king_turn_valid=true
		holder.rotation.y=yaw
		swing_age=age if index==2 else INF
		player.seek(f/60.,true)
		d.rig.pivot.hide()
		return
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
		if guard_art!=null:guard_art.clear_pose()
		player.seek(frame/60.,true)
		if guard_art!=null:guard_art.pose(clock,method,age,contact,swing_index)
		d.rig.pivot.hide()
		return
var throw_frame=-1.
var stand_in=false
func squad(b,u):
	if not guard_checked:
		guard_checked=true
		if not king183 and RIVER.has(d.id) and int(b.story_encounter.get("number",0)) in range(41,60) and b.stone.is_empty():
			var brush=preload("river_guard.gd").new()
			if brush.bind(holder,d.id,int(u.slot)):
				guard_art=brush
				if gate181:
					brush.color=Color("ffba46")
					gate_fx=preload("gate_fx181.gd").new()
					add_child(gate_fx)
					gate_fx.z_index=572
				add_child(brush)
			else:brush.free()
	var clock=b._effect_clock()
	var victim=int(u.victim)
	var dst=b.units[victim].feet if victim>=0 else u.feet-Vector2(100,0)
	if u.move=="idle" and b.river351!=null and b.river351.watching(int(u.slot)):
		var order=b.river351
		dst=Vector2(dst).lerp(b.units[order.mark].feet,smoothstep(.02,.38,b.elapsed-order.began))
	elif u.move=="idle":
		var defender:int=b._charge_preview_target(int(u.slot))
		if defender>=0:dst=b.units[defender].feet
	if d.id=="Archer" and b.line21.active:
		stand_in=true
		throw_frame=b.line21.shot(u.slot).draw_throw(u.feet,dst,u.age,u.get("visual_contact",.3),u.actor.duration,u.move)

	var off=Vector2.ZERO
	var age=clock-recoil_at
	var method=u.move
	if player!=null:duration=u.actor.duration
	if BEATS.has(d.id):
		var tap:float=u.get("tap_at",-INF)
		if tap>last_struck:
			last_struck=tap
			impact_accents=clock
	if age<(1.4 if king183 else 2.8) and not b.ended and not (method in ["attack","skill"]):
		off=(skid_entry+skid*_slide_fraction(age))*(guard_art.backstep(age) if guard_art!=null else (1.-smoothstep(1.83,2.8,age)))
		method="brace" if age<1.4 else ("idle" if age<1.83 else "walk")
	if DRIVE.has(d.id):
		var active:bool=age>=2.8 and not b.ended and method in ["walk","run","idle","attack","hit"]
		var sep:=_crowd(b,u,clock,active)
		var move:=Vector2.ZERO
		if method=="attack" and victim>=0:
			move=_drive(b,u,clock,u.get("visual_contact",.3),dst)
		if d.id!="Tiger" and not slot_phase_set:
			rest_phase=fposmod((float(u.slot)-b.ally_slots)*.382+float(DRIVE[d.id][0])*.013,1.)
			slot_phase_set=true
		if method=="attack":
			release_at=-INF
			release_age=INF
			swing_span=duration
			slide_back=move
		elif d.id!="Tiger":
			move=_finish_step(clock,method,active)
		elif active and slide_back.length_squared()>.01:
			slide_back=slide_back.lerp(Vector2.ZERO,1.-exp(-20.*maxf(clock-last_clock,0.)))
			move=slide_back
		else:slide_back=Vector2.ZERO
		off+=sep+move
		var since:float=clock-impact_accents
		if active and since>=0. and since<.2:
			off+=impact_dir*impact_size*(smoothstep(.0,.045,since)*(1.-smoothstep(.045,.19,since)))
		u.wild_plate=sep+move*Vector2(.36,.11)+(off-move-sep)*(.38 if active else 1.)
		d.v.z_index=int(d.v.position.y+off.y)
	ground_offset=Vector2.ZERO
	if DRIVE.has(d.id) and d.id!="Tiger" and age>=2.8 and method in ["idle","attack","hit"]:
		ground_offset=off-crowd
	# Keep the solo guard's brow clear of the timer and leave an arrow lane.
	if guard_art!=null:
		var lift:=Vector2.ZERO
		if b._asadal():
			if d.id=="Archer":lift=Vector2(0.,-23. if archer183 else -55.)
			elif b.units.size()==b.ally_slots+1:lift=Vector2(-12.,-29.)
			elif b.line21.rear>=b.ally_slots and b.units[b.line21.rear].hp>0:
				var delta_rear:Vector2=b.units[b.line21.rear].feet-u.feet
				if delta_rear.x>105. and delta_rear.x<210.:lift.x=-27.
		elif b.story_encounter.number==41:
			lift=Vector2(-12.,-29.)
		elif d.id=="Archer":
			lift.y=-8.
		elif b.story_encounter.number in [48,49] and d.id=="Shield":
			# Keep the front countdown out of the archer's lane even after changing cover.
			var rear:int=b.line21.rear
			if rear>=0 and b.units[rear].hp>0 and b.line21.phase==0:
				var gap:Vector2=b.units[rear].feet-u.feet
				var near:=smoothstep(42.,100.,gap.x)*(1.-smoothstep(85.,124.,absf(gap.y)))
				lift=Vector2(-39.,-12.)*near
		elif b.story_encounter.number in [42,43,44,46] and d.id=="Shield":
			# Offset this plate only if an upper spear closes across its left edge.
			for index in range(b.ally_slots,b.units.size()):
				var other=b.units[index]
				if other.slot==u.slot or other.hp<=0:continue
				var gap:Vector2=other.feet-u.feet
				var near:=smoothstep(8.,40.,-gap.x)*(1.-smoothstep(66.,96.,-gap.x))
				lift.x=maxf(lift.x,26.*near*smoothstep(50.,85.,-gap.y)*(1.-smoothstep(115.,149.,-gap.y)))
		u.wild_plate=off+lift
	u.visual_offset=off
	d.v.position+=off
	u.ring.position+=off-ground_offset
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
	in_squad=true
	sample(clock,method,u.age,u.get("visual_contact",.3),dst,b.effect_level<2 and not b.ended,b)

	in_squad=false
	ground_offset=Vector2.ZERO

func sample(clock,method,age,contact,dst,fx,b=null):
	var dt=maxf(0.,clock-last_clock)
	last_clock=clock
	king_dt=dt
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
	d.shade.position=feet-ground_offset
	d.shade.visible=fx and d.v.visible
	d.last=feet
	d.light.hide()
	d.ring.hide()
	d.arc.hide()
	if king183:
		if fx and b!=null and not gone and king_staff>=0 and king_hand>=0:
			var grip:=king_skin.get_bone_global_pose(king_staff)
			var palm:=king_skin.get_bone_global_pose(king_hand)
			trial_fx.crown=b._project_actor_point(d.v,king_skin.to_global(grip*Vector3(0,.88,0)))
			trial_fx.hand=b._project_actor_point(d.v,king_skin.to_global(palm*Vector3(0,.07,0)))
		trial_fx.sync(b,feet,dst,method,clock,age,contact,fx and not gone,swing_index)
		return
	if mountain_vfx!=null:
		mountain_vfx.sample(method if fx else "",age,contact,feet,dst,clock-impact_at,impact_point)
	if wind_light!=null:
		wind_light.sync(b,d.v,fx and not gone and method=="skill" and marked_cast,age,contact)
	if chief_wave!=null:
		chief_wave.sync(b,d.v,clock,method,age,contact,fx and not gone,impact_at,impact_point,recoil_at,method=="skill" and marked_cast)
	if normal_material!=null:
		var quick:bool=method=="attack"
		if method in ["skill","attack"]:last_basic=quick
		d.arc.material=strike_material if quick else normal_material
		d.arc.z_index=579-z_index if quick else normal_z
		if not quick or age<contact-.125:trail_root=Vector2.ZERO
		if quick and fx:
			var hand:bool=d.id in ["Lynx","Tiger","BlackBear","BrownBear"]
			var joint:="mitt.L" if attack_side>0. else "mitt.R"
			if d.id=="BrownBear":joint="mitt.L" if age<contact*.81 else "mitt.R"
			if not hand:joint="face" if d.id=="Marten" else "head"
			var idx:=mountain_skin.find_bone(joint)
			contact_tip=feet+feet.direction_to(dst)*38.-Vector2(0,29)
			if idx>=0 and b!=null and b.has_method("_project_actor_point"):
				var local:=mountain_skin.get_bone_global_pose(idx)
				var pos:Vector2=b._project_actor_point(d.v,mountain_skin.to_global(local.origin))
				if pos.distance_squared_to(feet)<14400.:contact_tip=pos
	if gate_fx!=null:gate_fx.sync(b,d.v,guard_art,method,age,contact,dst,fx and not gone)
	if guard_art!=null:guard_art.sample(b,d.v,clock,method,age,contact,dst,fx and not gone)
	if fx:effects(clock,method,age,contact,dst,feet)

func effects(clock,method,time,contact,dst,feet):
	var power=d.grade
	var skill=method=="skill"
	var delta=time-contact
	var source=feet+feet.direction_to(dst)*(32.+power*7)-Vector2(0,22)
	dst-=Vector2(0,52 if method=="attack" and normal_material!=null else 37)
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
			elif guard_art!=null:
				pass # weapon path and projectile are rendered by river_guard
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

	var small:bool=last_basic and normal_material!=null
	var t=(clock-impact_at)/(.146 if small else (.233 if player!=null else .178))
	if t>=0. and t<1.:
		d.light.size=Vector2(72,64)*(.89+.23*power)*(.7+.59*t)
		if small:d.light.size*=.8
		d.light.position=impact_point-Vector2(0,52 if small else 37)-d.light.size*.5
		d.light.material.set_shader_parameter("age",t)
		d.light.show()
		if small:return
		disk(d,impact_point,.43*(1.-t),Vector2(105,50)*(.38+sqrt(t)),t*.58)

# A short curved stroke bridges the remaining gap. Freeze its start on contact.
func _trace_strike(target:Vector2,delta:float)->void:
	var broad:bool=d.id in ["BlackBear","BrownBear","Tiger"]
	var lead:=.105 if broad else .083
	if delta< -lead or delta>.11:return
	if delta<=.017 or trail_root==Vector2.ZERO:trail_root=contact_tip
	var diff:=target-trail_root
	var heading:=diff.normalized()
	var len:=clampf(diff.length(),22.,92.)
	var width:=60. if broad else 45.
	var box:=Vector2(len+10.,width)
	var end:=target+heading*4.
	d.arc.rotation=heading.angle()
	d.arc.size=box
	d.arc.position=end-Vector2(box.x,.5*box.y).rotated(d.arc.rotation)
	strike_material.set_shader_parameter("phase",clampf(1.+delta/lead,0.,1.))
	strike_material.set_shader_parameter("fade",smoothstep(-lead,-.025,delta)*(1.-smoothstep(.0,.077,delta)))
	strike_material.set_shader_parameter("side",attack_side)
	d.arc.show()

func forest_arc(origin_point,target,delta,big):
	var flight=.333 if big else (.166 if d.id=="ForestFox" else .233)
	var basic:bool=DRIVE.has(d.id) and not big
	if basic:
		_trace_strike(target,delta)
		return
	var fade:=.433
	if delta< -flight or delta>=fade:return
	var dir=(target-origin_point).normalized()
	var u=clampf(1.+delta/flight,0.,1.)
	var t=maxf(delta/fade,0.)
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
	if king183:trial_fx.hide()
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
