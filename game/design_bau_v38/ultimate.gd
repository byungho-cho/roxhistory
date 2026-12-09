extends Node2D
const Arms=preload("res://design_bau_v38/basic/bau_fire_palms.gd")
const Stage=preload("res://scripts/combat_projection.gd")
const Quake=preload("res://design_bau_v38/ultimate_field/Fire-Quake.gd")
const Orb=preload("res://design_bau_v38/basic/Bau-Orb-Impact-FX.gd")
var lab
const variant:=0
const mode:=1
var quake
var plumes:Array[Polygon2D]=[]
var ground_plane:=Node2D.new()
var ground_cracks:=Node2D.new()
var age:=-1.
var prev:=-1.
var props:Array[Node3D]=[]
var source_mesh:MeshInstance3D
var rest_totem:Transform3D
var center:=Vector3.ZERO
var anchor:=Vector3.ZERO
var last_hand:=Vector3.ZERO
var aabb_size:=Vector3.ZERO
var dim:ColorRect
var color_hot:=Color(1.,.93,.65)
var color_fire:=Color(1.,.39,.045)
var blooms:Array=[]
var vortex:=Polygon2D.new()
var vortex_mat:=ShaderMaterial.new()
var rocks:Array[Node3D]=[]
var sites:Array[Vector3]=[]
var dusts:Array=[]
var direction:=Vector3.FORWARD
var clip_shader:=Shader.new()
var max_spinner_center_error:=0.
var render_scale:=1.
var earth_wave:=Polygon2D.new()
var earth_mat:=ShaderMaterial.new()
var fire_ring:=Polygon2D.new()
var ring_mat:=ShaderMaterial.new()

func spinner_basis(t:float)->Basis:
	# Local Y is the totem's long axis. Lay it along X, then spin on world Y.
	var clock:=minf(t,1.68)
	if t>1.68:
		var u:=clampf((t-1.68)/.12,0.,1.);clock+=.12*(u-.5*u*u)
	var spin:=Basis(Vector3.UP,(clock-.66)*28.)*Basis(Vector3.FORWARD,PI*.5)
	return spin.slerp(Basis(Vector3.UP,.55),gain(t,1.80,2.08))

func make_rock(seed_id:int=0)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v:Array[Vector3]=[]
	# Broad broken faces with narrow bevel shoulders, not sharp upright splinters.
	for ring in 4:
		for i in 7:
			var angle:=TAU*float(i)/7.+.045*sin(seed_id*2.1+i*.9)
			var profile:float=[.42,.57,.42,.055][ring]
			var rad:=profile*(1.+.11*sin(i*2.7+seed_id*3.1))
			var height:float=[0.,.13,.63,1.04][ring]
			var top_cut:=.09*cos(angle+.7*seed_id)*float(ring)/3.
			v.append(Vector3(cos(angle)*rad+.055*ring/3.,height+top_cut,sin(angle)*rad*.86))
	for ring in 3:
		for i in 7:
			var a:=ring*7+i;var b:=ring*7+(i+1)%7;var c:=(ring+1)*7+(i+1)%7;var d:=(ring+1)*7+i
			for j in [a,b,c,a,c,d]:st.add_vertex(v[j])
	for i in 7:
		st.add_vertex(Vector3(.055,1.065,0.));st.add_vertex(v[21+i]);st.add_vertex(v[21+(i+1)%7])
	st.generate_normals();return st.commit()

