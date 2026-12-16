class_name RegionMarkers
extends Control

# Anchor the miniature at the surveyed site. Only the label moves with its art.
const BASE_EXTENT:=97.0
const SELECTED_SCALE:=1.1
const UNSELECTED_SCALE:=.9
const ENTER_SECONDS:=.28
const RIPPLE_SECONDS:=.55
const AURORA_SIZE:=Vector2(260,230)
const AURORA_GROUND:=Vector2(130,207)
var owner_map:Control
var images:={}
var auroras:={}
var aurora_time:=0.0
var labels:={}
var shades:={}
var selection_age:=1.0
var observed_selection:=""
var weights:={}
var start_weights:={}
var plates:={}
var plaque:Shader
var glass:Shader
var art_shader:Shader
func _init(map:Control) -> void:owner_map=map;mouse_filter=Control.MOUSE_FILTER_IGNORE
func pane(key:String,front:bool)->void:
	var node:=ColorRect.new()
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.name=("Frame_" if front else "Landscape_")+key
	var m:=ShaderMaterial.new();m.shader=glass
	m.set_shader_parameter("terrain",owner_map.map_surface.texture)
	m.set_shader_parameter("round_frame",false)
	m.set_shader_parameter("front",front)
	node.material=m;add_child(node)
	if front:auroras[key]=node
	else:plates[key]=node
