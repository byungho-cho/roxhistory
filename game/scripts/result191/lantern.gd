extends Node2D
var t=0.
var win=false
var scale_field=Vector2.ONE
func set_time(s):
    t=s
    queue_redraw()
func _draw():
    if not win:return
    for j in 5:
        var age=t-[.855,1.036,1.77,3.57,3.865][j]
        if age<0. or age>=1.25:continue
        var at=[Vector2(139,172),Vector2(422,97),Vector2(103,281),Vector2(174,93),Vector2(421,179)][j]*scale_field
        var c=[Color("ffdc84"),Color("fff6c4"),Color("b7ecff"),Color("ffefa5"),Color("ffc487")][j]
        var u=age/1.25
        var r=[80.,66.,41.,51.,40.][j]*minf(1.17,scale_field.y)
        for n in 37:
            var a=n*2.3999+j
            var v=Vector2.from_angle(a)
            var k=fposmod(n*.618,1.)
            var s=clampf(u*(1.04+.43*k),0.,1.)
            var fall=Vector2(0.,s*s*r*.33)
            var offset=v*(.6+.4*sin(n*12.4)*sin(n*12.4))*r
            var p=at+offset*(1.-pow(1.-s,3.))+fall
            var trail=at+offset*(1.-pow(1.-s*.85,3.))+fall*.76
            var o=(1.-smoothstep(.13,.96,s))*(.49+.46*cos(n+age*3.))*.92
            draw_line(trail,p,Color(c,o*.26),1.3,true)
            draw_line(p.lerp(trail,.52),p,Color(c,o*.54),.83,true)
            dot_at(p,1.03,Color(c,o))
            if n%4==1:dot_at(p,2.9,Color(c,o*.17))
        for n in 7:
            dot_at(at,1.+n*2.75,Color(c,.088*(1.-smoothstep(.0,.18,age))))

static var disc:GradientTexture2D
func dot_at(at,radius,tint):
    if tint.a<.001:return
    if disc==null:
        disc=GradientTexture2D.new()
        disc.width=32
        disc.height=32
        disc.fill=GradientTexture2D.FILL_RADIAL
        disc.fill_from=Vector2(.5,.5)
        disc.fill_to=Vector2(1.,.5)
        var edge=Gradient.new()
        edge.set_color(0,Color.WHITE)
        edge.add_point(.84,Color.WHITE)
        edge.set_color(1,Color(1,1,1,0))
        disc.gradient=edge
    draw_texture_rect(disc,Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)
