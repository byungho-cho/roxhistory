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
		if MOUNTAIN.has(id):
			for anim in player.get_animation_list():
				if anim!="RESET":reel=anim;break
			mountain_skin=scene.find_children("*","Skeleton3D",true,false)[0]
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

func forest_pose(method,age,clock,contact,dist,direction,b):
	var spec=FOREST[d.id]
	var index=0
	var phase=fposmod(clock,2.6)/2.6
	if method=="walk":
		index=1
		if d.id in ["Wolf","RedFox","ForestFox"] and clock-walk_start<.06:
			d.step=.026
		elif dist<45.:d.step=fposmod(d.step+dist/spec[1],1.)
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
	if d.id=="ForestFox":
		if index==0: phase=fposmod(clock,3.)/3.
		elif index==2: phase=.366*age/maxf(.01,contact)
		elif index in [3,4]:
			index=3 if age<contact-.333 else 4
			phase=age/maxf(.01,contact-.333) if index==3 else (age-contact+.333)/1.433
	if d.id in TIMELINE:
		if index==0:phase=fposmod(clock,3.)/3.
		elif index==2:phase=.337*age/maxf(.01,contact)
		elif index in [3,4]:
			index=3 if age<contact-.4 else 4
			phase=age/maxf(.01,contact-.4) if index==3 else (age-contact+.4)/1.483
		var seq=SEGMENTS[index]
		if MOUNTAIN.has(d.id):
			if d.id=="Marten" and index in [3,4]:index=2
			seq=MOUNTAIN[d.id][index]
			if index==2:
				var hit={"Marten":32.,"BlackBear":28.,"BrownBear":85.}[d.id]
				var end=maxf(contact+.01,duration)
				phase=(hit*age/maxf(contact,.01) if age<=contact else hit+(seq[1]-hit)*(age-contact)/(end-contact))/seq[1]
			elif index==4:
				phase=(age-contact+.4)/.4*24./89. if age<=contact else (24.+65.*(age-contact)/maxf(.01,duration-contact))/89.
			if previous_move!=method:
				blend_from.clear()
				if previous_move!="" and method in ["walk","idle","brace","attack","skill"]:
					for bone in mountain_skin.get_bone_count():blend_from.append(mountain_skin.get_bone_pose(bone))
				previous_move=method
				blend_clock=clock
		if d.id=="Tiger" and method=="walk" and clock-recoil_at>=1.83 and clock-recoil_at<2.8:
			seq=[582,57]
			phase=(clock-recoil_at-1.83)/.97
		if not player.is_playing():player.play(reel if reel!="" else ("Lynx" if d.id=="Lynx" else "Baekdu"))
		player.seek((seq[0]+seq[1]*clampf(phase,0.,1.))/60.,true)
		if not blend_from.is_empty():
			var weight=smoothstep(0.,.095,clock-blend_clock)
			if weight>=1.:blend_from.clear()
			else:
				for bone in blend_from.size():
					mountain_skin.set_bone_pose(bone,blend_from[bone].interpolate_with(mountain_skin.get_bone_pose(bone),weight))
		d.rig.pivot.hide()
		return
	var clip=clips[index]
	if player.current_animation!=clip:player.play(clip,.08 if index in [0,1,3] else 0.)
	player.seek(clampf(phase,0.,.999)*player.current_animation_length,true)
	d.rig.pivot.hide()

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
	if MOUNTAIN.has(d.id) or RIVER.has(d.id):duration=u.actor.duration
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
