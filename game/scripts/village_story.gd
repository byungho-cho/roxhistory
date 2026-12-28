extends CharacterGuide
# Village introduction and three reward receipts. Inherit CharacterGuide's pointer
# capture, skip-to-end, Android Back, and one-shot completion ownership.
const PORTRAIT := "res://village_story/pathfinder.png"
const KEY := preload("res://assets/ui/v0158/chapter-start-bg.png")
const HERITAGE := preload("res://era_art/pre.png")
const GOLD := Color("f9d58b")
const PAPER := Color("fff1cb")
var village_step: int = -1
var calm: bool
var tall: bool
var scrim: ColorRect
var shade: ShaderMaterial
var land: ShaderMaterial
var shine: ShaderMaterial
var mark: Control
var trim: Control
var base_pos: Vector2
var hand_pos: Vector2
var pw: float
var ph: float
var tx: float
var portrait_h: float
var scale_fit: float
var picture_cache: Texture2D
var cue: Label
var action: Control
var ink: RichTextLabel
var button_pointer:=-2
var button_tween:Tween
var touch_halo:Control
var pressure:=0.
var shimmer:=0.
var advancing := false
var award:TextureRect
var blink:ShaderMaterial
var flare:Control
const MOODS:="res://village_story/moods.png"

func remaining_pages()->Array[Dictionary]:
	var result:=super.remaining_pages()
	result[0]["village_step"]=village_step
	return result

func plane(parent: Node, label: String, rect: Rect2) -> Control:
	var c:=Control.new()
	c.name=label
	c.position=rect.position
	c.size=rect.size
	c.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

func shader_for(item: CanvasItem, program: Shader) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=program
	item.material=mat
	return mat

