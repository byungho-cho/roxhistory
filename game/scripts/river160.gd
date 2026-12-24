extends Control
# Anchored to the existing hunt button; no modal or staged camera movement.
var app
var button
var age:=0.0
var old_size:=Vector2.ZERO
var title:=""
var texture=preload("res://assets/era253/field.webp")
var zone=preload("res://assets/era253/influence.png")
const FACE=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const GOLD=Color("f5ce87")
const INK=Color("0b2027")
func setup(game,anchor):
 app=game
 button=anchor
 name="RiverGuide160"
 title=preload("res://scripts/dawn158.gd").TITLES[4]
 mouse_filter=Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 size=Vector2(320,78)
 z_index=32
 hide()
 app.stage.add_child(self)
func _gui_input(event):
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT or event is InputEventScreenTouch:
  accept_event()
  if event.is_pressed():
   app.open_hunt()
func _process(delta):
 if not is_instance_valid(button) or app.screen!="play" or app.model.state.get("river_intro_seen",false) or app.model.state.get("hunt_last_stage",0)!=141:
  queue_free()
  return
 var clear=app.ui.visible and not app.modal and not app.world_map_open and not app.map_transition_active and not app.village_entry_active() and not app.choosing_plot and not app.tutorial.active() and app.task=="" and app.relocating_key=="" and app.application_active and not is_instance_valid(app.era_view) and not is_instance_valid(app.gate) and button.is_visible_in_tree() and not (is_instance_valid(app.building_menu) and app.building_menu.visible) and not is_instance_valid(app.craft_menu)
 visible=clear
 if not clear:return
 age+=delta
 var at=app.stage.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*Vector2(button.size.x*.5,0)
 var f=clampf(app.stage.size.x/1080.,.82,1.)
 scale=Vector2.ONE*f
 var goal=at-Vector2(160,97)*f
 position=Vector2(clampf(goal.x,10.,app.stage.size.x-320*f-10.),goal.y+9.*(1.-smoothstep(.18,.56,age)))
 modulate.a=smoothstep(.18,.55,age)
 if age<2.:queue_redraw()
func box(r,fill,line,radius,shadow=0):
 var style=StyleBoxFlat.new()
 style.set_corner_radius_all(radius)
 style.bg_color=fill
 style.border_color=line
 style.set_border_width_all(1)
 style.shadow_size=shadow
 style.shadow_color=Color("0b110b81")
 style.shadow_offset=Vector2(0,3)
 draw_style_box(style,r)
func _draw():
 box(Rect2(0,0,320,78),INK,GOLD,12,7)
 box(Rect2(4,4,312,70),Color("102f36"),Color("b696575d"),9)
 var p=Vector2(43,39)
 draw_circle(p,28.,Color("091821"),true,-1,true)
 var poly=PackedVector2Array()
 var uv=PackedVector2Array()
 for i in 64:
  var d=Vector2.from_angle(TAU*i/64.)
  poly.append(p+d*25.)
  uv.append(Vector2(.59,.48)+d*Vector2(.176,.313))
 draw_colored_polygon(poly,Color.WHITE,uv,texture)
 draw_colored_polygon(poly,Color(1,1,1,.63),uv,zone)
 draw_arc(p,26,0,TAU,64,GOLD,1.4,true)
 draw_arc(p,30,0,TAU,64,Color("ae955d"),.8,true)
 draw_string(FigmaArt.BODY,Vector2(86,27),"고조선    ·    제5장",HORIZONTAL_ALIGNMENT_LEFT,-1,15,GOLD)
 draw_string(FACE,Vector2(84,61),title,HORIZONTAL_ALIGNMENT_LEFT,-1,35,Color("ffefca"))
 draw_polyline(PackedVector2Array([Vector2(286,31),Vector2(294,39),Vector2(286,47)]),GOLD,2.6,true)
 draw_colored_polygon(PackedVector2Array([Vector2(150,77),Vector2(170,77),Vector2(160,88)]),GOLD)
 draw_colored_polygon(PackedVector2Array([Vector2(151,76),Vector2(169,76),Vector2(160,85)]),INK)
