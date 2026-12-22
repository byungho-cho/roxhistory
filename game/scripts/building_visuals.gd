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

static func apply(sprite:Sprite2D,kind:String,level:int=1,ground_width:float=230.0,dawn:bool=false, era:String="")->void:
	var rect:=display_rect(kind,level,ground_width,dawn,era)
	if not rect.has_area():return
	sprite.texture=texture(kind,level,dawn,era)
	if kind=="chief":preload("res://scripts/chief_idle_vfx.gd").attach(sprite,5 if dawn else level)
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