func _ready()->void:
	name="CharacterGuide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	if village_step==-1:set_meta("preview_tree",true)
	elif village_step<3:set_meta("story_reward",true)
	calm=app.reduced_ui_motion()
	tall=app.h>app.w
	var viewport_size:=Vector2(app.w,app.h)
	var safe_width:float=app.w-2*app.safe.x
	pw=494. if tall else 862.
	ph=223. if tall else 164.
	portrait_h=174. if tall else 284.
	tx=30. if tall else 277.
	scale_fit=minf(safe_width/(pw+34.),(app.h-2*app.safe.y)/(700. if tall else 532.))
	base_pos=Vector2((app.w-pw*scale_fit)*.5,app.h-app.safe.y-(ph+24.)*scale_fit).round()
	scrim=ColorRect.new()
	scrim.size=viewport_size
	scrim.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(scrim)
	shade=shader_for(scrim,preload("res://scripts/story_focus.gdshader"))
	shade.set_shader_parameter("screen",viewport_size)
	mark=plane(self,"TreePreview",Rect2(Vector2.ZERO,Vector2.ONE))
	mark.hide()
	mark.draw.connect(draw_beacon)
	layout=plane(self,"GuideLayout",Rect2(base_pos,Vector2(pw,ph)))
	layout.scale=Vector2.ONE*scale_fit
	panel_group=plane(layout,"PanelGroup",Rect2(0,0,pw,ph))
	panel_group.draw.connect(draw_shadow)
	var path:=PORTRAIT if village_step==-1 else MOODS
	picture_cache=load(path)
	var field:=picture(panel_group,HERITAGE,Rect2(0,0,pw,ph))
	land=shader_for(field,preload("res://scripts/story_scenery.gdshader"))
	land.set_shader_parameter("aspect",pw/ph)
	land.set_shader_parameter("height_px",ph)
	land.set_shader_parameter("seam",.01 if tall else .36)
	if village_step>=0:
		var cell:=AtlasTexture.new()
		cell.atlas=picture_cache
		var mood:=2 if village_step==4 else (3 if village_step==5 else village_step)
		cell.region=Rect2(627*(mood%2),627*int(mood/2),627,603)
		cell.filter_clip=true
		picture_cache=cell
	var width:=portrait_h*picture_cache.get_width()/picture_cache.get_height()
	var boundary:=0. if tall else ph-5.
	var crop:=plane(panel_group,"PortraitWindow",Rect2(-26,boundary-portrait_h-30,width+57.,portrait_h+30.))
	crop.clip_contents=true
	hand_pos=Vector2(28.,37.)
	if village_step==1:hand_pos.x-=14.
	character=picture(crop,picture_cache,Rect2(hand_pos,Vector2(width,portrait_h)))
	character.pivot_offset=Vector2(width*.53,portrait_h*.96)
	if village_step<2:
		blink=shader_for(character,preload("res://scripts/story_eyes.gdshader"))
		blink.set_shader_parameter("expression",village_step)
	character.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	character.name="GuideCharacter"
	trim=plane(panel_group,"BronzeInlay",Rect2(0,0,pw,ph))
	trim.draw.connect(draw_trim)
	panel_group.move_child(trim,1)
	var line_h:=24.
	var top:=17.
	FigmaArt.text(panel_group,"길잡이",Rect2(tx+20,top,66,line_h),18,FigmaArt.BODY,GOLD,false)
	var current:=maxi(village_step,0)+1
	var segment:="첫 터전   %d / 3" % current if village_step<3 else "첫 이웃   %d / 3"%(village_step-2)
	if village_step==5:segment="첫 이웃   3 / 3"
	FigmaArt.text(panel_group,segment,Rect2(pw-149,top,123,line_h),16,FigmaArt.BODY,Color("ffdf9e"))
	var title:=FigmaArt.text(panel_group,heading,Rect2(tx,45,pw-tx-25,41),30,FigmaArt.TITLE,PAPER,false)
	title.add_theme_constant_override("shadow_offset_y",2)
	title.add_theme_color_override("font_shadow_color",Color("000a0dcf"))
	text_labels.append(title)
	message=[
		"마을을 세우려면 나무가 필요해요.\n빛나는 나무부터 살펴볼까요?",
		"집을 튼튼하게 받쳐 줄\n돌도 모아 와요.",
		"재료가 다 모였어요.\n첫 건물은 촌장집이에요.",
		"보상을 받으면 가방이 열려요.\n이제 이웃이 지낼 움집을 지어요.",
		"빈집인 줄 어떻게 알았을까요?\n첫 손님을 맞으러 가요.",
		"함께 먹을 식량도 필요하겠죠?\n촌장집을 2단계로 넓혀 봐요.",
		"이제 농장을 지어 봐요.\n첫 곡식이 들어오면 사냥을 떠나요."
	][village_step+1]
	app.ayun.offer.call_deferred(self,app.ayun.STORIES[village_step+1])
	text_scroll=ScrollContainer.new()
	text_scroll.position=Vector2(tx,86)
	text_scroll.size=Vector2(pw-tx-(34 if tall else 205),61)
	text_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	text_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel_group.add_child(text_scroll)
	ink=RichTextLabel.new()
	ink.name="Instruction"
	ink.bbcode_enabled=true
	ink.scroll_active=false
	ink.mouse_filter=MOUSE_FILTER_IGNORE
	ink.size_flags_vertical=SIZE_EXPAND_FILL
	ink.size_flags_horizontal=SIZE_EXPAND_FILL
	ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	ink.autowrap_mode=TextServer.AUTOWRAP_OFF
	ink.add_theme_font_override("normal_font",FigmaArt.BODY)
	ink.add_theme_font_size_override("normal_font_size",21)
	ink.add_theme_color_override("default_color",Color("f6faef"))
	ink.add_theme_constant_override("line_separation",2)
	ink.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	var copy:=message
	for keyword in [["빛나는 나무"],["돌"],["촌장집"],["가방","움집"],["첫 손님"],["촌장집","2단계"],["농장","첫 곡식","사냥"]][village_step+1]:
		copy=copy.replace(keyword,"[color=#ffcf59]"+keyword+"[/color]")
	ink.text=copy
	text_scroll.add_child(ink)
	action=plane(panel_group,"AcceptReward" if village_step in [0,1,2] else "Begin",Rect2(pw-195,ph-75,168,52))
	action.pivot_offset=action.size*.5
	next_hint=picture(action,KEY,Rect2(Vector2.ZERO,action.size))
	next_hint.name="GuideAdvanceHint"
	shine=shader_for(next_hint,preload("res://scripts/first_guide_glint.gdshader"))
	cue=FigmaArt.text(action,["시작하기","보상 받기","보상 받기","보상 받기","주민 보기","마을로","좋아요"][village_step+1],Rect2(0,0,168,52),21,FigmaArt.TITLE,Color("4a2005"))
	touch_halo=plane(action,"TouchLight",Rect2(Vector2.ZERO,action.size))
	touch_halo.draw.connect(draw_press)
	action.accessibility_name=cue.text
	action.accessibility_description=heading+" "+message
	if village_step in [0,1,2]:
		var kind:String=FirstQuests.INTRO_KINDS[village_step]
		var icon:Texture2D=PlayChrome.CORN_ICON if kind=="grain" else FigmaArt.texture(kind)
		var award_pos:=Vector2(31,158) if tall else Vector2(pw-177,44)
		award=picture(panel_group,icon,Rect2(award_pos,Vector2(37,37)))
		award.pivot_offset=award.size*.5
		award.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var resource:="%s +%d" % [FirstQuests.INTRO_RESOURCES[village_step],FirstQuests.INTRO_AMOUNT]
		FigmaArt.text(panel_group,resource,Rect2(award_pos+Vector2(43,0),Vector2(125,37)),20,FigmaArt.BODY,GOLD,false)
		action.accessibility_description+=" "+resource
	flare=plane(self,"Response",Rect2(Vector2.ZERO,viewport_size))
	flare.draw.connect(draw_response)
	begin_reveal()
	if calm:finish_reveal()
	_process(0.)

