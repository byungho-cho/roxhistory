class_name BuildPreview
extends Node2D
## Ephemeral free placement/movement. Confirmation alone may mutate the save.
var app:Node
var site_id:=-1
var placement_position:=Vector2.ZERO
var moving_key:=""
var kind:="hut"
var age:=0.0
var ghost:EnvironmentProp
var confirm_button:DemoButton
var cost_display:BuildCostDisplay
var placement_active:=false
var move_dragging := false
var moving_level := 1
var drag_new:=false
var guide:=preload("res://scripts/plot_guide115.gd").new()
var note:=Label.new()
var paper:=StyleBoxFlat.new()
var reason_now:=""
var side_known:=false
var arc:=preload("res://scripts/plot_arc123.gd").new()
var pulse:=0.
var blocked_drag:=false
var stable:=0.
var cooldown:=0.

func drag_feedback(delta:float)->void:
	cooldown=maxf(0.,cooldown-delta)
	if pulse>0.:
		pulse=maxf(0.,pulse-delta)
		queue_redraw()
	if not (drag_new or move_dragging) or app.tutorial.active():
		blocked_drag=false
		stable=0.
		return
	arc.anchor=Vector2.INF
	if not reason_now.is_empty():
		blocked_drag=true
		stable=0.
		pulse=0.
	elif blocked_drag:
		stable+=delta
		if stable<.065:return
		blocked_drag=false
		if cooldown>0. or app.reduced_ui_motion():return
		cooldown=.45
		pulse=.18
		queue_redraw()
		if OS.has_feature("android") and app.gestures.drag_pointer>=0 and Engine.has_singleton("AndroidRuntime"):
			var activity:Variant=Engine.get_singleton("AndroidRuntime").getActivity()
			if activity!=null and activity.checkCallingOrSelfPermission("android.permission.VIBRATE")==0:
				Input.vibrate_handheld(18,.32)

func on_unavailable(reason:String)->void:
	if not placement_active:return
	if reason_now.is_empty() and cost_display.shortage!=Vector2i.ZERO:
		cost_display.flash_shortage()
	elif not note.visible:app.toast(reason)


func init_guide()->void:
	guide.name="PlotGuide"
	guide.z_index=-9
	guide.visibility_layer=visibility_layer
	guide.hide()
	get_parent().add_child.call_deferred(guide)
	note.name="PlacementNote"
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	note.add_theme_font_override("font",VillageHudArt.font())
	note.add_theme_font_size_override("font_size",16)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	paper.set_corner_radius_all(15)
	paper.set_border_width_all(1)
	paper.shadow_color=Color("2e14073d")
	paper.shadow_size=3
	paper.shadow_offset=Vector2(0,2)
	note.add_theme_stylebox_override("normal",paper)
	note.z_index=47
	app.stage.add_child(note)
	note.hide()

func short_reason(why:String)->String:
	if why.contains("한 칸"):return "건물 사이를 한 칸 띄워 주세요"
	if why.contains("경계"):return "마을 경계 밖"
	if why.contains("길을"):return "길 위에는 지을 수 없어요"
	if why.contains("물 위"):return "물 위에는 지을 수 없어요"
	if why.contains("주민"):return "건물·자원·주민과 겹침"
	if why.contains("겹쳐"):return "다른 건물과 겹침"
	return why

func show_note(msg:String,at:Vector2)->void:
	if msg!=note.text:
		note.text=msg
		paper.bg_color=Color("622422f2")
		paper.border_color=Color("f7b37c")
		note.add_theme_color_override("font_color",Color("fff4d7"))
		note.size=Vector2(note.get_minimum_size().x+30.,32.)
	note.position=ConstructionHudArt.place_group(app,at-note.size*.5,note.size).round()
	note.show()

func follow_pointer(at:Vector2)->void:
	placement_position=at
	position=at
	site_id=-1
	queue_redraw()

func _init(owner_app:Node)->void:app=owner_app
func _ready()->void:
	init_guide()
	z_index=3 # Both the destination ghost and source move marker overlay buildings.
	ghost=EnvironmentProp.new();ghost.configure("hut",230,Vector2.ZERO);ghost.set_hut_style(1);add_child(ghost)
	ghost.modulate=Color(1,1,.87,.52)
	cost_display=BuildCostDisplay.new();app.stage.add_child(cost_display);cost_display.z_index=46;cost_display.hide()
	cost_display.confirm_button.pressed.connect(app.confirm_build_preview);cost_display.confirm_button.unavailable.connect(on_unavailable)
	cost_display.cancel_button.pressed.connect(app.cancel_build_preview)
	hide()
