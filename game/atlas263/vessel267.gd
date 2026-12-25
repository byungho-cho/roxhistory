extends Node2D
# Surface decoration only. Local waterline, trim and draft differ for each hull.
const SHEET=preload("res://atlas263/seasons267.png")
const BOXES=[
 Rect2(41,93,336,275), Rect2(429,28,382,348), Rect2(862,4,388,376),
 Rect2(21,415,384,388), Rect2(420,415,394,385), Rect2(830,447,420,347),
 Rect2(21,870,388,364)]
const WIDTHS=[84.,99.,115.,112.,119.,128.,130.]
const DRAFT=[.65,.73,.77,.81,.83,.70,.78]
const ANGLE=[-.68,-.35,-.48,-.32,-.33,-.35,-.45]
const LAND=preload("res://atlas263/land268.png")
# Land emblems share the same geographic projection as the pins. Coasts use local, stable berths.
const MONUMENT={1:Rect2(15,116,579,428),3:Rect2(619,88,630,468),4:Rect2(73,616,476,614),6:Rect2(696,603,473,629)}
const LAND_SCALE=2.0/3.0
const HEIGHT={1:64.,3:79.,4:100.,6:110.}
const SITE={1:Vector2(1049,482),3:Vector2(1168,594),4:Vector2(1078,486),6:Vector2(1082,498)}
const BERTH={
 0:[Vector2(780,614),Vector2(787,582),Vector2(831,595),Vector2(801,631)],
 2:[Vector2(1282,473),Vector2(1313,469),Vector2(1389,470),Vector2(1348,472)],
 5:[Vector2(1273,708),Vector2(1281,721),Vector2(1289,692),Vector2(1302,702)]}
var slots={}
var dim=Vector2.ZERO
var watercraft=false
var atlas
var seconds=0.
var strength=0.
var current=-1
var water:GradientTexture2D
var wake_tint=Color("89eee9")
var diameter=0.
var projected=Vector2.ZERO
var opacity=0.

func _ready():
 atlas=get_parent()
 var local_rng=RandomNumberGenerator.new()
 local_rng.randomize()
 for key in BERTH:slots[key]=local_rng.randi_range(0,BERTH[key].size()-1)
 show_behind_parent=true
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var stops=Gradient.new()
 stops.offsets=PackedFloat32Array([0.,.41,.77,1.])
 stops.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.71),Color(1,1,1,.20),Color(1,1,1,0)])
 water=GradientTexture2D.new()
 water.gradient=stops
 water.fill=GradientTexture2D.FILL_RADIAL
 water.fill_from=Vector2(.5,.5)
 water.fill_to=Vector2(1,.5)
 water.width=96
 water.height=64
 set_process(false)

func location(idx):
 if SITE.has(idx):return SITE[idx]
 return BERTH[idx][slots[idx]]

func sync():
 var pct=atlas.fade
 var idx=atlas.previous if pct<.5 else atlas.shown_era
 strength=(1.-smoothstep(0.,.46,pct)) if pct<.5 else smoothstep(.5,.94,pct)
 if atlas.previous==atlas.shown_era:strength=1.
 current=idx
 watercraft=BERTH.has(current)
 var station=location(current)
 projected=atlas.point(station.x,station.y)
 var k=clampf(pow(atlas.camera.z/1.14,.20),.92,1.09)
 if watercraft:
  diameter=WIDTHS[current]*(2./3.)*k
  dim=BOXES[current].size*diameter/BOXES[current].size.x
 else:
  dim=MONUMENT[current].size*HEIGHT[current]*LAND_SCALE*k/MONUMENT[current].size.y
 if current in [4,6]:
  var site=atlas.INFO.sites[current][0]
  projected=atlas.point(site[2],site[3])+Vector2(dim.x*.5+15.,3.)
 position=projected+atlas.pad
 var bound=Rect2(projected-Vector2(dim.x*.5,dim.y*(DRAFT[current] if watercraft else .93)),dim)
 var visible_area=Rect2(87,86,1127,510)
 var edge=minf(minf(bound.position.x-visible_area.position.x,bound.position.y-visible_area.position.y),minf(visible_area.end.x-bound.end.x,visible_area.end.y-bound.end.y))
 opacity=smoothstep(-15.,7.,edge)
 if atlas.selected>=0 and bound.intersects(Rect2(897,100,383,495)):
  opacity*=1.-smoothstep(0.,.72,atlas.opening)
 for box in atlas.cards.values():
  if bound.grow(6.).intersects(box):opacity=0.
 visible=opacity>.002
 modulate.a=opacity*strength
 set_process(visible and watercraft and not atlas.reduced_motion)
 if visible:queue_redraw()