func begin_reveal()->void:
	revealed=0.
	ink.visible_characters=0
	action.hide()
func finish_reveal()->void:
	revealed=message.length()
	ink.visible_characters=-1
	action.show()

func draw_press()->void:
	var box:=Rect2(Vector2(3,4),action.size-Vector2(6,9))
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.bg_color=Color(1.,.8,.35,.18*pressure)
	style.border_color=Color(1.,.95,.65,.92*pressure)
	style.set_border_width_all(2)
	style.shadow_size=11
	style.shadow_color=Color(1.,.59,.09,.58*pressure)
	touch_halo.draw_style_box(style,box)
	if shimmer>0. and not calm:
		for i in 8:
			var side:=1. if i%2==0 else -1.
			var start:=Vector2(84.+side*(58.+14.*sin(i*4.)),26.+cos(i*4.)*17.)
			var point:=start+Vector2(side*17.,-16.+5.*sin(i))*shimmer
			gem(touch_halo,point,3.7*sin(PI*shimmer),PAPER,1.5)

func press_state(amount:float)->void:
	pressure=amount
	if not calm:action.scale=Vector2.ONE*(1.-.068*amount)
	next_hint.self_modulate=Color.WHITE.lerp(Color(1.21,1.06,.79),amount)
	touch_halo.queue_redraw()

func relax(accepted:bool)->void:
	if button_tween:button_tween.kill()
	button_pointer=-2
	if calm:
		press_state(0.)
		return
	if accepted:press_state(1.)
	button_tween=action.create_tween().set_parallel(true)
	button_tween.tween_method(press_state,pressure,0.,.155 if accepted else .10).set_trans(Tween.TRANS_BACK if accepted else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if accepted:button_tween.tween_method(burst_progress,0.,1.,.20)

func burst_progress(t:float)->void:
	shimmer=t
	touch_halo.queue_redraw()

func handle_pointer(event:InputEvent)->bool:
	var id:=-2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:id=event.index
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):id=-1
	if id!=-2:
		var hit:=action.visible and Rect2(action.global_position,action.size*layout.scale).grow(5.).has_point(event.position)
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			if event.pressed and hit and presses.is_empty():
				button_pointer=id
				if button_tween:button_tween.kill()
				press_state(.42)
				button_tween=action.create_tween()
				button_tween.tween_method(press_state,.42,1.,.065)
			elif not event.pressed and button_pointer==id:
				if not hit and presses.has(id):presses[id].dragged=true
				relax(hit and not event.canceled and presses.has(id) and not presses[id].dragged and presses[id].start.distance_to(event.position)<=12)
		elif button_pointer==id and presses.has(id) and (not hit or presses[id].start.distance_to(event.position)>12):
			presses[id].dragged=true
			relax(false)
	return super.handle_pointer(event)