func _ready() -> void:
	plaque=Shader.new()
	plaque.code="""
shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent;
uniform float selected;
uniform float shine;
varying vec4 tint;
void vertex(){tint=COLOR;}
float ramp(float x,float edge,float aa){
	return smoothstep(edge-aa,edge+aa,x);
}
float stripe(float x,float lo,float hi,float aa){
	return ramp(x,lo,aa)-ramp(x,hi,aa);
}
void fragment(){
	vec2 half_size=extent*.5;
	vec2 p=(UV-.5)*(extent+vec2(22.,22.));
	vec2 q=p/half_size;
	float w=selected;
	float x=abs(p.x);
	float y=abs(p.y);
	float a=half_size.x;
	float b=half_size.y;
	// Gently bowed plaque with clipped corners and flared ends.
	float roof=b-y-1.85*pow(abs(q.x),2.);
	float cut=(a+ b-11.5-x-y)*.7071;
	float side=(a-x-.26*y)*.968;
	float d=min(min(side,roof),cut);
	float aa=clamp(fwidth(d)*.65,.56,1.35);
	float light=clamp(.49-.42*q.y+.18*cos(q.x*7.+.8)+.12*sin(q.x*11.-q.y*1.8),0.,1.);
	float grain=.009*sin(p.y*1.29+.56*sin(.092*p.x)+.16*sin(p.x*.25));
	vec3 old=mix(vec3(.26,.19,.125),vec3(.89,.78,.54),light);
	vec3 bright=mix(vec3(.65,.29,.045),vec3(1.,.91,.58),light);
	vec3 brass=mix(old,bright,w);
	vec3 dark=mix(vec3(.036,.055,.064),vec3(.18,.045,.012),w);
	vec3 col=mix(dark,brass,stripe(d,1.10,4.75,aa));
	col=mix(col,mix(vec3(.91,.84,.64),vec3(1.,.98,.78),w),stripe(d,1.25,2.52,aa)*(.44+.56*light));
	col=mix(col,brass*.54,stripe(d,3.45,4.82,aa)*.77);
	vec3 enamel=mix(vec3(.035,.093,.127),vec3(.105,.219,.252),.5-.45*q.y);
	vec3 lacquer=mix(vec3(.27,.062,.018),vec3(.61,.235,.049),.5-.44*q.y);
	vec3 face=mix(enamel,lacquer,w)+grain;
	face+=vec3(.035,.041,.044)*exp(-3.*q.x*q.x);
	face*=.77+.23*smoothstep(4.,11.,d);
	face+=vec3(.055,.048,.037)*(1.-smoothstep(-.40,-.34,q.y+.11*q.x*q.x));
	col=mix(col,face,ramp(d,5.45,aa));
	col=mix(col,brass,stripe(d,6.0,6.94,aa)*.68);
	// Inlaid diamond studs at the ends, kept outside the text well.
	vec2 stud=vec2(x-a+15.7,p.y);
	float m=abs(stud.x)+abs(stud.y)*.83;
	col=mix(col,dark,1.-ramp(m,6.4,aa));
	col=mix(col,brass,1.-ramp(m,5.15,aa));
	vec3 gem=mix(vec3(.42,.70,.70),vec3(1.,.75,.19),w);
	col=mix(col,gem*(stud.y<0.?1.22:.72),1.-ramp(m,2.91,aa));
	float sweep=exp(-.0034*pow(abs(p.x-shine*(a+46.)+.36*p.y),2.));
	col+=w*sweep*vec3(.63,.51,.29)*(stripe(d,1.3,3.65,aa)+.11*ramp(d,5.6,aa));
	float mask=ramp(d,0.,aa);
	float sh=.70*exp(-max(0.,-d-2.9*q.y)*.39)*ramp(d,-9.,1.);
	COLOR=vec4(mix(vec3(.018,.018,.016),col,mask),max(mask,sh))*tint;
}
"""
	glass=Shader.new()
	glass.code="""
shader_type canvas_item;
render_mode unshaded;
uniform float active_weight;
uniform float phase;
uniform bool round_frame;
uniform bool front;
uniform vec2 extent;
uniform vec2 chart_center;
uniform vec2 chart_size;
uniform sampler2D terrain : source_color,filter_linear_mipmap,repeat_disable;
varying vec4 tint;
void vertex(){tint=COLOR;}
float band(float x,float a,float b,float aa){
	return smoothstep(a-aa,a+aa,x)*(1.0-smoothstep(b-aa,b+aa,x));
}
void fragment(){
	vec2 p=(UV-.5)*(extent+vec2(48.));
	vec2 q=p/(extent*.5);
	float curve=round_frame?extent.y*.5:21.;
	vec2 r=abs(p)-extent*.5+curve;
	float d=length(max(r,vec2(0.)))+min(max(r.x,r.y),0.)-curve;
	float aa=max(.6,.65*fwidth(d));
	float w=active_weight;
	float rim=5.25;
	vec3 honey=vec3(1.,.66,.17);
	vec4 outc=vec4(0.);
	if(!front){
		if(d<1.){
			vec2 uv=chart_center+p*(.58+.10*dot(q,q))/chart_size;
			vec3 col=textureLod(terrain,uv,3.85).rgb;
			vec3 peacock=mix(vec3(.045,.17,.225),vec3(.015,.063,.105),smoothstep(-.6,.88,q.y));
			vec3 field=mix(peacock,col,round_frame?.30:.10);
			field+=vec3(.09,.15,.15)*(1.-smoothstep(0.,1.22,length(q+vec2(.0,.14))));
			field+=vec3(.16,.08,.008)*w;
			outc=vec4(field,1.);
		}else{
			float shade=exp(-max(0.,d-2.-4.*q.y)*.17)*.64;
			float glow=w*.84*exp(-.13*d);
			outc=vec4(mix(vec3(.02,.015,.042),honey,glow),max(glow,shade)*(1.-smoothstep(15.,23.,d)));
		}
	}else{
		float light=clamp(.48-.38*q.y-.18*q.x+.23*cos(5.*q.x+3.*q.y),0.,1.);
		vec3 gold=mix(vec3(.45,.24,.095),vec3(1.,.87,.55),light);
		gold=mix(mix(vec3(.17,.26,.29),vec3(.74,.83,.82),light),mix(gold,vec3(1.,.72,.18),.33),w);
		vec3 metal=mix(mix(vec3(.02,.065,.08),vec3(.15,.065,.029),w),gold,band(d,-rim+1.,-1.,aa));
		metal=mix(metal,vec3(1.,.975,.8),band(d,-2.25,-1.15,aa)*(.25+.72*light));
		metal=mix(metal,vec3(.24,.103,.044),band(d,-rim+.85,-rim+1.95,aa)*.72);
		metal+=vec3(.28,.17,.045)*w;
		float edge=band(d,-rim,.25,aa);
		float inner=band(d,-rim-3.0,-rim-1.9,aa)*(.42+.38*w);
		float gloss=.0;
		if(round_frame){
			gloss=.37*band(d,-15.,-11.,1.5)*smoothstep(.68,.96,dot(q,vec2(-.58,-.81)));
			gloss+=.12*(1.-smoothstep(-.69,-.22,q.y+.28*q.x));
		}
		float glint=exp(-5.*pow(abs(q.x+.48-.27*sin(phase*.97)),2.))*smoothstep(.4,.9,-q.y);
		vec3 base=mix(mix(vec3(.52,.71,.72),vec3(.98,.85,.60),w),metal,edge);
		base+=vec3(.65,.56,.36)*w*glint*edge;
		float alpha=max(edge,max(inner,gloss*(1.-smoothstep(-rim-1.,-rim,d))));
		outc=vec4(base,alpha);
	}
	COLOR=outc*tint;
}
"""
	art_shader=Shader.new()
	art_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform float focus=0.;
