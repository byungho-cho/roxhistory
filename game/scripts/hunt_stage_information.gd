extends Panel
## Corrected separated artwork; all labels and grades use actual encounter data.
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const ART := {
	"panel":preload("res://assets/ui/hunt-stage-information/corrected/panel_gold_black.png"),
	"stone":preload("res://assets/ui/hunt-stage-information/corrected/stage_stone.png"),
	"normal":preload("res://assets/ui/hunt-stage-information/corrected/chip_normal.png"),
	"strong":preload("res://assets/ui/hunt-stage-information/corrected/chip_strong.png"),
	"boss":preload("res://assets/ui/hunt-stage-information/corrected/chip_boss.png"),
	"tag_strong":preload("res://assets/ui/hunt-stage-information/corrected/tag_strong.png"),
	"tag_boss":preload("res://assets/ui/hunt-stage-information/corrected/tag_boss.png"),
	"parry":preload("res://assets/ui/hunt-stage-information/corrected/chip_parry.png"),
	"sword":preload("res://assets/ui/hunt-stage-information/corrected/parry_sword.png"),
	"silver":preload("res://assets/ui/hunt-stage-information/corrected/portrait_rim_silver.png"),
	"gold":preload("res://assets/ui/hunt-stage-information/corrected/portrait_rim_gold.png")}
const PORTRAITS := {
	"forest":preload("res://assets/ui/hunt-stage-information/corrected/forest.png"),
	"stag":preload("res://assets/ui/hunt-stage-information/corrected/stag.png"),
	"juvenile":preload("res://assets/ui/hunt-stage-information/corrected/juvenile.png"),
	"adult":preload("res://assets/ui/hunt-stage-information/corrected/adult.png")}
const CROPS := {"forest":Rect2(139,18,301,422),"stag":Rect2(110,27,330,413),"juvenile":Rect2(77,51,363,389),"adult":Rect2(110,0,330,440)}
const DISPLAY_ORDER := ["stag","forest","juvenile","adult"]
const FONT := preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
const LV_FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const PANEL_SIZE := Vector2(625,264)
const SOURCE_SIZE := Vector2(1273,537)
const PARRY_GAP := 13.0
var shell: Control
var content: Control
var shown_number := -1
const PORTRAIT_TRANSITION_SECONDS := .20
var portrait_transition: Tween

static func cards(number:int)->Array[Dictionary]:
	var row:=Catalog.encounter(number)
	var result:Array[Dictionary]=[]
	if row.is_empty():return result
	for species:String in DISPLAY_ORDER:
		var count:int=row.prey.count(species)
		if count==0:continue
		var rank:=Catalog.prey_grade(number,species)
		var parry:bool=(species=="juvenile" and row.enemy_skill=="juvenile_charge") or (species=="adult" and row.enemy_skill=="adult_successive_charge")
		result.append({"species":species,"level":Catalog.prey_stats(number,species).level,"rank":rank,"parry":parry,"count":count})
	return result

func _ready()->void:
	name="StageEnemyInformation";mouse_filter=MOUSE_FILTER_IGNORE;size=PANEL_SIZE
	add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	shell=Control.new();shell.mouse_filter=MOUSE_FILTER_IGNORE;shell.size=SOURCE_SIZE
	shell.scale=PANEL_SIZE/SOURCE_SIZE;add_child(shell)
	_picture(shell,ART.panel,Rect2(Vector2.ZERO,SOURCE_SIZE),true).name="CorrectedPanelShell"

func _label(parent:Node,text:String,rect:Rect2,px:int,center:=false,level:=false)->Label:
	var l:=Label.new();parent.add_child(l);l.text=text;l.position=rect.position;l.size=rect.size;l.mouse_filter=MOUSE_FILTER_IGNORE
	var font:Font=FONT
	if level:
		var bold:=FontVariation.new();bold.base_font=LV_FONT
		bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0};font=bold
	l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",Color("faf7f0"));l.add_theme_constant_override("outline_size",1)
	l.add_theme_color_override("font_outline_color",Color.BLACK)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l

func _picture(parent:Node,texture:Texture2D,rect:Rect2,stretch:=false)->TextureRect:
	var image:=TextureRect.new();parent.add_child(image);image.texture=texture;image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position=rect.position;image.size=rect.size;image.mouse_filter=MOUSE_FILTER_IGNORE;return image

func _chip(parent:Node,texture:Texture2D,rect:Rect2)->NinePatchRect:
	var image:=NinePatchRect.new();parent.add_child(image);image.texture=texture
	image.patch_margin_left=24;image.patch_margin_right=24;image.patch_margin_top=20;image.patch_margin_bottom=20
	image.position=rect.position;image.size=rect.size;image.mouse_filter=MOUSE_FILTER_IGNORE;return image

