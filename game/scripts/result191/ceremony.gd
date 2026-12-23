extends Node2D
var ui
var won:bool
var sz:Vector2
var cx:float
var cy:float
var tm:=0.
var gold:=Color("f4c675")
var cool:=Color("93bed5")
var serif:Font
var cream:=Color("fff0ce")
var label_font:Font
var gate:float
var atlas
var bursts

var controls=[]
var mist
var deco
func press(btn,down):
    btn.scale=Vector2.ONE*(.963 if down and motion else 1.)
    btn.modulate=Color("e5daca") if down else Color.WHITE
    deco.queue_redraw()
func plate_y():
    return 315.+10.*(1.-smoothstep(2.15,2.39,tm))-1.6*exp(-pow((tm-2.40)/.069,2.))
var motion=true
const PROGRAMS = {
    "atmosphere":preload("res://scripts/result191/atmosphere.gdshader"),
    "contact":preload("res://scripts/result191/contact.gdshader"),
    "daylight":preload("res://scripts/result191/daylight.gdshader"),
    "foil":preload("res://scripts/result191/foil.gdshader"),
    "result":preload("res://scripts/result191/result.gdshader"),
    "smoke":preload("res://scripts/result191/smoke.gdshader"),
    "trim":preload("res://scripts/result191/trim.gdshader"),
}
func shader(file):
    var s=PROGRAMS[file]
    var m=ShaderMaterial.new()
    m.shader=s
    m.set_shader_parameter("victory",won)
    return m
