extends ColorRect
## Village HUD backgrounds only. No screen mipmaps or changes to foreground opacity.
const PAD:=8.
const SOURCE:="""
shader_type canvas_item;
render_mode unshaded;
#ifndef PANEL_ONLY
uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;
uniform bool soften_only = false;
#endif
uniform vec2 panel_size;
float rounded(vec2 p, vec2 half_size) {
	vec2 q=abs(p)-half_size+10.;
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-10.;
}
void fragment(){
	vec2 h=panel_size*.5;
	vec2 p=(UV-.5)*(panel_size+16.);
	float d=rounded(p,h);
	float aa=max(.65,fwidth(d)*.66);
	float a=1.-smoothstep(-aa,aa,d);
	float shadow=.40*(1.-smoothstep(-1.,6.,rounded(p-vec2(0.,1.7),h)));
	vec4 col=vec4(.035,.055,.060,shadow);
#ifndef PANEL_ONLY
	vec2 delta=SCREEN_PIXEL_SIZE*clamp(2.1/max(fwidth(p.x),.01),1.5,4.);
#endif
	if(a>0.){
#ifndef PANEL_ONLY
		vec2 px=delta;
		vec2 u=SCREEN_UV;
		vec3 haze=texture(behind,u).rgb*.20;
		haze+=.12*(texture(behind,u+vec2(px.x,0.)).rgb+texture(behind,u-vec2(px.x,0.)).rgb+
			texture(behind,u+vec2(0.,px.y)).rgb+texture(behind,u-vec2(0.,px.y)).rgb);
		haze+=.08*(texture(behind,u+px).rgb+texture(behind,u-px).rgb+
			texture(behind,u+vec2(px.x,-px.y)).rgb+texture(behind,u-vec2(px.x,-px.y)).rgb);
#endif
		float y=clamp(p.y/panel_size.y+.5,0.,1.);
		float x=p.x/panel_size.x+.5;
		vec3 ink=mix(vec3(.115,.228,.254),vec3(.035,.080,.121),smoothstep(-.15,.94,y));
		ink+=vec3(.035,.032,.023)*pow(1.-y,6.);
#ifdef PANEL_ONLY
		vec3 glass=ink;
#else
		vec3 glass=mix(haze,ink,.85+.075*y);
#endif
		float rim=smoothstep(-1.55,-.45,d);
		vec3 brass=mix(vec3(1.,.855,.557),vec3(.594,.444,.262),y);
		brass+=vec3(.16,.125,.084)*pow(max(0.,1.-abs(x-.23)*3.2),2.);
		glass=mix(glass,brass,rim*.94);
		glass+=vec3(.095,.092,.079)*(1.-smoothstep(.15,1.15,abs(d+2.)))*(1.-y);
		float opacity=a+(1.-a)*shadow;
		col=vec4(mix(col.rgb,glass,a/opacity),opacity);
#ifndef PANEL_ONLY
		if(soften_only){col=vec4(haze,a);}
#endif
	}
#ifndef PANEL_ONLY
	if(soften_only && a<=0.){col.a=0.;}
#endif
	COLOR=vec4(col.rgb,col.a*COLOR.a);
}
"""
static var shared_shader:Shader
static var panel_shader:Shader
var copy:BackBufferCopy
var surface:=ShaderMaterial.new()

# Draw the scene blur before the CanvasGroup. Its contents must not sample the screen.
func _init(panel_only:=false,soften_only:=false)->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	show_behind_parent=true
	hide()
	if panel_only:
		if panel_shader==null:
			panel_shader=Shader.new()
			panel_shader.code="#define PANEL_ONLY\n"+SOURCE
		surface.shader=panel_shader
		material=surface
		return
	if shared_shader==null:
		shared_shader=Shader.new()
		shared_shader.code=SOURCE
	surface.shader=shared_shader
	material=surface
	surface.set_shader_parameter("soften_only",soften_only)
	copy=BackBufferCopy.new()
	copy.copy_mode=BackBufferCopy.COPY_MODE_RECT
	copy.show_behind_parent=true
	add_child(copy)
	set_notify_transform(true)

func place(at:Vector2,extent:Vector2,k:=1.)->void:
	if not visible:show()
	position=at-Vector2.ONE*PAD*k
	if scale.x!=k:scale=Vector2.ONE*k
	var box:=extent+Vector2.ONE*(PAD*2.)
	if size==box:return
	size=box
	if copy and is_inside_tree():sync_copy()
	surface.set_shader_parameter("panel_size",extent)

func _notification(what:int)->void:
	if what==NOTIFICATION_TRANSFORM_CHANGED and is_instance_valid(copy) and is_inside_tree():sync_copy()

func sync_copy()->void:
	var t:=get_global_transform_with_canvas()
	# Use a screen-space rect even when parent controls have a canvas scale.
	if is_zero_approx(t.determinant()):return
	copy.transform=t.affine_inverse()
	copy.rect=(t*Rect2(Vector2.ZERO,size)).grow(6.)