func setup(owner_lab):
	lab=owner_lab;z_index=610
	for m in lab.model.find_children("*","MeshInstance3D",true,false):
		if String(m.name).begins_with("Totem ") and not String(m.name).contains("tie"):source_mesh=m
	assert(source_mesh!=null)
	rest_totem=lab.rig.get_bone_global_rest(lab.rig.find_bone("Totem"))
	render_scale=lab.render_viewport.size.x/960.0
	center=lab.approved._ground_target()
	direction=(center-lab.actor.position).normalized()
	var side:=direction.cross(Vector3.UP)
	for i in 3:sites.append(lab.actor.position.lerp(center,.22+.24*i)+side*(.035 if i%2==0 else -.035))
	sites.append(center)
	clip_shader.code="""
shader_type spatial;
render_mode cull_back;
uniform sampler2D albedo_tex:source_color;
uniform bool textured=true;
uniform bool clip_floor=true;
uniform float flame_emission=1.;
uniform bool stone_surface=false;
uniform bool wood_surface=false;
uniform bool has_normal=false;
uniform sampler2D normal_tex:hint_normal;
uniform mat4 wood_to_local=mat4(1.);
uniform vec4 tint:source_color=vec4(1.);
varying vec3 world_pos;
varying vec3 rock_pos;
varying vec3 stone_normal;
varying vec3 wood_pos;
varying vec3 wood_n;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;rock_pos=VERTEX;stone_normal=MODEL_NORMAL_MATRIX*NORMAL;wood_pos=(wood_to_local*vec4(VERTEX,1.)).xyz;wood_n=mat3(wood_to_local)*NORMAL;}
float hash3(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float rock_noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1)),f.x),f.y),f.z);}
void fragment(){
 if(clip_floor && world_pos.y<.018){discard;}
 vec4 tex=textured?texture(albedo_tex,UV):vec4(1.);
 ALBEDO=tex.rgb*tint.rgb;ROUGHNESS=.82;
 if(wood_surface){
  float a=atan(wood_pos.z,wood_pos.x+.00001);
  float drift=rock_noise(vec3(a*2.,wood_pos.y*1.7,0.));
  float fibre=sin(a*41.+drift*6.+wood_pos.y*.7)*.5+.5;
  float grain=rock_noise(vec3(wood_pos.x*95.,wood_pos.y*6.,wood_pos.z*95.));
  float paint=smoothstep(.43,.67,(tex.r-tex.g)/max(.08,tex.r));
  float cap=smoothstep(.65,.95,abs(normalize(wood_n).y));
  float subtle=mix(fibre,.5,cap*.9);
  vec3 timber=tex.rgb*tint.rgb*mix(.94,1.04,subtle)*mix(.95,1.03,grain);
  vec3 pigment=vec3(.24,.072,.028)*mix(.83,1.14,grain);
  ALBEDO=mix(timber,pigment,paint*.78);
  ROUGHNESS=mix(.75,.91,paint)+grain*.04;
  SPECULAR=.26;
  vec3 detail=vec3((subtle-.5)*.035,(grain-.5)*.018,1.);
  NORMAL_MAP=has_normal?mix(texture(normal_tex,UV).rgb,detail*.5+.5,.23):detail*.5+.5;
  NORMAL_MAP_DEPTH=.65;
 }
 if(stone_surface){
  float coarse=rock_noise(rock_pos*3.2);
  float grain=rock_noise(rock_pos*43.);
  float bed=sin(rock_pos.y*19.+coarse*1.8)*.5+.5;
  vec3 sandstone=tint.rgb*mix(.91,1.08,coarse)*mix(.975,1.025,grain);
  float top=smoothstep(.65,.82,rock_pos.y);
  sandstone=mix(sandstone,vec3(.91,.75,.49),top*.27);
  float facet=clamp(dot(normalize(stone_normal),normalize(vec3(-.6,1.,.4)))*.5+.5,0.,1.);
  float foot=smoothstep(.0,.24,rock_pos.y);
  ALBEDO=sandstone*mix(.73,1.12,facet)*mix(.84,1.,foot)*mix(.975,1.025,bed);ROUGHNESS=.82;SPECULAR=.22;
 }

 EMISSION=stone_surface?ALBEDO*.045:vec3(.8,.10,.005)*(.13+exp(-max(world_pos.y,0.)*8.)*.4)*flame_emission;
}
"""
	for i in 5:
		var root_prop:=Node3D.new();lab.actor.get_parent().add_child(root_prop)
		var mesh:=MeshInstance3D.new();mesh.mesh=source_mesh.mesh
		root_prop.add_child(mesh);mesh.transform=rest_totem.affine_inverse()
		# Centre the geometry itself, not the old attachment point or an end cap.
		var bounds:=AABB();var first:=true
		for surface in mesh.mesh.get_surface_count():
			var array:=mesh.mesh.surface_get_arrays(surface)
			for vertex in array[Mesh.ARRAY_VERTEX]:
				var point:Vector3=mesh.transform*vertex
				if first:bounds=AABB(point,Vector3.ZERO);first=false
				else:bounds=bounds.expand(point)
		mesh.position-=bounds.get_center()
		for j in mesh.mesh.get_surface_count():
			var original=mesh.mesh.surface_get_material(j)
			var mat:=ShaderMaterial.new();mat.shader=clip_shader
			mat.set_shader_parameter("albedo_tex",original.albedo_texture)
			mat.set_shader_parameter("textured",original.albedo_texture!=null)
			mat.set_shader_parameter("tint",original.albedo_color)
			mat.set_shader_parameter("wood_surface",true)
			mat.set_shader_parameter("wood_to_local",rest_totem.affine_inverse())
			mat.set_shader_parameter("has_normal",original.normal_texture!=null)
			if original.normal_texture!=null:mat.set_shader_parameter("normal_tex",original.normal_texture)
			mat.set_shader_parameter("flame_emission",.055)
			mesh.set_surface_override_material(j,mat)
		root_prop.hide();props.append(root_prop)
	var rock_meshes:Array[ArrayMesh]=[make_rock(0),make_rock(1),make_rock(2),make_rock(3)]
	for i in 44:
		var rock:=MeshInstance3D.new();rock.mesh=rock_meshes[i%4]
		var mat:=ShaderMaterial.new();mat.shader=clip_shader;mat.set_shader_parameter("textured",false)
		mat.set_shader_parameter("tint",Color(.73+fmod(i*.13,.08),.52+fmod(i*.07,.075),.29+fmod(i*.09,.065)))
		mat.set_shader_parameter("flame_emission",0.)
		mat.set_shader_parameter("stone_surface",true)
		rock.material_override=mat;lab.actor.get_parent().add_child(rock);rock.hide();rocks.append(rock)
	dim=ColorRect.new();dim.color=Color(0,0,0,0);dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lab.view.background.add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 4:
		var bloom=Orb.new();add_child(bloom);blooms.append(bloom)
		if i==3:
			var burst_shader:Shader=bloom.bloom_mat.shader
			burst_shader.code=burst_shader.code.replace("vec3(.96,.17,.045)","vec3(.68,.34,.10)").replace("band*.98","band*.28").replace("wash*.74","wash*.40")
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
render_mode unshaded;
varying vec2 loc;
uniform float sec;
uniform float opacity;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 p=loc/335.;float r=length(p);float a=atan(p.y,p.x+.0001);
 float n=noise(vec2(a*7.-sec*19.,r*25.+sec*3.));
 float n2=noise(p*32.+vec2(sec*6.,-sec*5.));
 float shear=sin(a*4.-sec*17.+r*15.+n*2.4);
 float stream=pow(max(0.,shear),5.);
 float wave=pow(max(0.,sin(r*18.-sec*17.+n*2.)),5.);
 float front=clamp((sec-.58)*1.3,.0,1.03);
 float spread=1.-smoothstep(front-.04,front+.09,r);
 float outer=1.-smoothstep(.92,1.15,r);
 float inner=smoothstep(.04,.19,r);
 float alpha=(stream*(.13+.34*n2)+wave*(.08+.19*n))*inner*outer*spread*opacity;
 vec3 col=mix(vec3(.92,.08,.004),vec3(1.,.51,.025),clamp(n2+stream*.4,0.,1.));
 col=mix(col,vec3(1.,.91,.49),pow(n2,4.)*.65);
 COLOR=vec4(col,alpha);
}
"""
	vortex_mat.shader=shader;vortex.material=vortex_mat
	vortex.polygon=PackedVector2Array([Vector2(-400,-400),Vector2(400,-400),Vector2(400,400),Vector2(-400,400)])
	add_child(vortex);vortex.hide()
	for i in 4:
		var puff:=Polygon2D.new();var mat:=ShaderMaterial.new();var sh:=Shader.new()
		sh.code="""
