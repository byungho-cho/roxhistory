extends Control
## A light, code-drawn loading card driven by real resource progress.
const FONT=preload("res://assets/fonts/NotoSansKR.ttf")
const ICON=preload("res://assets/ui/d0020/hourglass-teal-amber-illustrated.png")
var age:=0.
var fraction:=0.
var target:=0.
var card:Panel
var icon:TextureRect
var number:Label
var title:Label
var note:Label
var last_percent:=-1
var bar:=Rect2()
var ui_scale:=1.
var paint:Control
var track_style:StyleBoxFlat
var fill_style:StyleBoxFlat
func _ready()->void:
	name="HuntResourceWait"
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	card=Panel.new();card.mouse_filter=MOUSE_FILTER_IGNORE;add_child(card)
	var style:=StyleBoxFlat.new();style.bg_color=Color("241e18",.96);style.border_color=Color("b99051");style.set_border_width_all(1);style.set_corner_radius_all(16)
	style.shadow_color=Color(0,0,0,.35);style.shadow_size=16;card.add_theme_stylebox_override("panel",style)
	paint=Control.new();paint.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(paint);paint.draw.connect(_draw_progress)
	track_style=StyleBoxFlat.new();track_style.bg_color=Color("100f0e");track_style.border_color=Color("685237");track_style.set_border_width_all(1);track_style.set_corner_radius_all(5)
	fill_style=StyleBoxFlat.new();fill_style.bg_color=Color("c49b50");fill_style.set_corner_radius_all(5)
	icon=TextureRect.new();icon.texture=ICON;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(icon)
	title=_text("사냥터 준비 중",26,Color("fff1d5"))
	note=_text("전장을 준비하고 있어요",16,Color("c7b498"))
	number=_text("0%",16,Color("e9cb8e"));number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	resized.connect(_layout);_layout()
	set_process(false)
func _text(value:String,px:int,colour:Color)->Label:
	var label:=Label.new();label.text=value
	var font:=FontVariation.new();font.base_font=FONT
	font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700. if px>=24 else 500.}
	label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",px);label.add_theme_color_override("font_color",colour);label.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(label);return label
func _layout()->void:
	ui_scale=minf(1.,maxf(.3,(size.x-64.)/468.))
	card.size=Vector2(468,190);card.scale=Vector2.ONE*ui_scale;card.position=(size-card.size*ui_scale)*.5
	icon.position=Vector2(30,36);icon.size=Vector2(52,52);icon.pivot_offset=icon.size*.5
	title.position=Vector2(104,31);title.size=Vector2(326,42)
	note.position=Vector2(104,77);note.size=Vector2(326,30)
	number.position=Vector2(368,143);number.size=Vector2(64,26)
	paint.size=card.size
	bar=Rect2(34,124,400,10)
	queue_redraw()
func sample(actual:float,delta:float,active:bool)->void:
	if not active:return
	age+=maxf(delta,0.)
	target=maxf(target,clampf(actual,0.,1.))
	fraction=move_toward(fraction,target,maxf(delta,0.)*1.6)
	icon.rotation=sin(age*2.6)*.10
	icon.modulate.a=.86+.14*(.5+.5*sin(age*3.))
	var percent:=floori(target*100.)
	if percent!=last_percent:number.text=str(percent)+"%";last_percent=percent
	paint.queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.55))
	if not is_instance_valid(card):return
func _draw_progress()->void:
	paint.draw_style_box(track_style,bar)
	if fraction>0.:
		var end:=bar.position.x+bar.size.x*fraction
		paint.draw_style_box(fill_style,Rect2(bar.position,Vector2(bar.size.x*fraction,bar.size.y)))
		var glint:=bar.position.x+fposmod(age*.42,1.25)*bar.size.x
		for i in 16:
			var x:=glint+(float(i)-8.)*4.
			var left:=maxf(bar.position.x+2.,x)
			var right:=minf(end-2.,x+4.)
			if right>left:paint.draw_rect(Rect2(left,bar.position.y+2.,right-left,6.),Color(1.,.91,.65,.36*(1.-absf(float(i)-8.)/8.)))
	paint.draw_arc(Vector2(56,62),34.,age*1.7,age*1.7+PI*1.28,64,Color("dec28a",.68),1.4,true)
