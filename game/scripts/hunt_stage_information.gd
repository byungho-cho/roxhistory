extends Panel
const Field=preload("res://scripts/field_skin.gd")
## Final separated UI and face-centered portraits; encounter data remains authoritative.
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const ART := {
	"background":preload("res://assets/ui/hunt-stage-information/final/panel_black_80.png"),
	"panel":preload("res://assets/ui/hunt-stage-information/final/panel_gold_frame.png"),
	"title":preload("res://assets/ui/hunt-stage-information/final/title_battlefield_info.png"),
	"stone":preload("res://assets/ui/hunt-stage-information/final/stage_stone.png"),
	"normal":preload("res://assets/ui/hunt-stage-information/final/chip_normal.png"),
	"strong":preload("res://assets/ui/hunt-stage-information/final/chip_strong.png"),
	"boss":preload("res://assets/ui/hunt-stage-information/final/chip_boss.png"),
	"tag_strong":preload("res://assets/ui/hunt-stage-information/final/tag_strong.png"),
	"tag_boss":preload("res://assets/ui/hunt-stage-information/final/tag_boss.png"),
	"parry":preload("res://assets/ui/hunt-stage-information/final/chip_parry.png"),
	"sword":preload("res://assets/ui/hunt-stage-information/final/parry_sword.png"),
	"silver":preload("res://assets/ui/hunt-stage-information/final/portrait_rim_silver.png"),
	"gold":preload("res://assets/ui/hunt-stage-information/final/portrait_rim_gold.png")}
const PORTRAITS := {
	"King183":preload("res://folio295/Dangun.res"),
	"Gate181":preload("res://scripts/gate181.res"),
	"Archer":preload("res://scripts/asadal_archer180.res"),
	"forest":preload("res://assets/ui/hunt-stage-information/final/flower_deer.png"),
	"stag":preload("res://assets/ui/hunt-stage-information/final/stag.png"),
	"juvenile":preload("res://assets/ui/hunt-stage-information/final/young_boar.png"),
	"adult":preload("res://assets/ui/hunt-stage-information/final/boss_boar.png")}
const DISPLAY_ORDER := ["stag","forest","juvenile","adult"]
const FONT := preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
const LV_FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const PANEL_SIZE := Vector2(625,264)
const SOURCE_SIZE := Vector2(1273,537)
const PARRY_GAP := 13.0
const REVEAL_SHADER := preload("res://assets/ui/ch01-hill/info-reveal.gdshader")
var composite:SubViewport
var reveal_material:ShaderMaterial
var shell: Control
var content: Control
var shown_number := -1
const PORTRAIT_TRANSITION_SECONDS := .20
var portrait_transition: Tween

static func cards(number:int)->Array[Dictionary]:
	var row:=Catalog.encounter(number)
	var result:Array[Dictionary]=[]
	if row.is_empty():return result
	if number>10:
		var seen:=[]
		for i in row.forest_species.size():
			var id:String=row.forest_species[i]
			if id in seen:continue
			seen.append(id)
			result.append({"species":id,"level":row.prey_level,"rank":"boss" if number%10==0 else ("strong" if number%10==5 else "normal"),"parry":i in row.dangerous,"count":row.forest_species.count(id)})
		return result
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
	var metal:=Field.metal(shell,Rect2(Vector2.ZERO,SOURCE_SIZE),3.2,119.)
	metal.name="FieldInformation"

func enable_reveal()->void:
	if composite!=null:return
	composite=SubViewport.new()
	composite.size=Vector2i(SOURCE_SIZE)
	composite.disable_3d=true
	composite.transparent_bg=true
	composite.gui_disable_input=true
	composite.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(composite)
	shell.reparent(composite,false)
	shell.scale=Vector2.ONE
	var surface:=_picture(self,composite.get_texture(),Rect2(Vector2.ZERO,PANEL_SIZE),true)
	surface.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	reveal_material=ShaderMaterial.new()
	reveal_material.shader=REVEAL_SHADER
	surface.material=reveal_material

func set_reveal(amount:float)->void:
	reveal_material.set_shader_parameter("reveal",amount)

func _cache_final_pose()->void:
	composite.render_target_update_mode=SubViewport.UPDATE_ONCE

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
	# The approved PNG already defines its face crop. Do not crop its atlas again.
	var mask:=Panel.new();parent.add_child(mask);mask.name="PortraitMask"
	mask.size=Vector2(w,h);mask.mouse_filter=MOUSE_FILTER_IGNORE
	var black:=StyleBoxFlat.new();black.bg_color=Color.BLACK;black.set_corner_radius_all(30)
	mask.add_theme_stylebox_override("panel",black)
	mask.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var image:=_picture(mask,PORTRAITS[species] if species in PORTRAITS else load("res://assets/ui/chapters541/"+species+".png"),Rect2(0,0,w,h))
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if w/h>1.25:
		image.size=Vector2(h*1.06,h*.86)
		image.position=Vector2((w-image.size.x)*.60,0.)
	if species=="ForestFox":
		image.position+=Vector2(-.105*image.size.x,-.29*image.size.y)
		image.size*=Vector2(1.27,1.30)
	image.name="Portrait_"+species