func setup(owner_ui):
    ui=owner_ui

    won=ui.won
    motion=not ui.reduced_motion
    sz=ui.plate.size
    cx=roundf(sz.x*.695)
    cy=(sz.y-540.)*.5
    position=Vector2(cx,cy)
    serif=ui.RESULT_SERIF
    label_font=ui.stage_label.get_theme_font("font")
    contact=ColorRect.new()
    contact.mouse_filter=Control.MOUSE_FILTER_IGNORE
    contact.material=shader("contact")
    ui.plate.add_child(contact)
    ui.plate.move_child(contact,ui.result_last.get_index())
    if is_instance_valid(ui.result_video):ui.result_video.material=shader("result")
    bursts=preload("res://scripts/result191/lantern.gd").new()
    ui.plate.add_child(bursts)
    ui.plate.move_child(bursts,ui.result_last.get_index())
    bursts.win=won
    bursts.scale_field=sz/Vector2(960.,540.)
    ui.grade_layer.material=shader("daylight" if won else "atmosphere")
    ui.grade_layer.material.set_shader_parameter("width",sz.x)
    ui.grade_layer.material.set_shader_parameter("height",sz.y)
    ui.grade_layer.material.set_shader_parameter("axis",cx/sz.x)
    ui.title_group.position=Vector2(cx-216.,cy)
    ui.stage_label.position=Vector2(0.,39.)
    ui.stage_label.size=Vector2(432.,32.)
    ui.stage_label.add_theme_font_size_override("font_size",19)
    ui.stage_label.add_theme_color_override("font_color",cream if won else Color("e3ecf5"))
    var art=ui.result_title_art
    art.material=shader("foil")
    art.size=Vector2(208.,117.) if won else Vector2(198.,99.)
    art.pivot_offset=art.size*.5
    ui.title_brush.size=Vector2(247.,32.)
    ui.title_brush.position=Vector2(92.5,166. if won else 151.)
    ui.title_brush.modulate=Color("bb8636",.52) if won else Color("b3cddd",.5)
    if is_instance_valid(ui.title_ash):ui.title_ash.scale=art.size/ui.TITLE_ART[0].get_size()
    var btns=ui.result_actions
    var num=0
    for btn in btns.get_children():
        if btn.visible:num+=1
    btns.position=Vector2(cx-(181. if num==2 else 86.),cy+423.)
    for j in btns.get_child_count():
        var btn=btns.get_child(j)
        btn.position=Vector2(j*190.,0)
        btn.size=Vector2(172,51)
        btn.pivot_offset=btn.size*.5
        var main=j==1 or num==1
        btn.get_child(0).size=btn.size
        btn.get_child(0).texture=load(ui.RES+("button-gold.png" if main else "button-silver.png"))
        btn.get_child(0).self_modulate=Color.WHITE if main else Color("638299")
        for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
            var pad=StyleBoxEmpty.new()
            pad.content_margin_bottom=5.
            btn.add_theme_stylebox_override(state,pad)
        btn.add_theme_font_size_override("font_size",21)
        for kind in ["font_color","font_hover_color","font_pressed_color"]:
            btn.add_theme_color_override(kind,Color("452312") if main else Color("eef7ff"))
        btn.get_child(0).material=shader("trim")
        btn.get_child(0).material.set_shader_parameter("primary",main)
        btn.button_down.connect(press.bind(btn,true))
        btn.button_up.connect(press.bind(btn,false))
        controls.append([btn,main])
    if won:
        for star_label in ui.star_labels:star_label.hide()
        ui.reward_group.get_node("RewardChip").hide()
        ui.reward_group.position=Vector2(cx-104.,cy+293.)
        ui.progress_note.position=Vector2(0.,348.)
        ui.progress_note.add_theme_font_size_override("font_size",20)
        ui.progress_note.add_theme_color_override("font_color",Color("462914"))
        for node in [ui.progress_note,ui.stage_label]:
            node.add_theme_color_override("font_color",Color("492710"))
            node.add_theme_color_override("font_shadow_color",Color("fff5cd",.72))
            node.add_theme_constant_override("shadow_offset_x",0)
            node.add_theme_constant_override("shadow_offset_y",1)
            node.add_theme_color_override("font_outline_color",Color("fff4c9",.68))
            node.add_theme_constant_override("outline_size",2)
        if is_instance_valid(ui.coin_count):
            ui.coin_count.add_theme_color_override("font_color",Color("fff3cc"))
            ui.coin_count.add_theme_font_size_override("font_size",26)
    else:
        if is_instance_valid(ui.smoke):
            mist=TextureRect.new()
            mist.texture=ui.smoke.atlas.atlas
            mist.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            mist.size=ui.smoke.size
            mist.position=ui.smoke.position
            mist.mouse_filter=Control.MOUSE_FILTER_IGNORE
            mist.material=shader("smoke")
            ui.plate.add_child(mist)
            ui.plate.move_child(mist,ui.smoke.get_index()+1)
        var message=ui.title_group.get_node("DefeatMessage")
        message.position=Vector2(0.,174.)
        message.add_theme_font_size_override("font_size",21)
        message.add_theme_color_override("font_color",Color("e1e9ef"))
        if is_instance_valid(ui.participants_heading):
            ui.participants_heading.text="영웅 레벨업"
            ui.participants_heading.position=Vector2(0.,242.)
            ui.participants_heading.add_theme_font_size_override("font_size",16)
            ui.participants_heading.add_theme_color_override("font_color",Color("ffe3a3"))
            atlas=ui.title_group.get_node("ResultParticipants")
            atlas.scale=Vector2.ONE
            atlas.position=Vector2(216.-(atlas.get_child_count()-1)*55.-48.,271.)
            for j in atlas.get_child_count():
                var unit=atlas.get_child(j)
                unit.position=Vector2(j*110.,0.)
                unit.pivot_offset=Vector2(48,44)
                var mask=unit.get_child(0)
                var frame=StyleBoxFlat.new()
                frame.bg_color=Color("1c2a36")
                frame.border_color=Color("cca161")
                frame.set_border_width_all(2)
                frame.set_corner_radius_all(44)
                mask.add_theme_stylebox_override("panel",frame)
                mask.scale=Vector2(.89,.89)
                mask.position=Vector2(8.84,4.84)
                unit.get_child(1).hide()
                var nm=unit.get_child(2)
                nm.position.y=89.
                nm.add_theme_font_size_override("font_size",17)
                nm.add_theme_color_override("font_color",cream)
    deco=Node2D.new()
    ui.plate.add_child(deco)
    deco.position=position
    deco.draw.connect(details)
    reflow()
    set_process(false)
