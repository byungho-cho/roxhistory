extends TextureRect
## Approved 8x7 atlas, frames 0..53. The final provided art includes the tall A silhouette.
var atlas:=AtlasTexture.new()
var frame_index:=-1
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	atlas.atlas=preload("res://assets/ui/result-00121/defeat-aura-10fps.png")
	atlas.filter_clip=true
	texture=atlas
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
func sample(age:float,still:bool,skipped:bool)->void:
	visible=not skipped
	var frame:=16 if still else clampi(int(maxf(0.,age)*10.),0,53)
	if frame!=frame_index:
		frame_index=frame
		atlas.region=Rect2((frame%8)*176,(frame/8)*185,176,185)
