extends TextureRect
## Approved 8x7 atlas, frames 0..53. The final provided art includes the tall A silhouette.
var atlas:=AtlasTexture.new()
var frame_index:=-1
var edge_material:ShaderMaterial
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	atlas.atlas=preload("res://assets/ui/result-00121/defeat-aura-10fps.png")
	atlas.filter_clip=true
	texture=atlas
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var edge_shader:=Shader.new()
	edge_shader.code="""shader_type canvas_item;
uniform vec2 rect_size=vec2(1.);
varying vec2 local_uv;
void vertex(){local_uv=VERTEX/max(rect_size,vec2(1.));}
void fragment(){vec4 c=COLOR;float edge=smoothstep(0.,.08,local_uv.x)*smoothstep(0.,.08,1.-local_uv.x)*smoothstep(0.,.06,1.-local_uv.y);COLOR=vec4(c.rgb,c.a*edge);}
"""
	edge_material=ShaderMaterial.new();edge_material.shader=edge_shader;material=edge_material
func sample(age:float,still:bool,skipped:bool)->void:
	visible=not skipped
	edge_material.set_shader_parameter("rect_size",size.max(Vector2.ONE))
	var frame:=16 if still else clampi(int(maxf(0.,age)*10.),0,53)
	if frame!=frame_index:
		frame_index=frame
		atlas.region=Rect2((frame%8)*176,(frame/8)*185,176,185)