func sample(time):
    tm=minf(time,5.5) if motion and not ui.presentation_skipped else 5.5
    track_actor()
    gate=smoothstep(.0,.34,tm)
    bursts.set_time(tm if motion and not ui.presentation_skipped else 6.)
    for pair in controls:
        pair[0].get_child(0).material.set_shader_parameter("sec",tm)
    if is_instance_valid(mist):
        ui.smoke.hide()
        mist.visible=not ui.presentation_skipped
        mist.material.set_shader_parameter("sec",tm if motion else 1.6)
    if not won:
        var msg=ui.title_group.get_node("DefeatMessage")
        msg.modulate.a=smoothstep(.63,1.04,tm)
        if is_instance_valid(ui.participants_heading):ui.participants_heading.modulate.a=smoothstep(2.22,2.57,tm)
    ui.grade_layer.material.set_shader_parameter("sec",tm)
    var art=ui.result_title_art
    art.material.set_shader_parameter("sec",tm)
    var landing=1.-smoothstep(0.,.39,tm)
    art.position=Vector2(216.,134. if won else 127.)-art.size*.5+Vector2(0.,-10.*landing)
    art.scale=Vector2.ONE*(1.+.21*landing-.026*exp(-pow((tm-.39)/.073,2.)))
    ui.title_brush.modulate.a=(.16 if won else .41)*smoothstep(.25,.5,tm)
    ui.stage_label.modulate.a=smoothstep(.04,.36,tm)
    var show_buttons=smoothstep(3.2 if won else 2.74,3.49 if won else 3.03,tm)
    ui.result_actions.modulate.a=show_buttons
    ui.result_actions.position.y=cy+423.+(1.-show_buttons)*8.
    if won:
        var open=smoothstep(2.15,2.36,tm)
        ui.reward_group.position.y=cy+plate_y()-22.
        ui.reward_group.modulate.a=open
    elif is_instance_valid(atlas):
        for j in atlas.get_child_count():
            var u=smoothstep(2.31+.045*j,2.61+.045*j,tm)
            atlas.get_child(j).position.y=10.*(1.-u)
            atlas.get_child(j).modulate.a=u
    queue_redraw()
    deco.queue_redraw()
func diamond(at:Vector2,x:float,y:float,tint:Color,where=self):
    where.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-y),at+Vector2(x,0),at+Vector2(0,y),at+Vector2(-x,0)]),tint)
func rule(y,gap,span,c,a=1.):
    for d in [-1.,1.]:
        for i in 20:
            var u=i/20.
            var p=Vector2(d*(gap+span*u),y)
            draw_rect(Rect2(minf(p.x,p.x+d*span/20.),p.y-.5,span/20.,1.),Color(c,a*(1.-u)*.75))
        diamond(Vector2(d*(gap-1.),y),3.6,2.5,Color(c,a))
        diamond(Vector2(d*(gap+6.),y),1.5,1.,Color(c,a*.8))
# Combine the twelve concentric alpha layers once instead of tessellating
# hundreds of antialiased circles every frame for the airborne embers.
static var halo:GradientTexture2D
func glow(at,rad,c,a):
    if a<.001:return
    if halo==null:
        halo=GradientTexture2D.new()
        halo.width=96
        halo.height=96
        halo.fill=GradientTexture2D.FILL_RADIAL
        halo.fill_from=Vector2(.5,.5)
        halo.fill_to=Vector2(1.,.5)
        var gradient=Gradient.new()
        gradient.set_color(0,Color.WHITE)
        gradient.set_color(1,Color(1,1,1,0))
        for i in range(1,12):
            gradient.add_point(1.-i*.077,Color(1,1,1,i*(i+1)/156.))
        halo.gradient=gradient
    draw_texture_rect(halo,Rect2(at-Vector2.ONE*rad,Vector2.ONE*rad*2.),false,Color(c,1.-exp(-1.248*a)))
