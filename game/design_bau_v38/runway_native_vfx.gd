extends Node
## Native Godot VFX, rebuilt from the approved Runway reference, no baked video or UI.
## Call configure once, sample(skill_age, ground_center, cast_origin) per frame; negative age clears.
signal impact_due(index:int)
const HITS=[.62,.90,1.18,1.86]
var lens:Camera3D
var world:Node
var under:=Node2D.new()
var flame:=Polygon2D.new()
var material:=ShaderMaterial.new()
var pieces:Array[MeshInstance3D]=[]
var center:=Vector3.ZERO
var origin:=Vector3.ZERO
var age:=-1.
var previous:=-1.
var render_scale:=1.
var size_multiplier:=1.
var protected_units:Array[Vector3]=[]
var overlap_fade_count:=0
var relocated_count:=0
var seams:Array=[]
var specks:Array=[]
var rng:=RandomNumberGenerator.new()
func _g(t:float,a:float,b:float)->float:return smoothstep(a,b,t)
func px(p:Vector3)->Vector2:return lens.unproject_position(p)/render_scale
func configure(world_parent:Node,camera:Camera3D,ground_parent:Node2D,pixel_scale:float=1.):
	world=world_parent;lens=camera;render_scale=pixel_scale
	under.name="Runway_Rebuilt_Ground";ground_parent.add_child(under)
	under.draw.connect(_draw_ground)
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;render_mode unshaded;varying vec2 loc;
uniform float sec;uniform float radius=188.;uniform float depth=.40;
void vertex(){loc=VERTEX;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 p=vec2(loc.x,loc.y/depth);float r=length(p);float a=atan(p.y,p.x+.0001);
 float grow=1.-pow(1.-clamp(sec/.13,0.,1.),3.);
 float edge=radius*grow+(n(vec2(a*8.,sec*7.))-.5)*10.;
 float flow=n(vec2(a*21.-sec*8.,(r-edge)*.15-sec*10.));
 float d=r-edge;float band=exp(-pow(d/(2.+flow*3.),2.));
 float tongues=exp(-abs(d)/(5.+flow*9.))*smoothstep(.37,.77,flow);
 float broken=.6+.4*n(vec2(a*13.,sec*3.));
 float life=smoothstep(0.,.025,sec)*(1.-smoothstep(.65,1.12,sec));
 vec3 c=mix(vec3(.87,.10,.004),vec3(1.,.55,.08),flow);
 c=mix(c,vec3(1.,.89,.43),band*flow*.65);
 COLOR=vec4(c,(band*.56+tongues*.56)*broken*life);
}
"""
	material.shader=shader;flame.material=material
	flame.polygon=PackedVector2Array([Vector2(-240,-130),Vector2(240,-130),Vector2(240,130),Vector2(-240,130)])
	ground_parent.add_child(flame);ground_parent.move_child(flame,under.get_index());flame.hide()
	rng.seed=360731
	var rock_shader:=Shader.new()
	rock_shader.code="""
