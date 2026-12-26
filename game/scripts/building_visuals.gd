class_name BuildingVisuals
extends RefCounted
## One presentation transform for completed structures and placement previews.
## Does not change collision, saved positions, plot geometry or occupation.
const Art = preload("res://scripts/village_art588.gd")
const WORKSHOP_OFFSET := 17.0
const ROWS := ["chief","hearth","shrine","training","stone_store","wood_store","farm","outpost","hut"]
static var icons:Dictionary={}

# Each set follows the same 16 columns for Lv.6–14. Gojoseon still
# uses the original Lv.5 sprite for all four local facility levels.
const LATER_ART_START := {"training":62, "stone_store":78, "wood_store":94, "farm":110, "outpost":126, "hut":142, "hearth":158}
# Palace art predates the remaining rows. ID 38 was retired.
const PALACE_ART := [37,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53]
const ART_COLUMNS := {
	6:0,
	7:{"gaya":1,"goguryeo":2,"baekje":3,"silla":4},
	8:{"gaya":5,"goguryeo":6,"baekje":7,"silla":8},
	9:{"unified_silla":9,"balhae":10},
	10:11, 11:12, 12:13, 13:14, 14:15,
}

static func art_index(kind:String, level:int, dawn:bool=false, era:String="")->int:
	var row:=ROWS.find(BuildingRules.canonical(kind))
	if row<0:return -1
	if level>=6 and (row==0 or LATER_ART_START.has(ROWS[row])):
		var entry:Variant=ART_COLUMNS[mini(level,14)]
		if entry is Dictionary:
			entry=entry.get(era, entry.values()[0])
		if row==0:return PALACE_ART[int(entry)]
		return LATER_ART_START[ROWS[row]]+int(entry)
	if row==0 and (level>=5 or dawn):return 36
	if dawn or level>=5:return 53+row
	return row*4+clampi(level,1,4)-1

static func asset_id(kind: String, level: int = 1) -> String:
	if kind=="shrine":return "BLD-SHRINE-L4"
	var category := "HUT" if kind in ["chief", "hut", "home"] else kind.to_upper()
	return "BLD-%s-L%d" % [category, clampi(level, 1, 4)]

static func shrine_texture(hq:int)->Texture2D:
	return texture("shrine",1,hq>=5)

static func texture(kind:String, level:int=1, dawn:bool=false, era:String="")->Texture2D:
	var id:=art_index(kind,level,dawn,era)
	if id<0:return null
	if not icons.has(id):
		var icon:=AtlasTexture.new()
		icon.atlas=load("res://assets/village588/unit%02d.png"%id)
		icon.region=Art.BOUNDS[id]
		icon.filter_clip=true
		icons[id]=icon
	return icons[id]

static func display_rect(kind:String, level:int=1, ground_width:float=230.0, dawn:bool=false, era:String="")->Rect2:
	var id:=art_index(kind,level,dawn,era)
	if id<0:return Rect2()
	var rect:Rect2=Art.BOUNDS[id]
	rect.position+=VillageLayout.offset_for(kind)-Art.ANCHOR
	var factor:=ground_width/(340.0 if kind=="chief" else 230.0)
	return Rect2(rect.position*factor,rect.size*factor)

static func display_size(kind:String, level:int=1, ground_width:float=230.0)->Vector2:
	return display_rect(kind,level,ground_width).size

static var surfaces:Dictionary={}
static var base_shadow:ShaderMaterial
const DEPTHS=[42,43,46,47,34,36,38,41,40,41,42,46,23,28,35,43,32,34,36,37,31,34,36,38,0,0,0,0,23,24,25,25,25,26,27,27]
static func profile98(id:int)->Vector3:
	# The early farm art has a soft oval baked across the front fence.
	if id in [24,25,26,27,59]:
		var h:float={24:29.0,25:30.0,26:29.,27:28.5,59:30.}[id]
		return Vector3(h*2.42,h,1.)
	var depth:float=DEPTHS[id] if id<36 else 67 if id<=46 else {57:39,58:39,60:29,61:28}.get(id,0)
	var round_shape:=id<16 or (id>=32 and id<36) or id==61
	return Vector3(depth*(2.42 if round_shape else 2. if depth>50 else 2.22),depth,1 if round_shape else -1)
static func lower_light(id:int)->float:
	if id in [3,36,37,55,59,61] or id in range(0,3) or id in range(8,12) or id in range(24,28) or id in range(32,36):return 1.
	if id in range(39,54) or id in range(110,126) or id in range(142,158):return .62
	return 0.
