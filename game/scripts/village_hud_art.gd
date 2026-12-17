class_name VillageHudArt
extends RefCounted
## 00126 / Figma 5845:367. Geometry is in the supplied 1265×706 canvas.
const ART := "res://assets/ui/village-hud-00126/"
# Half the former 16px gap between 75px stones. Touch bounds remain 82px.
const MENU_STEP := 83.0
const PLINTH := preload(ART+"menu_obsidian_plinth.png")
const MISSION := preload(ART+"shortcut_mission_document.png")
const REWARD := preload(ART+"shortcut_reward_pouch.png")
const CORN := preload(ART+"resource_corn_bundle.png")
const SINGLE_CORN := preload(ART+"quest_reward_corn_single.png")
const GEM := preload(ART+"resource_gem_chest.png")
const GPS := preload(ART+"minimap_chrome.png")
const POINTER := preload(ART+"minimap_pointer.png")
const MAP := preload(ART+"world_map_button.png")
const SETTINGS := preload(ART+"settings_stone_gear.png")
const PORTRAIT := preload(ART+"profile_portrait_reference.png")
const EXPAND := preload(ART+"menu_expand_stone.png")
const COLLAPSE := preload(ART+"menu_collapse_stone.png")
const SILVER := Color("e0edf0c9")
static var bold_font:FontVariation
static var silver_texture:GradientTexture2D

static func font()->Font:
	if bold_font==null:
		bold_font=FontVariation.new();bold_font.base_font=FigmaArt.NOTO
		bold_font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}
	return bold_font

static func factor(app:Node)->float:
	return minf(app.w/1265.0,app.h/706.0)

static func inset(app:Node)->Vector2:
	return Vector2(maxf(app.safe.x,31.625*factor(app)),maxf(app.safe.y,31.378*factor(app)))

static func footer(app:Node)->float:
	return app.h-inset(app).y-97.0*factor(app)*1.3

static func panel(fill:Color,radius:int=12)->StyleBoxFlat:
	var skin:=StyleBoxFlat.new()
	skin.bg_color=fill
	skin.set_corner_radius_all(radius)
	return skin

static func silver()->Texture2D:
	if silver_texture==null:
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0,.12,.48,.87,1])
		gradient.colors=PackedColorArray([Color("c7dbe000"),Color("d9e8edb8"),Color("f2f5fae0"),Color("d9e8edad"),Color("c7dbe000")])
		silver_texture=GradientTexture2D.new();silver_texture.gradient=gradient;silver_texture.fill_to=Vector2(1,0)
	return silver_texture

static func sheen(parent:Control,rect:Rect2)->TextureRect:
	var line:=TextureRect.new();line.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	line.texture=silver();line.position=rect.position;line.size=rect.size
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line
