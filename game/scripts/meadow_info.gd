extends "res://scripts/hunt_stage_information.gd"
## Chapters 1–4, selection only. Keep the existing stage data and reveal cache.
const INK_FONT := preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const LAND := preload("res://assets/ui/ch01-hill/selection.png")
const GOLD := Color("efcb85")
const IVORY := Color("fff4d9")
const NAMES := {"forest":"꽃사슴","stag":"숫사슴","juvenile":"어린 수퇘지","adult":"큰 멧돼지"}
const WILD := {
	"Shield":preload("res://assets/ui/chapters541/Shield.png"),
	"Captain":preload("res://assets/ui/chapters541/Captain.png"),
	"Chief":preload("res://assets/ui/chapters541/Chief.png"),
	"Archer":preload("res://scripts/asadal_archer180.res"),
	"Spearman":preload("res://assets/ui/chapters541/Spearman.png"),
	"Weasel":preload("res://assets/ui/wildlife198/Weasel.png"),
	"RedFox":preload("res://assets/ui/wildlife198/RedFox.png"),
	"Wolf":preload("res://assets/ui/wildlife198/Wolf.png"),
	"ForestFox":preload("res://assets/ui/wildlife198/ForestFox.png"),
	"Lynx":preload("res://assets/ui/wildlife198/Lynx.png"),
	"Tiger":preload("res://assets/ui/wildlife198/Tiger.png"),
	"Marten":preload("res://assets/ui/wildlife198/Marten.png"),
	"BlackBear":preload("res://assets/ui/wildlife198/BlackBear.png"),
	"BrownBear":preload("res://assets/ui/wildlife198/BrownBear.png")
}
const HINTS := [
	"파란 스킬 버튼이 빛나면 일섬을 써 보세요.",
	"힘이 세 칸 차면 한결의 궁극기를 써 보세요.",
	"우람의 도발로 적의 시선을 끌어 보세요.",
	"새봄의 단검으로 적을 한 마리씩 쓰러뜨리세요.",
	"돌진 직전에 우람의 궁극기로 받아치세요.",
	"돌진을 막고 빛나는 버튼을 눌러 공격을 이으세요.",
	"패링에 성공하면 빛나는 버튼을 차례로 누르세요.",
	"수퇘지가 몸을 낮추면 돌진에 대비하세요.",
	"수퇘지가 돌진하기 전에 패링을 준비하세요.",
	"첫 돌진을 막은 뒤에도 다음 돌진에 대비하세요."
]
const BACKDROP := """
shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p=UV*vec2(1273.,537.);
	vec2 q=abs(p-vec2(636.5,268.5))-vec2(601.5,233.5);
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-27.;
	float l=dot(texture(TEXTURE,vec2(.18+.64*UV.x,.14+.50*UV.y)).rgb,vec3(.22,.69,.09));
	float edge=smoothstep(.1,.55,abs(UV.x-.46));
	float glow=exp(-6.*dot(UV-vec2(.24,.29),UV-vec2(.24,.29)));
	vec3 base=mix(vec3(.038,.095,.126),vec3(.080,.238,.25),l*(.84+.41*glow));
	base+=glow*vec3(.012,.044,.038);
	base*=1.-.34*edge;
	if(p.y<108.||p.y>426.){base=mix(base,vec3(.026,.071,.093),p.y<108.?.50:.77);}
	float t=clamp(.55+.29*cos(11.*UV.x-3.*UV.y)+.16*cos(9.*UV.y),0.,1.);
	vec3 brass=mix(vec3(.45,.29,.13),vec3(1.,.86,.54),t);
	base=mix(base,brass,smoothstep(-4.6,-3.4,d));
	base=mix(base,brass*.62,1.-smoothstep(.5,1.6,abs(d+11.)));
	base=mix(base,vec3(.082,.054,.04),smoothstep(-.7,.6,d));
	COLOR=vec4(base,1.-smoothstep(2.,5.,d));
}
"""
func _ready()->void:
	name="StageEnemyInformation"
	mouse_filter=MOUSE_FILTER_IGNORE
	size=PANEL_SIZE
	add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	shell=Control.new()
	shell.mouse_filter=MOUSE_FILTER_IGNORE
	shell.size=SOURCE_SIZE
	shell.scale=PANEL_SIZE/SOURCE_SIZE
	add_child(shell)
	var plate:=_picture(shell,LAND,Rect2(Vector2.ZERO,SOURCE_SIZE),true)
	var shader:=Shader.new()
	shader.code=BACKDROP
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	plate.material=mat
	var lines:=_layer(shell)
	lines.draw.connect(_details.bind(lines))
	_text(shell,"전장 정보",125,18,245,89,47,IVORY,false,false).name="StageInformationTitle"
	_text(shell,"공략",59,427,110,85,35,GOLD,true,true)

