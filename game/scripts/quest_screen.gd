class_name QuestScreen
extends RefCounted

const Guide:=FirstQuests.Guide
const Village = preload("res://scripts/village_ui.gd")
const EXTENT := Vector2(1160,624)
const STEP := 98
const GUIDE := [
	"나무가 있는 곳으로 이동해 직접 채집하세요.",
	"돌이 있는 곳으로 이동해 직접 채집하세요.",
	"건설할 자리를 고른 뒤 완공을 기다리세요.",
	"건설 메뉴에서 움집을 고르세요.",
	"마을에 찾아온 손님에게 말을 걸어 보세요.",
	"촌장집을 선택하고 업그레이드를 누르세요.",
	"건설 메뉴에서 농장을 고르세요.",
	"농장을 선택하고 주민 추가를 누르세요."
]
const REWARD_NAME := ["목재", "석재", "곡식"]
const SCENES := ["res://assets/ui/chapters541/2.png", "res://assets/ui/forest-selection-preview/Ch03-Bangudae.webp",
	"res://era_art/pre.png","res://assets/ui/d0031/bag.png","res://tutorial_art/first-light.png","res://era_art/pre.png",
	"res://assets/ui/ch01-hill/selection.png","res://tutorial_art/first-light.png"]
const BANNER := """
shader_type canvas_item;
uniform vec2 crop=vec2(1.);
uniform vec2 origin=vec2(0.);
uniform float finished=0.;
uniform float motion=0.;
void fragment(){
	vec2 uv=UV;

	vec3 art=texture(TEXTURE,origin+uv*crop).rgb;
	float m=smoothstep(0.24,0.78,UV.x);
	m*=1.-.42*smoothstep(.48,.62,UV.y)*(1.-smoothstep(.55,.73,UV.x));
	float floorMask=smoothstep(0.70,1.,UV.y);
	vec3 ink=mix(vec3(0.048,0.102,0.106),vec3(0.07,0.156,0.155),1.-UV.y);
	vec3 c=mix(ink,art,(0.075*smoothstep(.14,.35,UV.x)+0.925*m)*(1.-0.59*floorMask));
	c+=finished*vec3(.19,.081,.014)*(1.-UV.y)*(.6+.4*sin(UV.x*49.+UV.y*9.+TIME*.7*motion));
	c+=vec3(0.22,0.135,0.045)*motion*max(0.,sin(TIME*1.5))*smoothstep(0.5,1.,UV.x)*pow(max(0.,1.-UV.y),3.);
	COLOR=vec4(c,1.)*COLOR.a;
}"""
var app: Node
var panel: Panel
var list: QuestScroll
var entries: Array[DemoButton] = []
var details: Control
var summary: Control
var selected := 0
var snapshot := []
var art_shader: Shader
var busy := false
var prevent_tap_until:=0