func advance()->void:
	if advancing:return
	if revealed>=message.length():
		advancing=true
		set_meta("story_exit",true)
		if is_instance_valid(award):app.chrome.receipt_source=award.get_global_rect().get_center()
		if not pages.is_empty():
			var next:Dictionary=pages.pop_front()
			var pending:=completions.duplicate()
			app.close_modal(false)
			app.show_character_guide(next.title,next.body,Callable(),false)
			app.overlay.pages.assign(pages)
			app.overlay.completions.assign(pending)
			return
	super.advance()

func _process(delta:float)->void:
	age+=delta
	var t:=2.5 if calm else age
	var show_t:=1.-pow(1.-clampf(t/.33,0.,1.),3.)
	scrim.modulate.a=show_t
	layout.modulate.a=show_t
	layout.position=base_pos+Vector2(0.,roundf((1.-show_t)*29.))
	animate_pose(t)
	if revealed<message.length():
		revealed=maxf(0.,t-.20)*DEFAULT_CHARS_PER_SECOND
		if revealed>=message.length():finish_reveal()
		else:ink.visible_characters=int(revealed)
	action.modulate.a=smoothstep(.64,.94,t) if revealed<message.length() else 1.
	land.set_shader_parameter("clock",t)
	shine.set_shader_parameter("seconds",t-.40)
	if not calm:trim.queue_redraw()
	if village_step!=-1:return
	var tree:Node2D=app.world.art_nodes.get(app.tutorial.target_id)
	if not is_instance_valid(tree) or tree.get_child_count()==0:
		mark.hide()
		shade.set_shader_parameter("at",Vector2(-900,-900))
		return
	var sprite:Sprite2D=tree.get_child(0)
	var at:Vector2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite).get_center()
	mark.position=at
	mark.set_meta('trunk',tree.get_global_transform_with_canvas().origin-at)
	mark.set_meta('half_height',(sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)).size.y*.5)
	mark.visible=at.y<base_pos.y-26.
	mark.modulate.a=smoothstep(.15,.45,t)
	shade.set_shader_parameter("at",at)
	shade.set_shader_parameter("pulse",sin(t*3.))
	if not calm:mark.queue_redraw()

func gem(p:Control,at:Vector2,r:float,c:Color,squash:=1.)->void:
	if r<.1:return
	p.draw_colored_polygon(PackedVector2Array([at-Vector2(r,0),at-Vector2(0,r*squash),at+Vector2(r,0),at+Vector2(0,r*squash)]),c)

func draw_shadow()->void:
	var skin:=StyleBoxFlat.new()
	skin.set_corner_radius_all(19)
	skin.corner_detail=16
	skin.bg_color=Color("0c191f")
	skin.shadow_color=Color("080e15a2")
	skin.shadow_size=17
	skin.shadow_offset=Vector2(0,6)
	panel_group.draw_style_box(skin,Rect2(0,0,pw,ph).grow(0.75))