func select(id:int)->void:
	if id<0 or id>=DemoConfig.BUILD_SITES.size():return
	select_position(DemoConfig.BUILD_SITES[id],app.build_kind)
	site_id=id
func select_position(at:Vector2,building_kind:String="",key:String="")->void:
	app.toast_time=0 # Position is now selected; retire the previous placement prompt.
	kind=app.build_kind if building_kind.is_empty() else building_kind
	if moving_key!=key and not key.is_empty():
		moving_level=int(app.model.lookup_building(key).get("data",{}).get("level",1))
	moving_key=key
	confirm_button=cost_display.confirm_button
	ghost.show()
	var level:=1 if key.is_empty() else moving_level
	if is_instance_valid(app.world.dawn):
		ghost.sprite.material=null
		app.world.dawn.preview(ghost.sprite,kind,level,key)
		ghost.sprite.position.y-=ghost.depth_visual.position.y
	elif ghost.sprite.get_meta("building_visual_kind","") != kind or ghost.sprite.get_meta("building_visual_level",0) != level:
		if BuildingVisuals.texture(kind,level)==null:return
		ghost.sprite.material=null
		BuildingVisuals.apply(ghost.sprite,kind,level,340 if kind=="chief" else 230)
		ghost.sprite.position.y-=ghost.depth_visual.position.y
	if key.is_empty():age=0
	site_id=-1;placement_position=at;position=at;placement_active=true;show();refresh_validity();queue_redraw()
	if not key.is_empty():cost_display.hide()
func active()->bool:return placement_active
func block_reason()->String:
	if not placement_active:return "위치를 먼저 선택해 주세요"
	if not moving_key.is_empty() and app.model.lookup_building(moving_key).get("data",{}).has("upgrade"):return "공사 완료 후 이동할 수 있어요"
	var reason:String=app.world.placement_requirement(kind,placement_position,moving_key)
	if reason.is_empty() and moving_key.is_empty():reason=app.building_workflow.build_block_reason(kind,false)
	return reason
func validity()->bool:return block_reason().is_empty()
func refresh_validity()->void:
	var reason:=block_reason()
	if reason_now!=reason:queue_redraw()
	if reason.contains("한 칸") and is_instance_valid(app.world) and app.model.fixed_plots():
		mark_blockers()
	elif not blocked_edges.is_empty():
		blocked_edges.clear()
		queue_redraw()
	reason_now=reason
	var hint:=reason
	if moving_key.is_empty():
		refresh_cost()
		if hint.is_empty() and cost_display.shortage!=Vector2i.ZERO:hint="건설 자원 부족"
	var disabled:=not hint.is_empty()
	if confirm_button.disabled!=disabled:confirm_button.disabled=disabled
	confirm_button.hint_text=hint
	ghost.modulate=Color(1,1,.87,.74+.08*sin(age*TAU/2.4) if not moving_key.is_empty() else .52) if reason.is_empty() else Color(1,.45,.35,.48)
func move_marker_hit(at: Vector2) -> bool:
	return not moving_key.is_empty() and not move_dragging and Geometry2D.is_point_in_polygon(at-position,move_outline())

func move_outline() -> PackedVector2Array:
	var bounds:=VillageLayout.pad_rect(app.model,kind,(8 if is_instance_valid(app.world.dawn) else 6) if kind=="chief" else 4)
	var center:=bounds.get_center()
	return PackedVector2Array([Vector2(center.x,bounds.position.y),Vector2(bounds.end.x,center.y),Vector2(center.x,bounds.end.y),Vector2(bounds.position.x,center.y)])

func clear()->void:
	guide.reset()
	note.hide()
	drag_new=false
	side_known=false
	arc.anchor=Vector2.INF
	pulse=0.
	stable=0.
	blocked_drag=false
	move_dragging=false
	site_id=-1;placement_active=false;moving_key="";hide()
	if is_instance_valid(cost_display):
		cost_display.clear_shortage()
		cost_display.hide()
func _process(delta:float)->void:
	if not placement_active and not app.choosing_plot:
		if guide.visible:guide.reset()
		return
	if not app.application_active or app.modal or app.world_map_open or app.map_transition_active:
		cost_display.hide();note.hide();guide.reset();return
	var assisted:bool=app.tutorial.active()
	if drag_new or move_dragging:app.gestures.scroll_plot(delta)
	if not placement_active:
		guide.reset()
		return
	age+=delta
	ghost.position.y=-4. if drag_new else -4.-3.*sin(age*TAU/2.4)
	refresh_validity()
	drag_feedback(delta)
	if not assisted and (move_dragging or (app.choosing_plot and (drag_new or not reason_now.is_empty()))):
		guide.show_result(kind,placement_position,reason_now.is_empty())
	else:
		guide.reset()
	if not moving_key.is_empty():
		if not assisted and not reason_now.is_empty():
			var center:=get_global_transform_with_canvas().origin
			show_note(short_reason(reason_now),center+Vector2(0,65))
		else:note.hide()
		return
	update_overlay_layout()