func glint(at,s,c,a):
    glow(at,s,c,a*.4)
    diamond(at,s,.68,Color(c,a))
    diamond(at,.71,s*.75,Color(c,a))
    draw_circle(at,1.15,Color(cream,a),true,-1.,true)
func medal(at,r,shine):
    var pts=PackedVector2Array()
    for i in 10:
        pts.append(Vector2.from_angle(-PI/2.+i*PI/5.)*r*(1. if i%2==0 else .485))
    var outline=pts.duplicate()
    outline.append(pts[0])
    var off=at+Vector2(0,2.)
    draw_set_transform(off)
    draw_colored_polygon(pts,Color("542709",shine))
    draw_polyline(outline,Color("331e0b",shine),2.,true)
    draw_set_transform(at)
    var edge=["ffc53c","fff2a4","f9b33a","fff7b5","e78b16","ffcb3d","bb560d","ffdc58","d97a0d","fffbc8"]
    for i in 10:
        var face=PackedVector2Array([Vector2.ZERO,pts[i],pts[(i+1)%10]])
        draw_colored_polygon(face,Color(edge[i],shine))
    draw_polyline(outline,Color("8a4310",shine),1.04,true)
    draw_set_transform(Vector2.ZERO)
func wreath(d,c,a):
    var points=PackedVector2Array()
    for i in 26:
        var t=i/25.
        var at=Vector2(d*(88.+53.*sin(t*1.61)),195.-72.*pow(t,1.53))
        points.append(at)
        if i%3!=1:continue
        var dir=Vector2(d*(1.-t),-t).normalized()
        for side in [-1.,1.]:
            var u=dir.rotated(.67*d*side)
            var v=u.orthogonal()
            var l=14.+5.*sin(t*PI)
            var leaf=PackedVector2Array([at,at+u*l*.52+v*2.8,at+u*l,at+u*l*.42-v*2.8])
            draw_colored_polygon(leaf,Color(c,a*(.82+.13*sin(i*.41))))
            draw_line(at,at+u*l,Color(cream,a*.67),.78,true)
    draw_polyline(points,Color(c,a*.8),1.04,true)
func plaque(y,w,h):
    return PackedVector2Array([Vector2(-w+14,y-h),Vector2(w-14,y-h),Vector2(w-10,y-h+4),Vector2(w-8,y-h+4),Vector2(w+2,y),Vector2(w-8,y+h-4),Vector2(w-10,y+h-4),Vector2(w-14,y+h),Vector2(-w+14,y+h),Vector2(-w+10,y+h-4),Vector2(-w+8,y+h-4),Vector2(-w-2,y),Vector2(-w+8,y-h+4),Vector2(-w+10,y-h+4)])
func band(y,span,alpha):
    if alpha<.001:return
    var h=26.
    var w=span*.716
    var edge=plaque(y,w,h)
    var inset=plaque(y,w-4.,h-3.)
    draw_colored_polygon(plaque(y+2.,w+1.,h+.5),Color("653503",alpha*.36))
    draw_colored_polygon(edge,Color("623011",alpha))
    var tones=PackedColorArray()
    for v in inset:
        var color=Color("4d250e").lerp(Color("854919"),clampf((y+23.-v.y)/46.,0.,1.))
        tones.append(Color(color,alpha))
    draw_polygon(inset,tones)
    edge.append(edge[0])
    inset.append(inset[0])
    draw_polyline(edge,Color("703d0d",alpha),1.9,true)
    draw_polyline(edge,Color("ffdf81",alpha),1.04,true)
    draw_polyline(inset,Color("f4ba60",alpha*.93),.88,true)
    for d in [-1.,1.]:
        var m=Vector2(w*d,y)
        var p=Vector2(d*84.,y)
        draw_line(m,m+Vector2(32.*d,0),Color("a06326",.84*alpha),1.,true)
        diamond(m+Vector2(d*33.,0),3.,2.5,Color("a06326",alpha))
        diamond(p,5.1,6.4,Color("ffd673",alpha))
        diamond(p,2.9,3.8,Color("8b501c",alpha))
        diamond(p,1.6,2.1,Color("ffeca4",alpha))
        for f in [-1.,1.]:
            draw_line(p+Vector2(0,f*8),p+Vector2(0,f*17),Color("f5c56f",.5*alpha),.78,true)

