class_name ActionVisual
extends Control
## Independent image/name/plinth. The gameplay button owns the full hit area.
var button:DemoButton
var caption:Label
var pedestal:TextureRect
func _init(owner_button:DemoButton,texture:Texture2D)->void:
	button=owner_button;mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pedestal=TextureRect.new();pedestal.texture=VillageHudArt.PLINTH
	pedestal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pedestal.position=Vector2(3,45);pedestal.size=Vector2(75,52)
	pedestal.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(pedestal)
	var icon:=TextureRect.new();icon.name="Icon";icon.texture=texture
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position=Vector2(14.3,14.6);icon.size=Vector2.ONE*54.4
	if button.text=="도감":icon.position=Vector2(12.52,11.88);icon.size=Vector2(57.96,57.12)
	if button.text=="건설":icon.position=Vector2(15.66,17.32);icon.size=Vector2.ONE*51.68
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(icon)
	caption=Label.new();caption.position=Vector2(9.5,69);caption.size=Vector2(62,20)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font",VillageHudArt.font())
	caption.add_theme_font_size_override("font_size",12);caption.add_theme_color_override("font_color",Color("fff4dd"))
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(caption)
func _process(_delta:float)->void:
	caption.text=button.text
	modulate=Color(1,1,1,.55) if button.disabled else Color.WHITE