shader_type spatial;render_mode blend_mix,depth_prepass_alpha,cull_back;
uniform vec4 tint:source_color=vec4(.77,.55,.31,1.);
uniform float visibility=1.;
varying vec3 rock_local;varying vec3 wn;varying float wy;
void vertex(){rock_local=VERTEX;wn=MODEL_NORMAL_MATRIX*NORMAL;wy=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float n(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1)),f.x),f.y),f.z);}
void fragment(){
 if(wy<.012)discard;
 float grain=n(rock_local*50.);float coarse=n(rock_local*4.);
 float seam=1.-smoothstep(.005,.022,abs(n(rock_local*6.+vec3(coarse*.4))-.51));
 float strata=sin(rock_local.y*16.+coarse*1.5)*.5+.5;
 float face=clamp(dot(normalize(wn),normalize(vec3(-.5,1.,.3)))*.5+.5,0.,1.);
 vec3 c=tint.rgb*mix(.91,1.06,coarse)*mix(.97,1.025,grain);
 c=mix(c,tint.rgb*.66,seam*.24);c*=mix(.82,1.1,face)*mix(.975,1.025,strata);
 ALBEDO=c;ROUGHNESS=.88;SPECULAR=.20;EMISSION=c*.035;ALPHA=visibility;
}
"""
	var shapes:Array[ArrayMesh]=[]
	for i in 6:shapes.append(_stone_mesh(i))
	for i in 36:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=shapes[i%6]
		var mat:=ShaderMaterial.new()
		mat.shader=rock_shader
		mat.set_shader_parameter("tint",Color(.73+fmod(i*.17,.10),.51+fmod(i*.11,.08),.27+fmod(i*.07,.07)))
		mesh.material_override=mat;world.add_child(mesh);mesh.hide();pieces.append(mesh)
	# Organic recessed cracks: irregular width and side branches, no emissive drawn lines.
	for j in 9:
		var angle:=TAU*j/9.+rng.randf_range(-.10,.10)
		var points:=PackedVector2Array([Vector2.ZERO]);var q:=Vector2.ZERO
		for k in range(1,17):
			var r:=float(k)/16.*rng.randf_range(170.,207.)
			q=Vector2(cos(angle)*r+sin(k*2.2+j)*5.,sin(angle)*r*.40+cos(k*1.7+j)*2.5)
			points.append(q)
		seams.append(points)
	for i in 40:specks.append(Vector3(rng.randf_range(0,TAU),rng.randf_range(.6,1.),rng.randf_range(0,1.)))
func _stone_mesh(seed_id:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices:Array[Vector3]=[]
	for ring in 4:
		for j in 6:
			var a:=TAU*j/6.+.055*sin(seed_id+j)
			var r:float=[.34,.48,.34,.025][ring]*(1.+.12*sin(j*2.4+seed_id*1.7))
			var y:float=[0.,.12,.61,1.16][ring]
			vertices.append(Vector3(cos(a)*r+.10*ring/3.,y+.035*sin(j+seed_id)*ring/3.,sin(a)*r*.86))
	for ring in 3:
		for j in 6:
			var a:=ring*6+j;var b:=ring*6+(j+1)%6;var c:=(ring+1)*6+(j+1)%6;var d:=(ring+1)*6+j
			for k in [a,b,c,a,c,d]:st.add_vertex(vertices[k])
	for j in 6:
		st.add_vertex(Vector3(.10,1.19,0));st.add_vertex(vertices[18+j]);st.add_vertex(vertices[18+(j+1)%6])
	st.generate_normals();return st.commit()
func set_units(positions:Array):
	protected_units.assign(positions)
func safe_position(p:Vector3,clearance:float)->Vector3:
	var result:=p
	for unit in protected_units:
		var delta:=Vector3(result.x-unit.x,0.,result.z-unit.z)
		if delta.length()<clearance:
			var away:=delta.normalized() if delta.length()>.001 else Vector3.RIGHT
			result+=away*(clearance-delta.length());relocated_count+=1
	return result
func protect_silhouette(rock:MeshInstance3D):
	var opacity:=1.
	var rcenter:=px(rock.position+Vector3.UP*rock.scale.y*.55)
	var half_size:=Vector2(14.*rock.scale.x,28.*rock.scale.y)
	var rock_rect:=Rect2(rcenter-half_size,half_size*2.)
	for unit in protected_units:
		var foot:=px(unit);var head:=px(unit+Vector3.UP*.95)
		var body:=Rect2(Vector2(foot.x-19.,head.y-4.),Vector2(38.,foot.y-head.y+6.))
		var rock_depth:float=-lens.to_local(rock.position).z
		var unit_depth:float=-lens.to_local(unit).z
		if rock_rect.intersects(body) and rock_depth<unit_depth+.45:
			var overlap:=rock_rect.intersection(body)
			var amount:=overlap.get_area()/maxf(1.,minf(rock_rect.get_area(),body.get_area()))
			opacity=minf(opacity,lerpf(1.,.26,_g(amount,.01,.42)))
	if opacity<.98:overlap_fade_count+=1
	rock.material_override.set_shader_parameter("visibility",opacity)
func sample(t:float,ground_center:Vector3,cast_origin:Vector3):
	age=t;center=ground_center;origin=cast_origin
	for rock in pieces:rock.hide()
	under.visible=t>=0. and t<3.
	if t<0.:
		previous=-1.;flame.hide();under.queue_redraw();return
	for i in HITS.size():
		if previous<float(HITS[i]) and t>=float(HITS[i]):impact_due.emit(i)
	previous=t
	var dir:Vector3=(center-origin).normalized()
	for group in 3:
		var dt:=t-float(HITS[group]);var site:=origin.lerp(center,.22+.24*group)
		if dt<-.03 or dt>.55:continue
		for k in 4:
			var rock:=pieces[group*4+k];var a:=k*2.4+group
			var life:=_g(dt,-.03,.07)*(1.-_g(dt,.35,.55))
			rock.show();rock.position=site+Vector3(cos(a)*.27,-.28+life*.24,sin(a)*.27)
			rock.rotation=Vector3(.13*cos(a),a,.15*sin(a));rock.scale=Vector3(.22,.28+.05*k,.22)
	var dt:=t-1.86
	flame.visible=dt>=0. and dt<1.14
	if flame.visible:
		flame.position=px(center);material.set_shader_parameter("sec",dt)
	if dt>=-.025 and dt<1.14:
		var rise:=_g(dt,-.025,.11);var sink:=_g(dt,.76,1.14)
		for cluster in 8:
			var angle:=TAU*cluster/8.+.08*sin(cluster*1.9)
			var base:=center+Vector3(cos(angle),0,sin(angle))*(2.85+.12*sin(cluster))
			for k in 3:
				var rock:=pieces[12+cluster*3+k]
				var off:=Vector3(cos(angle+PI*.5),0,sin(angle+PI*.5))*(k-1)*.28
				rock.show();rock.position=safe_position(base+off,.82)+Vector3.UP*(-.84*(1.-rise)-sink*1.6)
				rock.rotation=Vector3(.11*cos(angle),angle+.6*k,.13*sin(angle)+.10*(k-1))
				var sz:float=[.63,1.04,.76][k]*(1.+.10*sin(cluster*1.8))
				var near_unit:=false
				for unit in protected_units:
					if Vector2(rock.position.x-unit.x,rock.position.z-unit.z).length()<1.30:near_unit=true
				rock.scale=Vector3(sz*.78,sz,sz*.78)*size_multiplier*(.76 if near_unit else 1.)
	for rock in pieces:
		if rock.visible:protect_silhouette(rock)
	under.queue_redraw()
func _draw_ground():
	if age<0. or age>=3.:return
	var c:=px(center);var dt:=age-1.86
	if dt<0. or dt>=1.14:return
	var life:=1.-_g(dt,.76,1.14);var grow:=_g(dt,0.,.16)
	# Draw recessed soil and the warm cut edge below the native 3D layer.
	for j in seams.size():
		var points:PackedVector2Array=seams[j]
		for k in range(1,points.size()):
			var a:=c+points[k-1]*grow;var b:=c+points[k]*grow
			var width:float=(4.2-float(k)*.18)*(.85+.15*sin(k+j))
			var normal:Vector2=(b-a).orthogonal().normalized()
			under.draw_line(a,b,Color(.25,.16,.085,life*.36),width*2.1,true)
			under.draw_line(a,b,Color(.19,.12,.065,life*.88),width,true)
			under.draw_line(a+normal*width*.51,b+normal*width*.4,Color(.67,.45,.24,life*.66),.8,true)
			if k in [7,11]:
				var end:=b+Vector2(cos(j*1.7+k)*17.,sin(j*1.7+k)*7.)*grow
				under.draw_line(b,end,Color(.22,.14,.075,life*.8),maxf(.65,width*.48),true)
	# Contact shadows and soft dust from each cluster stay on the ground.
	for cluster in 8:
		var a:=TAU*cluster/8.+.08*sin(cluster*1.9)
		var base:=center+Vector3(cos(a),0,sin(a))*(2.85+.12*sin(cluster))
		var p:=px(base)
		for j in range(3,0,-1):
			under.draw_set_transform(p+Vector2(0,2),0,Vector2(1,.34))
			under.draw_circle(Vector2.ZERO,9.+j*4.,Color(.31,.20,.10,life*.035))
		under.draw_set_transform(Vector2.ZERO)
		var dust_life:=_g(dt,0.,.08)*(1.-_g(dt,.13,.48))
		for k in 4:
			under.draw_set_transform(p+Vector2((k-1.5)*9.,-dt*14.),0,Vector2(1,.4))
			under.draw_circle(Vector2.ZERO,7.+dt*20.,Color(.78,.58,.34,dust_life*.045))
		under.draw_set_transform(Vector2.ZERO)
	for i in specks.size():
		var s:Vector3=specks[i];var u:=dt/(.30+s.z*.25)
		if u<=0. or u>=1.:continue
		var p:=c+Vector2(cos(s.x)*s.y*175.*u,sin(s.x)*s.y*65.*u-sin(PI*u)*(12.+s.z*20.))
		var sz:=1.3+s.z*1.2;var fade:=1.-_g(u,.7,1.)
		under.draw_colored_polygon(PackedVector2Array([p+Vector2(-sz,0),p+Vector2(0,-sz*.6),p+Vector2(sz,.3),p+Vector2(.3,sz*.5)]),Color(.73,.52,.29,fade))
func dispose():
	for rock in pieces:
		if is_instance_valid(rock):rock.queue_free()
	pieces.clear()
	if is_instance_valid(flame):flame.queue_free()
	if is_instance_valid(under):under.queue_free()

