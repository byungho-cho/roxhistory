extends Control
const BG=preload("res://folio272/scene0.res")
const Actor=preload("res://rare289/actor.gd")
const Brush=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const Serif=preload("res://assets/fonts/NotoSerifKR-Result-Bold.ttf")
var hero
var age=0.
var app
var reduced=false
var sfx
var started=false
var dismissed=false
func _ready():
 name="FounderAward183"
 mouse_filter=Control.MOUSE_FILTER_STOP
 z_index=105
 hero=Actor.new()
 add_child(hero)
 hero.configure("Dangun")
 hero.position=Vector2(282,499)
 hero.scale=Vector2.ONE*.607
 sfx=AudioStreamPlayer.new()
 sfx.bus=&"SFX"
 sfx.stream=preload("res://assets/audio/touch326/Dangun.ogg")
 sfx.volume_db=-11.9
 add_child(sfx)
 if reduced:hero.pause_playback(true)
func _process(dt):
 if not is_visible_in_tree():return
 var pause=app!=null and not app.application_active
 sfx.stream_paused=pause
 hero.pause_playback(pause or reduced)
 if pause:return
 age+=dt
 modulate.a=1. if reduced else smoothstep(0.,.38,age)
 if not started and age>.46:
  started=true
  if not reduced:hero.act()
  sfx.play()
 if not reduced:hero.position.y=499.+17.*(1.-smoothstep(0.,.64,age))
 queue_redraw()
func _gui_input(e):
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  accept_event()
  if age>.7 and not e.is_pressed() and not dismissed:
   dismissed=true
   queue_free()
func words(value,y,sz,font,color,alpha=1.):
 var loc=Vector2(447,y)
 draw_string_outline(font,loc,value,HORIZONTAL_ALIGNMENT_CENTER,464,sz,4,Color("071319",alpha*.8))
 draw_string(font,loc,value,HORIZONTAL_ALIGNMENT_CENTER,464,sz,Color(color,alpha))
func diamond(pt,r,c):
 draw_colored_polygon(PackedVector2Array([pt+Vector2.UP*r,pt+Vector2.RIGHT*r,pt+Vector2.DOWN*r,pt+Vector2.LEFT*r]),c)
func _draw():
 var t=6. if reduced else age
 var gold=Color("ffda86")
 var paper=Color("fff1cc")
 draw_rect(Rect2(-240,-180,1440,900),Color("081721"))
 draw_texture_rect(BG,Rect2(0,0,960,540),false,Color(.69,.69,.69))
 for r in [[0,162,.20,.20],[162,565,.20,.91],[565,960,.91,.94]]:
  var l=Color("031522",r[2])
  var h=Color("031522",r[3])
  draw_polygon(PackedVector2Array([Vector2(r[0],0),Vector2(r[1],0),Vector2(r[1],540),Vector2(r[0],540)]),PackedColorArray([l,h,h,l]))
 for side in [0,1]:
  for i in 38:draw_rect(Rect2(0,i*3 if side==0 else 537-i*3,960,3),Color("021522",.7*(1.-i/38.)))
 var center=Vector2(282,263)
 for j in range(28,0,-1):draw_circle(center,8.*j,Color("ffbd48",.023))
 for radius in [167,172,189]:
  draw_arc(center,radius,0.,TAU,126,Color(gold,.46 if radius==172 else .26),1.5,true)
 for j in 36:
  var a=j*TAU/36.+t*.042
  var dir=Vector2.from_angle(a)
  draw_arc(center,180.,a-.059,a+.059,8,Color(gold,.62),2.,true)
  draw_line(center+dir*191.,center+dir*(212. if j%3==0 else 198.),Color(gold,.6),1.4,true)
 for j in 68:
  var f=fposmod(t*.16+j*.317,1.)
  var c=Vector2(282+sin(j*72.+f*.8)*(125+j%95),517.-f*492.)
  diamond(c,1.1+j%3,Color(gold,.76*sin(PI*f)))
 var a=smoothstep(.18,.57,t)
 var lift=22.*(1.-smoothstep(.36,.75,t))
 for side in [-1,1]:
  var x=679+side*112
  draw_line(Vector2(x,127),Vector2(x+side*67,127),Color(gold,.66*a),1.4)
  diamond(Vector2(x,127),4.,Color(gold,a))
 words("시험 통과",135,23,FigmaArt.BODY,gold,a)
 words("단군왕검",251+lift,102,Brush,paper,smoothstep(.34,.78,t))
 var k=smoothstep(.66,1.02,t)
 words("고조선    ·    레어    ·    주술형",301,22,FigmaArt.BODY,gold,k)
 draw_line(Vector2(679-168*k,330),Vector2(679+168*k,330),Color(gold,.56*k),1.)
 diamond(Vector2(679,330),5.,Color(gold,k))
 words("새 영웅을 획득했습니다",384,25,FigmaArt.BODY,paper,smoothstep(.93,1.3,t))
 words("화면을 눌러 계속",476,17,FigmaArt.BODY,paper,smoothstep(1.7,2.2,t)*(.8+.14*sin(t*3.)))
