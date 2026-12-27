extends Node2D
const PROFILES={
"H001":[27,"blade",59,139,31,265,"ffc35a"],
"H107":[28,"banner",103,78,145,49,"ff9164"],
"H110":[29,"seed",44,94,126,67,"ffcc55"],
"H114":[30,"guard",126,98,143,182,"61eade"],
"H121":[31,"bow",109,104,153,34,"49dfec"],
"H126":[32,"guard",117,137,145,131,"62ecc7"],
"H202":[33,"dharma",79,85,138,106,"ffb854"],
"H203":[34,"blade",64,121,128,69,"74bdff"],
"H207":[35,"banner",-6,85,18,45,"8fd9ff"],
"H209":[36,"bow",142,142,151,98,"70eab6"],
"H210":[37,"edict",90,96,115,58,"ffb56b"],
"H212":[38,"blade",54,150,85,243,"ff7445"],
"H213":[39,"staff",42,94,42,42,"ca92ff"],
"H302":[40,"scroll",103,100,123,56,"61edd9"],
"H303":[41,"guard",139,102,154,164,"ffd276"],
"H305":[42,"blade",65,149,113,256,"62cbff"],
"H306":[43,"spear",148,104,148,4,"ff9062"],
"H310":[44,"guard",151,106,150,173,"ffa25e"],
"H315":[46,"guard",142,108,153,169,"6ef9ce"],
"H321":[47,"cannon",73,108,155,151,"ff9745"],
"H403":[48,"blade",54,153,54,268,"ffcf61"],
"H404":[49,"guard",130,112,147,119,"73bcff"],
"H405":[50,"bow",156,119,138,24,"fa98ff"],
"H413":[52,"guard",127,118,148,120,"ffcb50"],
"H414":[53,"bow",156,118,146,15,"65dbff"],
"H417":[55,"guard",131,113,142,143,"80c6ff"],
"H312":[45,"lotus",0,0,0,0,"ffcb63"],
"H406":[51,"stars",0,0,0,0,"83dfff"],
"H415":[54,"fire",0,0,0,0,"ff5a33"]
}
const ROLE=preload("res://scripts/portrait_fx/role.gd")
const SKY=preload("res://scripts/portrait_fx/stars.gd")
const SPECIAL=preload("res://scripts/portrait_fx/lotus.gd")
var active=0
var profile
var elapsed=0.
var layers=[]
var sound
var paused=false

func configure(key,art,era):
 var r=PROFILES.get(key,[0,"common",0,0,0,0,"ccddeb"])
 profile=[null,key,era,.5]
 position=Vector2(835,723)
 scale=Vector2.ONE*1.16
 var ratio=minf(544./art.get_height(),598./art.get_width())
 var origin=Vector2(640,309.5)-art.get_size()*ratio*.5
 var data={
  "k":r[0],"kind":r[1],"hue":Color(r[6]),
  "hand":Vector2(440,37.5)+Vector2(r[2],r[3])*2.,
  "point":Vector2(440,37.5)+Vector2(r[4],r[5])*2.,
  "origin":origin,"ratio":ratio,"lift":0.,
  "guard":origin+ratio*Vector2(23,298),"tip":origin+ratio*Vector2(23,491),
  "center":Vector2(707,223)
 }
 if PROFILES.has(key):sound=load("res://scripts/portrait_fx/"+key+".res")
 var effect=SKY if r[1]=="stars" else SPECIAL if r[1] in ["lotus","fire"] else ROLE
 for front in [false,true]:
  if front:
   var pic=Sprite2D.new()
   pic.name="Portrait"
   pic.texture=art
   pic.position=Vector2(0,-272)
   pic.scale=Vector2.ONE*ratio
   add_child(pic)
  var fx=effect.new()
  fx.rig=data
  fx.sky=r[1] in ["stars","lotus"]
  fx.front=front
  fx.position=Vector2(-640,-581.5)
  fx.hide()
  add_child(fx)
  layers.append(fx)
 set_process(false)

func _draw():
 for i in range(16,0,-1):
  draw_set_transform(Vector2(0,-10),0,Vector2(1,.14))
  draw_circle(Vector2.ZERO,11.*i,Color(0.05,0.035,0.02,.045))

func act():
 if active:return
 active=1
 elapsed=0.
 for fx in layers:
  fx.t=0.
  fx.show()
 set_process(true)

func pause_playback(flag):
 paused=flag

func _process(dt):
 if paused:return
 elapsed+=dt
 var t=elapsed*60./36.
 if t>=3.64:
  for fx in layers:fx.hide()
  active=0
  set_process(false)
  return
 for fx in layers:
  fx.t=t
  fx.queue_redraw()