shader_type canvas_item;render_mode unshaded;varying vec2 loc;
uniform float sec;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 float u=clamp(sec/.9,0.,1.);vec2 p=loc/65.;p.y+=u*.45;
 float cloud=n(p*4.+vec2(0,sec*1.5))*.65+n(p*10.-sec*2.)*.35;
 float shape=exp(-p.x*p.x/(.12+u*.8)-p.y*p.y/(.08+u*.55));
 float alpha=shape*smoothstep(.26,.63,cloud)*smoothstep(0.,.04,sec)*(1.-smoothstep(.25,.9,sec));
 vec3 col=mix(vec3(.60,.42,.22),vec3(.87,.69,.44),cloud);
 COLOR=vec4(col,alpha*.30);
}
"""
		mat.shader=sh;puff.material=mat;puff.polygon=PackedVector2Array([Vector2(-90,-110),Vector2(90,-110),Vector2(90,40),Vector2(-90,40)])
		add_child(puff);puff.hide();dusts.append(puff)
	var earth_shader:=Shader.new()
	earth_shader.code="""
shader_type canvas_item;render_mode unshaded;
varying vec2 loc;uniform float sec;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 p=vec2(loc.x,loc.y/.40);float r=length(p);float a=atan(p.y,p.x+.00001);
 float u=clamp(sec/.7,0.,1.);float move=1.-pow(1.-clamp(sec/.48,0.,1.),2.7);
 float noise=n(p*.065+sec)*.7+n(p*.19-sec)*.3;
 float front=exp(-pow((r-(16.+move*212.))/(5.+14.*u),2.));
 float broken=smoothstep(.20,.75,noise+.15*sin(a*9.));
 float dust=front*broken*(1.-u)*.36;
 float scar=exp(-r*r/3800.)*(.5+.5*noise)*smoothstep(0.,.04,sec)*(1.-smoothstep(.30,.70,sec));
 vec3 c=mix(vec3(.37,.24,.10),vec3(.86,.65,.33),noise);
 COLOR=vec4(c,max(dust,scar*.16));
}
"""
	earth_mat.shader=earth_shader;earth_wave.material=earth_mat
	earth_wave.polygon=PackedVector2Array([Vector2(-260,-120),Vector2(260,-120),Vector2(260,120),Vector2(-260,120)])
	add_child(earth_wave);earth_wave.hide()

	var ring_shader:=Shader.new()
	ring_shader.code="""