void fragment(){
	vec4 c=COLOR;
	float s=dot(c.rgb,vec3(.299,.587,.114));
	vec3 rest=mix(vec3(s),c.rgb,.55)*vec3(.78,.86,.929);
	c.rgb=mix(rest,mix(vec3(s),c.rgb,1.06)*1.055,focus);
	COLOR=c;
}"""
	observed_selection=owner_map.selected
	for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
	for key in RegionCatalog.REGIONS:
		pane(key,false)
		var data:Dictionary=RegionCatalog.REGIONS[key]
		var art:=TextureRect.new()
		art.texture=miniature(key)
		var mat:=ShaderMaterial.new();mat.shader=art_shader;art.material=mat
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(art);images[key]=art
		art.set_meta("settlement",key)
		var life:=preload("res://scripts/settlement_ambience.gd").new()
		life.app=owner_map.app;life.map_owner=owner_map;art.add_child(life)
		pane(key,true)
		var plaque_node:=ColorRect.new()
		plaque_node.name="Plaque_"+key
		plaque_node.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var brass:=ShaderMaterial.new()
		brass.shader=plaque
		plaque_node.material=brass
		add_child(plaque_node)
		shades[key]=plaque_node
		var caption:=FigmaArt.text(self,data.name,Rect2(),26,FigmaArt.TITLE,Color.WHITE)
		caption.add_theme_color_override("font_shadow_color",Color("071018dd"))
		caption.add_theme_constant_override("shadow_offset_x",0)
		caption.add_theme_constant_override("shadow_offset_y",2)
		labels[key]=caption
	refresh()

static var cache:={}
static func miniature(key:String) -> Texture2D:
	if not cache.has(key):
		cache[key]=load("res://settlements/"+key+".png")
	return cache[key]

func trigger_selection() -> void:
	observed_selection=owner_map.selected;selection_age=0;start_weights=weights.duplicate()
func _process(delta:float) -> void:
	if not owner_map.app.application_active or owner_map.app.modal:return
	selection_age+=delta
	aurora_time+=delta
	var t:=1-pow(1-clampf(selection_age/ENTER_SECONDS,0,1),3)
	for key in weights:weights[key]=lerpf(start_weights.get(key,weights[key]),1.0 if key==owner_map.selected else 0.0,t)
	refresh()
func bottom(key:String) -> Vector2:return owner_map.map_point(key)
func site(key:String)->Vector2:
	return owner_map.camera.project(RegionCatalog.REGIONS[key].point)

func frame_rect(key:String)->Rect2:
	var k:float=owner_map.ui_factor
	var w:float=weights.get(key,0.)
	var z:float=owner_map.zoom
	var scale_factor:float=lerpf(.93*.95,1.08,w)*lerpf(1.,1.085,z-1.)
	if key==owner_map.selected and selection_age<ENTER_SECONDS:
		scale_factor*=1.+.034*sin(PI*selection_age/ENTER_SECONDS)
	var box:Vector2
	var center:Vector2
	box=Vector2(211,155)*k*scale_factor
	var side:=1. if key=="amsa" else -1.
	var offset:=Vector2(side*222.,117. if key=="jeongok" else (48. if key=="amsa" else 24.))
	center=site(key)+offset*k
	var safe_top:float=240.*k if key=="jeongok" else 108.*k
	var safe_bottom:float=owner_map.size.y-130.*k
	var clamped:=Vector2(clampf(center.x,130.*k,owner_map.size.x-598.*k),clampf(center.y,safe_top,safe_bottom))
	center=center.lerp(clamped,1.-smoothstep(1.1,1.4,z))
	return Rect2(center-box*.5,box)

func artifact_rect(key:String) -> Rect2:
	var frame:=frame_rect(key)
	var sz:Vector2=miniature(key).get_size()
	var extent:=sz*minf(frame.size.x*.935/sz.x,frame.size.y*.875/sz.y)
	var center:=frame.get_center()+Vector2(0,frame.size.y*(-.028))
	if key=="amsa":extent*=1.+.37*owner_map.approach
	return Rect2(center-extent*.5,extent)

func settle() -> void:
	selection_age=1;observed_selection=owner_map.selected
	for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
	start_weights=weights.duplicate();refresh()

func name_rect(key:String) -> Rect2:
	var width:=lerpf(137.,151.,float(weights.get(key,0.)))
	var k:float=owner_map.ui_factor
	var fr:=frame_rect(key)
	return Rect2(Vector2(fr.get_center().x-width*k*.5,fr.end.y-17.*k),Vector2(width,49)*k)

func hit_rect(key:String) -> Rect2:return frame_rect(key).merge(name_rect(key))
func contains(key:String,at:Vector2) -> bool:
	var margin:float=owner_map.ui_factor*3.
	if name_rect(key).grow(margin).has_point(at):return true
	var box:=frame_rect(key)
	return site(key).distance_to(at)<20.*owner_map.ui_factor or box.grow(margin).has_point(at)

func refresh() -> void:
	if observed_selection!=owner_map.selected:
		observed_selection=owner_map.selected;selection_age=1
		for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
		start_weights=weights.duplicate()
	var k:float=owner_map.ui_factor
	for key in images:
		var rect:=artifact_rect(key)
		var fr:=frame_rect(key)
		images[key].position=rect.position;images[key].size=rect.size
		var nr:=name_rect(key);labels[key].position=nr.position+Vector2(0,1.3*k);labels[key].size=nr.size/k;labels[key].scale=Vector2.ONE*k
		labels[key].modulate.a=1-owner_map.approach;shades[key].modulate.a=1-owner_map.approach
		shades[key].position=nr.position-Vector2.ONE*11.*k;shades[key].size=nr.size+Vector2.ONE*22.*k
		var w:float=weights[key]*owner_map.kindle
		images[key].material.set_shader_parameter("focus",w)
		for element in [plates[key],auroras[key]]:
			element.position=fr.position-Vector2.ONE*24.*k
			element.size=fr.size+Vector2.ONE*48.*k
			element.modulate.a=1.-owner_map.approach
			var m:ShaderMaterial=element.material
			m.set_shader_parameter("active_weight",w)
			m.set_shader_parameter("phase",aurora_time)
			m.set_shader_parameter("extent",fr.size/k)
			m.set_shader_parameter("chart_center",(fr.get_center()-owner_map.pan)/owner_map.map_surface.size)
			m.set_shader_parameter("chart_size",owner_map.map_surface.size/k)
		var badge:ShaderMaterial=shades[key].material
		badge.set_shader_parameter("extent",nr.size/k)
		badge.set_shader_parameter("selected",w)
		badge.set_shader_parameter("shine",2.*smoothstep(.05,.67,selection_age)-1.)
		labels[key].add_theme_color_override("font_color",Color("c4d7dd").lerp(Color("fff0ac"),w))
	queue_redraw()

func _draw()->void:
	var k:float=owner_map.ui_factor
	for key in images:
		var a:=site(key)
		var box:=frame_rect(key)
		var side:=signf(a.x-box.get_center().x)
		var b:=Vector2(box.get_center().x+side*(box.size.x*.5-3.*k),clampf(a.y,box.position.y+33.*k,box.end.y-36.*k))
		var elbow:=Vector2(b.x+side*20.*k,b.y)
		var line:=PackedVector2Array([a,elbow,b])
		var w:float=weights[key]*owner_map.kindle
		var glow:=Color("bcd3d6").lerp(Color("ffda62"),w)
		var dark:=Color("0c2434").lerp(Color("502509"),w)
		var vis:float=1.-owner_map.approach
		glow.a=vis;dark.a=vis*.95
		if w>.01:draw_polyline(line,Color(1.,.61,.1,.21*vis*w),9.*k,true)
		draw_polyline(line,dark,(4.35+1.*w)*k,true)
		draw_polyline(line,glow,(1.95+.85*w)*k,true)
		draw_circle(a,13.*k,dark,true,-1.,true)
		draw_circle(a,11.5*k,glow,true,-1.,true)
		draw_circle(a,8.5*k,Color(.025,.096,.113,vis),true,-1.,true)
		draw_circle(a,(4.7+1.5*w)*k,glow,true,-1.,true)
		if w>0.:
			var t:=fposmod(aurora_time*.64,1.)
			glow.a=vis*w*(1.-t)
			draw_circle(a,(14.+12.*t)*k,glow,false,2.5*k,true)
