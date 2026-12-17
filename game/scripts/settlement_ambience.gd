extends Node2D

# The sprite and the large illustration share normalized hearth / water anchors.
var clock:=0.0
var map_owner:Control
var large:=false
var prev_key:=""
var original:Material
var shore:ShaderMaterial
static var canoe_shader:Shader
const REST:=preload("res://assets/characters/residents/res053-man-hq.res")
const REST_F:=preload("res://assets/characters/residents/res053-woman-hq.res")
const WALKER:=preload("res://assets/characters/residents/res053-man-walk96-hq.res")
const WALKER_F:=preload("res://assets/characters/residents/res053-woman-walk96-hq.res")
var app:Node
static var haze:GradientTexture2D

func _ready() -> void:
	if not haze:
		var g:=Gradient.new()
		g.offsets=PackedFloat32Array([0.0,.30,.70,1.0])
		g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.63),Color(1,1,1,.13),Color(1,1,1,0)])
		haze=GradientTexture2D.new()
		haze.gradient=g;haze.fill=GradientTexture2D.FILL_RADIAL
		haze.fill_from=Vector2(.5,.5);haze.fill_to=Vector2(1,.5)
		haze.width=64;haze.height=64

func _process(delta:float) -> void:
	if not is_instance_valid(app) or not app.application_active or app.modal:return
	clock+=delta
	var art:=get_parent() as TextureRect
	var key:String=art.get_meta("settlement","")
	if key!=prev_key:
		if prev_key=="":original=art.material
		if key=="dongsam":
			if not shore:shore=shore_material()
			art.material=shore
		elif prev_key=="dongsam":art.material=original
		prev_key=key
	if key=="dongsam" and shore:
		shore.set_shader_parameter("time_s",clock)
		if large:shore.set_shader_parameter("focus",.72)
	queue_redraw()

func shore_material() -> ShaderMaterial:
	if not canoe_shader:
		canoe_shader=Shader.new()
		canoe_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform float time_s;