func _portrait(parent:Node,species:String,w:float,h:float)->void:
	var crop:Rect2=CROPS[species]
	var fit:=minf(1.0,minf((w-23.0)/crop.size.x,(h-51.0)/crop.size.y))
	var drawn:Vector2=(crop.size*fit).floor()
	var atlas:=AtlasTexture.new();atlas.atlas=PORTRAITS[species];atlas.region=crop;atlas.filter_clip=true
	var image:=_picture(parent,atlas,Rect2(Vector2(9+(w-18-drawn.x)*.5,h-45-drawn.y),drawn))
	image.name="Portrait_"+species
	var material:=ShaderMaterial.new();material.shader=preload("res://scripts/hunt_stage_portrait.gdshader")
	material.set_shader_parameter("crop",Vector4(crop.position.x,crop.position.y,crop.size.x,crop.size.y))
	material.set_shader_parameter("draw_size",drawn);image.material=material

func present(number:int,animate:=false)->void:
	if shown_number==number:return
	var entries:=cards(number)
	if entries.is_empty():return
	if portrait_transition != null: portrait_transition.kill()
	if animate: portrait_transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var next:=Control.new();next.mouse_filter=MOUSE_FILTER_IGNORE;next.name="StageInformationContent";shell.add_child(next)
	_picture(next,ART.stone,Rect2(50,14,104,65))
	_label(next,str(number),Rect2(50,9,104,66),45,true).name="StageNumber"
	_label(next,"전장정보",Rect2(172,12,400,60),39)
	var counts:={"normal":0,"strong":0,"boss":0}
	for entry in entries:counts[entry.rank]+=entry.count
	var ranks:=["normal","strong","boss"];var labels:=["일반","강적","보스"];var widths:=[163.,176.,183.]
	var cursor:=1229.
	for index in range(2,-1,-1):
		var count:int=counts[ranks[index]]
		if count==0:continue
		var width:float=widths[index];cursor-=width
		_chip(next,ART[ranks[index]],Rect2(cursor,22,width,49)).name="Count_"+ranks[index]
		_label(next,"%s %d"%[labels[index],count],Rect2(cursor,17,width,58),33,true);cursor-=16.
	var total:float=maxi(0,entries.size()-1)*25.
	for entry in entries:total+=300. if entry.rank=="boss" else 245.
	var left:float=(SOURCE_SIZE.x-total)*.5
	for index in entries.size():
		var entry:=entries[index];var boss:bool=entry.rank=="boss"
		var width:=300. if boss else 245.;var height:=250. if boss else 211.
		var card:=Panel.new();next.add_child(card);card.name="EnemyCard%d"%index
		card.position=Vector2(left,128 if boss else 166);card.size=Vector2(width,height);card.mouse_filter=MOUSE_FILTER_IGNORE
		if animate:
			card.position.x += 18.0
			card.modulate.a = 0.0
			portrait_transition.tween_property(card,"position:x",left,PORTRAIT_TRANSITION_SECONDS)
			portrait_transition.tween_property(card,"modulate:a",1.0,PORTRAIT_TRANSITION_SECONDS)
		card.set_meta("entry",entry)
		var black:=StyleBoxFlat.new();black.bg_color=Color.BLACK;black.set_corner_radius_all(30)
		card.add_theme_stylebox_override("panel",black)
		_portrait(card,entry.species,width,height)
		var shade:=ColorRect.new();card.add_child(shade);shade.color=Color.BLACK
		shade.position=Vector2(9,height-50);shade.size=Vector2(width-18,43);shade.mouse_filter=MOUSE_FILTER_IGNORE
		_picture(card,ART.gold if entry.parry else ART.silver,Rect2(0,0,width,height),true).name="PortraitRim"
		_label(card,"LV%d"%entry.level,Rect2(23,4,130,44),31,false,true).name="EnemyLevel"
		var names:={"forest":"꽃사슴","stag":"숫사슴","juvenile":"어린 수퇘지","adult":"큰 멧돼지"}
		_label(card,"%s ×%d"%[names[entry.species],entry.count],Rect2(0,height-49,width,44),29,true)
		if entry.rank!="normal":
			var tag_width:=108. if boss else 90.
			var tag:=_chip(card,ART.tag_boss if boss else ART.tag_strong,Rect2(width-tag_width-17,-12,tag_width,49 if boss else 42))
			tag.name="RankTag";_label(tag,"보스" if boss else "강적",Rect2(0,-1,tag_width,42),27,true)
		if entry.parry:
			var top:float=height+PARRY_GAP/shell.scale.y
			var chip:=_chip(card,ART.parry,Rect2((width-203.)*.5,top,203,53));chip.name="ParryChip"
			_picture(chip,ART.sword,Rect2(30,4,50,44));_label(chip,"패링",Rect2(88,2,90,48),30,true)
		left+=width+25.
	# The shell stays opaque; replace number/counts/cards in the same frame.
	if is_instance_valid(content):shell.remove_child(content);content.queue_free()
	content=next;shown_number=number