shader_type canvas_item;render_mode unshaded;
varying vec2 loc;uniform float sec;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 p=vec2(loc.x,loc.y/.40);float a=atan(p.y,p.x+.0001);float r=length(p);
 float grow=1.-pow(1.-clamp(sec/.16,0.,1.),3.);
 float radius=24.+grow*132.;
 float turbulence=n(vec2(a*7.,sec*10.));
 float fine=n(vec2(a*19.-sec*13.,r*.16+sec*6.));
 float ragged=radius+(turbulence-.5)*12.+sin(a*13.)*2.;
 float distance=abs(r-ragged);
 float rim=exp(-distance/(2.3+fine*4.));
 float hot=exp(-distance/1.4)*(.45+.55*fine);
 float flames=exp(-distance/(7.+turbulence*9.))*smoothstep(.28,.76,fine)*.48;
 float life=smoothstep(.0,.035,sec)*(1.-smoothstep(.42,.70,sec));
 vec3 color=mix(vec3(.91,.12,.006),vec3(1.,.52,.035),clamp(fine+rim*.25,0.,1.));
 color=mix(color,vec3(1.,.93,.55),hot*.75);
 COLOR=vec4(color,(rim*.62+hot*.35+flames)*life);
}
"""
	ring_mat.shader=ring_shader;fire_ring.material=ring_mat
	fire_ring.polygon=PackedVector2Array([Vector2(-205,-100),Vector2(205,-100),Vector2(205,100),Vector2(-205,100)])
	add_child(fire_ring);fire_ring.hide()

	var plume_shader:=Shader.new()
	plume_shader.code="""