func _layer(parent:Control)->Control:
	var c:=Control.new()
	c.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.size=SOURCE_SIZE
	return c

func _text(parent:Control,txt:String,x:float,y:float,w:float,h:float,px:int,color:Color,center:=true,sans:=false)->Label:
	var l:=_label(parent,txt,Rect2(x,y,w,h),px,center,sans)
	if not sans:
		var face:=FontVariation.new()
		face.base_font=INK_FONT
		face.variation_embolden=.43
		l.add_theme_font_override("font",face)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",0)
	return l

func _gem(c:Control,x:float,y:float,w:float,h:float,col:Color)->void:
	c.draw_colored_polygon(PackedVector2Array([Vector2(x-w,y),Vector2(x,y-h),Vector2(x+w,y),Vector2(x,y+h)]),col)

func _details(c:Control)->void:
	for y in [108.,426.]:
		c.draw_line(Vector2(50,y),Vector2(1223,y),Color("a28a5a"),2,true)
		for x in [50.,1223.]:_gem(c,x,y,7,7,GOLD)
	c.draw_line(Vector2(191,451),Vector2(191,491),Color("82714d"),2,true)
	# Compass and hourglass
	var center:=Vector2(80,63)
	c.draw_arc(center,23,0,TAU,64,GOLD,3,true)
	c.draw_set_transform(center,.54)
	_gem(c,0,-10,8,21,GOLD)
	_gem(c,0,10,8,21,Color("a88351"))
	c.draw_circle(Vector2.ZERO,4,Color("0e2525"))
	c.draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var v:=Vector2(862,63)
		c.draw_line(v+Vector2(-18,side*20),v+Vector2(18,side*20),GOLD,4,true)
		c.draw_polyline([v+Vector2(-13,side*19),v+Vector2(-12,side*11),v,v+Vector2(12,side*11),v+Vector2(13,side*19)],GOLD,3,true)
	c.draw_colored_polygon([Vector2(852,78),Vector2(872,78),Vector2(862,68)],GOLD)

func _pill(parent:Control,rect:Rect2,fill:Color,rim:Color,r:int=14)->Panel:
	var p:=Panel.new()
	p.mouse_filter=MOUSE_FILTER_IGNORE
	p.position=rect.position
	p.size=rect.size
	var sb:=StyleBoxFlat.new()
	sb.set_corner_radius_all(r)
	sb.corner_detail=20
	sb.set_border_width_all(2)
	sb.bg_color=fill
	sb.border_color=rim
	p.add_theme_stylebox_override("panel",sb)
	parent.add_child(p)
	return p

func _rim(c:Control,v:Vector2,r:float,hot:bool)->void:
	var tone:=GOLD if hot else Color("a9c9bf")
	c.draw_circle(v+Vector2(0,5),r+8,Color("050f13"))
	c.draw_circle(v,r+3,Color("603c20") if hot else Color("244647"))
	c.draw_arc(v,r+2,0,TAU,144,tone,4,true)
	for s in [-1,1]:
		c.draw_arc(v,r+13,s*PI*.5-1.12,s*PI*.5+1.12,64,Color(tone,.62),2,true)
		_gem(c,v.x+s*(r+13),v.y,8,12,tone)

