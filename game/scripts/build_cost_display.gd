class_name BuildCostDisplay
extends Control
var amounts:Array[Label]=[]
var icons:Array[TextureRect]=[]
var badges:Array[Panel]=[]
var rings:Array[Panel]=[]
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
		var icon:=TextureRect.new();icon.name="Wood" if i==0 else "Stone";icon.texture=DemoArt.icon("wood" if i==0 else "stone")
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.position=POSITIONS[i]*ConstructionHudArt.UNIT;icon.size=Vector2(27.3,26.1 if i==0 else 21.84)*ConstructionHudArt.UNIT;add_child(icon);icons.append(icon)
		ConstructionHudArt.picture(self,"amount-dim.png",Rect2(21.5+37*i,43.7-10*i,29,19))
		amounts.append(ConstructionHudArt.caption(self,"",Rect2(20.5+37*i,44.2-10*i,31,18),11.5))
		create_feedback(i)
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
		key[i]=maxi(0,required-available);badges[i].visible=key[i]>0
		amounts[i].position=Vector2(14+37*i,44.2-10*i)*ConstructionHudArt.UNIT;amounts[i].size=Vector2(44,18)*ConstructionHudArt.UNIT
		if key[i]>0:
			amounts[i].text="%d/%d"%[available,required];badges[i].get_node("Count").text="%d 부족"%key[i]
		amounts[i].add_theme_color_override("font_color",Color("ffb2a0") if key[i]>0 else Color("fff9ea"));fit_amount(amounts[i],roundi(11.5*ConstructionHudArt.UNIT))
	if key!=shortage:
		flashed=false
		for ring in rings:stop_ring(ring)
	shortage=key
func fit_amount(label:Label,maximum:int)->void:
	var font:=label.get_theme_font("font");var point:=maximum
	while point>8 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>label.size.x:point-=1
	label.add_theme_font_size_override("font_size",point)
func flash_shortage()->void:
	if flashed or shortage==Vector2i.ZERO:return
	flashed=true
	for i in 2:
		if shortage[i]<=0:continue
		var ring:=rings[i];ring.modulate.a=.95;ring.show()
		var motion:=ring.create_tween();motion.tween_property(ring,"modulate:a",0.,.44);motion.tween_callback(ring.hide);ring.set_meta("motion",motion)
func stop_ring(ring:Panel)->void:
	var motion:Tween=ring.get_meta("motion") if ring.has_meta("motion") else null
	if motion and motion.is_valid():motion.kill()
	ring.hide()
func clear_shortage()->void:
	last_cost.clear();last_owned.clear();flashed=false;shortage=Vector2i.ZERO
	for i in 2:badges[i].hide();stop_ring(rings[i])
func create_feedback(i:int)->void:
	var badge:=Panel.new();badge.position=Vector2(11+37*i,61-10*i)*ConstructionHudArt.UNIT;badge.size=Vector2(50,16)*ConstructionHudArt.UNIT;badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fill:=StyleBoxFlat.new();fill.bg_color=Color("743a2fe8");fill.set_corner_radius_all(5);badge.add_theme_stylebox_override("panel",fill);add_child(badge)
	var label:=ConstructionHudArt.caption(badge,"",Rect2(0,0,50,16),9.5);label.name="Count";badge.hide();badges.append(badge)
	var ring:=Panel.new();ring.position=Vector2(16+37*i,17-10*i)*ConstructionHudArt.UNIT;ring.size=Vector2(40,62)*ConstructionHudArt.UNIT;ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var highlight:=StyleBoxFlat.new();highlight.bg_color=Color.TRANSPARENT;highlight.border_color=Color("ef5b50");highlight.set_border_width_all(2);highlight.set_corner_radius_all(8);ring.add_theme_stylebox_override("panel",highlight);add_child(ring);ring.hide();rings.append(ring)