func update_overlay_layout()->void:
	var bounds:Rect2=ghost.sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(ghost.sprite)
	var pad:Rect2=get_global_transform_with_canvas()*VillageLayout.pad_rect(app.model,kind,(8 if is_instance_valid(app.world.dawn) else 6) if kind=="chief" else 4)
	var viewport:=Rect2(app.safe,Vector2(app.w,app.h)-app.safe*2)
	if not visible or not bounds.intersects(viewport):
		cost_display.hide();note.hide();return
	var extent:=cost_display.screen_extent
	var tutorial:bool=app.tutorial.active()
	# Ignore the floating preview animation when computing persistent hit targets.
	bounds.position.y-=(ghost.position.y+4.)*get_global_transform_with_canvas().y.length()
	var above:=minf(bounds.position.y,pad.position.y)
	var foot:=maxf(bounds.end.y,pad.end.y)
	var top:=above-extent.y+8.
	var bottom:=foot+2.
	var reserve:=viewport.position.y+76.
	var limit:=viewport.end.y
	if is_instance_valid(app.action_row) and app.action_row.is_visible_in_tree():limit=app.action_row.global_position.y-6.
	var x:=pad.get_center().x
	var upper_limit:=reserve
	if not tutorial and x<extent.x*.5+app.safe.x+260.:
		var task:Control=app.objective.get_parent()
		if task.is_visible_in_tree():upper_limit=maxf(reserve,task.get_global_rect().end.y+4.-12.*ConstructionHudArt.UNIT)
	# Empty corners of the arc can overlap empty air alongside tall roofs.
	var high:=maxf(top,upper_limit)
	var below:=high+80.+(9. if side_known and cost_display.below else 0.)>above or high+extent.y-17.>pad.position.y
	if below and bottom+extent.y>limit and top>viewport.position.y:below=false
	side_known=true
	if not tutorial and not drag_new:
		var space:=Rect2(viewport.position.x,upper_limit,viewport.size.x,limit-upper_limit)
		cost_display.position=arc.avoid(app,pad,above,foot,below,space,extent)
		below=arc.lower
	elif tutorial:
		cost_display.position=ConstructionHudArt.place_group(app,Vector2(x-extent.x*.5,bottom if below else high),extent).round()
	cost_display.orient(below)
	if app.first_chief_placement():
		cost_display.set_meta("chief_arc",true)
		cost_display.resource_groups[0].position.x=20.*ConstructionHudArt.UNIT
		cost_display.resource_groups[1].position.x=32.*ConstructionHudArt.UNIT
		cost_display.confirm_button.position.x=150.*ConstructionHudArt.UNIT
	else:
		cost_display.confirm_button.position.x=172.*ConstructionHudArt.UNIT
		if cost_display.has_meta("chief_arc"):
			for group in cost_display.resource_groups:group.position.x=0.
			cost_display.remove_meta("chief_arc")
	cost_display.visible=not drag_new
	if tutorial:
		note.hide()
		return
	var msg:=short_reason(reason_now)
	if not drag_new and msg.is_empty() and cost_display.shortage!=Vector2i.ZERO:
		var need:=cost_display.shortage
		var parts:=PackedStringArray()
		if need.x>0:parts.append("목재 %d"%need.x)
		if need.y>0:parts.append("석재 %d"%need.y)
		msg=" · ".join(parts)+" 부족"
	if msg.is_empty():
		note.hide()
		return
	var label_y:=above-23. if below or drag_new else foot+23.
	var top_room:=upper_limit
	if below and not drag_new and reason_now.is_empty() and upper_limit==reserve:
		top_room-=10.
	if below and not drag_new and above>=top_room+34.:label_y=maxf(label_y,top_room+16.)
	if label_y<top_room+16. or label_y>limit-15.:
		label_y=foot+23. if drag_new and above<upper_limit+51. else (bottom+extent.y+18. if below else high-20.)
	if guide.visible:
		var margin:float=32.*guide.RINGS*get_global_transform_with_canvas().y.length()
		var up:=minf(above,pad.position.y-margin)-25.
		var down:=maxf(foot,pad.end.y+margin)+25.
		if (below or drag_new) and up>=upper_limit+18.:label_y=up
		elif (not below or drag_new) and down<=limit-18.:label_y=down
	if drag_new:
		label_y=clampf(label_y,reserve+20.,limit-20.)
	if not drag_new and label_y>bottom+extent.y:
		# Very high lots may have a full action row and a resident below the menu.
		var left_edge:=minf(pad.position.x,bounds.position.x)
		var text_width:=note.get_theme_font("font").get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+30.
		if left_edge-text_width>viewport.position.x+12. and pad.get_center().y>=upper_limit+16. and left_edge-text_width>viewport.position.x+265.:
			x=left_edge-text_width*.5-9.
			# The compact arc sits on the guide. Keep the whole caption clear of the outer button.
			label_y=minf(pad.get_center().y,cost_display.position.y-21.)
			if label_y<upper_limit+16.:
				x=pad.get_center().x
				label_y=cost_display.position.y+extent.y+12.
		else:label_y=cost_display.position.y+extent.y+12.
	show_note(msg,Vector2(x,label_y))