func present(number:int,animate:=false)->void:
	if shown_number==number:return
	var entries:=cards(number)
	if entries.is_empty():return
	if portrait_transition != null: portrait_transition.kill()
	if animate: portrait_transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var next:=Control.new();next.mouse_filter=MOUSE_FILTER_IGNORE;next.name="StageInformationContent";shell.add_child(next)
	_picture(next,ART.stone,Rect2(70,25,112,79))
	_label(next,str((number-1)%10+1),Rect2(70,19,112,79),48,true).name="StageNumber"
	var title:=_label(next,"전장 정보",Rect2(202,19,390,80),55,false,true)
	title.name="StageInformationTitle";title.accessibility_name="전장정보"
	var counts:={"normal":0,"strong":0,"boss":0}
	for entry in entries:counts[entry.rank]+=entry.count
	var ranks:=["normal","strong","boss"];var labels:=["일반","강적","보스"];var widths:=[163.,176.,183.]
	var cursor:=1208.
	for index in range(2,-1,-1):
		var count:int=counts[ranks[index]]
		if count==0:continue
		var width:float=widths[index];cursor-=width
		_chip(next,ART[ranks[index]],Rect2(cursor,33,width,61)).name="Count_"+ranks[index]
		_label(next,"%s %d"%[labels[index],count],Rect2(cursor,28,width,69),39,true);cursor-=16.
	var gap:=31.
	var slot:=minf(359.,(SOURCE_SIZE.x-120.-gap*(entries.size()-1))/entries.size())
	var total:float=maxi(0,entries.size()-1)*gap
	for entry in entries:total+=slot
	var left:float=(SOURCE_SIZE.x-total)*.5
	for index in entries.size():
		var entry:=entries[index];var boss:bool=entry.rank=="boss"
		var width:=slot;var height:=235. if entry.parry else 247.
		var solo:=entries.size()==1
		if solo:
			width=332.
			height=288.
			left=174.
		var card:=Panel.new();next.add_child(card);card.name="EnemyCard%d"%index
		card.position=Vector2(left,177 if solo else 152 if entry.parry else 169);card.size=Vector2(width,height);card.mouse_filter=MOUSE_FILTER_IGNORE
		if animate:
			card.position.x += 18.0
			card.modulate.a = 0.0
			portrait_transition.tween_property(card,"position:x",left,PORTRAIT_TRANSITION_SECONDS)
			portrait_transition.tween_property(card,"modulate:a",1.0,PORTRAIT_TRANSITION_SECONDS)
		card.set_meta("entry",entry)
		var black:=StyleBoxFlat.new();black.bg_color=Color.BLACK;black.set_corner_radius_all(30)
		card.add_theme_stylebox_override("panel",black)
		_portrait(card,"King183" if number==60 else "Gate181" if number==55 else entry.species,width,height)
		var names:={"forest":"꽃사슴","stag":"숫사슴","juvenile":"어린 수퇘지","adult":"큰 멧돼지"}
		var who:String="단군왕검" if number==60 else "성문 수비대장" if number==55 else names.get(entry.species,Catalog.Expansion.NAMES.get(entry.species,""))
		if solo:
			_picture(card,ART.gold if entry.parry else ART.silver,Rect2(0,0,width,height),true).name="PortraitRim"
			var name_label:=_label(next,who,Rect2(576,192,604,97),66,false,true)
			name_label.add_theme_color_override("font_color",Color("fff1ca") if entry.parry else Field.WHITE)
			var lv:=_label(next,"Lv. %d    ·    %d%s"%[entry.level,entry.count,"명" if number>40 else "마리"],Rect2(580,289,565,73),47,false,true)
			lv.add_theme_color_override("font_color",Field.SILVER)
			lv.name="EnemyLevel"
			if entry.parry:
				var badge:=_chip(next,ART.parry,Rect2(578,383,260,68))
				badge.name="ParryChip"
				_picture(badge,ART.sword,Rect2(44,5,59,55))
				_label(badge,"패링",Rect2(105,0,117,65),39,true,true)
			else:
				name_label.position.y+=39.
				lv.position.y+=39.
			continue
		var shade:=ColorRect.new();card.add_child(shade);shade.color=Color.BLACK
		shade.position=Vector2(9,height-59);shade.size=Vector2(width-18,52);shade.mouse_filter=MOUSE_FILTER_IGNORE
		_picture(card,ART.gold if entry.parry else ART.silver,Rect2(0,0,width,height),true).name="PortraitRim"
		_label(card,"LV%d"%entry.level,Rect2(23,5,130,51),39,false,true).name="EnemyLevel"
		_label(card,"%s ×%d"%[names.get(entry.species,Catalog.Expansion.NAMES.get(entry.species,"")),entry.count],Rect2(0,height-63,width,58),39 if who.length()<=5 else 34,true,true)
		if entry.rank!="normal":
			var tag_width:=108. if boss else 90.
			var tag:=_chip(card,ART.tag_boss if boss else ART.tag_strong,Rect2(width-tag_width-17,-12,tag_width,49 if boss else 42))
			tag.name="RankTag";_label(tag,"보스" if boss else "강적",Rect2(0,-1,tag_width,42),27,true)
		if entry.parry:
			var top:float=height+22.
			var chip:=_chip(card,ART.parry,Rect2((width-203.)*.5,top,203,53));chip.name="ParryChip"
			_picture(chip,ART.sword,Rect2(30,4,50,44));_label(chip,"패링",Rect2(88,2,90,48),36,true)
		left+=width+gap
	# Keep shell/header stable; replace number/counts/cards in the same frame.
	if is_instance_valid(content):shell.remove_child(content);content.queue_free()
	content=next;shown_number=number
	if composite!=null:
		if animate:
			composite.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
			portrait_transition.finished.connect(_cache_final_pose,CONNECT_ONE_SHOT)
		else:
			_cache_final_pose()
