extends Control
var region
var guided=false
var t=0.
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
func offer(key):
	return guided and not region.app.settings.get_value("era253",key,false)
func record(key):
	badge=2.4
	caption="해동여지도에 "+RegionCatalog.REGIONS[key].name+" 이야기를 기록했어요"
func _process(dt):
	if is_instance_valid(region.app.era_view) or is_instance_valid(region.opening):
		hide()
		return
	show()
	t+=dt
	badge=maxf(0.,badge-dt)
	if guided:queue_redraw()
func _draw():
	if not guided or region.markers.era!=0:return
	var missing=0
	for k in ["jeongok","amsa","dongsam"]:
		if not offer(k):continue
		missing+=1
		var r=region.marker_rect(k)
		if not r.has_area() or not r.intersects(Rect2(Vector2.ZERO,size)):continue
		var phase=fposmod(t*.58+missing*.1,1.)
		var st=StyleBoxFlat.new()
		st.set_corner_radius_all(18)
		st.draw_center=false
		st.set_border_width_all(2)
		st.border_color=Color(1.,.85,.46,.82*(1.-phase))
		draw_style_box(st,r.grow(2.+phase*9.))
	if badge<=0 and missing==0:
		guided=false
		return
	var s=caption if badge>0 else "궁금한 마을을 눌러 보세요"
	var font=FigmaArt.BODY
	var px=21
	var len=font.get_string_size(s,0,-1,px).x
	var w=len+(82 if badge>0 else 48)
	var a=smoothstep(0.,.32,badge) if badge>0 else 1.
	var x=clampf(size.x*.43-w*.5,12,size.x-w-12)
	var y=region.origin.y+region.ui_factor*94.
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
	draw_string(font,Vector2(x+(57 if badge>0 else 24),y+32),s,0,-1,px,Color("fff3d2",a))
