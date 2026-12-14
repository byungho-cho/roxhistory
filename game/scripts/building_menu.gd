class_name BuildingMenu
extends Control
var app:Node
var selected_key:=""
var upgrade_button:DemoButton
var demolish_button:DemoButton
var saved_camera_offset:=Vector2.ZERO
var framing_active:=false
var state_dirty:=true
var info:PanelContainer
var heading:Label
var detail:Label
var info_elapsed:=0.
var entrance: Tween
var focus_visual: Control
var final_positions: Array[Vector2] = []
var layout_bounds:=Rect2()
var layout_bottom:=-1.0
static var textures:Dictionary={}
const ACTION_BUTTON_SIZE := Vector2(72,82)*ConstructionHudArt.UNIT
const ANCHOR_Y := -30.0*ConstructionHudArt.UNIT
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
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("21180de6");frame.border_color=Color("c9a465")
	frame.set_border_width_all(1);frame.set_corner_radius_all(8)
	frame.content_margin_left=14;frame.content_margin_right=14
	frame.content_margin_top=5;frame.content_margin_bottom=5
	info.add_theme_stylebox_override("panel",frame)
	add_child(info)
	var rows:=VBoxContainer.new()
	rows.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",1)
	info.add_child(rows)
	heading=app.label(rows,"",15,Color("ffe1a0"))
	detail=app.label(rows,"",13,Color("fff5db"))
	for line in [heading,detail]:
		line.add_theme_font_override("font",VillageHudArt.font())
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.resized.connect(position_info)
	app.model.changed.connect(func():state_dirty=true)
	hide()
	focus_visual=preload("res://scripts/building_selection_focus.gd").new(app)
	get_parent().add_child.call_deferred(focus_visual)
	focus_visual.hide();focus_visual.set_process(false)
func close()->void:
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
	if is_instance_valid(app.resident_panel):
		var bubble_key: String = app.resident_panel.building_at_bubble(app.world.get_global_transform_with_canvas()*at)
		if not bubble_key.is_empty():return bubble_key
	var signs: BuildingUpgradeSigns = app.stage.get_node_or_null("BuildingUpgradeSigns")
	if signs:
		var sign_key := signs.hit_key(app.world.get_global_transform_with_canvas()*at)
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
func show_at(screen_point:Vector2)->bool:
	if app.modal or app.world_map_open or not app.application_active:return false
	var at:Vector2=app.world.get_global_transform_with_canvas().affine_inverse()*screen_point
	var key:=hit_key(at)
	if key.is_empty():return false
	app.cancel_build_preview();app.build_side.hide();app.navigation.cancel()
	if not framing_active:saved_camera_offset=app.world.player.camera.offset;framing_active=true
	selected_key=key;state_dirty=true;layout_bounds=Rect2()
	get_parent().move_child(self,get_parent().get_child_count()-1) # GUI hit order also precedes resident bubbles.
	show();refresh()
	if visible:
		focus_visual.select(key)
		var signs:Node=app.stage.get_node_or_null("BuildingUpgradeSigns")
		if signs:signs.suppress(key)
		play_entrance()
		app.audio.cue("building_select")
	return true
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
	if visible:
		refresh_position()
		position_info()

func position_info()->void:
	info.global_position=Vector2(roundf((app.w-info.size.x)*.5),app.safe.y+64)

func refresh_info(owned:Dictionary)->void:
	info_elapsed=0.
	if owned.is_empty():return
	var kind:=str(owned.kind)
	var level:=int(owned.data.get("level",1))
	var summary:String={"chief":"마을 성장","home":"주민 수용","hut":"주민 수용","farm":"식량 생산","outpost":"마을 경비","wood_store":"목재 채집","stone_store":"석재 채집","training":"훈련","hearth":"불 피우기","shrine":"제사"}.get(kind,"")
	var status:=""
	if kind in ["home","hut"]:
		status="마을 주민 %d/%d명"%[app.model.resident_count(),app.model.resident_capacity()]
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
	heading.text="%s  Lv.%d   |   %s"%[BuildingWorkflow.building_name(kind),level,summary]
	var reason:=upgrade_button.hint_text
	if reason.is_empty():
		var cost:Dictionary=app.model.building_cost(kind,level+1)
		var missing:=PackedStringArray()
		for resource in ["wood","stone"]:
			var amount:=int(cost.get(resource,0))-int(app.model.state.get(resource,0))
			if amount>0:missing.append("%s %d"%["목재" if resource=="wood" else "석재",amount])
		if not missing.is_empty():reason="업그레이드에 "+" · ".join(missing)+" 부족"
	var message:=reason if not reason.is_empty() else status
	if not reason.is_empty() and not status.is_empty():message=status+"\n"+reason
	if detail.text!=message:
		detail.text=message
	detail.visible=not message.is_empty()
	info.reset_size()

func refresh_actions()->void:
	state_dirty=false
	var i:=index()
	var owned:Dictionary=app.model.lookup_building(selected_key)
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

func refresh_position()->void:
	var sprite:=selected_sprite()
	if sprite==null:close();return
	var bounds:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
	if not bounds.intersects(Rect2(0,0,app.w,app.h).grow(4)):close();return
	var plot := VillageLayout.foundation_rect(6 if selected_key=="chief" else 4)
	var ground_point: Vector2 = app.model.building_position(selected_key) + plot.get_center()
	var anchor: Vector2 = app.world.get_global_transform_with_canvas() * ground_point
	var bottom:float=app.h-app.safe.y
	if is_instance_valid(app.action_row) and app.action_row.is_visible_in_tree():bottom=minf(bottom,app.action_row.global_position.y-8)
	if bounds.is_equal_approx(layout_bounds) and is_equal_approx(bottom,layout_bottom):return
	var top:float=app.safe.y+100
	var left:float=maxf(app.safe.x+size.x*.5,app.safe.x+bounds.size.x*.5)
	var right:float=minf(app.w-app.safe.x-size.x*.5,app.w-app.safe.x-bounds.size.x*.5-52)
	var desired:=Vector2(clampf(anchor.x,left,maxf(left,right)),clampf(anchor.y,top,maxf(top,bottom-size.y-ANCHOR_Y)))
	var shift:=desired-anchor
	if framing_active and shift.length()>.5:
		var player: DemoPlayer = app.world.player
		if not is_instance_valid(player) or not player.is_inside_tree() or not is_instance_valid(player.camera) or not player.camera.is_inside_tree():return
		var center := player.camera.get_screen_center_position()-player.camera.offset
		player.camera.offset=player.limit_camera_offset(player.camera.offset-shift/player.camera.zoom,center)
		player.camera.force_update_scroll()
		bounds=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
		anchor=app.world.get_global_transform_with_canvas() * ground_point
	position=(anchor+Vector2(-size.x*.5,ANCHOR_Y)).clamp(app.safe,Vector2(app.w-app.safe.x-size.x,maxf(app.safe.y,bottom-size.y)))
	layout_bounds=bounds
	layout_bottom=bottom

func _process(_delta:float)->void:
	if not visible:return
	if app.modal or app.world_map_open or not app.application_active or app.screen!="play":close();return
	info_elapsed+=_delta
	if not state_dirty and info_elapsed>=.5:
		info_elapsed=0.
		if ResidentJobs.BUILDING_JOBS.has(selected_key.get_slice(":",0)):
			refresh_info(app.model.lookup_building(selected_key))
	refresh()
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