func _draw():
    var c=Color("8d4d11") if won else cool
    var key=Vector2(0,135.)
    var s=smoothstep(.1,.61,tm)
    var back=Vector2(sz.x*.31-cx,sz.y*.83-cy)
    for j in 62:
        var a=float(j)*1.715
        var f=fposmod(float(j)*.61803,1.)
        var pos=back+Vector2(-211.+392.*f,-fposmod(j*47.+tm*(14.+j%17),422.))
        pos.x+=sin(a+tm*1.36)*11.
        var o=(.55+.45*sin(tm*2.75+a))*smoothstep(0.,55.,-pos.y)*(1.-smoothstep(320.,420.,-pos.y))
        if absf(pos.x-back.x)<75.:o*=.08
        if won:
            glow(pos,4.,c,o*.23)
            diamond(pos,.57+float(j%4)*.31,1.+float(j%4)*.62,Color("ffdc8b",o*.84))
        else:
            draw_line(pos,pos+Vector2(-2.5,1.9),Color("bdccdd",o*.4),1.25,true)
    for d in [-1.,1.]:
        for i in range(2):
            var rad=117.+i*4.
            var ang=0. if d>0. else PI
            if not won:
                draw_arc(key,rad,ang-.30,ang+.25,44,Color(c,.18*s),.85,true)
                diamond(key+Vector2.from_angle(ang-.30)*rad,1.5,1.5,Color(c,.47*s))
                diamond(key+Vector2.from_angle(ang+.25)*rad,1.5,1.5,Color(c,.47*s))
        if won:
            wreath(d,c,s)
            if tm<1.72:glint(Vector2(d*(90.+50.*sin(1.57*clampf((tm-.32)/1.4,0.,1.))),194.-71.*pow(clampf((tm-.32)/1.4,0.,1.),1.5)),12.,cream,.81*sin(PI*clampf((tm-.32)/1.4,0.,1.)))
        else:
            var p=Vector2(110.*d,129.)
            diamond(p,7.,10.,Color(c,.65*s))
            diamond(p,4.,7.,Color("263343",s))
            draw_line(p+Vector2(d*7.,0),p+Vector2(d*46.,0),Color(c,s*.42),.85,true)
            diamond(p+Vector2(d*46.,0),2.,2.,Color(c,.77*s))
    rule(55.,maxf(67.,ui.stage_label.get_theme_font("font").get_string_size(ui.stage_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5+16.),108.,c,gate)
    if won:
        var count=ui.star_labels.size()
        # AUTO has no star grade, including empty medal outlines.
        var slots := 0 if ui.assisted153 else 3
        for k in range(count,slots):
            var at=Vector2((k-1)*58.,235. if k==1 else 241.)
            var path=PackedVector2Array()
            for i in 10:path.append(at+Vector2.from_angle(-PI*.5+i*PI/5.)*(1. if k!=1 else 1.18)*(21. if i%2==0 else 10.8))
            var a=smoothstep(.55,.87,tm)
            draw_colored_polygon(path,Color("854722",.24*a))
            path.append(path[0])
            draw_polyline(path,Color("6f421c",.56*a),1.4,true)
        for j in count:
            var age=tm-ui.STAR_TIMES[j]
            if age<0.:continue
            var a=smoothstep(0.,.13,age)
            var k=1.+.38*(1.-a)-.078*exp(-pow((age-.14)/.046,2.))+.032*exp(-pow((age-.232)/.06,2.))
            var middle=j==1
            var at=Vector2((j-1)*58.,(235. if middle else 241.)-12.*(1.-a))
            var flash=exp(-pow((age-.14)/.12,2.))
            glow(at,39.,Color("ffa12c"),a*(.26+flash*.71))
            medal(at,(26. if middle else 21.)*k,a)
            if age<.72:
                for i in 7:
                    var q=clampf((age-.06-.014*i)/.55,0.,1.)
                    var pos=at+Vector2.from_angle(2.4*i+j*.67)*(19.+19.*q*(2.-q))+Vector2(0,6.*q*q)
                    var size=sin(q*PI)*(1.05+.74*float(i%3))
                    if size>.075:diamond(pos,.59*size,size,Color("fffcce",.94*sin(q*PI)))
            if age<.58:
                var f=1.-pow(1.-age/.58,3.)
                for n in 13:
                    var direction=Vector2.from_angle(n*TAU/13.+j+.139*sin(n*2.1+j))
                    var p=at+direction*(11.+(25.+8.*sin(n*7.9))*f)+Vector2(0.,9.*f*f)
                    draw_line(p,p+direction*(1.+6.*(1.-f)),Color("be7216",sin(PI*age/.58)*(.42+.28*cos(n*4.77+age*4.))),1.12,true)
            glint(at+Vector2(-5.,-14.),17.,cream,a*(flash+.47*exp(-pow((age-.83)/.12,2.))))
        if is_instance_valid(ui.coin_count):
            band(plate_y(),153.,smoothstep(2.15,2.36,tm))
            var sweep=clampf((tm-2.28)/.60,0.,1.)
            if sweep>0. and sweep<1.:
                glint(Vector2(185.*sweep-92.5,plate_y()-26.),13.,cream,.9*sin(PI*sweep))
            for d in [-1.,1.]:
                glint(Vector2(d*84.,plate_y()),15.,cream,.75*exp(-pow((tm-2.42)/.14,2.)))
    elif is_instance_valid(atlas):
        var a=smoothstep(2.27,2.62,tm)
        rule(254.,59.,96.,gold,a)
        for j in atlas.get_child_count():
            var at=atlas.position+atlas.get_child(j).position+Vector2(-168.,44.)
            draw_circle(at,42.,Color("0d1520",a),true,-1.,true)
            draw_arc(at,42.,0,TAU,84,Color(gold,a*.56),1.,true)
    for d in [-1.,1.]:
        var corner=Vector2(-cx+16. if d==1. else sz.x-cx-16.,sz.y-15.-cy)
        for i in 20:
            var fade=1.-i/20.
            draw_rect(Rect2(minf(corner.x+d*i*8.,corner.x+d*(i+1)*8.),corner.y,8.,1.),Color(gold if won else c,.85*fade))
        diamond(corner+Vector2(d*5.,0),4.,3.,Color(gold if won else c,.88))
func details():
    if is_instance_valid(atlas):
        for j in atlas.get_child_count():
            var b=atlas.get_child(j)
            var at=atlas.position+b.position+Vector2(-138.,71.)
            var alpha=atlas.modulate.a*b.modulate.a
            var wave=exp(-pow((tm-2.85-.145*j)/.176,2.)) if motion else 0.
            for i in 4:
                deco.draw_circle(at,13.+i*2.,Color("ffb72b",.084*wave*alpha),true,-1.,true)
            deco.draw_circle(at,11.6,Color("152e35",alpha),true,-1.,true)
            deco.draw_arc(at,11.1,0,TAU,44,Color("f6bd5b",alpha),1.55,true)
            deco.draw_arc(at,11.3,0,TAU,44,Color("fff4c4",wave*alpha),1.75,true)
            for dy in [-2.,2.]:
                var p=at+Vector2(0,dy)
                deco.draw_polyline(PackedVector2Array([p+Vector2(-4.,1.4),p-Vector2(0.,1.8),p+Vector2(4.,1.4)]),Color("ffdc88",alpha),1.9,true)
    if is_instance_valid(ui.map_link) and ui.map_link.visible:
        for d in [-1.,1.]:
            var at=Vector2(d*49.,498.)
            var c=Color("fff4d4",.87*ui.map_link.modulate.a)
            deco.draw_line(at,at+Vector2(23.*d,0),c,1.,true)
            diamond(at,2.8,2.8,c,deco)
    if won and ui.record_broken:
        for d in [-1.,1.]:
            var p=Vector2(d*160.,364.)
            var a=smoothstep(2.55,2.85,tm)
            diamond(p,3.5,5.,Color("9c5f20",a),deco)
            accent_flash(p,17.,cream,.92*exp(-pow((tm-2.91)/.19,2.)))
    if not ui.result_actions.visible:return
    for pair in controls:
        var btn=pair[0]
        if not btn.visible:continue
        if pair[1] and motion and tm<4.4:
            var u=clampf((tm-(3.49 if won else 3.03))/.54,0.,1.)
            var p=ui.result_actions.position-position+btn.position+Vector2(12.+u*148.,5.)
            accent_flash(p,10.,cream,.84*sin(u*PI))
        var alpha=ui.result_actions.modulate.a
        var at=ui.result_actions.position-position+btn.position+Vector2(86.,24.6)
        for d in [-1.,1.]:
            var pt=at+Vector2(70.*d*btn.scale.x,0.)
            diamond(pt,3.45,5.,Color("81400e" if pair[1] else "c8e1ef",.84*alpha),deco)
            diamond(pt,1.5,2.4,Color("ffca67" if pair[1] else "274150",alpha),deco)

var contact
func reflow():
    sz=ui.plate.size
    cx=roundf(sz.x*.695)
    cy=(sz.y-540.)*.5
    position=Vector2(cx,cy)
    deco.position=position
    bursts.scale_field=sz/Vector2(960.,540.)
    ui.grade_layer.material.set_shader_parameter("width",sz.x)
    ui.grade_layer.material.set_shader_parameter("height",sz.y)
    ui.grade_layer.material.set_shader_parameter("axis",cx/sz.x)
    ui.title_group.position=Vector2(cx-216.,cy)
    ui.result_actions.position.x=cx-(181. if controls[1][0].visible else 86.)
    if won:ui.reward_group.position.x=cx-104.
    if is_instance_valid(mist):
        mist.position=ui.smoke.position
        mist.size=ui.smoke.size
    contact.position=ui.actor_rect.position
    contact.size=ui.actor_rect.size
    queue_redraw()
    deco.queue_redraw()

func track_actor():
    var video=ui.result_video
    var frame=video.stream_position*24. if is_instance_valid(video) and video.visible else tm*24.
    contact.material.set_shader_parameter("frame",frame)
    if not is_instance_valid(video) or not video.visible:return
    var row=TRACKS[1 if won else 0]
    var k=floori(frame)
    var pair=row[k] if k>=0 and k<row.size() else [OFF,OFF]
    video.material.set_shader_parameter("frame",frame)
    video.material.set_shader_parameter("gem",pair[0])
    video.material.set_shader_parameter("facet",pair[1])

const OFF=Vector2(-1000,-1000)
const TRACKS=[
    [
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [Vector2(433,222),Vector2(426,337)],
        [Vector2(392,225),Vector2(443,320)],
        [Vector2(382,216),Vector2(437,312)],
        [Vector2(373,210),Vector2(434,308)],
        [Vector2(369,203),Vector2(429,299)],
        [Vector2(361,195),Vector2(424,292)],
        [Vector2(361,197),Vector2(424,292)],
        [Vector2(363,198),Vector2(423,291)],
        [Vector2(375,209),Vector2(432,301)],
        [Vector2(372,225),Vector2(424,325)],
        [Vector2(373,249),Vector2(422,351)],
        [Vector2(366,276),Vector2(424,372)],
        [Vector2(337,337),Vector2(-1000,-1000)],
        [Vector2(360,431),Vector2(424,339)],
        [OFF,Vector2(396,320)],
        [Vector2(429,415),Vector2(364,325)],
        [OFF,Vector2(341,351)],
        [OFF,Vector2(360,386)],
        [Vector2(431,337),Vector2(357,420)],
        [OFF,Vector2(340,416)],
        [OFF,Vector2(337,389)],
        [OFF,Vector2(341,399)],
        [OFF,Vector2(340,422)],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
        [OFF,OFF],
    ],
    [
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(418,307),OFF],
        [Vector2(415,308),OFF],
        [Vector2(408,311),Vector2(431,200)],
        [Vector2(396,311),Vector2(450,211)],
        [Vector2(381,305),Vector2(-1000,-1000)],
        [Vector2(371,285),Vector2(456,303)],
        [Vector2(370,271),Vector2(431,323)],
        [Vector2(372,263),Vector2(420,331)],
        [Vector2(374,258),Vector2(406,334)],
        [Vector2(376,255),Vector2(406,334)],
        [Vector2(378,254),Vector2(405,334)],
        [Vector2(378,253),Vector2(403,334)],
        [Vector2(378,253),Vector2(402,334)],
        [Vector2(378,253),Vector2(402,334)],
        [Vector2(376,256),Vector2(405,334)],
        [Vector2(374,266),Vector2(410,334)],
        [Vector2(378,286),Vector2(424,333)],
        [Vector2(407,288),Vector2(455,313)],
        [Vector2(416,213),Vector2(-1000,-1000)],
        [Vector2(406,177),Vector2(467,117)],
        [Vector2(395,168),Vector2(441,88)],
        [Vector2(396,173),Vector2(424,92)],
        [Vector2(401,177),Vector2(413,105)],
        [Vector2(405,181),Vector2(411,116)],
        [Vector2(409,184),Vector2(408,122)],
        [Vector2(409,188),Vector2(406,125)],
        [Vector2(409,192),Vector2(400,130)],
        [Vector2(406,196),Vector2(392,139)],
        [Vector2(403,196),Vector2(385,152)],
        [Vector2(402,191),Vector2(-1000,-1000)],
        [Vector2(405,174),Vector2(-1000,-1000)],
        [Vector2(405,162),Vector2(-1000,-1000)],
        [Vector2(404,151),Vector2(372,230)],
        [Vector2(397,151),Vector2(377,241)],
        [Vector2(391,155),Vector2(386,247)],
        [Vector2(388,159),Vector2(394,247)],
        [Vector2(387,169),Vector2(394,252)],
        [Vector2(386,190),Vector2(389,259)],
        [Vector2(382,220),Vector2(389,280)],
        [Vector2(379,246),Vector2(392,306)],
        [Vector2(376,262),Vector2(402,328)],
        [Vector2(375,272),Vector2(413,345)],
        [Vector2(375,278),Vector2(419,344)],
        [Vector2(375,281),Vector2(420,344)],
        [Vector2(376,282),Vector2(420,345)],
        [Vector2(376,282),Vector2(420,344)],
        [Vector2(376,283),Vector2(420,344)],
        [Vector2(376,286),Vector2(424,344)],
        [Vector2(377,292),Vector2(435,341)],
        [Vector2(381,299),Vector2(450,330)],
        [Vector2(407,286),OFF],
        [Vector2(382,194),OFF],
        [Vector2(370,167),OFF],
        [Vector2(369,167),OFF],
        [Vector2(369,170),OFF],
        [Vector2(368,172),OFF],
        [Vector2(367,173),OFF],
        [Vector2(367,174),OFF],
        [Vector2(367,174),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,174),OFF],
        [Vector2(367,174),OFF],
        [Vector2(368,173),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,172),OFF],
        [Vector2(368,173),OFF],
        [Vector2(367,173),OFF],
        [Vector2(368,174),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
        [Vector2(367,175),OFF],
    ],
]

func accent_flash(p:Vector2,r:float,c:Color,a:float):
    if a<.01:return
    for i in range(4,0,-1):deco.draw_circle(p,i*2.,Color(c,a*.1))
    diamond(p,r,1.,Color(c,a),deco)
    diamond(p,1.,r*.8,Color(c,a),deco)