func _unit(parent:Control,entry:Dictionary,i:int,n:int,animate:bool,next_stage:int)->void:
	var solo:=n==1
	var species:String=entry.species
	var animal_name:String="단군왕검" if next_stage==60 else "성문 수비대장" if next_stage==55 else NAMES.get(species,Catalog.Expansion.NAMES.get(species,""))
	var card:=Panel.new()
	card.name="EnemyCard%d"%i
	card.mouse_filter=MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	parent.add_child(card)
	card.set_meta("entry",entry)
	var cx:=(365. if entry.parry or animal_name.length()>4 else 427.) if solo else 636.5+(i-(n-1)*.5)*(395. if n==3 else 504.)
	var cy:=267. if solo else 236.
	var r:=121. if solo else 90.
	card.position=Vector2(cx-r,cy-r)
	card.size=Vector2.ONE*2*r
	var rim:=_layer(card)
	rim.draw.connect(_rim.bind(rim,Vector2(r,r),r,entry.parry))
	var clip:=_pill(card,Rect2(0,0,r*2,r*2),Color("261e1b") if entry.parry else Color("102327"),Color.TRANSPARENT,int(r))
	clip.name="PortraitMask"
	clip.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	_picture(clip,preload("res://folio295/Dangun.res") if next_stage==60 else preload("res://scripts/gate181.res") if next_stage==55 else PORTRAITS.get(species,WILD.get(species)),Rect2(0,0,2*r,2*r)).name="Portrait_"+entry.species
	if solo:
		var info:String="연속 돌진" if entry.species=="adult" else "돌진"
		if int(next_stage)>10:
			info="일반 전투" if not entry.parry else ("연속 공격" if entry.rank=="boss" else "특수 공격")
		elif not entry.parry:info="일반 전투"
		_text(card,"Lv. %d"%entry.level,323,-6,175,61,39,GOLD,false,true).name="EnemyLevel"
		_text(card,animal_name,320,49,688,96,61 if animal_name.length()>6 else 67,IVORY,false)
		_text(card,info,323,159,220,70,39,Color("bddcd6"),false,true)
		if entry.count>1:
			var count_chip:=_pill(card,Rect2(r+62,-7,106,59),Color("1e5050"),Color("99dcca"),29)
			_text(count_chip,"×%d"%entry.count,0,-2,106,59,37,IVORY,true,true)
		if entry.parry:
			var chip:=_pill(card,Rect2(527 if info.length()>3 else 440,163,265,67),Color("51291d"),Color("ca9555"),32)
			chip.name="ParryChip"
			_picture(chip,ART.sword,Rect2(24,10,51,46))
			_text(chip,"패링 가능",79,0,160,66,34,Color("ffda99"),true,true)
	else:
		var lvl:=_pill(card,Rect2(r-62,2*r-25,124,51),Color("071b21"),Color("b49761") if entry.parry else Color("678888"),22)
		_text(lvl,"Lv. %d"%entry.level,0,-2,124,51,30,IVORY,true,true).name="EnemyLevel"
		_text(card,animal_name,r-192,2*r+27,384,64,42,IVORY)
		if entry.count>1:
			var many:=_pill(card,Rect2(-51 if entry.parry else r+48,-6,93,55),Color("1e5050"),Color("99dcca"),27)
			_text(many,"×%d"%entry.count,0,-2,93,54,34,IVORY,true,true)
		if entry.parry:
			var chip:=_pill(card,Rect2(r+42,-9,145,54),Color("64291a"),GOLD,26)
			chip.name="ParryChip"
			_picture(chip,ART.sword,Rect2(10,7,42,40))
			_text(chip,"패링",52,-2,76,54,31,Color("ffe2a5"),true,true)
	if animate:
		var y:=card.position.y
		card.position.y+=10
		card.modulate.a=0
		portrait_transition.tween_property(card,"position:y",y,PORTRAIT_TRANSITION_SECONDS)
		portrait_transition.tween_property(card,"modulate:a",1.,PORTRAIT_TRANSITION_SECONDS)

