extends Panel
## Fixed Figma geometry; encounter data supplies every label and portrait slot.
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const STONE := preload("res://assets/ui/hunt-stage-information/stage-stone.png")
const PARRY := preload("res://assets/ui/hunt-stage-information/parry-icon.png")
const DEER := preload("res://assets/ui/hunt-prep-02e/deer-portrait.png")
const JUVENILE := preload("res://assets/ui/hunt-stage-information/juvenile-portrait.png")
const ADULT := preload("res://assets/ui/hunt-stage-information/adult-portrait.png")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const PANEL_SIZE := Vector2(625,429)
var content: Control
var shown_number := -1

static func cards(number:int)->Array[Dictionary]:
	var row:=Catalog.encounter(number)
	var result:Array[Dictionary]=[]
	if row.is_empty():return result
	for species:String in row.prey:
		var existing:Dictionary={}
		for card in result:
			if card.species==species:existing=card;break
		if not existing.is_empty():existing.count+=1;continue
		var rank:=Catalog.prey_grade(number,species)
		var parry:bool=(species=="juvenile" and row.enemy_skill=="juvenile_charge") or (species=="adult" and row.enemy_skill=="adult_successive_charge")
		result.append({"species":species,"level":Catalog.prey_stats(number,species).level,"rank":rank,"parry":parry,"count":1})
	return result

func _ready()->void:
	name="StageEnemyInformation";mouse_filter=MOUSE_FILTER_IGNORE;size=PANEL_SIZE
	_skin(self,Color("101011"),Color("b5864d"),21)
	var inner:=Panel.new();add_child(inner);inner.position=Vector2(8,8);inner.size=PANEL_SIZE-Vector2(16,16);inner.mouse_filter=MOUSE_FILTER_IGNORE
	_skin(inner,Color.TRANSPARENT,Color("4f3825"),16)

func _skin(node:Panel,bg:Color,border:Color,radius:int)->void:
	var style:=StyleBoxFlat.new();style.bg_color=bg;style.border_color=border;style.set_border_width_all(2);style.set_corner_radius_all(radius);node.add_theme_stylebox_override("panel",style)

func _label(parent:Node,text:String,rect:Rect2,px:int,color:=Color.WHITE,center:=false)->Label:
	var l:=Label.new();parent.add_child(l);l.text=text;l.position=rect.position;l.size=rect.size;l.mouse_filter=MOUSE_FILTER_IGNORE
	var bold:=FontVariation.new();bold.base_font=FONT;bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}
	l.add_theme_font_override("font",bold);l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",0);l.add_theme_color_override("font_outline_color",color)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func _picture(parent:Node,texture:Texture2D,rect:Rect2)->TextureRect:
	var image:=TextureRect.new();parent.add_child(image);image.texture=texture;image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position=rect.position;image.size=rect.size;image.mouse_filter=MOUSE_FILTER_IGNORE;return image

func present(number:int)->void:
	if shown_number==number:return
	var entries:=cards(number)
	if entries.is_empty():return
	var next:=Control.new();next.mouse_filter=MOUSE_FILTER_IGNORE;next.name="StageInformationContent";add_child(next)
	_picture(next,STONE,Rect2(22,15,67,47));_label(next,str(number),Rect2(22,17,67,43),25,Color.WHITE,true)
	_label(next,"전장정보",Rect2(98,18,210,44),24,Color("faf3e8"))
	var line:=ColorRect.new();next.add_child(line);line.color=Color("5a402c");line.position=Vector2(23,76);line.size=Vector2(579,1);line.mouse_filter=MOUSE_FILTER_IGNORE
	var counts:={"normal":0,"strong":0,"boss":0}
	for entry in entries:counts[entry.rank]+=entry.count
	var ranks:=["normal","strong","boss"];var labels:=["일반","강적","보스"];var colors:=[Color("29292d"),Color("244f83"),Color("8d2c26")]
	var cursor:=596.
	for index in range(2,-1,-1):
		var count:int=counts[ranks[index]]
		if count==0:continue
		cursor-=73.;var chip:=Panel.new();next.add_child(chip);chip.position=Vector2(cursor,24);chip.size=Vector2(73,29);chip.mouse_filter=MOUSE_FILTER_IGNORE
		_skin(chip,colors[index],colors[index].lightened(.25),7);_label(chip,"%s %d"%[labels[index],count],Rect2(0,0,73,29),15,Color.WHITE,true);cursor-=6.
	var total:=float(entries.size())*135.+maxi(0,entries.size()-1)*12.
	for index in entries.size():
		var entry:=entries[index];var width:=148.5 if entry.rank=="boss" else 135.
		var card:=Panel.new();next.add_child(card);card.name="EnemyCard%d"%index;card.position=Vector2((625.-total)*.5+index*147.-(width-135.)*.5,112);card.size=Vector2(width,224);card.mouse_filter=MOUSE_FILTER_IGNORE
		card.set_meta("entry",entry);_skin(card,Color("080809"),Color("eac487") if entry.parry else Color("96999c"),11)
		var portrait:Texture2D=DEER
		if entry.species in ["juvenile","adult"]:
			portrait=JUVENILE if entry.species=="juvenile" else ADULT
		_picture(card,portrait,Rect2(4,23,width-8.,162))
		var shade:=ColorRect.new();card.add_child(shade);shade.color=Color("141313");shade.position=Vector2(4,184);shade.size=Vector2(width-8.,34);shade.mouse_filter=MOUSE_FILTER_IGNORE
		_label(card,"LV%d"%entry.level,Rect2(10,4,80,28),17)
		var names:={"forest":"꽃사슴","stag":"숫사슴","juvenile":"어린 수퇘지","adult":"큰 멧돼지"}
		_label(card,"%s ×%d"%[names[entry.species],entry.count],Rect2(4,184,width-8.,34),15,Color.WHITE,true)
		if entry.rank!="normal":
			var chip:=Panel.new();card.add_child(chip);chip.position=Vector2(width-49,-10);chip.size=Vector2(54,27);chip.mouse_filter=MOUSE_FILTER_IGNORE
			var strong:bool=entry.rank=="strong";_skin(chip,Color("244f83") if strong else Color("8d2c26"),Color("789ec4") if strong else Color("c58378"),6)
			_label(chip,"강적" if strong else "보스",Rect2(0,0,54,27),14,Color.WHITE,true)
		if entry.parry:
			var chip:=Panel.new();card.add_child(chip);chip.name="ParryChip";chip.position=Vector2((width-82.)*.5,237);chip.size=Vector2(82,28);chip.mouse_filter=MOUSE_FILTER_IGNORE
			_skin(chip,Color("2b1e12"),Color("ad8048"),6);_picture(chip,PARRY,Rect2(8,4,19,19));_label(chip,"패링",Rect2(31,0,46,28),15,Color("eac487"))
	# Replace the complete data group in one frame. The common frame never fades.
	if is_instance_valid(content):remove_child(content);content.queue_free()
	content=next;shown_number=number