# This journal owns touch drags only. Mouse wheel and scrollbar stay native.
class QuestScroll extends DevelopmentSettingsScroll:
	var speed:=0.
	var last_y:=0.
	var sample_ms:=0
	var travel:=0.
	var quiet:=false
	var stopping:=false
	func halt()->void:
		speed=0.
		set_process(false)
	func reset_top()->void:
		halt()
		cancel_row_touches(self)
		finger=-1
		dragging=false
		stopping=false
		scroll_vertical=0
	func _input(event:InputEvent)->void:
		if not is_visible_in_tree():
			halt()
			finger=-1
			return
		if event is InputEventMouseButton or event is InputEventPanGesture:
			halt()
			return
		if event is InputEventScreenTouch:
			if event.pressed and finger==-1:
				stopping=absf(speed)>70.
				halt()
				if not get_global_rect().has_point(event.position):return
				finger=event.index
				origin=event.position
				origin_scroll=scroll_vertical
				dragging=false
				last_y=origin.y
				sample_ms=Time.get_ticks_msec()
				if stopping:get_viewport().set_input_as_handled()
			elif not event.pressed and event.index==finger:
				finger=-1
				if dragging or stopping or event.canceled:
					cancel_row_touches(self)
					get_viewport().set_input_as_handled()
				if dragging and not quiet and not event.canceled and Time.get_ticks_msec()-sample_ms<95 and absf(speed)>65.:
					travel=scroll_vertical
					set_process(true)
				else:halt()
				dragging=false
				stopping=false
		elif event is InputEventScreenDrag and finger==event.index:
			var scale_y:=maxf(.01,get_global_transform_with_canvas().y.length())
			if not dragging and absf(event.position.y-origin.y)>9.*scale_y:
				dragging=true
				cancel_row_touches(self)
			if not dragging:return
			var now:=Time.get_ticks_msec()
			var dt:=maxf(.004,(now-sample_ms)*.001)
			var v:=clampf((last_y-event.position.y)/scale_y/dt,-3600.,3600.)
			speed=lerpf(speed,v,1.-exp(-dt*32.)) if signf(speed)==signf(v) else v
			sample_ms=now
			last_y=event.position.y
			scroll_vertical=origin_scroll+roundi((origin.y-last_y)/scale_y)
			get_viewport().set_input_as_handled()
	func _ready()->void:
		halt()
	func _process(dt:float)->void:
		if finger!=-1 or not is_visible_in_tree() or quiet:
			halt()
			return
		var bar:=get_v_scroll_bar()
		var end:=maxf(0.,bar.max_value-bar.page)
		var decay:=exp(-6.4*dt)
		travel=clampf(travel+speed*(1.-decay)/6.4,0.,end)
		speed*=decay
		scroll_vertical=roundi(travel)
		if absf(speed)<12. or travel<=0. or travel>=end:halt()

class Motes extends Node2D:
	var t:=0.
	func _process(dt:float)->void:
		t+=dt
		queue_redraw()
	func _draw()->void:
		for i in 12:
			var p:=fposmod(i*.629+t*.17,1.)
			var at:=Vector2(336+fmod(i*89.,343.)+sin(t*.76+i)*11.,209.-p*193.)
			var alpha:=sin(p*PI)*(.55+.29*sin(t*2.+i))
			draw_circle(at,5,Color(1.,.68,.20,.16*alpha),true,-1,true)
			draw_circle(at,1.1+i%3*.3,Color(1.,.93,.58,alpha),true,-1,true)

class TrackMark extends Control:
	var state: String
	func _draw() -> void:
		var c:=size*.5
		var col:=Color("f5cd82") if state=="pending" else Color("a7d8bd") if state=="paid" else Color("f1d195") if state=="now" else Color("91a6a2")
		if state=="later":
			draw_arc(c,9.,0.,TAU,32,col,1.8,true)
			return
		if state=="locked":
			draw_arc(c+Vector2(0,-3),5.,PI,TAU,22,col,2.3,true)
			draw_style_box(Village.plate(col,Color.TRANSPARENT,3),Rect2(c-Vector2(8,3),Vector2(16,13)))
			draw_circle(c+Vector2(0,3),2,Color("263331"),true,-1,true)
			return
		if state=="now":
			draw_arc(c,11.,0,TAU,40,col,1.75,true)
			draw_colored_polygon(PackedVector2Array([c+Vector2(0,-7),c+Vector2(5,0),c+Vector2(0,7),c-Vector2(5,0)]),col)
			return
		draw_circle(c,12,Color(col,.12),true,-1,true)
		draw_arc(c,12,0,TAU,48,Color(col,.65),1.4,true)
		draw_polyline(PackedVector2Array([c+Vector2(-6,0),c+Vector2(-1.5,4.5),c+Vector2(6,-4.5)]),col,2.7,true)

func _init(owner_app: Node) -> void:
	app=owner_app

func _group(parent: Control, bounds: Rect2) -> Control:
	var box:=Control.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.position=bounds.position
	box.size=bounds.size
	parent.add_child(box)
	return box

