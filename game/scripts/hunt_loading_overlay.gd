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
	# Hold briefly, then visibly turn the hourglass over. Pause uses this same clock.
	var cycle:=age/1.6
	icon.rotation=(floorf(cycle)+smoothstep(.55,.95,fposmod(cycle,1.)))*PI
	icon.modulate.a=.86+.14*(.5+.5*sin(age*3.))
	var percent:=floori(target*100.)
	if percent!=last_percent:number.text=str(percent)+"%";last_percent=percent
	paint.queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.55))
	if not is_instance_valid(card):return
func _draw_progress()->void:
	paint.draw_style_box(track_style,bar)
	# A low-intensity travelling stripe over the whole track communicates work
	# even when native resource progress legitimately remains at the same value.
	for i in 80:
		var f:=float(i)/80.
		var wave:=pow(.5+.5*sin(f*TAU*3.-age*TAU*1.1),5.)
		paint.draw_rect(Rect2(bar.position.x+2.+f*(bar.size.x-4.),bar.position.y+2.,(bar.size.x-4.)/80.,6.),Color(.92,.74,.39,.16*wave))
	if fraction>0.:
		var filled_width:=bar.size.x*fraction
		paint.draw_style_box(fill_style,Rect2(bar.position,Vector2(filled_width,bar.size.y)))
		# Wrap the sheen inside the filled portion, rather than spending most of
		# its orbit clipped off a mostly empty bar (the reported 29% case).
		for i in 64:
			var f:=float(i)/64.
			var wave:=pow(.5+.5*cos(TAU*(f-age*.9)),5.)
			var left:=bar.position.x+2.+f*maxf(0.,filled_width-4.)
			var width:=maxf(0.,filled_width-4.)/64.
			if width>0.:paint.draw_rect(Rect2(left,bar.position.y+2.,width,6.),Color(1.,.96,.75,.55*wave))

	paint.draw_arc(Vector2(56,62),34.,age*4.2,age*4.2+PI*1.28,64,Color("dec28a",.68),1.4,true)