func draw_trim()->void:
	var a:=trim
	var t:=0. if calm else age

	var y:=29.
	gem(a,Vector2(tx+6,y),7.,GOLD,1.12)
	gem(a,Vector2(tx+6,y),4.,Color("0b3f44"),1.12)
	gem(a,Vector2(tx+6,y),1.9,PAPER,1.12)
	# A soft pinstripe beside the name, fading out towards the progress ticks.
	var start:=tx+74.
	var finish:=pw-219.
	var colors:=PackedColorArray([Color("ffe4a4b5"),Color("c8924500"),Color("c8924500"),Color("ffe4a4b5")])
	var rule:=PackedVector2Array([Vector2(start,y-.66),Vector2(finish,y-.28),Vector2(finish,y+.28),Vector2(start,y+.66)])
	a.draw_polygon(rule,colors)
	gem(a,Vector2(start,y),2.8,GOLD,.82)
	for i in (2 if village_step>=3 else 3):
		var pos:=Vector2(pw-197+13*i,y)
		gem(a,pos,5.,GOLD)
		if i>(0 if village_step==5 else (village_step-3 if village_step>=3 else village_step)):gem(a,pos,3.5,Color("154347"))
		if village_step<0 and i==0:gem(a,pos,2.4,PAPER)
	if tall:return
	for i in 19:
		var phase:=fposmod(.377*i+t*.21,1.)
		var p:=Vector2(21+fmod(i*47.,228.)+sin(t*.8+i)*7.,ph-9-phase*185.)
		var b:=sin(phase*PI)*(.61+.31*sin(i+t*3.))
		var r:=1.25+fmod(i*1.6,1.7)
		a.draw_circle(p,3.*r,Color(1.,.66,.1,.09*b))
		gem(a,p,r,Color(1.,.92,.54,b),1.55)

func draw_beacon()->void:
	var p:=mark
	var t:=0. if calm else age
	var w:=sin(3.7*t)
	p.draw_set_transform(mark.get_meta('trunk',Vector2(0,39)),0,Vector2(1.,.36))
	for layer in [[15.,.10],[8.,.25],[2.,.95]]:
		p.draw_arc(Vector2.ZERO,39.+1.5*w,0.,TAU,76,Color(1.,.83,.27,layer[1]),layer[0],true)
	p.draw_set_transform(Vector2(0.,-float(mark.get_meta('half_height',46.))-15.+3.*w),0)
	for i in 3:
		var r:=13.-i*2.
		var o:=Vector2(0,1.-i)
		p.draw_colored_polygon(PackedVector2Array([o+Vector2(-r,-3),o+Vector2(0,1),o+Vector2(r,-3),o+Vector2(0,r)]),[Color("77370e"),Color("ffdc58"),Color("fff2b5")][i])
	gem(p,Vector2(0,-8),5.,Color("ffe888"),1.35)
	p.draw_set_transform(Vector2.ZERO,0)
	for i in 10:
		var wave:=fposmod(t*.55+i*.31,1.)
		var pos:=Vector2((-1. if i%2 else 1.)*(26.+13.*sin(i+t)),33.-wave*68.)
		gem(p,pos,2.*sin(wave*PI),Color("fff3b7"),1.8)

func animate_pose(t:float)->void:
	if calm:return
	var rise:=clampf(t/.40,0.,1.)
	var damp:=exp(-5.8*t)
	var sway:=sin(3.15*t+.3)*.008
	var bob:=1.7*sin(3.15*t)
	var roll:=0.
	var offset:=0.
	match village_step:
		-1:
			offset=-36.*pow(1.-rise,3.)
			roll=.06*damp*sin(11.*t-1.3)
			roll+=.016*sin(4.*t)*exp(-1.1*t)
		0:
			offset=-22.*pow(1.-rise,3.)
			roll=-.153*exp(-3.8*t)*cos(t*11.6)
			bob+=6.8*exp(-pow((t-.46)/.107,2.))
		1:
			roll=.096*exp(-3.7*t)*sin(t*16.-1.)
			bob+=8.*exp(-pow((t-.25)/.082,2.))+5.*exp(-pow((t-.53)/.095,2.))
		2,4:
			bob+=27.*exp(-pow((t-.145)/.113,2.))+10.*exp(-pow((t-.49)/.1,2.))
			roll=-.14*exp(-3.1*t)*sin(t*11.)
	# Look towards the objective, glance at the message, then settle.
	var cycle:=fposmod(t,4.87)
	var attention:=smoothstep(.81,1.22,cycle)*(1.-smoothstep(2.29,2.63,cycle))
	var breath:=sin(t*2.52-.54)
	if blink:
		var b:=fposmod(t-[1.42,1.98,1.17][village_step+1],3.74)
		blink.set_shader_parameter("closed",smoothstep(0.,.053,b)*(1.-smoothstep(.104,.186,b)))
		blink.set_shader_parameter("glance",attention)
	var beat:=exp(-pow((cycle-1.22)/.24,2.))
	if village_step==2:
		bob+=3.*sin(13.*t)*exp(-1.65*t)
		roll+=.012*sin(5.2*t)
	else:
		bob+=beat*2.8
		roll+=.024*beat-.009*attention
	bob+=1.35*breath
	character.rotation=roll+sway
	character.position=hand_pos+Vector2(offset,bob+29.*pow(1.-rise,3.))
	if is_instance_valid(award):
		award.scale=Vector2.ONE*(1.+.22*sin(clampf((t-.21)/.32,0.,1.)*PI)+.028*sin(4.9*t))
	flare.queue_redraw()

