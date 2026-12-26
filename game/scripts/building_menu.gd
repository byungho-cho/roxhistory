class_name BuildingMenu
extends Control
const Skin204=preload("res://scripts/village_ui.gd")
var app:Node
var selected_key:=""
var stone_gate:DemoButton
var upgrade_button:DemoButton
var demolish_button:DemoButton
var saved_camera_offset:=Vector2.ZERO
var framing_active:=false
var state_dirty:=true
var info:PanelContainer
var heading:Label
var detail:Label
var tip_icon:TextureRect
var tip_level:Label
var tip_reason:HBoxContainer
var tip_lock:TextureRect
var tip_note:Label
var tip_costs:Dictionary={}
var tip_meter:Control
var tip_total:Label
var tip_intro:Tween
var tip_ink:Polygon2D
var info_elapsed:=0.
var entrance: Tween
var focus_visual: Control
var final_positions: Array[Vector2] = []
var layout_bounds:=Rect2()
var layout_bottom:=-1.0
var clocks:Array[Rect2]=[]
static var textures:Dictionary={}
const ACTION_BUTTON_SIZE := Vector2(72,82)*ConstructionHudArt.UNIT
var purpose:Label
var pointer:Polygon2D
var layout_info_size:=Vector2.ZERO
var side_actions:=false
var action_side:=0.
var info_side:=0.
const ROOT:="res://assets/ui/building-menu-v001/"
func _init(owner_app:Node)->void:app=owner_app
static func art(file:String)->Texture2D:
	if textures.has(file):return textures[file]
	var source:Texture2D=load(ROOT+file)
	var bounds:=Rect2(source.get_image().get_used_rect())
	if file!="brush-black-v003.png":
		for entry in JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json")):
			if entry.file==file:
				var b:Array=entry.visible_bounds
				bounds=Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	var texture:=AtlasTexture.new();texture.atlas=source;texture.region=bounds;texture.filter_clip=true
	textures[file]=texture;return texture