func refresh_cost() -> void:
	cost_display.cancel_button.visible=not app.first_chief_placement()
	cost_display.cancel_button.disabled=not cost_display.cancel_button.visible
	cost_display.update_cost(app.model.building_cost(kind,1),{"wood":app.model.state.wood,"stone":app.model.state.stone})

var blocked_edges:Array[Vector2]=[]
func mark_blockers()->void:
	var edges:Array[Vector2]=[]
	var p:=placement_position+VillageLayout.offset_for(kind)
	var boxes:=VillageLayout.reservations(app.model)
	var keys:=OwnedBuildingUpgrades.keys(app.model)
	if app.model.chief_level()>0:keys.append("chief")
	for key in keys:
		if key==moving_key:continue
		var info:Dictionary=app.model.lookup_building(key)
		boxes.append({"at":info.position+VillageLayout.offset_for(info.kind),"span":VillageLayout.lot_span(info.kind)})
	for box in boxes:
		var delta:=VillageLayout.unproject(p)-VillageLayout.unproject(box.at)
		if maxf(absf(delta.x),absf(delta.y))>=(box.span+VillageLayout.lot_span(kind))*.5+2.:continue
		var normal:=0 if absf(delta.x)>=absf(delta.y) else 1
		var offset:=Vector2.ZERO
		offset[normal]=signf(delta[normal]) if delta[normal]!=0. else 1.
		var edge:Vector2=VillageLayout.unproject(box.at)+offset*(box.span*.5)
		var half:Vector2=offset.orthogonal()*box.span*.5
		edges.append(VillageLayout.project(edge-half)-placement_position)
		edges.append(VillageLayout.project(edge+half)-placement_position)
	if blocked_edges!=edges:
		blocked_edges=edges
		queue_redraw()
func _draw()->void:
	if not placement_active:return
	var outline:=move_outline()
	var valid := reason_now.is_empty()
	var color := Color(.55,.85,.3,.16) if valid else Color("ed27254d")
	if valid:
		if moving_key.is_empty():VillageLayout.draw_move_foundation(self,Vector2.ZERO,kind,1,1.0,app.model)
		color=Color("a4e6ff")
		draw_colored_polygon(outline,Color("1288ff47"))
	else:
		draw_colored_polygon(outline,color)
		color.a=.7
	var blink:=sin(PI*pulse/.18) if valid else 0.
	color=color.lerp(Color.WHITE,blink*.75)
	var width := (2.1+blink*1.25)/maxf(.25,get_global_transform_with_canvas().get_scale().x)
	for k in range(0,blocked_edges.size(),2):
		draw_line(blocked_edges[k],blocked_edges[k+1],Color("7a1c0d"),width*3.,true)
		draw_line(blocked_edges[k],blocked_edges[k+1],Color("ffa598"),width*1.35,true)
	for i in outline.size():
		var at := outline[i]
		var next := outline[(i+1)%outline.size()]
		var previous := outline[posmod(i-1,outline.size())]
		var corner:=PackedVector2Array([at.lerp(previous,.19),at,at.lerp(next,.19)])
		draw_polyline(corner,Color("075aabe8" if valid else "993325b0"),width*2.0,true)
		draw_polyline(corner,color if valid else Color("ff9979"),width,true)
		draw_line(at.lerp(next,.44),at.lerp(next,.56),color,width,true)
func _exit_tree()->void:
	if is_instance_valid(note):note.queue_free()
	if is_instance_valid(guide):guide.queue_free()
	if is_instance_valid(cost_display):cost_display.queue_free()