func _label(parent: Control, t:String, r:Rect2, px:int, ink:Color, align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var l:=Village.label_on(parent,t,r,px,ink)
	l.horizontal_alignment=align
	return l

func _rule(parent:Control,r:Rect2,c:=Color("e4bc7659"))->void:
	QuestRewards.rule(parent,r).color=c

func _state(i:int)->String:
	var s:Dictionary=app.model.state
	if i>=Guide.START:
		var key:String=Guide.STEPS[i-Guide.START].id
		if key in s.get(Guide.PAID,[]):return "paid"
		if key in s.get(Guide.DONE,[]):return "pending"
		return "now" if FirstQuests.display(s)==i or (Guide.optional(i) and QuestRewards.optional_ready(s)) else "locked"
	var id:String=FirstQuests.IDS[i]
	if id in s.get("quests_claimed",[]):return "paid"
	if id in s.get("quests_done",[]):return "pending"
	return "now" if FirstQuests.current(s)==i else "locked"

# Keep stable quest IDs in entries, and reorder only the visual children.
func ordered_ids()->Array[int]:
	var buckets:=[[],[],[],[],[]]
	var current:=FirstQuests.display(app.model.state)
	for i in entries.size():
		var status:=_state(i)
		var rank:=0 if i==current else (1 if status=="pending" else (2 if status=="now" else (3 if status=="locked" else 4)))
		buckets[rank].append(i)
	var order:Array[int]=[]
	for bucket in buckets:order.append_array(bucket)
	return order

func _first()->int:
	return entries.size()-1 if _finished() else ordered_ids()[0]

func focus_selected()->void:
	list.reset_top()
	list.scroll_vertical=STEP*entries[selected].get_index()

func open()->void:
	var room:=Vector2(app.w,app.h)-Vector2(app.safe)*2.-Vector2(48,48)
	var k:=minf(room.x/EXTENT.x,room.y/EXTENT.y)*.957
	panel=QuestRewards.dialog(app,"QuestScreen",EXTENT,k)
	app.overlay.get_child(0).color=Color("060e13a3")
	panel.set_meta("journal_controller",self)
	Village.frame(panel,0,true)
	var x:=QuestRewards.art_button(app,panel,"QuestClose",Rect2(0,0,60,60),app.close_modal)
	Village.corner(panel,x)
	app.picture(panel,VillageHudArt.MISSION,Rect2(34,18,56,64))
	_label(panel,"가이드 퀘스트",Rect2(104,13,275,68),36,Village.IVORY)
	summary=_group(panel,Rect2(416,15,694,66))
	_rule(panel,Rect2(34,93,1092,1.5))
	_rule(panel,Rect2(406,116,1,468))
	list=QuestScroll.new()
	list.quiet=app.reduced_ui_motion()
	list.name="QuestList"
	list.position=Vector2(32,118)
	list.size=Vector2(357,STEP*5-10)
	list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(list)
	var rail:=list.get_v_scroll_bar()
	var track:=Village.plate(Color("101e21"),Color.TRANSPARENT,3)
	track.content_margin_left=4
	track.content_margin_right=3
	rail.add_theme_stylebox_override("scroll",track)
	for bar in ["grabber","grabber_highlight","grabber_pressed"]:
		rail.add_theme_stylebox_override(bar,Village.plate(Color("b6a37c"),Color.TRANSPARENT,4))
	var margin:=MarginContainer.new()
	margin.add_theme_constant_override("margin_right",10)
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_child(margin)
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",10)
	margin.add_child(rows)
	for i in (Guide.START + (Guide.STEPS.size() if Guide.active(app.model.state) else 0)):
		var row:=QuestRewards.art_button(app,rows,"QuestStory%d"%i,Rect2(0,0,340,STEP-10),_select.bind(i))
		row.custom_minimum_size=Vector2(0,STEP-10)
		row.set_process(false)
		entries.append(row)
	details=_group(panel,Rect2(428,118,700,478))
	art_shader=Shader.new()
	art_shader.code=BANNER
	selected=_first()
	_refresh()
	list.set_deferred("scroll_vertical",STEP*entries[selected].get_index())
	QuestRewards.mark_journal_seen(app)
	app.model.changed.connect(_changed)
	panel.tree_exiting.connect(_detach)

func _detach()->void:
	if app.model.changed.is_connected(_changed):app.model.changed.disconnect(_changed)

func _context()->Dictionary:
	return Guide.route(app.model,selected) if selected>=Guide.START and _state(selected) in ["now","locked"] else {}

func _changed()->void:
	if busy or not is_instance_valid(panel) or not panel.is_inside_tree():return
	if snapshot!=[app.model.state.get("quests_done",[]),app.model.state.get("quests_claimed",[]),app.model.state.get(Guide.DONE,[]),app.model.state.get(Guide.PAID,[]),_context()]:_refresh()

func _refresh()->void:
	snapshot=[app.model.state.get("quests_done",[]),app.model.state.get("quests_claimed",[]),app.model.state.get(Guide.DONE,[]),app.model.state.get(Guide.PAID,[]),_context()].duplicate(true)
	var order:=ordered_ids()
	var parent:=entries[0].get_parent()
	var changed:=false
	for place in order.size():
		var row:=entries[order[place]]
		if row.get_index()!=place:
			parent.move_child(row,place)
			changed=true
	if changed:
		selected=_first()
		focus_selected()
	app.clear_children(summary)
	var done:=0
	var unpaid:=0
	for i in entries.size():
		var st:=_state(i)
		if st=="paid" or st=="pending":done+=1
		if st=="pending":unpaid+=1
		var row:=entries[i]
		app.clear_children(row)
		var title:String=FirstQuests.title(i)
		var status:String={"paid":"수령 완료","now":"진행 중","pending":"보상 받기","locked":"잠김"}[st]
		if st=="locked" and i>=Guide.START:status="예정"
		if Guide.optional(i):status="선택  ·  "+("반구대 방문" if st=="now" else status)
		row.accessibility_name=title+" · "+status
		var icon:TextureRect=app.picture(row,QuestRewards.objective_icon(i,app),Rect2(14,12,65,64))
		if st=="locked":icon.modulate=Color("b9c8c7b0")
		_label(row,title,Rect2(93,9,208,36),22,Color("a4bab4") if st=="locked" else Color("fff2d9"))
		_label(row,status,Rect2(94,46,198,29),18,Color("abcec0") if st=="paid" else Village.GOLD if st=="pending" or st=="now" else Color("9baba8"))
		if st=="pending":
			app.picture(row,VillageHudArt.REWARD,Rect2(284,23,41,42))
		else:
			var mark:=TrackMark.new()
			mark.state="later" if st=="locked" and i>=Guide.START else st
			mark.position=Vector2(282,22)
			mark.size=Vector2(44,44)
			mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
			row.add_child(mark)
		_paint_row(i)
	if _finished():
		_label(summary,"보상 수령 완료" if FirstQuests.on_path(app.model.state) else ("주요 완료" if done<entries.size() else "모두 완료"),Rect2(144,9,132,48),20,Village.GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	elif unpaid>0:
		app.picture(summary,VillageHudArt.REWARD,Rect2(117,11,42,44))
		_label(summary,"받을 보상  %d"%unpaid,Rect2(167,9,145,48),20,Village.GOLD)
	_label(summary,"마을 임무" if entries.size()>Guide.START else "이야기 임무",Rect2(306,9,131,48),20,Village.MUTED)
	for i in entries.size():
		var col:=Color("f4ca7c") if _state(i) in ["paid","pending"] else Color("475653")
		_rule(summary,Rect2(432+i*166./entries.size(),29,166./entries.size()-2.,7),col)
	_label(summary,"%d / %d"%[done,entries.size()],Rect2(605,9,83,48),23,Village.IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	_detail()

func _paint_row(i: int)->void:
	var active:=i==selected
	var b:=entries[i]
	var skin:=Village.plate(Color("374439") if active else Color("1e3433"),Color("efc476") if active else Color("425955"),10)
	if active:skin.set_border_width_all(2)
	for state in ["normal","focus","hover","pressed"]:
		var edit:=skin.duplicate() as StyleBoxFlat
		if state=="pressed":edit.bg_color=edit.bg_color.lightened(.12)
		elif state=="hover":edit.bg_color=edit.bg_color.lightened(.04)
		b.add_theme_stylebox_override(state,edit)

func _select(i:int)->void:
	if i==selected or busy:return
	var before:=selected
	selected=i
	_paint_row(before)
	_paint_row(i)
	_detail()
	if not app.reduced_ui_motion():
		details.modulate.a=.6
		details.create_tween().tween_property(details,"modulate:a",1.,.16)

func _banner()->void:
	var holder:=Panel.new()
	holder.size=Vector2(700,227)
	holder.add_theme_stylebox_override("panel",Village.plate(Color("101e21"),Color.TRANSPARENT,12))
	holder.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
	details.add_child(holder)
	var scene:String=SCENES[selected] if selected<Guide.START else SCENES[6] if Guide.STEPS[selected-Guide.START].kind=="hunt" else SCENES[2]
	if selected in [28,29]:scene=SCENES[1]
	if selected in [30,31]:scene="res://era_art/bronze.png"
	var tex:Texture2D=load(scene)
	var pic:TextureRect=app.picture(holder,tex,Rect2(Vector2.ZERO,holder.size))
	pic.stretch_mode=TextureRect.STRETCH_SCALE
	var mat:=ShaderMaterial.new()
	mat.shader=art_shader
	pic.material=mat
	var crop:=Vector2.ONE
	crop.y=(tex.get_width()/float(tex.get_height()))/(holder.size.x/holder.size.y)

	if selected==2:crop=Vector2(.8,.8*crop.y)
	if selected==5:crop=Vector2(.63,.63*crop.y)
	if selected in [4,7]:crop=Vector2(.52,.52*crop.y)
	var origin:Vector2=(Vector2.ONE-crop)*.5
	if selected==2:origin=Vector2(.0,.355-crop.y*.5)
	if selected==5:origin=Vector2(.084,.419-crop.y*.5)
	if selected in [4,7]:origin=Vector2(.48,.413-crop.y*.5)
	if selected==6:origin.y=minf(.115,1.-crop.y)
	if selected==0:origin.y=0.
	if selected==4:origin.y=.31
	mat.set_shader_parameter("origin",origin)
	mat.set_shader_parameter("crop",crop)
	mat.set_shader_parameter("finished",1. if _finished() and selected==entries.size()-1 else 0.)
	mat.set_shader_parameter("motion",0. if app.reduced_ui_motion() else 1.)
	if selected==27:
		app.picture(holder,app.world.site_texture("wood_store",4) if is_instance_valid(app.world) and app.world.local_buildings() else BuildingVisuals.texture("wood_store",4),Rect2(444,24,143,135))
		app.picture(holder,app.world.site_texture("stone_store",4) if is_instance_valid(app.world) and app.world.local_buildings() else BuildingVisuals.texture("stone_store",4),Rect2(541,69,145,130))
	elif selected>=Guide.START and selected!=28:app.picture(holder,QuestRewards.objective_icon(selected,app),Rect2(493,22,181,177))
	if selected in [2,3,5] and is_instance_valid(app.world) and app.world.local_buildings():
		app.picture(holder,QuestRewards.objective_icon(selected,app),Rect2(493,22,181,177))
	if selected==6:app.picture(holder,QuestRewards.objective_icon(6,app),Rect2(462,25,215,188))
	if selected==0:app.picture(holder,preload("res://assets/environment/tree-v018.png"),Rect2(409,-57,306,292))
	if selected==1:app.picture(holder,preload("res://assets/environment/rock-v018.png"),Rect2(477,90,175,128))
	if selected==4:app.picture(holder,QuestRewards.objective_icon(4,app),Rect2(437,4,236,253))
	if selected==7:app.picture(holder,preload("res://village_story/pathfinder.png"),Rect2(414,5,286,306))
	if not app.reduced_ui_motion():
		var dust:=Motes.new()
		dust.position=Vector2(0,0)
		holder.add_child(dust)
	var frame:=Panel.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.size=holder.size
	frame.add_theme_stylebox_override("panel",Village.plate(Color.TRANSPARENT,Color("c3a66a96"),12))
	details.add_child(frame)
	var finale:=_finished() and selected==entries.size()-1
	var road:=finale and FirstQuests.on_path(app.model.state)
	_label(details,(("선택" if Guide.optional(selected) else "마을")+"  %02d"%(selected+1)) if selected>=Guide.START else "이야기  %02d"%(selected+1),Rect2(32,28,142,36),21,Village.GOLD)
	_rule(details,Rect2(154,47,69,1),Color("e4bc7688"))
	_label(details,("첫 사냥 준비" if FirstQuests.hunt_ready(app.model.state) else "첫 수확") if road else ("마을 성장 완료" if selected>=Guide.START else "첫 여정 완료") if finale else FirstQuests.title(selected),Rect2(30,66,530,66),42,Color("ffde93") if finale else Color("fff4d6"))
	var line:=_label(details,("마을의 사냥 메뉴에서 초원으로 떠나세요." if FirstQuests.hunt_ready(app.model.state) else "첫 곡식이 마을에 들어오면 사냥이 열려요.") if road else (Guide.STEPS[selected-Guide.START].goal if not finale else "고조선의 새 아침을 맞이했어요.") if selected>=Guide.START else "여덟 가지 임무로 마을의 기틀을 다졌어요." if finale else FirstQuests.OBJECTIVES[selected],Rect2(32,142,620,43),23,Color("ffffff"))
	line.add_theme_color_override("font_shadow_color",Color("101b19"))
	line.add_theme_constant_override("shadow_offset_y",2)
	line.add_theme_constant_override("shadow_offset_x",1)

func _finished()->bool:
	return FirstQuests.display(app.model.state)<0 and FirstQuests.pending(app.model.state).is_empty()

func _detail()->void:
	app.clear_children(details)
	_banner()
	var st:=_state(selected)
	var locked:=st=="locked"
	var ready:=st=="pending"
	var paid:=st=="paid"
	var left:String={"locked":"잠김","paid":"완료","pending":"완료","now":"진행 중"}[st]
	var help:String=GUIDE[selected] if selected<Guide.START else Guide.STEPS[selected-Guide.START].tip
	if ready:help="임무를 마쳤어요. 보상을 받으세요."
	elif st=="now" and selected==7 and _farm_key()!="":help="농장에서 일할 주민을 골라 주세요."
	elif st=="now" and selected==5 and app.model.state.has("chief_upgrade"):help="촌장집을 확장하고 있어요."
	elif st=="now" and selected in [3,6] and app.model.pending_construction_count("hut" if selected==3 else "farm")>0:help="공사가 끝나면 다음 임무로 이어져요."
	elif paid:help="진행 중인 임무는 ‘%s’입니다."%FirstQuests.title(FirstQuests.display(app.model.state)) if FirstQuests.display(app.model.state)>=0 else "보상을 받았어요."
	elif locked and selected>=Guide.START:left="예정"
	elif locked:
		var req:=maxi(0,FirstQuests.display(app.model.state))
		help="먼저 ‘%s’ 임무를 완료하세요."%FirstQuests.title(req)
	if paid and _finished() and selected==entries.size()-1:
		help="주요 임무의 보상을 모두 받았어요." if selected>=Guide.START else "농부 배정까지 모든 임무의 보상을 받았어요."
	if (st=="now" or locked) and selected>=Guide.START:
		var go:=Guide.route(app.model,selected)
		help=go.text if go.extra=="" else go.extra+"  →  "+go.text
		if Guide.optional(selected):left="선택"
		if go.action=="hero":help="사냥에서 얻은 고기로 영웅을 성장시키세요."
	var badge:=Panel.new()
	badge.position=Vector2(2,270)
	badge.size=Vector2(106,46)
	badge.add_theme_stylebox_override("panel",Village.plate(Color("263f3b"),Color("627969"),22))
	details.add_child(badge)
	_label(badge,left,Rect2(0,0,106,46),20,Color("b9ead0") if paid or ready else Village.IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_label(details,help,Rect2(128,263,575,60),18 if help.length()>29 else 22,Village.MUTED)
	_rule(details,Rect2(0,359,700,1.5))
	_label(details,"임무 보상",Rect2(3,386,120,68),22,Village.MUTED)
	QuestRewards.reward_strip(app,details,selected,Rect2(119,385,315,68),23)
	var action:=QuestRewards.art_button(app,details,"QuestTrack",Rect2(438,380,262,80),_act,"" if ready else "ui")
	Village.action(action,paid and not _finished())
	action.disabled=paid or locked or (ready and QuestRewards.in_sample(app))
	action.hint_text="이미 받은 보상이에요." if paid else help
	action.text={"locked":"잠김","now":"임무 추적","pending":"보상 받기","paid":"수령 완료"}[st]
	if locked and selected>=Guide.START:
		action.disabled=false
		action.text="바로가기"
	if st=="now" and selected>=Guide.START:action.text="바로가기"
	if selected==7 and st=="now" and _farm_key()!="":action.text="농장으로 가기"
	if paid and _finished() and selected==entries.size()-1:
		action.disabled=false
		action.text=("사냥 위치 보기" if FirstQuests.hunt_ready(app.model.state) else "농장 위치 보기") if FirstQuests.on_path(app.model.state) else "마을로 돌아가기"
	elif paid and not _finished():
		action.disabled=false
		action.text="현재 임무 보기" if FirstQuests.display(app.model.state)>=0 else "남은 보상 보기"
	action.accessibility_name=action.text
	action.add_theme_font_size_override("font_size",26)

func _farm_key()->String:
	if not is_instance_valid(app.resident_panel) or app.choosing_plot:return ""
	var keys:Array=app.resident_panel.open_slots("farmer",ResidentJobs.new(app.model))
	return keys.front() if keys.size()==1 else ""

func _act()->void:
	if busy or Time.get_ticks_msec()<prevent_tap_until or not is_instance_valid(app.overlay) or not app.overlay.is_ancestor_of(panel):return
	var st:=_state(selected)
	if st=="locked" and selected>=Guide.START:
		app.close_modal()
		app.track_village_guide(selected)
		return
	if st=="paid":
		if _finished():
			app.close_modal()
			if FirstQuests.on_path(app.model.state):app.guide_current_quest()
		else:
			_select(_first())
			focus_selected()
	elif st=="now":
		if selected>=Guide.START:
			app.close_modal()
			app.track_village_guide(selected)
			return
		var farm:=_farm_key() if selected==7 else ""
		app.close_modal()
		if farm!="" and app.screen=="play" and not app.modal:
			if is_instance_valid(app.tutorial) and app.tutorial.offer_farmer(farm):return
			app.resident_panel.show_building(farm)
		else:app.guide_current_quest()
	elif st=="pending" and not QuestRewards.in_sample(app):
		busy=true
		if selected<FirstQuests.INTRO_KINDS.size():
			app.close_modal()
			app.claim_intro_reward(selected)
			return
		var origin:=details.get_global_transform_with_canvas()*Vector2(162,420)
		if QuestRewards.take(app,selected):
			app.chrome.quest_reward_effect(PackedVector2Array([origin]),FirstQuests.Guide.reward(selected),false)
			prevent_tap_until=Time.get_ticks_msec()+480
			selected=_first()
			_refresh()
			focus_selected()
			QuestRewards.mark_journal_seen(app)
			if not app.reduced_ui_motion():
				details.modulate.a=.65
				details.create_tween().tween_property(details,"modulate:a",1.,.22)
		busy=false