uniform float focus=0.0;
uniform bool map_marker=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec2 uv=UV;
	// Rigid displacement on the hull. Let the disturbance fall off in the surrounding water.
	vec2 center=vec2(.544,.757);
	vec2 p=uv-center;
	float bank=abs(p.y+.242*p.x);
	float m=(1.-smoothstep(.068,.095,bank))*(1.-smoothstep(.191,.237,abs(p.x)));
	float a=.012*sin(time_s*2.22);
	vec2 rigid=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
	rigid+=vec2(.002*sin(time_s*1.84),.0043*sin(time_s*2.22+.65));
	vec4 c=texture(TEXTURE,uv+m*(rigid-p))*tint;
	float sat=dot(c.rgb,vec3(.299,.587,.114));
	if(map_marker){
		vec3 rest=mix(vec3(sat),c.rgb,.55)*vec3(.78,.86,.929);
		c.rgb=mix(rest,mix(vec3(sat),c.rgb,1.06)*1.055,focus);
	}else{
		c.rgb=mix(vec3(sat),c.rgb,.74+.32*focus)*(.89+.18*focus);
	}
	COLOR=c;
}"""
	var mat:=ShaderMaterial.new()
	mat.shader=canoe_shader
	mat.set_shader_parameter("map_marker",not large)
	return mat

func resident(art:TextureRect,key:String) -> void:
	# One quiet path inside each existing vignette, using the game walk cycle.
	var path:Array={
		"amsa":[Vector2(.299,.716),Vector2(.433,.756)],
		"jeongok":[Vector2(.123,.897),Vector2(.236,.833)],
		"dongsam":[Vector2(.378,.669),Vector2(.57,.636)]}[key]
	var phase:=fposmod(clock+(1.3 if key=="jeongok" else 0.),6.4)
	var back:=phase>=3.2
	var u:=clampf(fposmod(phase,3.2)/1.95,0.0,1.0)
	var v:=u*u*(3.-2.*u)
	var pos:Vector2=path[0].lerp(path[1],1.-v if back else v)*art.size
	var sprite:=WALKER_F if key=="amsa" else WALKER
	var tile:=floori(fposmod(v*2,1.)*96)*4+(3 if back else 1)
	if u>=1.0:
		sprite=REST_F if key=="amsa" else REST
		tile=floori(fposmod(clock*30./122.,1.)*24)*4+(3 if back else 1)
	var h:=art.size.x*(.203 if large else .189)
	var sc:=h/100.
	var b:Vector4=sprite.get_meta("rects")[tile]
	var offset:Vector2=sprite.get_meta("offsets")[tile]
	var frame:=Rect2(b.x,b.y,b.z,b.w)
	draw_texture_rect(haze,Rect2(pos-Vector2(24,8)*sc,Vector2(48,16)*sc),false,Color(.07,.03,.01,.8))
	draw_texture_rect_region(sprite,Rect2(pos+(offset-Vector2(80,178))*sc*.5,frame.size*sc*.5),frame)


func puff(point:Vector2,r:float,tint:Color) -> void:
	draw_texture_rect(haze,Rect2(point-Vector2.ONE*r,Vector2.ONE*r*2),false,tint)

func _draw() -> void:
	var art:TextureRect=get_parent()
	var key:String=art.get_meta("settlement","")
	if key.is_empty() or art.size.x<1:return
	var unit:=art.size.x/200.0
	var intensity:float=map_owner.kindle if is_instance_valid(map_owner) else 1.0
	if large or key=="amsa":resident(art,key)
	if key!="dongsam":
		var fire:=art.size*(Vector2(.195,.687) if key=="amsa" else Vector2(.333,.741))
		var pulse:=.65+.21*sin(clock*12)+.14*sin(clock*19)
		puff(fire,(19+5*pulse+sin(intensity*PI)*33)*unit,Color(1,.48,.035,.69*intensity))
		puff(fire,(5+2.6*pulse)*unit,Color(1,1,.56,.88))
		for i in 9:
			var u:=fposmod(clock*.45+i/9.,1.)
			var at:=fire+Vector2(16*u+sin(u*7+clock*1.3)*5,-5-77*u)*unit
			puff(at,(4+u*12)*unit,Color(1,.95,.83,sin(PI*u)*.28))
		for i in 6:
			var u:=fposmod(clock*.72+i/6.,1.)
			draw_circle(fire+Vector2(cos(i*9+clock)*5,-31*u)*unit,unit*.86,Color(1,.95,.46,sin(PI*u)),true,-1,true)
	if key=="dongsam":
		for j in 2:
			var age:=fposmod(clock*.51+.5*j,1.)
			draw_set_transform(art.size*Vector2(.401,.844),0,Vector2(1,.25))
			draw_arc(Vector2.ZERO,unit*(3+age*17),.2,3.7,28,Color(.87,1.,1.,.65*sin(PI*age)),unit*.8,true)
			draw_set_transform(Vector2.ZERO)
	if key!="jeongok":
		for i in 6:
			var u:=fposmod(clock*.5+.1667*i,1.)
			var water:=Vector2(.51+.061*i,.872-.028*i) if key=="amsa" else Vector2(.30+.086*i,.902-.008*i)
			var pos:=art.size*(water+Vector2(.013*u,.012*sin(i*4.2)))
			var shine:=pow(sin(PI*u),6)
			var glint:=Color(1,.985,.82,.74*shine)
			puff(pos,(3.1+shine)*unit,Color(1,.98,.73,.54*shine))
			draw_set_transform(pos,-.15,Vector2(1,.22))
			puff(Vector2.ZERO,unit*(3.0+4.6*shine),glint)
			draw_set_transform(pos,-.15,Vector2(.33,1))
			puff(Vector2.ZERO,unit*(.85+1.8*shine),glint)
			draw_set_transform(Vector2.ZERO)
