extends Node2D
# Optional overlay. Parent is the 960-square packed-alpha VideoStreamPlayer.
# Bind only to the action player. No wall clock, timers or extra audio.
var bloom: GradientTexture2D
var t := 0.0
const STAFF = Vector2(410,77)
const HAND = Vector2(231,242)
const GOLD = Color("ffb239")
const SUN = Color("fff2a2")
func _ready():
 var mat=CanvasItemMaterial.new()
 mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 material=mat
 bloom=GradientTexture2D.new()
 bloom.width=128
 bloom.height=128
 bloom.fill=GradientTexture2D.FILL_RADIAL
 bloom.fill_from=Vector2(.5,.5)
 bloom.fill_to=Vector2(1.,.5)
 var gr=Gradient.new()
 gr.offsets=PackedFloat32Array([0.,.12,.32,.6,1.])
 gr.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.84),Color(1,1,1,.48),Color(1,1,1,.14),Color(1,1,1,0)])
 bloom.gradient=gr

func _process(_delta):
 var v=get_parent() as VideoStreamPlayer
 var s=v.size/Vector2(960,960)
 position=Vector2(275,274)*s
 scale=Vector2(410.0/512.0,614.0/768.0)*s
 visible=not v.loop and v.is_playing() and v.stream_position>.08 and v.stream_position<4.35
 if not visible:return
 if not is_equal_approx(t,v.stream_position):
  t=v.stream_position
  queue_redraw()
func pulse(a,b,c,d):
 return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))
func fog(p,r,col,a):
 if a>.001:draw_texture_rect(bloom,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(col,a))
func star(p,r,a):
 if a<.015:return
 fog(p,r*2.5,GOLD,.56*a)
 var pts=PackedVector2Array()
 for i in 8:
  pts.append(p+Vector2.from_angle(i*PI/4.)*r*([.76,.17,1.,.17][i%4]))
 draw_colored_polygon(pts,Color(SUN,a))
func _draw():
 ground_light()
 var staff=pulse(.13,1.72,2.5,3.66)
 var hand=pulse(1.85,2.29,2.72,3.34)
 var flash=pulse(2.12,2.3,2.32,2.74)
 var ring=pulse(.96,1.8,2.51,3.39)
 fog(STAFF,127,GOLD,staff*.49)
 fog(STAFF,54,SUN,staff*.76)
 var r=56.+smoothstep(.96,2.,t)*19.+smoothstep(2.4,3.4,t)*20.
 for j in 2:
  var radius=r+j*6
  draw_arc(STAFF,radius,0.,TAU,96,Color(GOLD,ring*(.83-j*.38)),1.65-j*.6,true)
 for j in 24:
  var a=j*TAU/24.+t*.31
  var dir=Vector2.from_angle(a)
  var p=STAFF+dir*(r+3.)
  if j%3==0:
   star(p,6.,ring*.82)
  else:
   draw_line(p-dir*1.75,p+dir*1.75,Color(SUN,ring*.78),1.35,true)
 var beam=pulse(1.42,1.89,2.48,3.02)
 if beam>.001:
  var d=(HAND-STAFF).normalized().orthogonal()
  var head=smoothstep(1.49,2.11,t)
  for j in [-1,0,1]:
   var pts=PackedVector2Array()
   for i in 32:
    var f=float(i)/31.*head
    pts.append(STAFF.lerp(HAND,f)+d*sin(PI*f)*(j*12.+sin(f*7.-t*5.)*3.))
   if j==0:
    draw_polyline(pts,Color(GOLD,beam*.14),17.,true)
    draw_polyline(pts,Color(GOLD,beam*.47),6.,true)
   draw_polyline(pts,Color(SUN,beam*(.93 if j==0 else .52)),2.4 if j==0 else 1.15,true)
  star(STAFF.lerp(HAND,head),14.+flash*10.,beam)
 fog(HAND,118.,GOLD,hand*.52)
 fog(HAND,48.,SUN,hand*.85)
 star(STAFF,19.+4.*sin(t*7.),staff)
 star(HAND,17.+flash*17.,hand)
 var f=smoothstep(2.23,3.27,t)
 if f>0 and f<1:draw_arc(HAND,24.+110.*f,0.,TAU,96,Color(GOLD,sin(f*PI)*(1.-f)*.83),2.3,true)
 for j in 39:
  var k=fmod(float(j)*.61803399,1.)
  var life=(t-(1.08 if j<17 else 2.18)-k*.57)/(1.07+.6*k)
  if life<=0. or life>=1.:continue
  var src=STAFF if j<17 else HAND
  var p=src+Vector2.from_angle(j*2.395+life*.21)*(38.+life*(52.+k*76.))-Vector2(0,life*48.)
  star(p,2.3+k*5.6,sin(life*PI)*.94)


func ground_light():
 var intensity=pulse(.09,.75,2.48,3.85)
 if intensity<.001:return
 var rise=smoothstep(.10,1.5,t)
 var burst=smoothstep(2.20,3.72,t)
 var radius=144.+rise*29.+burst*58.
 draw_set_transform(Vector2(256,750),0.,Vector2(1.,.175))
 fog(Vector2.ZERO,radius+123.,GOLD,intensity*.29)
 for j in 2:
  var rr=radius+9.*j
  draw_arc(Vector2.ZERO,rr,0.,TAU,100,Color(GOLD,intensity*(.64-.31*j)),3.,true)
  for q in 3:
   var a=q*TAU/3.+t*(1.5-j*2.5)
   draw_arc(Vector2.ZERO,rr,a,a+.54,21,Color(SUN,intensity*.63),5.,true)
 draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
 for j in 24:
  var k=fmod(.61803399*j,1.)
  var age=fmod(t*.62+k,1.)
  var phase=j*2.4+.26*age
  var p=Vector2(256.+.97*radius*cos(phase),750.+sin(phase)*26.-age*(100.+k*146.))
  star(p,2.8+2.*k,intensity*sin(PI*age)*.78)