static func decorate(button:Button,file:String,diameter:float)->void:
	for state in ["normal","hover","pressed","disabled","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var base:=TextureRect.new();base.texture=art("button-base.png");base.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;base.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;base.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_child(base);base.size=Vector2.ONE*diameter
	var icon:=TextureRect.new();icon.texture=art(file);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_child(icon);icon.size=Vector2.ONE*diameter*.68
	var layout:=func():base.position=(button.size-base.size)*.5;icon.position=(button.size-icon.size)*.5
	button.resized.connect(layout);layout.call()
func item(title:String,file:String,at:Vector2,diameter:float,callback:Callable)->DemoButton:
	var b:DemoButton=app.button(self,"",callback);b.name=title;b.custom_minimum_size=Vector2.ONE*maxf(44,diameter);b.size=b.custom_minimum_size;b.position=at
	decorate(b,file,diameter)
	if title!="닫기":
		var caption:Label=app.label(b,title,12,Color("fff5d6"));caption.position=Vector2(-12,b.size.y-1);caption.size=Vector2(b.size.x+24,20);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_outline_color",Color("231b12"));caption.add_theme_constant_override("outline_size",4);caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.enable_art_feedback();return b
func _ready()->void:
	name="BuildingMenu";mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=46;size=Vector2(219.12,113.08)*ConstructionHudArt.UNIT
	upgrade_button=app.button(self,"",upgrade);upgrade_button.name="Upgrade"
	ConstructionHudArt.install_action(upgrade_button,"upgrade");upgrade_button.position=Vector2(31.28,17.32)*ConstructionHudArt.UNIT
	demolish_button=app.button(self,"",demolish);demolish_button.name="Demolish"
	ConstructionHudArt.install_action(demolish_button,"demolish");demolish_button.position=Vector2(119.28,17.32)*ConstructionHudArt.UNIT
	for control in [upgrade_button,demolish_button]: final_positions.append(control.position)
	info=PanelContainer.new()
	info.name="BuildingInfo";info.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var frame:=Skin204.plate(Skin204.INK,Skin204.BRASS,12,6)
	frame.content_margin_left=13
	frame.content_margin_right=13
	frame.content_margin_top=8
	frame.content_margin_bottom=9
	info.add_theme_stylebox_override("panel",frame)
	add_child(info)
	pointer=Polygon2D.new()
	pointer.color=frame.border_color
	pointer.polygon=PackedVector2Array([Vector2(-9,-1),Vector2(9,-1),Vector2(0,8)])
	add_child(pointer)
	tip_ink=Polygon2D.new()
	tip_ink.color=Color("122322")
	tip_ink.polygon=PackedVector2Array([Vector2(-8,-2),Vector2(8,-2),Vector2(0,6.4)])
	pointer.add_child(tip_ink)
	var rows:=VBoxContainer.new()
	rows.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.custom_minimum_size.x=197
	rows.add_theme_constant_override("separation",4)
	info.add_child(rows)
	var title:=HBoxContainer.new()
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation",7)
	rows.add_child(title)
	tip_icon=app.picture(title,null,Rect2(0,0,33,29))
	tip_icon.custom_minimum_size=Vector2(33,29)
	tip_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading=app.label(title,"",17,Color("fff2d3"))
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tip_level=app.label(title,"",13,Color("ffdc95"))
	var badge:=StyleBoxFlat.new()
	badge.bg_color=Color("39433a")
	badge.set_corner_radius_all(6)
	badge.content_margin_left=8
	badge.content_margin_right=8
	badge.content_margin_top=1
	badge.content_margin_bottom=1
	tip_level.add_theme_stylebox_override("normal",badge)
	tip_level.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var row:=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_child(row)
	purpose=app.label(row,"",13,Color("c6d7ce"))
	purpose.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tip_total=app.label(row,"",15,Color("ffe1a6"))
	tip_meter=Control.new()
	tip_meter.custom_minimum_size.y=7
	tip_meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_child(tip_meter)
	tip_meter.draw.connect(draw_capacity)
	tip_meter.resized.connect(tip_meter.queue_redraw)
	detail=app.label(rows,"",13,Color("f7ecdb"))
	tip_reason=HBoxContainer.new()
	tip_reason.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tip_reason.add_theme_constant_override("separation",5)
	rows.add_child(tip_reason)
	tip_lock=app.picture(tip_reason,preload("res://era_art/era-lock.png"),Rect2(0,0,19,19))
	tip_lock.custom_minimum_size=Vector2(19,19)
	tip_lock.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tip_note=app.label(tip_reason,"",13,Color("ffd28d"))
	for key in ["wood","stone"]:
		var cost:=HBoxContainer.new()
		cost.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cost.add_theme_constant_override("separation",3)
		tip_reason.add_child(cost)
		var art_icon:TextureRect=app.picture(cost,DemoArt.icon(key),Rect2(0,0,20,20))
		art_icon.custom_minimum_size=Vector2(20,20)
		art_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var n:Label=app.label(cost,"",13,Color("ffcc96"))
		n.add_theme_font_override("font",VillageHudArt.font())
		n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		n.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tip_costs[key]=n
	for line in [heading,purpose,detail,tip_level,tip_note,tip_total]:
		line.add_theme_font_override("font",VillageHudArt.font())
		line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stone_gate=app.button(rows,"반구대 던전",open_stone,true)
	stone_gate.name="BangudaeGate"
	stone_gate.custom_minimum_size=Vector2(170,42)
	stone_gate.hide()
	info.resized.connect(position_info)
	app.model.changed.connect(func():state_dirty=true)
	hide()
	focus_visual=preload("res://scripts/building_selection_focus.gd").new(app)
	# Sample the overlay after refresh_position has finished adjusting the camera.
	focus_visual.process_priority=process_priority+1
	get_parent().add_child.call_deferred(focus_visual)
	focus_visual.hide();focus_visual.set_process(false)
var clock_focus:FarmPlotVisual
func select_clock(k:String)->void:
	if is_instance_valid(clock_focus):clock_focus.clock_selected=false
	clock_focus=null
	if not k.begins_with("farm:"):return
	clock_focus=app.world.get_node_or_null("Facility_"+k.get_slice(":",1)+"/TemporaryCropVisual") as FarmPlotVisual
	if is_instance_valid(clock_focus):clock_focus.clock_selected=true

func close()->void:
	select_clock("")
	if is_instance_valid(focus_visual):focus_visual.release()
	var signs:Node=app.stage.get_node_or_null("BuildingUpgradeSigns") if is_instance_valid(app.stage) else null
	if signs:signs.suppress("")
	reset_entrance()
	selected_key="";hide()
	restore_framing()
	framing_active=false
func _exit_tree()->void:
	if is_instance_valid(focus_visual):focus_visual.release();focus_visual.queue_free()
	restore_framing()
func restore_framing()->void:
	if framing_active and is_instance_valid(app.world) and app.world.is_inside_tree():
		var player: DemoPlayer = app.world.player
		if not is_instance_valid(player) or not player.is_inside_tree() or not is_instance_valid(player.camera) or not player.camera.is_inside_tree():return
		var center := player.camera.get_screen_center_position()-player.camera.offset
		player.camera.offset=player.limit_camera_offset(saved_camera_offset,center)
		player.camera.force_update_scroll()
func selected_sprite()->Sprite2D:
	return app.world.building_sprite(selected_key)
func index()->int:
	for i in app.model.built_count():
		if app.model.home_key(i)==selected_key:return i
	return -1
func hit_key(at:Vector2)->String:
	var point:Vector2=app.world.get_global_transform_with_canvas()*at
	var signs:BuildingUpgradeSigns=app.stage.get_node_or_null("BuildingUpgradeSigns")
	var sign_key:=signs.hit_key(point) if signs else ""
	if is_instance_valid(app.resident_panel):
		var bubble:String=app.resident_panel.building_at_bubble(point)
		if not bubble.is_empty():return app.resident_panel.resolve_badges(point,bubble,sign_key,signs)
	if not sign_key.is_empty():return sign_key
	var keys:Array[String]=OwnedBuildingUpgrades.keys(app.model)
	if app.model.chief_level()>0:keys.append("chief")
	# The frontmost rendered building owns overlapping roof taps.
	keys.sort_custom(func(a:String,b:String):return app.model.building_position(a).y>app.model.building_position(b).y)
	for key in keys:
		var sprite:Sprite2D=app.world.building_sprite(key)
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():continue
		if sprite.is_pixel_opaque(sprite.to_local(at)):return key
		if Geometry2D.is_point_in_polygon(at-app.model.building_position(key),EnvironmentProp.hut_footprint(340 if key=="chief" else 230)):return key
	return ""
func inspect_farm_strip(point:Vector2,key:String)->bool:
	if visible or app.choosing_plot or app.map_transition_active:return false
	if not key.is_empty() and not key.begins_with("farm:"):return false
	for farm in app.model.facilities():
		if farm.kind!="farm":continue
		var plot:=app.world.get_node_or_null("Facility_"+str(farm.uid)+"/TemporaryCropVisual") as FarmPlotVisual
		if not plot or plot.first_sowing or not plot.timer_art.is_visible_in_tree():continue
		if not key.is_empty() and key!=plot.key:continue
		var area:=plot.screen_clock()
		if not area.has_area():continue
		var target:=area.grow_individual(0.,maxf(0.,(22.-area.size.y)*.5),0.,maxf(0.,(22.-area.size.y)*.5))
		if not target.has_point(point):continue
		if not area.has_point(point) and key!=plot.key:continue
		if plot.can_offer_farmer() and not app.tutorial.active() and not app.modal:
			app.resident_panel.show_building(plot.key)
			return true
		plot.inspect_clock()
		return true
	return false

func show_at(screen_point:Vector2)->bool:
	if app.modal or app.world_map_open or not app.application_active:return false
	var at:Vector2=app.world.get_global_transform_with_canvas().affine_inverse()*screen_point
	var key:=hit_key(at)
	if inspect_farm_strip(screen_point,key):return true
	return show_key(key)

func show_key(key:String,center:=false)->bool:
	if app.modal or app.world_map_open or not app.application_active or key.is_empty():return false
	if center and app.model.lookup_building(key).is_empty():return false
	app.cancel_build_preview();app.build_side.hide();app.navigation.cancel()
	if not framing_active:saved_camera_offset=app.world.player.camera.offset;framing_active=true
	if center:
		var player=app.world.player
		player.cancel_camera_guide()
		var camera:Camera2D=player.camera
		var origin:=camera.get_screen_center_position()-camera.offset
		camera.offset=player.limit_camera_offset(app.model.building_position(key)-origin,origin)
		camera.force_update_scroll()
	selected_key=key;state_dirty=true;layout_bounds=Rect2();action_side=0.;info_side=0.
	get_parent().move_child(self,get_parent().get_child_count()-1) # GUI hit order also precedes resident bubbles.
	focus_left=6.0 if focus_farmer() else 0.
	upgrade_button.visible=focus_left<=0.
	demolish_button.visible=focus_left<=0.
	show();refresh()
	if visible:
		select_clock(key)
		focus_visual.select(key)
		var signs:Node=app.stage.get_node_or_null("BuildingUpgradeSigns")
		if signs:signs.suppress(key)
		play_entrance()
		app.audio.cue("building_select")
	return true
func draw_capacity()->void:
	var limit:int=app.model.resident_capacity()
	if limit<=0:return
	var occupied:int=app.model.resident_count()
	var width:=tip_meter.size.x
	var gap:=minf(3.,width/(limit*3.))
	var step:=(width+gap)/limit
	for i in limit:
		var box:=Rect2(i*step,0.,step-gap,5.)
		var cell:=StyleBoxFlat.new()
		cell.set_corner_radius_all(2)
		cell.bg_color=Color("e5ad52") if i<occupied else Color("495d57")
		tip_meter.draw_style_box(cell,box)
		if i<occupied:tip_meter.draw_line(box.position+Vector2(1,1),box.position+Vector2(box.size.x-1,1),Color("ffe1a6"),1.)
func reset_entrance() -> void:
	if entrance and entrance.is_valid(): entrance.kill()
	var buttons := [upgrade_button,demolish_button]
	for i in final_positions.size():
		buttons[i].position=final_positions[i]
		buttons[i].modulate.a=.8 if buttons[i].disabled else 1.0
		for id in ["ActionIcon","LabelLayers"]:
			var part:Control=buttons[i].art_feedback.get_node(id)
			part.scale=Vector2.ONE;part.modulate.a=1.0
			if part.has_meta("rest_position"):part.position=part.get_meta("rest_position")

func play_entrance() -> void:
	if tip_intro and tip_intro.is_valid():tip_intro.kill()
	info.modulate.a=1.
	pointer.modulate.a=1.
	if not app.reduced_ui_motion():
		info.modulate.a=0.
		pointer.modulate.a=0.
		tip_intro=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tip_intro.tween_property(info,"modulate:a",1.,.16)
		tip_intro.tween_property(pointer,"modulate:a",1.,.16)
	reset_entrance()
	entrance=create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var buttons := [upgrade_button,demolish_button]
	for i in buttons.size():
		var icon:Control=buttons[i].art_feedback.get_node("ActionIcon")
		var label:Control=buttons[i].art_feedback.get_node("LabelLayers")
		var delay:=i*.028
		icon.pivot_offset=icon.size*.5;icon.scale=Vector2(.78,.78)
		entrance.tween_property(icon,"scale",Vector2.ONE,.11).set_delay(delay)
		icon.set_meta("rest_position",icon.position);var target:=icon.position;icon.position.y-=10*ConstructionHudArt.UNIT;icon.modulate.a=0
		entrance.tween_property(icon,"position",target,.105).set_delay(delay+.065)
		entrance.tween_property(icon,"modulate:a",1.,.065).set_delay(delay+.065)
		label.modulate.a=0;entrance.tween_property(label,"modulate:a",1.,.065).set_delay(delay+.15)

func refresh()->void:
	if state_dirty:refresh_actions()
	if visible:refresh_position()

func position_info()->void:
	if not visible or not layout_bounds.has_area():return
	var center:=layout_bounds.get_center()
	var tip:=Vector2(center.x,layout_bounds.position.y-(54. if app.resident_panel.bubbles.has(selected_key) else 10.))
	var left:=float(app.safe.x)+6.
	var right:=maxf(left,app.w-left-info.size.x)
	var top:=float(app.safe.y)+54.
	var at:=Vector2(clampf(tip.x-info.size.x*.5,left,right),tip.y-info.size.y-6.)
	var fixed:Array[Rect2]=app.resident_panel.fixed_hud_rects()
	if is_instance_valid(app.quest_hud) and app.quest_hud.is_visible_in_tree():
		fixed.append(app.quest_hud.get_global_rect().grow(7.))
	fixed.append(app.chrome.minimap_hit_rect().grow(3.))
	fixed.append(app.chrome.gps_rect().grow(3.))
	for button in [upgrade_button,demolish_button]:
		if button.visible:fixed.append(button.get_global_rect().grow(8.))
	fixed.append_array(clocks)
	var pad:=VillageLayout.pad_rect(app.model,app.model.lookup_building(selected_key).kind,(app.world.dawn.span if is_instance_valid(app.world.dawn) else 6) if selected_key=="chief" else 4)
	pad.position+=app.model.building_position(selected_key)
	var silhouette:=layout_bounds.merge(app.world.get_global_transform_with_canvas()*pad)
	var best:=INF
	var side:=0.
	var bottom:=maxf(top,layout_bottom-info.size.y-8.)
	# Prefer the roof. If blocked, try both flanks at the nearest clear edge.
	for dir in [0.,1.,-1.]:
		var origin:Vector2=at if dir==0. else Vector2(silhouette.end.x+12. if dir>0 else silhouette.position.x-info.size.x-12.,center.y-info.size.y*.5)
		var points:Array[Vector2]=[origin]
		for rect in fixed:
			if dir==0.:
				points.append(Vector2(rect.position.x-info.size.x-4.,origin.y))
				points.append(Vector2(rect.end.x+4.,origin.y))
			else:
				points.append(Vector2(origin.x,rect.position.y-info.size.y-4.))
				points.append(Vector2(origin.x,rect.end.y+4.))
				points.append(Vector2(rect.end.x+4. if dir>0 else rect.position.x-info.size.x-4.,origin.y))
		if dir!=0.:
			# Test paired offsets for the tight gap below the minimap or beside a timer.
			var xs:Array[float]=[origin.x]
			for rect in fixed:
				var x:=rect.end.x+3. if dir>0. else rect.position.x-info.size.x-3.
				if (x-origin.x)*dir>0. and absf(x-origin.x)<140.:xs.append(x)
			for x in xs:
				for obstacle in fixed:
					if obstacle.end.x<x or obstacle.position.x>x+info.size.x:continue
					points.append(Vector2(x,obstacle.position.y-info.size.y-3.))
					points.append(Vector2(x,obstacle.end.y+3.))
		for pt in points:
			var candidate:=pt.clamp(Vector2(left,top),Vector2(right,bottom)).round()
			if dir==0. and (candidate.y>origin.y+1. or absf(candidate.x+info.size.x*.5-tip.x)>info.size.x*.43):continue
			var panel:=Rect2(candidate,info.size)
			if dir!=0. and panel.intersects(silhouette.grow(5.)):continue
			var score:float=candidate.distance_to(origin)+(0. if dir==0. else 48.)
			for rect in fixed:
				if panel.intersects(rect):score+=2000.+panel.intersection(rect).get_area()
			for clock in clocks:
				if panel.intersects(clock):score+=90000.
			for button in [upgrade_button,demolish_button]:
				if button.visible and panel.intersects(button.get_global_rect().grow(4.)):score+=90000.
			if dir!=0. and info_side!=0. and dir!=info_side:score+=48.
			if dir!=0.:score+=absf(candidate.y-origin.y)*.85
			if score<best:
				at=candidate
				side=dir
				best=score
		if best<1.:break
	if side!=0.:info_side=side
	if side==0.:
		pointer.rotation=0.
		pointer.global_position=Vector2(clampf(tip.x,at.x+12.,at.x+info.size.x-12.),at.y+info.size.y).round()
	else:
		pointer.rotation=side*PI*.5
		pointer.global_position=Vector2(at.x if side>0 else at.x+info.size.x,clampf(center.y,at.y+12.,at.y+info.size.y-12.)).round()
	info.global_position=at.round()

var focus_left:=0.
func focus_farmer()->bool:
	return selected_key.begins_with("farm:") and is_instance_valid(app.tutorial) and app.tutorial.farm_guided() and FirstQuests.current(app.model.state)==7 and app.resident_panel.bubbles.has(selected_key) and not app.resident_panel.waiting(ResidentJobs.new(app.model)).is_empty()
func refresh_info(owned:Dictionary)->void:
	info_elapsed=0.
	if owned.is_empty():return
	var kind:=str(owned.kind)
	var level:=int(owned.data.get("level",1))
	var summary:String={"chief":"마을 성장","home":"주민 수용","hut":"주민 수용","farm":"식량 생산","outpost":"마을 경비","wood_store":"목재 채집","stone_store":"석재 채집","training":"훈련","hearth":"불 피우기","shrine":"제사"}.get(kind,"")
	var status:=""
	if kind in ["home","hut"]:
		summary="마을 주민"
	elif ResidentJobs.BUILDING_JOBS.has(kind):
		var jobs:=ResidentJobs.new(app.model)
		var ids:=jobs.assigned_ids(selected_key)
		var job:String=ResidentJobs.BUILDING_JOBS[kind]
		var limit:=jobs.gatherer_limit(job) if job in ["wood","stone"] else 1
		summary+="  ·  배정 %d/%d명"%[ids.size(),limit]
		var counts:={}
		for id in ids:
			var work:String=app.resident_panel.status(id)
			counts[work]=counts.get(work,0)+1
		var parts:=PackedStringArray()
		for work in counts:
			parts.append(work+(" %d명"%counts[work] if ids.size()>1 else ""))
		status="주민을 배정해 주세요" if ids.is_empty() else " · ".join(parts)
		if parts.size()>2:status=" · ".join(parts.slice(0,2))+"\n"+" · ".join(parts.slice(2))
	heading.text=BuildingWorkflow.building_name(kind)
	tip_level.text="Lv. %d"%level
	tip_icon.texture=BuildingVisuals.shrine_texture(app.model.visual_chief_level()) if kind=="shrine" else BuildingVisuals.texture(kind,level,app.model.visual_chief_level()>=5)
	tip_icon.visible=tip_icon.texture!=null
	var housing:=kind in ["hut","home"]
	tip_total.visible=housing
	tip_meter.visible=housing
	if housing:
		tip_total.text="%d / %d명"%[app.model.resident_count(),app.model.resident_capacity()]
		tip_meter.queue_redraw()
	purpose.text=summary;purpose.visible=not summary.is_empty()
	var reason:=upgrade_button.hint_text
	for n in tip_costs.values():n.get_parent().hide()
	if reason.is_empty():
		var cost:Dictionary=app.model.building_cost(kind,level+1)
		if kind=="chief" and level==4:reason=ResourceStorage.capacity_hint(app.model,cost)
		var missing:=PackedStringArray()
		for resource in ["wood","stone"]:
			var amount:=int(cost.get(resource,0))-int(app.model.state.get(resource,0))
			if amount>0 and reason.is_empty():
				missing.append(resource)
				tip_costs[resource].text=str(amount)
				tip_costs[resource].get_parent().show()
		if not missing.is_empty():reason="부족한 자원"
	if focus_left>0. and focus_farmer():
		status="주민 초상을 눌러 농부를 배정하세요."
		reason=""
	detail.text=status
	detail.visible=not status.is_empty()
	tip_reason.visible=not reason.is_empty()
	tip_lock.visible=reason.begins_with("촌장집 Lv.")
	tip_note.text=reason
	tip_note.add_theme_color_override("font_color",Color("ffb389") if reason.begins_with("부족한 자원") else Color("ffd28d"))
	if info.size!=info.get_combined_minimum_size():info.reset_size()

func refresh_actions()->void:
	state_dirty=false
	var i:=index()
	var owned:Dictionary=app.model.lookup_building(selected_key)
	stone_gate.visible=owned.get("kind","")=="shrine"
	if owned.is_empty():close();return
	var upgrade_reason:String=app.building_workflow.upgrade_block_reason(app.model.chief_level()+1,false) if selected_key=="chief" else app.building_workflow.owned_upgrade_reason(selected_key,false)
	upgrade_button.disabled=not upgrade_reason.is_empty();upgrade_button.hint_text=upgrade_reason
	var quote:Dictionary=app.model.demolition_quote(selected_key)
	demolish_button.disabled=selected_key=="chief" or quote.is_empty() or not quote.get("supported",false) or owned.get("data",{}).has("upgrade")
	demolish_button.hint_text="촌장집은 철거할 수 없어요" if selected_key=="chief" else "건물 철거"
	if owned.get("data",{}).has("upgrade"):demolish_button.hint_text="공사 완료 후 철거할 수 있어요"
	elif i>=0 and app.model.resident_capacity()-[1,2,3,5][clampi(int(owned.data.get("level",1)),1,4)-1]<app.model.resident_count():demolish_button.hint_text="철거 확인 시 초과 주민이 무작위로 떠나요"
	elif selected_key!="chief" and (quote.is_empty() or not quote.get("supported",false)):demolish_button.hint_text="이 건물은 지금 철거할 수 없어요"
	ConstructionHudArt.refresh_action(upgrade_button)
	ConstructionHudArt.refresh_action(demolish_button)
	refresh_info(owned)

func farm_clocks()->Array[Rect2]:
	var areas:Array[Rect2]=[]
	for farm in app.model.state.get("facilities",[]):
		if farm.kind!="farm":continue
		var plot:=app.world.get_node_or_null("Facility_"+str(farm.uid)+"/TemporaryCropVisual") as FarmPlotVisual
		if not plot:continue
		var clock:=plot.screen_clock()
		if clock.has_area():areas.append(clock.grow(8.))
	return areas

func clear_actions(at:Vector2,bottom:float)->Vector2:
	var limits:=Rect2(app.safe,Vector2(app.w-app.safe.x*2.,bottom-app.safe.y))
	var choices:Array[Vector2]=[at]
	# Leave the time, optional storage line and neighbouring clocks fully exposed.
	for box in clocks:
		if not Rect2(at,size).intersects(box):continue
		choices.append(Vector2(at.x,box.end.y))
		choices.append(Vector2(box.position.x-size.x,at.y))
		choices.append(Vector2(box.end.x,at.y))
	var best:=at
	var score:=INF
	for pos in choices:
		var rect:=Rect2(pos,size)
		if not limits.encloses(rect):continue
		var cost:=pos.distance_to(at)
		for clock in clocks:
			if rect.intersects(clock):cost+=10000.+rect.intersection(clock).get_area()
		if cost<score:
			score=cost
			best=pos
	return best

func refresh_position()->void:
	var sprite:=selected_sprite()
	if sprite==null:close();return
	var bounds:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
	if not bounds.intersects(Rect2(0,0,app.w,app.h).grow(4)):close();return
	var plot := VillageLayout.pad_rect(app.model,app.model.lookup_building(selected_key).kind,(app.world.dawn.span if is_instance_valid(app.world.dawn) else 6) if selected_key=="chief" else 4)
	var ground_point: Vector2 = app.model.building_position(selected_key) + plot.get_center()
	var anchor: Vector2 = app.world.get_global_transform_with_canvas() * ground_point
	var bottom:float=app.h-app.safe.y
	if is_instance_valid(app.action_row) and app.action_row.is_visible_in_tree():bottom=minf(bottom,app.action_row.global_position.y-8)
	var updated:=farm_clocks()
	if updated==clocks and bounds.is_equal_approx(layout_bounds) and is_equal_approx(bottom,layout_bottom) and layout_info_size==info.size:return
	clocks=updated
	var drop:=absf((app.world.get_global_transform_with_canvas().basis_xform(Vector2(0,plot.size.y*.5))).y)-9.
	for clock in clocks:
		if Rect2(anchor+Vector2(-size.x*.5,drop),size).intersects(clock):
			drop=maxf(drop,clock.end.y-anchor.y+1.)
	# Keep the roof and the assignment bubble below the resource strip.
	var top:float=app.safe.y+53.+anchor.y-bounds.position.y
	if app.resident_panel.bubbles.has(selected_key):top+=43.
	var left:float=maxf(app.safe.x+size.x*.5,app.safe.x+bounds.size.x*.5)
	var right:float=minf(app.w-app.safe.x-size.x*.5,app.w-app.safe.x-bounds.size.x*.5-52)
	var max_y:=maxf(app.safe.y+100,bottom-size.y-drop)
	side_actions=top>max_y and app.w>size.x*2.+bounds.size.x+app.safe.x*2.
	var y:=clampf(anchor.y,minf(top,max_y),max_y)
	if side_actions:y=clampf(anchor.y,top,maxf(top,bottom-drop-12.))
	var half_width:=maxf(size.x*.5,absf(app.world.get_global_transform_with_canvas().basis_xform(Vector2(plot.size.x*.5,0)).x))
	var roof:=bounds.position.y+y-anchor.y
	for hud in app.resident_panel.fixed_hud_rects():
		if hud.end.y<=roof or hud.position.y>=y+drop+size.y:continue
		if hud.position.x<app.safe.x+24. and hud.end.x<app.w*.5:
			left=maxf(left,hud.end.x+half_width+6.)
		elif hud.position.x>app.w*.8 and hud.position.y>app.safe.y+16.:
			right=minf(right,hud.position.x-half_width-6.)
	right=minf(right,app.w-app.safe.x-119.-half_width)
	if not side_actions:action_side=0.
	elif action_side==0.:action_side=1. if anchor.x<app.w*.5 else -1.
	var side:=action_side
	if side_actions:
		var space:=maxf(size.x,info.size.x)+12.
		if side>0:right=minf(right,app.w-app.safe.x-119.-space-half_width)
		else:left=maxf(left,app.safe.x+285.+space+half_width)
	if selected_key.begins_with("farm:") and not side_actions and app.w<1120 and is_instance_valid(app.quest_hud):
		# Allow a full side panel between the quest list and the field.
		var minimum:float=app.quest_hud.get_global_rect().end.x+info.size.x+30.+absf(app.world.get_global_transform_with_canvas().basis_xform(Vector2(plot.size.x*.5,0)).x)
		if minimum<=right:left=maxf(left,minimum)
	var desired:=Vector2(clampf(anchor.x,left,maxf(left,right)),y)
	var shift:=desired-anchor
	if framing_active and shift.length()>.5:
		var player: DemoPlayer = app.world.player
		if not is_instance_valid(player) or not player.is_inside_tree() or not is_instance_valid(player.camera) or not player.camera.is_inside_tree():return
		var center := player.camera.get_screen_center_position()-player.camera.offset
		player.camera.offset=player.limit_camera_offset(player.camera.offset-shift/player.camera.zoom,center)
		player.camera.force_update_scroll()
		bounds=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
		anchor=app.world.get_global_transform_with_canvas() * ground_point
	var at:=anchor+Vector2(-size.x*.5,drop)
	if side_actions:
		at.x+=side*(half_width+12.+maxf(size.x,info.size.x)*.5)
		at.y=maxf(anchor.y-20.,app.safe.y+64.+info.size.y)
	position=at.clamp(app.safe,Vector2(app.w-app.safe.x-size.x,maxf(app.safe.y,bottom-size.y)))
	clocks=farm_clocks()
	position=clear_actions(position,bottom)
	layout_bounds=bounds
	layout_bottom=bottom
	layout_info_size=info.size
	position_info()

func _process(_delta:float)->void:
	if not visible:return
	if app.modal or app.world_map_open or not app.application_active or app.screen!="play":close();return
	if focus_left>0.:
		focus_left=maxf(0.,focus_left-_delta)
		if focus_left<=0.:
			upgrade_button.show()
			demolish_button.show()
			state_dirty=true
			play_entrance()
	info_elapsed+=_delta
	if not state_dirty and info_elapsed>=.5:
		info_elapsed=0.
		if ResidentJobs.BUILDING_JOBS.has(selected_key.get_slice(":",0)):
			refresh_info(app.model.lookup_building(selected_key))
	refresh()
func open_stone()->void:
	close()
	if app.modal or is_instance_valid(app.gate):return
	var state:Dictionary=app.model.state
	var active:Dictionary=state.get("dungeon_run",{})
	preload("res://scripts/bangudae_gate.gd").enter(app,"bangudae",GameState.gate_ready(state),_open_stone_rooms,not active.is_empty())

func _open_stone_rooms()->void:
	if app.screen=="play" and not app.modal:
		preload("res://scripts/stone218/screen.gd").open(app)

func upgrade()->void:
	var key:=selected_key
	close()
	if key=="chief":app.building_workflow.request_upgrade()
	else:app.building_workflow.request_owned_upgrade(key)
func demolish()->void:
	var key:=selected_key
	if key=="chief" or app.model.demolition_quote(key).is_empty():return
	close();app.show_demolition_confirmation(key)

func _draw()->void:
	pass # Each action owns the supplied local dim, shadows and80%-alpha plate.