static func surface97(id:int)->ShaderMaterial:
	var key:=id if lower_light(id)>0. or profile98(id).x>0 or (id>=94 and id<=109 and id!=102) else -1
	if not surfaces.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/earth_contact92.gdshader")
		mat.set_shader_parameter("veil",profile98(id))
		mat.set_shader_parameter("bone_mount",id==3)
		mat.set_shader_parameter("bounce",lower_light(id))
		if id==3:mat.set_shader_parameter("tied_roof",preload("res://assets/village588/unit02.png"))
		if key>=94 and key<=109 and key!=102:
			mat.set_shader_parameter("silhouette",preload("res://shaders/feet97.res"))
			mat.set_shader_parameter("workshop_id",key-94)
		surfaces[key]=mat
	return surfaces[key]
static func ground98(sprite:Sprite2D,id:int)->void:
	var shade:=sprite.get_node_or_null("GroundContact98") as Sprite2D
	if not shade:
		shade=Sprite2D.new()
		shade.name="GroundContact98"
		shade.show_behind_parent=true
		shade.texture=preload("res://shaders/ground100.res")
		shade.region_enabled=true
		shade.region_filter_clip_enabled=true
		shade.centered=false
		shade.position=Vector2(-256,-104)
		shade.scale=Vector2(2,2)
		shade.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if base_shadow==null:
			base_shadow=ShaderMaterial.new()
			base_shadow.shader=preload("res://shaders/ground98.gdshader")
		shade.material=base_shadow
		sprite.add_child(shade)
	shade.visibility_layer=sprite.visibility_layer
	shade.region_rect=Rect2((id%14)*256,floori(id/14.)*112,256,112)
	shade.self_modulate.a=.84
static func apply(sprite:Sprite2D,kind:String,level:int=1,ground_width:float=230.0,dawn:bool=false, era:String="")->void:
	var rect:=display_rect(kind,level,ground_width,dawn,era)
	if not rect.has_area():return
	if sprite.has_meta("origin313"):
		sprite.remove_meta("origin313")
		var contact:=sprite.get_node_or_null("GroundContact98") as Sprite2D
		if contact:
			contact.position=Vector2(-256,-104)
			contact.scale=Vector2(2,2)
	sprite.texture=texture(kind,level,dawn,era)
	var id:=art_index(kind,level,dawn,era)
	if sprite.material==null or (sprite.material is ShaderMaterial and sprite.material.shader==preload("res://shaders/earth_contact92.gdshader")):
		sprite.material=surface97(id)
	elif sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("veil",profile98(id))
		sprite.material.set_shader_parameter("bone_mount",id==3)
		sprite.material.set_shader_parameter("bounce",lower_light(id))
		if id==3:sprite.material.set_shader_parameter("tied_roof",preload("res://assets/village588/unit02.png"))
	ground98(sprite,id)
	if kind=="chief" or sprite.has_node("OxCrest"):preload("res://scripts/chief_idle_vfx.gd").attach(sprite,(5 if dawn else level) if kind=="chief" else 0,id)
	sprite.centered=false
	sprite.offset=Art.BOUNDS[art_index(kind,level,dawn,era)].position-Art.ANCHOR
	sprite.scale=rect.size/sprite.texture.get_size()
	sprite.position=VillageLayout.offset_for(kind)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.set_meta("building_visual_kind",kind)
	sprite.set_meta("building_visual_level",level)
	sprite.set_meta("building_visual_alignment","center")

static var visible_regions:Dictionary={}
static func visible_rect(sprite:Sprite2D)->Rect2:
	var texture:=sprite.texture
	if texture is AtlasTexture:
		return sprite.get_rect()
	var id:=texture.get_instance_id()
	if not visible_regions.has(id):
		var image:=texture.get_image()
		var step:=maxi(1,mini(image.get_width(),image.get_height())/96)
		var first:=Vector2(image.get_size());var last:=Vector2.ZERO
		for y in range(0,image.get_height(),step):
			for x in range(0,image.get_width(),step):
				if image.get_pixel(x,y).a<.12:continue
				first=first.min(Vector2(x,y));last=last.max(Vector2(x+step,y+step))
		visible_regions[id]=Rect2(first,last-first) if last.x>first.x else sprite.get_rect()
	var rect:Rect2=visible_regions[id]
	return Rect2(rect.position+sprite.get_rect().position,rect.size)