func spark(at:Vector2,r:float,alpha:float)->void:
	if alpha<=.01:return
	flare.draw_circle(at,r*1.3,Color(1,.75,.17,.13*alpha))
	var poly:=PackedVector2Array()
	for i in 8:poly.append(at+Vector2.from_angle(i*.7854)*Vector2(.83,1.1)*r*(1. if i%2==0 else .3))
	flare.draw_colored_polygon(poly,Color(1.,.95,.64,alpha))

func draw_response()->void:
	if calm:return
	var t:=age
	if village_step==-1:
		if not mark.visible:return
		var origin:=character.get_global_transform()*Vector2(.897*character.size.x,.325*character.size.y)
		var dest:=mark.position+Vector2(-22.,-8.)
		for i in 21:
			var u:float=(fposmod(t,3.6)-.41-i*.014)/.74
			if u<=0. or u>=1.:continue
			var at:=origin.lerp(dest,smoothstep(0.,1.,u))+Vector2(0.,-20.*sin(u*PI))
			var a:=sin(PI*u)*(1.-i/22.)
			at+=Vector2.from_angle(i*2.4+t*4.)*i*.5
			spark(at,(5.7 if i==0 else 2.6)*a+.5,a)
		return
	var width:=character.size.x
	var height:=character.size.y
	var tf:=character.get_global_transform()
	var q:=award.get_global_rect().get_center() if is_instance_valid(award) else action.get_global_rect().get_center()+Vector2(-77.,-17.)*scale_fit
	for i in 5:
		var s:=fposmod(t*.68+.2*i,1.)
		spark(q+Vector2.from_angle(i*2.4+t)*21.*scale_fit,3.5*scale_fit,sin(s*PI)*.81)
	if village_step in [3,5]:return
	if village_step==0:
		var thumb:=tf*Vector2(width*.78,height*.42)
		for j in 3:
			var k:=fposmod(t-.24-j*.07,2.55)
			if k>.65:continue
			spark(thumb+Vector2.from_angle(-1.9+j*.86)*(11.+k*24.)*scale_fit,(8.-j)*scale_fit,sin(k/.65*PI))
	elif village_step==1:
		for hand in [Vector2(.47,.69),Vector2(.78,.55)]:
			var start:Vector2=tf*(character.size*hand)
			var f:=clampf((t-(.33 if hand.x<.6 else .55))/.41,0.,1.)
			for i in 4:
				var d:=Vector2.from_angle(-2.6+.74*i)
				spark(start+d*(20.+f*26.)*scale_fit,5.*scale_fit,sin(f*PI))
	else:
		for i in 39:
			var u:float=(t-.23-.024*(i%12))/(1.15+.14*(i%4))
			if u<=0. or u>=1.:continue
			var at:=tf*Vector2(width*(.50+(.43 if i%2 else -.43)),.31*height)
			var drift:=Vector2((.65+sin(i*2.4))*(1. if i%2 else -1.)*68.*u,-(172.+85.*sin(i*4.2))*u+313.*u*u)
			spark(at+drift*scale_fit,scale_fit*(3.+i%5),sin(PI*u))