func _process(dt):
 if not is_visible_in_tree():return
 if atlas.blocked.is_valid() and atlas.blocked.call():return
 seconds+=minf(dt,.08)
 queue_redraw()

func pool(center:Vector2,r:Vector2,color:Color):
 draw_texture_rect(water,Rect2(center-r,2.*r),false,color)

func _draw():
 if current<0:return
 if not watercraft:
  var base=Vector2(dim.x*.6,dim.x*.136)
  pool(Vector2(0,-2),base*1.1,Color("392716c7"))
  pool(Vector2(0,-2),base*.74,Color("241c16d0"))
  draw_texture_rect_region(LAND,Rect2(-dim*Vector2(.5,.93),dim),MONUMENT[current])
  return
 var src=BOXES[current]
 var draft=Vector2(-dim.x*.5,-dim.y*DRAFT[current])
 var k=diameter*.01
 var bob=0. if atlas.reduced_motion else sin(seconds*1.86)*1.32+sin(seconds*3.12)*.28
 var tilt=0. if atlas.reduced_motion else sin(seconds*1.86-.8)*.013
 var angle=ANGLE[current]
 draw_set_transform(Vector2(1.,3.)*k,angle,Vector2.ONE*k)
 pool(Vector2.ZERO,Vector2(62,19),Color("0a2342b0"))
 pool(Vector2(18,2),Vector2(64,17),Color("21ded669"))
 # Short rings, no forward wake while moored.
 draw_set_transform(Vector2(0,4)*k,-.11,Vector2(1,.29)*k)
 for i in 3:
  var f=fposmod(seconds*.26+float(i)/3.,1.)
  var c=Color(wake_tint,.64*sin(f*PI))
  for side in [0.,PI]:
   draw_arc(Vector2.ZERO,34.+26.*f,side+.34+f*.32,side+2.5-f*.36,26,c,2.8,true)
 draw_set_transform(Vector2(0,bob)*k,tilt)
 draw_texture_rect_region(SHEET,Rect2(draft,dim),src)
 draw_set_transform(Vector2(0,bob*.52)*k,angle,Vector2.ONE*k)
 # A broken band of foam meets the bow, avoiding an outline around the icon.
 for i in 26:
  var f=fposmod(seconds*.61+i*.38197,1.)
  var p=Vector2(-47.+f*80.,sin(PI*f)*7.+sin(i*5.7+seconds*1.4)*2.6+4.)
  var light=sin(f*PI)*(.59+.30*sin(seconds*2.1+i))
  pool(p,Vector2(2.7+.85*sin(i),1.65),Color(.86,1.,1.,light))
 for i in 6:
  var phase=fposmod(seconds*.42+.278*i,1.)
  var p=Vector2(-27+13*i,17+sin(i*2.7)*8)
  var brightness=pow(sin(PI*phase),10.)
  pool(p,Vector2(5.,1.35),Color(1.,.99,.88,brightness))
  pool(p,Vector2(1.,3.),Color(.95,1.,1.,brightness*.76))
 draw_set_transform(Vector2.ZERO)
