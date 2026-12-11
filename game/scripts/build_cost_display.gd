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
var screen_extent:=Vector2(192,84)*ConstructionHudArt.UNIT
const RESOURCE_WIDTH:=94.0
const BUTTON_GAP:=0.6
const POSITIONS=[Vector2(22.35,29.15),Vector2(59.35,21.28)]
func _ready()->void:
	name="PlacementCost";mouse_filter=Control.MOUSE_FILTER_IGNORE;size=screen_extent
	for at in [Vector2(0,13.2),Vector2(37,3.2),Vector2(83,3.2),Vector2(120,13.2)]:
		ConstructionHudArt.blur(self,Rect2(at,Vector2(72,61)))
		var image:=ConstructionHudArt.picture(self,"icon-dim.png",Rect2(at,Vector2(72,61)))
		if brush==null:brush=image
	for i in 2:
		var group:=Control.new();group.name="ResourceWood" if i==0 else "ResourceStone";group.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(group);resource_groups.append(group);shake_tweens.append(null)
		var icon:=TextureRect.new();icon.name="Wood" if i==0 else "Stone";icon.texture=DemoArt.icon("wood" if i==0 else "stone")
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.position=POSITIONS[i]*ConstructionHudArt.UNIT;icon.size=Vector2(27.3,26.1 if i==0 else 21.84)*ConstructionHudArt.UNIT;group.add_child(icon);icons.append(icon)
		ConstructionHudArt.picture(group,"amount-dim.png",Rect2(21.5+37*i,43.7-10*i,29,19))
		amounts.append(ConstructionHudArt.caption(group,"",Rect2(20.5+37*i,44.2-10*i,31,18),11.5))
	button_holder=Control.new();button_holder.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(button_holder)
	cancel_button=ConstructionHudArt.button(button_holder,"cancel-ruby.png",Rect2(100.8,14,36.4,36.4),"CancelPlacement")
	confirm_button=ConstructionHudArt.button(button_holder,"confirm-sapphire.png",Rect2(137.8,24,36.4,36.4),"Confirm")
	confirm_button.set_meta("semantic_text","확인");cancel_button.set_meta("semantic_text","배치 취소")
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
		amounts[i].position=Vector2((11.5 if key[i]>0 else 14)+37*i,44.2-10*i)*ConstructionHudArt.UNIT;amounts[i].size=Vector2(49 if key[i]>0 else 44,18)*ConstructionHudArt.UNIT
		var dim:=resource_groups[i].get_node("amount-dim") as TextureRect
		dim.position.x=(18.5 if key[i]>0 else 21.5)*ConstructionHudArt.UNIT+37*i*ConstructionHudArt.UNIT
		dim.size.x=(35 if key[i]>0 else 29)*ConstructionHudArt.UNIT
		dim.material.set_shader_parameter("dimensions",Vector2(35 if key[i]>0 else 29,19))
		dim.material.set_shader_parameter("radius",Vector2(17.5 if key[i]>0 else 9.5,4.5))
		if key[i]>0:
			amounts[i].text="%d/%d"%[available,required]
		amounts[i].add_theme_color_override("font_color",Color("fdab8d") if key[i]>0 else Color("fff9ea"));fit_amount(amounts[i],roundi((14. if key[i]>0 else 11.5)*ConstructionHudArt.UNIT))
	if key!=shortage:
		flashed=false
		stop_shakes()
	shortage=key
func fit_amount(label:Label,maximum:int)->void:
	var font:=label.get_theme_font("font");var point:=maximum
	while point>8 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>label.size.x:point-=1
	label.add_theme_font_size_override("font_size",point)
func flash_shortage()->void:
	if shortage==Vector2i.ZERO:return
	stop_shakes();flashed=true
	for i in 2:
		if shortage[i]<=0:continue
		var group:=resource_groups[i]
		var motion:=create_tween();shake_tweens[i]=motion
		motion.tween_method(func(t:float):group.position.x=sin(t*TAU*2.)*3.*ConstructionHudArt.UNIT*(1.-t),0.,1.,.28)
		motion.tween_callback(func():group.position=Vector2.ZERO)
func stop_shakes()->void:
	for i in shake_tweens.size():
		if shake_tweens[i] and shake_tweens[i].is_valid():shake_tweens[i].kill()
		resource_groups[i].position=Vector2.ZERO
func clear_shortage()->void:
	last_cost.clear();last_owned.clear();flashed=false;shortage=Vector2i.ZERO;stop_shakes()
