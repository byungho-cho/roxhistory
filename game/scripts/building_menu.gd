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
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("172523ed");frame.border_color=Color("dfb975")
	frame.set_border_width_all(1);frame.set_corner_radius_all(10)
	frame.shadow_color=Color("100c0966");frame.shadow_size=4;frame.shadow_offset=Vector2(0,2)
	frame.content_margin_left=13;frame.content_margin_right=13
	frame.content_margin_top=7;frame.content_margin_bottom=7
	info.add_theme_stylebox_override("panel",frame)
	add_child(info)
	pointer=Polygon2D.new();pointer.color=frame.border_color
	pointer.polygon=PackedVector2Array([Vector2(-7,0),Vector2(7,0),Vector2(0,6)])
	add_child(pointer)
	var rows:=VBoxContainer.new()
	rows.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",3)
	info.add_child(rows)
	var title:=HBoxContainer.new()
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.alignment=BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation",9)
	rows.add_child(title)
	heading=app.label(title,"",16,Color("ffebbc"))
	purpose=app.label(title,"",12,Color("ffda94"))
	var badge:=StyleBoxFlat.new()
	badge.bg_color=Color("73552c99");badge.set_corner_radius_all(6)
	badge.content_margin_left=7;badge.content_margin_right=7
	purpose.add_theme_stylebox_override("normal",badge)
	purpose.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	detail=app.label(rows,"",13,Color("f2eee1"))
	for line in [heading,purpose,detail]:
		line.add_theme_font_override("font",VillageHudArt.font())
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.resized.connect(position_info)
	app.model.changed.connect(func():state_dirty=true)
	hide()
	focus_visual=preload("res://scripts/building_selection_focus.gd").new(app)
	# Sample the overlay after refresh_position has finished adjusting the camera.
	focus_visual.process_priority=process_priority+1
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
	selected_key=key;state_dirty=true;layout_bounds=Rect2();action_side=0.;info_side=0.
	get_parent().move_child(self,get_parent().get_child_count()-1) # GUI hit order also precedes resident bubbles.
	focus_left=6.0 if focus_farmer() else 0.
	upgrade_button.visible=focus_left<=0.
	demolish_button.visible=focus_left<=0.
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
	if visible:refresh_position()

func position_info()->void:
	if not visible or not layout_bounds.has_area():return
	var center:=layout_bounds.get_center()
	var tip:=Vector2(center.x,layout_bounds.position.y-(54. if app.resident_panel.bubbles.has(selected_key) else 10.))
	var left:=float(app.safe.x)+6.
	var right:=maxf(left,app.w-left-info.size.x)
	var top:=float(app.safe.y)+54.
	var at:=Vector2(clampf(tip.x-info.size.x*.5,left,right),tip.y-info.size.y-6.)
	var below:=position.y-info.size.y-10.
	var fixed:Array[Rect2]=app.resident_panel.fixed_hud_rects()
	var above:=not side_actions and at.y>=top
	var panel:=Rect2(at,info.size)
	if above:
		for hud in fixed:
			if panel.intersects(hud):above=false;break
	if not above:
		var side:=1. if center.x<app.w*.5 else -1.
		if side_actions:side=signf(position.x+size.x*.5-center.x)
		var pad:=VillageLayout.foundation_rect(6 if selected_key=="chief" else 4)
		pad.position+=app.model.building_position(selected_key)
		var silhouette:=layout_bounds.merge(app.world.get_global_transform_with_canvas()*pad)
		if not side_actions:
			# Keep the current side across the screen midpoint while it still fits.
			if info_side>0. and silhouette.end.x+12.<=right:side=1.
			elif info_side<0. and silhouette.position.x-info.size.x-12.>=left:side=-1.
			info_side=side
		at.x=silhouette.end.x+12. if side>0 else silhouette.position.x-info.size.x-12.
		if side_actions:at.x=position.x+(size.x-info.size.x)*.5
		at.x=clampf(at.x,left,right)
		at.y=clampf(center.y-info.size.y*.5,top,maxf(top,below))
		# A side panel can extend beside the actions, provided it clears them.
		var actions:=Rect2(position,size).grow(6.)
		for hud in fixed:
			if not Rect2(at,info.size).intersects(hud):continue
			var lower:=Vector2(at.x,hud.end.y+6.)
			var candidate:=Rect2(lower,info.size)
			if candidate.end.y>layout_bottom:continue
			if candidate.intersects(actions):
				lower.x=actions.end.x if side>0. else actions.position.x-info.size.x
				if side_actions or lower.x<left or lower.x>right:continue
				candidate.position=lower
			var clear:=true
			for other in fixed:
				if candidate.intersects(other):clear=false;break
			if clear:
				at=lower
				break
		pointer.rotation=side*PI*.5
		pointer.global_position=Vector2(at.x if side>0 else at.x+info.size.x,clampf(center.y,at.y+10.,at.y+info.size.y-10.)).round()
	else:
		pointer.rotation=0.
		pointer.global_position=Vector2(clampf(tip.x,at.x+12.,at.x+info.size.x-12.),at.y+info.size.y).round()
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
		if parts.size()>2:status=" · ".join(parts.slice(0,2))+"\n"+" · ".join(parts.slice(2))
	heading.text="%s  Lv.%d"%[BuildingWorkflow.building_name(kind),level]
	purpose.text=summary;purpose.visible=not summary.is_empty()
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
	if focus_left>0. and focus_farmer():
		message="주민 초상을 눌러 농부를 배정하세요."
	detail.text=message
	detail.visible=not message.is_empty()
	if info.size!=info.get_combined_minimum_size():info.reset_size()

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
	if bounds.is_equal_approx(layout_bounds) and is_equal_approx(bottom,layout_bottom) and layout_info_size==info.size:return
	var drop:=absf((app.world.get_global_transform_with_canvas().basis_xform(Vector2(0,plot.size.y*.5))).y)-9.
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