shader_type canvas_item;render_mode unshaded;varying vec2 loc;
uniform float sec;uniform float span;uniform float thickness;uniform float opacity;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 float y=clamp(loc.y/max(span,1.),0.,1.);
 float drift=(n(vec2(y*5.8,sec*6.))-.5)*thickness*1.05+sin(y*10.-sec*15.)*thickness*.12;
 float x=abs(loc.x-drift)/max(thickness*(.25+.65*sin(y*3.14159)),1.);
 float f=n(vec2(loc.x*.13,y*12.-sec*20.));
 float g=n(vec2(loc.x*.25,y*27.-sec*32.));
 float body=exp(-x*x*3.)*smoothstep(.18,.78,f*.7+g*.3);
 float edge=exp(-x*x*.7)*f*.22;
 float ends=smoothstep(0.,.08,y)*(1.-smoothstep(.77,1.,y));
 vec3 c=mix(vec3(.83,.07,.003),vec3(1.,.48,.035),f);
 c=mix(c,vec3(1.,.90,.38),pow(g,4.)*.7);
 COLOR=vec4(c,(body*.85+edge)*ends*opacity);
}
"""
	for i in 4:
		var plume:=Polygon2D.new();var mat:=ShaderMaterial.new();mat.shader=plume_shader;plume.material=mat
		add_child(plume);plume.hide();plumes.append(plume)

	ground_plane.name="GroundFX_Below3D"
	lab.effects.under.add_child(ground_plane)
	# All have equal canvas Z: sibling order keeps the entire ground pass below the 3D texture.
	fire_ring.reparent(ground_plane,false);fire_ring.z_index=0
	earth_wave.reparent(ground_plane,false)
	for dust in dusts:dust.reparent(ground_plane,false)
	ground_cracks.name="Fissures_AboveRing_Below3D"
	ground_plane.add_child(ground_cracks);ground_cracks.z_index=0
	ground_cracks.draw.connect(func():
		if false:ground_fissures(px(center),age-2.30)
	)
	quake=Quake.new();ground_plane.add_child(quake)
	quake.configure(px(center),Vector2(960,540),lab.view.background)
	quake.add_target(lab.approved.target_pixel()-px(center));quake.hide()

func hand(side:String)->Vector3:
	return lab.rig.to_global(lab.rig.get_bone_global_pose(lab.rig.find_bone("Hand."+side)).origin)
func px(p:Vector3)->Vector2:return lab.camera.unproject_position(p)/render_scale
func curve(a:Vector3,b:Vector3,t:float,lift:float)->Vector3:
	return a.lerp(b,t)+Vector3.UP*sin(PI*t)*lift
func gain(t:float,a:float,b:float)->float:return smoothstep(a,b,t)
func impulse(t:float,a:float,b:float,c:float)->float:return gain(t,a,b)*(1.-gain(t,b,c))

func pose(t:float):
	var rig:Skeleton3D=lab.rig
	Arms.blend=gain(t,0.,.16)*(1.-gain(t,2.45,2.92))
	var wind:=gain(t,.02,.30)*(1.-gain(t,.40,.52))
	var push:=gain(t,.40,.51)*(1.-gain(t,.72,1.1))
	var summon:=gain(t,1.28,1.55)*(1.-gain(t,1.66,1.86)) if variant==1 else 0.
	var slam:=gain(t,1.68,1.86)*(1.-gain(t,2.12,2.55)) if variant==1 else 0.
	var final_lift:=gain(t,1.80,2.08)*(1.-gain(t,2.18,2.30)) if variant==0 else 0.
	var final_slam:=gain(t,2.18,2.30)*(1.-gain(t,2.60,2.90)) if variant==0 else 0.
	var b:=rig.find_bone("Hips");var p:=rig.get_bone_global_pose(b)
	p.origin.y-=.075*wind+.12*summon+.06*final_lift+.13*final_slam
	p.basis=Basis(Vector3.UP,-.10*wind+.11*push)*p.basis
	rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
	b=rig.find_bone("Spine");p=rig.get_bone_global_pose(b)
	p.basis=Basis(Vector3.RIGHT,-.13*wind+.14*summon-.16*slam+.11*push-.10*final_lift+.22*final_slam)*p.basis
	rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
	b=rig.find_bone("Chest");p=rig.get_bone_global_pose(b)
	p.basis=Basis(Vector3.UP,-.28*wind+.27*push)*p.basis
	rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
	var right:=Vector3(-.31,.05,.05).lerp(Vector3(-.19,.49,-.22),gain(t,.02,.25))
	right=right.lerp(Vector3(-.17,.35,.65),gain(t,.40,.51))
	right=right.lerp(Vector3(-.22,.13,.30),gain(t,.71,1.12))
	var left:=Vector3(.29,.09,.08).lerp(Vector3(.20,.27,.29),gain(t,.02,.30))
	if variant==0:
		var orbit:=clampf((t-.70)/1.13,0.,1.)*TAU
		left+=Vector3(.045*cos(orbit),.04*sin(orbit),.02*sin(orbit))*gain(t,.65,.8)*(1.-gain(t,1.82,1.98))
		right=right.lerp(Vector3(-.25,.84,.12),final_lift).lerp(Vector3(-.22,-.01,.53),final_slam)
		left=left.lerp(Vector3(.25,.84,.12),final_lift).lerp(Vector3(.22,-.01,.53),final_slam)
	else:
		var waves:=0.
		for h in [.62,.90,1.18]:waves+=impulse(t,h-.10,h+.03,h+.18)
		right+=Vector3(0,.16,-.09)*waves
		left+=Vector3(0,.14,-.06)*waves
		right=right.lerp(Vector3(-.22,-.02,.31),summon).lerp(Vector3(-.26,.86,.15),slam)
		left=left.lerp(Vector3(.22,-.02,.31),summon).lerp(Vector3(.26,.86,.15),slam)
	Arms.arm(rig,"R",right);Arms.arm(rig,"L",left)
	var tot:=rig.find_bone("Totem")
	rig.set_bone_global_pose(tot,rig.get_bone_global_pose(b)*rig.get_bone_global_rest(b).affine_inverse()*rest_totem)
	rig.force_update_all_bone_transforms()

func swirl_point(t:float)->Vector3:
	var fixed:=center+Vector3.UP*.24
	if t<.66:return curve(anchor,fixed,pow(clampf((t-.48)/.18,0.,1.),.72),.25)
	if t>=1.80:
		var height:=lerpf(.24,2.10,gain(t,1.80,2.08))
		if t>=2.18:height=lerpf(2.10,.91,pow(clampf((t-2.18)/.12,0.,1.),3.))
		return center+Vector3.UP*height
	return fixed

func eruption_time(i:int)->float:return [.62,.90,1.18,1.86][i]
func event_times()->Array:return [.86,1.19,1.52,2.30] if variant==0 else [.62,.90,1.18,1.86]
func tip(t:float,side:float)->Vector3:
	return swirl_point(t)+spinner_basis(t)*Vector3(0,side*.72,0)

func sample(t:float,target:Vector3,origin:Vector3)->void:
	center=target
	direction=origin.direction_to(target)
	sites.clear()
	for i in 3:sites.append(origin.lerp(center,.22+.24*i))
	sites.append(center)
	base_sample(t)
	quake.visible=t>=2.30 and t<3.
	if quake.visible:
		quake.modulate.a=1.-gain(t,2.80,3.)
		quake.present(px(center),(t-2.30)*2.8)
	ground_cracks.queue_redraw()
	queue_redraw()

func base_sample(t:float):
	age=t
	if age<0.:prev=-1.
	lab._set_pose("Bau_Planted_Idle_loop",fposmod(maxf(t,0.),2.8))
	for prop in props:prop.hide()
	for rock in rocks:rock.hide()
	for prop in props:
		var mesh:MeshInstance3D=prop.get_child(0)
		for i in mesh.mesh.get_surface_count():mesh.get_surface_override_material(i).set_shader_parameter("clip_floor",variant==1)
	for m in lab.model.find_children("*","MeshInstance3D",true,false):
		if String(m.name).begins_with("Totem"):m.show()
	if t>=0.:
		pose(t)
		var hide_back:=t>=.12 and t<2.92
		for m in lab.model.find_children("*","MeshInstance3D",true,false):
			if String(m.name).begins_with("Totem"):m.visible=not hide_back
		last_hand=hand("R")
		if t<.48:anchor=last_hand
		var prop:=props[0]
		if variant==0:
			if t>.18 and t<2.90:
				prop.show();prop.global_position=last_hand if t<.48 else swirl_point(t)
				prop.basis=spinner_basis(t)
				var size:=lerpf(1.25,1.60,gain(t,1.80,2.08)) if t>=.66 else lerpf(.79,1.25,gain(t,.48,.66))
				prop.scale=Vector3.ONE*size*(1.-gain(t,2.55,2.90))
				if t>=.66 and t<1.80:max_spinner_center_error=maxf(max_spinner_center_error,prop.global_position.distance_to(center+Vector3.UP*.24))
		else:
			var side:=direction.cross(Vector3.UP)
			for i in 4:
				var impact:=eruption_time(i);var u:=clampf((t-(impact-.095))/.095,0.,1.)
				var q:=props[i]
				if t>impact-.095 and t<impact+.85:
					var size:=.94 if i<3 else 2.6
					var rise:=1.-pow(1.-u,3.)
					var sink:=gain(t,impact+.45,impact+.85)
					q.show();q.scale=Vector3.ONE*size
					q.basis=Basis(side,-.24)*Basis(Vector3.UP,atan2(direction.x,direction.z))
					q.scale=Vector3.ONE*size
					q.global_position=sites[i]+Vector3.UP*lerpf(-size*.68,size*.39,rise)*(1.-sink)-Vector3.UP*size*.7*sink+direction*(.17 if i<3 else .38)*rise
				var count:=8 if i<3 else 20
				var offset:=i*8
				for j in count:
					var rock:=rocks[offset+j];var dt:=t-impact
					if dt<-.07 or dt>.93:continue
					var a:=j*2.39996;var r:=.22+fmod(j*.29,.55)
					var big:=1. if i<3 else 1.9
					var lift:=gain(dt,-.07,.07)*(1.-gain(dt,.15,.93))
					rock.show();rock.global_position=sites[i]+Vector3(cos(a),0,sin(a))*r*big+direction*.12
					rock.position.y=(-.38+.41*lift+sin(PI*clampf((dt+.07)/.85,0.,1.))*.22*big)*.5
					rock.rotation=Vector3(.26*sin(a),a,-.31*cos(a))
					rock.scale=Vector3(.24+fmod(j*.31,.15),.36+fmod(j*.23,.38),.25+fmod(j*.27,.13))*big*.5
	if variant==0 and t>=2.30 and t<3.:
		var dt:=t-2.30
		for j in 16:
			var rock:=rocks[j];var a:=j*2.39996;var r:=.20+dt*(.8+fmod(j*.3,.6))
			rock.show();rock.global_position=center+Vector3(cos(a)*r,maxf(-.1,dt*(1.6+fmod(j*.23,.7))-3.4*dt*dt),sin(a)*r)
			rock.rotation=Vector3(a+dt*4.,a,dt*2.);rock.scale=Vector3(.11,.10,.13)*(1.-gain(dt,.40,.68))
	vortex.visible=t>=.60 and t<2.22 and variant==0
	if vortex.visible:
		vortex.position=px(center)+Vector2(0,-18);vortex.scale=Vector2(1.,.42)
		vortex_mat.set_shader_parameter("sec",t)
		vortex_mat.set_shader_parameter("opacity",gain(t,.60,.76)*(1.-gain(t,1.90,2.22)))
	var hits:Array=event_times()
	for i in blooms.size():
		var since:=t-float(hits[i]);var bloom=blooms[i]
		bloom.veil.hide();bloom.bloom.visible=t>=0. and since>=0. and since<.61
		if bloom.bloom.visible:
			bloom.bloom.position=(px(center)+Vector2(0,-24 if i<3 else -3)) if variant==0 else px(sites[i])
			bloom.bloom.scale=Vector2.ONE*(1.1 if i<3 else (3.8 if variant==0 else 3.1))
			bloom.bloom_mat.set_shader_parameter("sec",since)
	for i in dusts.size():
		var dust:Polygon2D=dusts[i];var since:=t-(2.30 if variant==0 else eruption_time(i))
		dust.visible=(variant==1 or i==3) and t>=0. and since>=0. and since<.9
		if dust.visible:
			dust.position=px(sites[i]);dust.scale=Vector2.ONE*(.55 if i<3 else 1.7)
			dust.material.set_shader_parameter("sec",since)
	earth_wave.visible=variant==0 and t>=2.30 and t<3.
	if earth_wave.visible:earth_wave.position=px(center);earth_mat.set_shader_parameter("sec",t-2.30)
	fire_ring.visible=variant==0 and t>=2.30 and t<3.
	if fire_ring.visible:fire_ring.position=px(center);ring_mat.set_shader_parameter("sec",t-2.30)
	queue_redraw()

func ribbon(points:PackedVector2Array,width:float,alpha:float):
	if points.size()<2:return
	for layer in 3:
		var w:float=width*[2.4,1.1,.30][layer]
		var col:Color=[Color(1,.19,.015,.12*alpha),Color(1,.46,.035,.68*alpha),Color(1,.95,.72,.92*alpha)][layer]
		for i in range(1,points.size()):
			var v:=float(i)/float(points.size()-1);draw_line(points[i-1],points[i],col,w*pow(v,.7)+.25,true)

func arc_line(c:Vector2,radius:float,a:float,b:float,width:float,alpha:float,flatten:=.36):
	var pts:=PackedVector2Array()
	for i in 48:
		var angle:=lerpf(a,b,float(i)/47.);pts.append(c+Vector2(cos(angle)*radius,sin(angle)*radius*flatten))
	ribbon(pts,width,alpha)

func burst(c:Vector2,t:float,power:float):
	if t<0. or t>.70:return
	var u:=clampf(t/.70,0.,1.);var fade:=pow(1.-u,1.6)
	var grow:=1.-pow(1.-clampf(t/.21,0.,1.),3.)
	for j in 3:
		arc_line(c+Vector2(0,7),grow*(26.+j*12.)*power,-PI,PI,(3.-j*.8)*power,fade*.65)
	for i in 24:
		var a:=i*2.39996;var velocity:=Vector2(cos(a)*(.55+fmod(i*.37,1.)),sin(a)*.50-.36)
		var p:=c+velocity*t*135.*power+Vector2(0,t*t*70.)
		draw_line(p-velocity*(5.+power*3.)*(1.-u),p,Color(1.,.48+.4*fmod(i*.53,1.),.10,fade),1.1*power,true)
	for i in 7:
		var a:=i*2.399;var p:=c+Vector2(cos(a)*37.*t*power,sin(a)*12.*t*power-12.*t)
		draw_circle(p,7.*power*sqrt(u),Color(.40,.27,.13,.045*fade))


func seam(a:Vector2,b:Vector2,width:float,life:float):
	if a.distance_to(b)<.3:return
	var side:Vector2=(b-a).orthogonal().normalized()*width
	ground_cracks.draw_colored_polygon(PackedVector2Array([a-side,b-side*.66,b+side*.66,a+side]),Color(.20,.125,.057,life*.79))
	ground_cracks.draw_line(a+side,b+side*.66,Color(.73,.53,.28,life*.20),.55,true)

func ground_fissures(c:Vector2,t:float):
	var life:=1.-gain(t,.44,.70);var open:=gain(t,0.,.13)
	for j in 13:
		var a:=j*2.39996+.3*sin(j*1.7)
		var length:=70.+fmod(j*19.3,98.)
		var start:=c+Vector2(cos(a)*17.,sin(a)*6.8)
		var points:=PackedVector2Array([start])
		for k in range(1,16):
			var r:=float(k)/15.*length*open
			points.append(start+Vector2(cos(a)*r+sin(k*2.4+j)*7.*open,sin(a)*r*.40+cos(k*3.1+j)*3.*open))
		for k in range(1,points.size()):
			seam(points[k-1],points[k],(3.1-.16*k)*(.75+.25*sin(j*1.9+k*2.2))*life+.25,life)
		var fork:=points[9]
		var end:=fork+Vector2(cos(a+.8)*length*.27,sin(a+.8)*length*.11)*open
		seam(fork,end,1.0*life+.3,life*.75)

func _draw():
	if age<0.:return
	var ground:=px(center);var hit:=ground+Vector2(0,-29)
	var wind:=impulse(age,.03,.35,.6)
	if variant==0 and age>=.60 and age<2.9:
		var contact:=gain(age,.60,.70)*(1.-gain(age,2.60,2.90))
		var shade:=.18 if age<1.8 else .10
		draw_set_transform(ground,0,Vector2(1,.34))
		for j in range(4,0,-1):draw_circle(Vector2.ZERO,12.+j*8.,Color(.18,.12,.055,shade*contact*.12))
		draw_set_transform(Vector2.ZERO)
	if wind>.01:
		for j in 3:arc_line(Stage.APPROVED_OVERLAY_ORIGIN+Vector2(0,-35),19.+j*8.,age*5.+j*2.,age*5.+j*2.+1.3,1.8,wind*.45,.65)
	if variant==0:
		if age>=.48 and age<.70:
			var launch:=PackedVector2Array()
			for i in 20:launch.append(px(swirl_point(maxf(.48,age-.09+float(i)/19.*.09))))
			ribbon(launch,12.,1.-gain(age,.66,.70))
		if age>=.66 and age<1.88:
			var fade:=gain(age,.66,.74)*(1.-gain(age,1.68,1.88))
			for side in [-1.,1.]:
				var trail:=PackedVector2Array()
				for i in 28:
					var t:=age-.09+float(i)/27.*.09
					trail.append(px(tip(t,side)))
				ribbon(trail,10.,fade)
			for j in 6:
				var u:=fposmod((age-.66)*1.65+j*.165,1.)
				var radius:=35.+u*300.
				var a:=age*12.+j*1.1
				var strength:=fade*pow(1.-u,1.25)*gain(age,.66,.95)
				arc_line(ground+Vector2(0,-18),radius,a,a+1.7,5.8+u*7.,strength*.64,.40)
			for i in 48:
				var a:=float(i)*2.39996+age*1.4
				var r:=40.+fposmod(age*190.+i*17.,300.)
				var p:=ground+Vector2(cos(a)*r,sin(a)*r*.40-18.)
				var v:=Vector2(-sin(a),cos(a)*.4)
				draw_line(p-v*(4.+fmod(i*.37,4.)),p,Color(1.,.55+.25*sin(i),.09,fade*.60*(1.-r/370.)),1.3,true)
		for h in event_times():
			if float(h)<1.8:burst(hit,age-float(h),1.05)
		if age>=2.18 and age<2.30:
			var q:=props[0].global_position
			ribbon(PackedVector2Array([px(q+Vector3.UP*.95),px(q)]),17.,gain(age,2.18,2.24))
		if age>=2.30 and age<3.0:
			var dt:=age-2.30
			pass # ground-only fissures are rendered by the dedicated lower canvas

	else:
		for i in 4:
			var h:=eruption_time(i);var t:=age-h;var c:=px(sites[i]);var big:=1. if i<3 else 2.7
			if t>-.10 and t<.9:
				var life:=gain(t,-.10,.02)*(1.-gain(t,.40,.9))
				# Broken fissures stay on the ground; no vertical falling streaks.
				for j in 0:
					var a:=j*2.39996;var pts:=PackedVector2Array([c])
					for k in range(1,5):
						var r:=k*6.*big
						pts.append(c+Vector2(cos(a)*r+sin(k*3.+j)*2.5,sin(a)*r*.36))
					draw_polyline(pts,Color(.22,.10,.025,life*.72),2.*big,true)
					draw_polyline(pts,Color(1.,.52,.07,life*.76),.7*big,true)
				if false:
					var top:=px(props[i].global_position+props[i].basis.y*.55)
					ribbon(PackedVector2Array([c,top]),7.*big,life*(1.-gain(t,.05,.20)))
			if i<3:burst(c,t,.75)
			if t>=0. and t<.85:
				for j in 12:
					var a:=j*2.39996;var u:=clampf(t/.85,0.,1.)
					var p:=c+Vector2(cos(a)*t*68.*big,sin(a)*t*22.*big-sin(PI*u)*(8.+fmod(j*3.,9.))*big)
					var sz:=Vector2(1.5,1.)*big*.5*(1.-gain(t,.5,.85))
					if sz.x<.15:continue
					draw_colored_polygon(PackedVector2Array([p+Vector2(-sz.x,0),p+Vector2(0,-sz.y),p+Vector2(sz.x,0),p+Vector2(sz.x*.5,sz.y)]),Color(.79,.60,.34,1.-gain(t,.50,.85)))
	if false:
		var wave:=clampf((age-1.86)/.79,0.,1.)
		arc_line(ground,(1.-pow(1.-wave,3.))*238.,0,TAU,3.5,pow(1.-wave,1.5)*.7,.40)


func dispose()->void:
	for node in props+rocks:
		if is_instance_valid(node):node.queue_free()
	props.clear();rocks.clear()
	if is_instance_valid(ground_plane):ground_plane.queue_free()
func _exit_tree()->void:dispose()
