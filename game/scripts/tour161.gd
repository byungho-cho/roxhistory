extends Control
var region
var guided=false
var badge=0.
var caption=""
var hint
func build(owner_region,label):
	region=owner_region
	size=region.size
	mouse_filter=MOUSE_FILTER_IGNORE
	guided=not region.app.skip_tutorial
	hint=label
	if hint:hint.hide()
	z_index=16
	refresh_unread()
	set_process(false)
func refresh_unread():
	var unread={}
	for key in ["jeongok","amsa","dongsam"]:
		if not region.app.settings.get_value("era253",key,false):unread[key]=true
	region.markers.unread_sites=unread
	region.markers.queue_redraw()
func offer(key):
	return guided and not region.app.settings.get_value("era253",key,false)
func record(key):
	refresh_unread()
	set_process(true)
	badge=2.4
	caption="해동여지도에 "+RegionCatalog.REGIONS[key].name+" 이야기를 기록했어요"
func _process(dt):
	if is_instance_valid(region.app.era_view) or is_instance_valid(region.opening):
		hide()
		return
	show()
	badge=maxf(0.,badge-dt)
	queue_redraw()
	if badge<=0.:set_process(false)
func _draw():
	if region.markers.era!=0 or badge<=0:return
	var s=caption
	var font=preload("res://assets/fonts/DoHyeon-Regular.ttf")
	var px=clampi(roundi(21*region.ui_factor),14,24)
	var len=font.get_string_size(s,0,-1,px).x
	var w=len+82
	var a=smoothstep(0.,.32,badge)
	var x=clampf(size.x*.5-w*.5,12,size.x-w-12)
	var y=region.origin.y+region.ui_factor*600.-52.
	var box=StyleBoxFlat.new()
	box.set_corner_radius_all(24)
	box.set_border_width_all(2)
	box.border_color=Color("e2bd7a",a)
	box.bg_color=Color("0b252a",a*.93)
	box.shadow_size=6
	box.shadow_color=Color(0.,0.,0.,a*.32)
	draw_style_box(box,Rect2(x,y,w,49))
	if badge>0:
		var p=Vector2(x+33,y+24)
		var radius=15.+8.*smoothstep(2.1,2.4,badge)
		draw_circle(p,radius,Color("944127",a))
		draw_circle(p,radius,Color("ffde8c",a),false,1.8,true)
		draw_string(font,p+Vector2(-9,7),"錄",0,-1,19,Color("ffdb8a",a))
	draw_string(font,Vector2(x+57,y+32),s,0,-1,px,Color("fff3d2",a))
