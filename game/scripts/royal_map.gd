extends Control
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const TYPE=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const GOLD=Color("ffda87")
const PALE=Color("fff6d8")
# Draw at 70% around the original ground point. Keep input rectangles in PLACES units.
const PALACE_SCALE := 0.70
const PLACES={
 1:[["고조선","아사달",5,"",549,308,146]],
 2:[["고구려","졸본",7,"goguryeo",591,248,130],["백제","위례성",7,"baekje",623,448,118],["신라","서라벌",7,"silla",780,523,118]],
 3:[["발해","",9,"balhae",726,201,119],["신라","",9,"unified_silla",685,476,126]],
 4:[["고려","",10,"",630,427,148]],5:[["조선","",12,"",626,381,148]]}
var active=-1
var now=0.
var pins=[]
var era=0
var low=false
var live=false
var bloom
static func blank(b):
 for state in ["normal","hover","focus","hover_pressed","pressed","disabled"]:
  b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 return b
static func back(a,p):
 var b=FigmaArt.button(p,"back",Rect2(33,26,78,78),"",a.back,a.app)
 b.name="Return"
 b.accessibility_name="돌아가기"
 b.enable_art_feedback()
 return b
static func put(a,p,number,id=-1,interactive=false):
 var m=load("res://scripts/royal_map.gd").new()
 m.mouse_filter=Control.MOUSE_FILTER_IGNORE
 m.size=a.page.size
 p.add_child(m)
 m.setup(a,number,id,interactive)
 return m
func setup(a,number,id,interactive):
 live=interactive
 era=number
 active=id
 low=a.app.reduced_ui_motion()
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.37,.74,1.])
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.75),Color(1,1,1,.21),Color.TRANSPARENT])
 bloom=GradientTexture2D.new()
 bloom.gradient=grad
 bloom.width=192
 bloom.height=128
 bloom.fill=GradientTexture2D.FILL_RADIAL
 bloom.fill_from=Vector2(.5,.5)
 bloom.fill_to=Vector2(1.,.5)
 for row in PLACES.get(era,[]):
  var k=pins.size()
  var b=null
  var p=Vector2(row[4],row[5])
  if live:
   var h=row[6]
   var area=Rect2(p-Vector2(73,h+4),Vector2(146,h+78))
   b=blank(a.button(self,"CountryPin" if era==1 else "Select"+str(k),"",area,a.pick162.bind(0 if era==1 else k+1)))
   b.accessibility_name=row[0]+" "+row[1]
   b.focus_mode=Control.FOCUS_ALL
   for sig in [b.button_up,b.button_down,b.focus_entered,b.focus_exited,b.mouse_entered,b.mouse_exited]:sig.connect(queue_redraw)
  pins.append([row,p,BuildingVisuals.texture("chief",row[2],false,row[3]),b])
  var building=TextureRect.new()
  building.texture=pins[-1][2]
  building.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  building.stretch_mode=TextureRect.STRETCH_SCALE
  building.mouse_filter=Control.MOUSE_FILTER_IGNORE
  building.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  building.material=standard(k+1 if era==2 else 0,false,!low and live)
  add_child(building)
  pins[-1].append(building)
 if live and active>=0 and not low:
  var base=a.page.get_node("AtlasBase")
  outline=base.material
  outline.set_shader_parameter("chosen",active+1 if era==2 else 0)
  outline.set_shader_parameter("sweep",0.)
 set_process(live and not low)
var outline
var tick=0.
var depart=0.
static func standard(id,flag,motion):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://scripts/standard165.gdshader")
 mat.set_shader_parameter("nation",id)
 mat.set_shader_parameter("banner",flag)
 mat.set_shader_parameter("flutter",1. if motion else 0.)
 return mat
func _process(dt):
 if not is_visible_in_tree():return
 tick+=dt
 if tick<.032:return
 now+=tick
 tick=0.
 if outline:
  outline.set_shader_parameter("sweep",now/1.25)
  if now>1.25:outline=null
 if era==2:
  for pin in pins:pin[4].material.set_shader_parameter("phase",now)
 queue_redraw()


func glow(p,s,c):
 draw_texture_rect(bloom,Rect2(p-s,2.*s),false,c)
