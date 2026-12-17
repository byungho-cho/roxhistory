extends Node2D
var sec=-5.
var origin:Vector2
var unit:float=1.
var motes=[]
func _ready():
    var rand=RandomNumberGenerator.new()
    rand.seed=31711
    for i in 3:
        var side=-1. if i==1 else 1.
        for k in [9,24,29][i]:
            var u=rand.randf_range(.15,.99)
            var arc=sin(PI*u)
            var x=lerpf([320,677,224][i],[757,181,773][i],u)
            var y=[396.+64.*u+46.*arc,414.+56.*u+62.*arc,458.+u+46.*arc][i]
            var speed=Vector2(side*rand.randf_range(13.,103.),rand.randf_range(-143.,91.))
            var start=[.038,.659,1.207][i]+.12*u+rand.randf_range(.01,.1)
            var rad=rand.randf_range(1.6,5.3) if k%4!=0 else rand.randf_range(5.,10.)
            motes.append([start,Vector2(x,y),speed,rand.randf_range(.18,.51),rad,rand.randf_range(-1.,1.),k%6==1])
func _draw():
    if sec<0. or sec>2.:return
    for s in motes:
        var t=sec-s[0]
        var v=t/s[3]
        if v<=0. or v>=1.:continue
        var p=s[1]+s[2]*t*(1.68-v*.73)+Vector2(0,132*t*t)
        if p.y<384 or (p.x>348 and p.x<610 and p.y<518) or (p.y<495 and (absf(p.x-322.)<32. or absf(p.x-627.)<32.)):continue
        var alpha=sin(PI*pow(v,.73))*(.97 if abs(p.x-480)>132 else .38)
        var r=s[4]*unit*(1.-.52*v)
        if r<.4:continue
        var center=origin+p*unit
        var h=Vector2.from_angle(s[5]+v*1.7)*r
        var w=Vector2(-h.y,h.x)*.38
        var pale=Color(.78,.98,1.,alpha)
        var blue=Color(.18,.71,1.,alpha*.89)
        draw_circle(center,r*1.34,Color(.1,.56,1.,.068*alpha))
        draw_colored_polygon(PackedVector2Array([center-h,center+w,center+h]),pale)
        draw_colored_polygon(PackedVector2Array([center-h,center-w,center+h]),blue)
        if s[6]:
            draw_line(center-w*2.8,center+w*2.8,pale,1.1,true)