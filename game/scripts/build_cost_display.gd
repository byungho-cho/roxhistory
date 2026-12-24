class_name BuildCostDisplay
extends Control
var amounts:Array[Label]=[]
var icons:Array[TextureRect]=[]
var resource_groups:Array[Control]=[]
var shake_tweens:Array[Tween]=[]
var shortage:=Vector2i.ZERO
var flashed:=false
var last_cost:Dictionary={}
var last_owned:Dictionary={}
var confirm_button:DemoButton
var cancel_button:DemoButton
var button_holder:Control
var brush:TextureRect
var screen_extent:=Vector2(229,109)*ConstructionHudArt.UNIT
const POSITIONS=[Vector2(12,46),Vector2(59,12)]
var below:=false
var plate:=ShaderMaterial.new()
func orient(lower:bool)->void:
	if below==lower:return
	below=lower
	# Mirror the positions, never the ink, text or button artwork.
	for i in 2:
		resource_groups[i].position.y=(60.-2.*POSITIONS[i].y)*ConstructionHudArt.UNIT if below else 0.
	cancel_button.position.y=(46. if below else 14.)*ConstructionHudArt.UNIT
	confirm_button.position.y=(12. if below else 48.)*ConstructionHudArt.UNIT

func _ready()->void:
	plate.shader=preload("res://shaders/limestone115.gdshader")
	name="PlacementCost";mouse_filter=Control.MOUSE_FILTER_IGNORE;size=screen_extent
	for i in 2:
		var group:=Control.new();group.name="ResourceWood" if i==0 else "ResourceStone";group.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(group);resource_groups.append(group);shake_tweens.append(null)
		var icon:=ConstructionHudArt.picture(group,ConstructionHudArt.FINAL+("confirm-wood.png" if i==0 else "confirm-stone.png"),Rect2(POSITIONS[i],Vector2(45,45)),"Wood" if i==0 else "Stone");icons.append(icon);icon.material=plate
		var center:Vector2=POSITIONS[i]+Vector2(22.5,32.45)
		var dim:=ConstructionHudArt.picture(group,"amount-dim.png",Rect2(center-Vector2(15,10.5),Vector2(30,21)))
		if brush==null:brush=dim
		amounts.append(ConstructionHudArt.caption(group,"",Rect2(center-Vector2(25.5,9),Vector2(51,18)),11.5))
	button_holder=Control.new();button_holder.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(button_holder)
	cancel_button=ConstructionHudArt.button(button_holder,ConstructionHudArt.FINAL+"confirm-cancel.png",Rect2(123,14,45,45),"CancelPlacement")
	confirm_button=ConstructionHudArt.button(button_holder,ConstructionHudArt.FINAL+"confirm-ok.png",Rect2(172,48,45,45),"Confirm")
	confirm_button.set_meta("semantic_text","확인");cancel_button.set_meta("semantic_text","배치 취소")
	confirm_button.accessibility_name="건설 확인";cancel_button.accessibility_name="배치 취소"
func set_world_scale(_zoom:float)->void:
	scale=Vector2.ONE;button_holder.scale=Vector2.ONE
func update_cost(cost:Dictionary,owned:Dictionary={})->void:
	if cost==last_cost and owned==last_owned:return
	last_cost=cost.duplicate();last_owned=owned.duplicate()
	for i in 2:amounts[i].text=str(int(cost.get("wood" if i==0 else "stone",0)))
	update_shortage(cost,owned)
func update_shortage(cost:Dictionary,owned:Dictionary)->void:
	var key:=Vector2i.ZERO
	for i in 2:
		var resource:="wood" if i==0 else "stone";var required:=int(cost.get(resource,0));var available:=int(owned.get(resource,required))
		key[i]=maxi(0,required-available)
		var center:Vector2=POSITIONS[i]+Vector2(22.5,32.45)
		var dim:=resource_groups[i].get_node("amount-dim") as TextureRect
		var width:=41. if key[i]>0 else 30.
		dim.position=(center-Vector2(width*.5,10.5))*ConstructionHudArt.UNIT
		dim.size=Vector2(width,21)*ConstructionHudArt.UNIT
		dim.material.set_shader_parameter("dimensions",Vector2(width,21))
		dim.material.set_shader_parameter("radius",Vector2(width*.5-5.5,4.5))
		if key[i]>0:
			amounts[i].text="%d/%d"%[available,required]
		amounts[i].add_theme_color_override("font_color",Color("fdab8d") if key[i]>0 else Color("fff9ea"))
		amounts[i].add_theme_font_size_override("font_size",roundi(11.5*ConstructionHudArt.UNIT))
	if key!=shortage:
		flashed=false
		stop_shakes()
	shortage=key
func flash_shortage()->void:
	if shortage==Vector2i.ZERO:return
	stop_shakes();flashed=true
	for i in 2:
		if shortage[i]<=0:continue
		var group:=resource_groups[i]
		var motion:=create_tween();shake_tweens[i]=motion
		motion.tween_method(func(t:float):group.position.x=sin(t*TAU*2.)*3.*ConstructionHudArt.UNIT*(1.-t),0.,1.,.28)
		motion.tween_callback(func():group.position.x=0.)
func stop_shakes()->void:
	for i in shake_tweens.size():
		if shake_tweens[i] and shake_tweens[i].is_valid():shake_tweens[i].kill()
		resource_groups[i].position.x=0.
func clear_shortage()->void:
	last_cost.clear();last_owned.clear();flashed=false;shortage=Vector2i.ZERO;stop_shakes()

# Visual copy only. No delayed transaction, interactive buttons or duplicate callbacks.
func close_after_commit(center:Vector2)->void:
	if not is_visible_in_tree():return
	var ink:=Control.new()
	ink.name="PlacementExit"
	ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ink.z_index=z_index
	ink.position=position
	ink.size=screen_extent
	ink.pivot_offset=screen_extent*.5
	get_parent().add_child(ink)
	for child in resource_groups:
		ink.add_child(child.duplicate(0))
	for button in [cancel_button,confirm_button]:
		if not button.visible:continue
		var art:=button.art_feedback.duplicate(0) as Control
		art.position+=button.position
		ink.add_child(art)
	var tween:=ink.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ink,"position",ink.position+(center-ink.position-ink.pivot_offset).limit_length(22.),.18)
	tween.tween_property(ink,"scale",Vector2.ONE*.87,.18)
	tween.tween_property(ink,"modulate:a",0.,.18).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ink.queue_free)