func title(s,p,font,px,tint):
 var u=p-Vector2(font.get_string_size(s,0,-1,px).x*.5,0)
 draw_string_outline(font,u+Vector2(0,2),s,0,-1,px,7,Color(.04,.06,.08,.72*tint.a))
 draw_string_outline(font,u,s,0,-1,px,3,Color(.16,.14,.1,tint.a))
 draw_string(font,u,s,0,-1,px,tint)
func ellipse(p,r,col,w):
 draw_set_transform(p,0.,Vector2(1.,.36))
 draw_arc(Vector2.ZERO,r,0.,TAU,96,col,w,true)
 draw_set_transform(Vector2.ZERO)
func _draw():
 if era==2 and depart<1.:
  var q=Vector2(702,605)
  glow(q,Vector2(62,30),Color("060f1faa"))
  title("가야",q+Vector2(0,8),TYPE,22,Color("ffeecd"))
 if era==6:title("근현대",Vector2(645,475),BRUSH,61,PALE)
 for k in pins.size():
  var row=pins[k][0]
  var p=pins[k][1]
  var pic=pins[k][2]
  var b=pins[k][3]
  var building=pins[k][4]
  building.visible=depart<1. or k==active
  if not building.visible:continue
  var opacity=1.-depart if k!=active else 1.
  var on=live and (k==active or (b!=null and b.has_focus()))
  var down=live and (b.is_pressed() or b.finger>=0)
  var pulse=sin(now*3.3)
  var h=row[6]*PALACE_SCALE*(.95 if down else (1.08 if on else 1.))
  var fit=pic.get_size()*h/pic.get_height()
  var r=Rect2(p-Vector2(fit.x*.5,h),fit)
  var center=p-Vector2(0,12)*PALACE_SCALE
  glow(center,Vector2(h*.75,h*.26),Color(.08,.04,.02,.6*opacity))
  if live:
   var radius=fit.x*.61
   if on:
    glow(center,Vector2(h*.75,h*.42),Color(1.,.69,.16,.69+.12*pulse))
    ellipse(center,radius+(7.+1.7*pulse)*PALACE_SCALE,Color("ffe582cc"),2.1)
    if not low and now<.7:ellipse(center,radius+33.*now*PALACE_SCALE,Color(1.,.86,.51,1.-now/.7),2.5)
    for i in (0 if low else 10):
     var a=fposmod(now*.68+i*.382,1.)
     var pt=center+Vector2(cos(i*2.4)*radius,(8.-a*92.)*PALACE_SCALE)
     glow(pt,Vector2(3,7),Color(1.,.95,.5,sin(PI*a)))
   ellipse(center,radius,Color("ffec93") if on else Color(1.,.88,.57,.8*opacity),3.4 if on else 1.8)
  draw_texture_rect(pic,Rect2(r.position+Vector2(3,5)*PALACE_SCALE,fit),false,Color(.12,.06,.035,.33*opacity))
  building.position=r.position
  building.size=r.size
  building.modulate=Color.WHITE if not live or active==-1 or on else Color("e5dfd3")
  building.modulate.a=opacity
  if live and not low and depart==0.:
   var sparkle=pow(maxf(0.,cos(now*1.76-1.1-k*2.1)),38.)
   if sparkle>.025:
    var spot=p+Vector2(-fit.x*.12,-fit.y*.867)
    glow(spot,Vector2(19,19),Color(1.,.8,.3,sparkle))
    glow(spot,Vector2(4,19),Color(1.,1.,.73,sparkle))
    glow(spot,Vector2(14,4),Color(1.,1.,.73,sparkle))
  if depart>=1.:continue
  glow(p+Vector2(0,22),Vector2(99,34 if not live else 47),Color(.01,.04,.08,.5*(1.-depart)))
  title(row[0],p+Vector2(0,32),BRUSH,48 if on else 44,Color(GOLD if on else PALE,1.-depart))
  if live:title(row[1],p+Vector2(0,61),TYPE,20,Color(GOLD if on else PALE,1.-depart))
 if live and active<0:
  glow(Vector2(640,670),Vector2(324,47),Color("08111ebd"))
  title("함께할 나라의 궁을 누르세요" if era==2 else "아사달에 첫 터를 잡으세요",Vector2(640,680),TYPE,25,PALE)