func present(number:int,animate:=false)->void:
	if shown_number==number or number<1 or number>Catalog.ALL_KEYS.size():return
	var entries:=cards(number)
	if entries.is_empty():return
	if portrait_transition!=null:portrait_transition.kill()
	if animate:portrait_transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var next:=_layer(shell)
	var secs:int=Catalog.encounter(number).seconds
	_text(next,"%d-%d"%[ceili(number/10.),(number-1)%10+1],352,19,175,88,41,GOLD,false,true).name="StageNumber"
	_text(next,"%02d:%02d"%[floori(secs/60.),secs%60],897,19,135,88,37,IVORY,false,true)
	var total:=0
	for entry in entries:total+=entry.count
	var rank:String=entries[0].rank
	var badge:=_pill(next,Rect2(1044,33,177,61),Color("193e41") if rank=="normal" else Color("63271c"),Color("537d7d") if rank=="normal" else Color("c78a53"),30)
	badge.name="Count_"+rank
	var title:String={"normal":"적 %d%s"%[total,"명" if number>40 else "마리"],"strong":"중간 보스","boss":"최종 보스"}[rank]
	_text(badge,title,0,-2,177,61,33,Color("c5efe4") if rank=="normal" else Color("ffdc9e"),true,true)
	_text(next,_hint(number,entries),221,427,995,85,36,Color("e6e6d8"),false,true)
	for i in entries.size():_unit(next,entries[i],i,entries.size(),animate,number)
	if is_instance_valid(content):
		shell.remove_child(content)
		content.queue_free()
	next.name="StageInformationContent"
	content=next
	shown_number=number
	if number in [2,3,4]:get_tree().call_group("ayun650","offer",self,"meadow_ch1_%02d_tip"%number)
	if composite!=null:
		if animate:
			composite.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
			portrait_transition.finished.connect(_cache_final_pose,CONNECT_ONE_SHOT)
		else:_cache_final_pose()

func _hint(number:int,entries:Array[Dictionary])->String:
	match number:
		56:return "두 궁병이 번갈아 조준합니다. 금빛 조준선을 살피세요."
		57:return "창병의 돌진을 막은 뒤 후열 궁병의 조준에 대비하세요."
		58:return "창병을 쓰러뜨리면 두 궁병의 보호가 풀립니다."
		59:return "돌진과 조준이 최대 세 번 이어집니다. 방패를 아껴 두세요."
		60:return "천둥을 막고 반격하세요. 첫 승리 시 단군왕검 획득."
		55:return "세 번의 강타를 방패로 막고 연계기로 반격하세요."
		51:return "창병의 돌진을 막고 연계기를 이어 가세요."
		52:return "조준 사격에 맞춰 우람의 방패로 패링하세요."
		53:return "원거리 영웅으로 창병 뒤의 궁병을 노리세요."
		54:return "창병의 돌진 뒤에는 궁병의 조준을 살피세요."
	for unit in entries:
		if unit.species=="Archer":return "원거리 영웅은 방패병 너머의 궁병을 노릴 수 있습니다."
	if number<=10:return HINTS[number-1]
	if number in [15,25]:return "패링 타이밍을 놓치면 다음 기회가 빨리 옵니다."
	var row:=Catalog.encounter(number)
	if row.rank=="midboss":return "두 차례의 특수 공격에 맞춰 패링을 준비하세요."
	if row.rank=="finalboss":return "특수 공격은 세 번입니다. 다음 패링도 준비하세요."
	for entry in entries:
		if entry.parry:
			if number>40 and entry.count>1:return "%s 두 명 중 공격을 예고하는 쪽을 보세요."%Catalog.Expansion.NAMES[entry.species]
			if entry.count>1:return "%s 두 마리 중 공격을 예고하는 쪽을 보세요."%Catalog.Expansion.NAMES[entry.species]
			return "%s의 공격 예고에 맞춰 패링하세요."%Catalog.Expansion.NAMES[entry.species]
	if entries.size()==1:return "한 대상에 집중해 적의 수를 줄이세요."
	return "남은 체력이 가장 적은 적부터 쓰러뜨리세요."
