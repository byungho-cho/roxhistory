extends Node2D
# Stable gallery key -> effect group, clip stem, affiliation, scene pan,
# board foot position, scale, local anchor. Never persist roster indices.
const ROOT="res://rare289/"
const MAT=preload("res://shaders/packed_alpha_cutin.gdshader")
const PROFILES={
 "Dangun":[261,"Dangun","고조선",0.5,Vector2(835,723),0.795,Vector2(480,880)],
 "Jumong":[278,"Jumong","고구려",0.43,Vector2(835,723),0.795,Vector2(445,870)],
 "Onjo":[278,"Onjo","백제",0.72,Vector2(835,723),0.795,Vector2(465,870)],
 "Hyeokgeose":[280,"Hyeokgeose","신라",0.5,Vector2(835,723),0.795,Vector2(458,870)],
 "Suro":[280,"Suro","가야",0.78,Vector2(835,723),0.795,Vector2(434,870)],
 "Jinheung":[282,"Jinheung","신라",0.36,Vector2(864,723),1,Vector2(481,834)],
 "Seondeok":[282,"Seondeok","신라",0.74,Vector2(835,723),0.785,Vector2(472,880)],
 "KimYusin":[284,"Yusin","신라",0.24,Vector2(835,723),0.824,Vector2(480,840)],
 "Gwanggaeto":[284,"Gwanggaeto","고구려",0.57,Vector2(835,723),1.045,Vector2(480,840)],
 "EuljiMundeok":[284,"Eulji","고구려",0.96,Vector2(835,723),0.934,Vector2(480,840)],
 "Geunchogo":[284,"Geunchogo","백제",0.04,Vector2(835,723),0.946,Vector2(480,840)],
 "Munmu":[286,"Munmu","신라",0.17,Vector2(846,723),1.04,Vector2(480,840)],
 "Yeon":[286,"Yeon","고구려",0.83,Vector2(899,723),1.018,Vector2(480,840)],
 "JangBogo":[286,"Jangbogo","통일신라",0.31,Vector2(818,723),1.022,Vector2(480,840)],
 "DaeJoyoung":[286,"Daejoyeong","발해",0.88,Vector2(853,723),0.928,Vector2(480,840)],
 "Wonhyo":[287,"Wonhyo","통일신라",0.62,Vector2(820,723),1.025,Vector2(480,840)],
 "WangGeon":[287,"Wanggeon","고려",0.13,Vector2(871,709),0.925,Vector2(480,840)],
 "GangGamchan":[287,"GangGamchan","고려",0.57,Vector2(842,723),0.941,Vector2(480,840)],
 "KimYunhu":[287,"KimYunhu","고려",0.94,Vector2(887,723),0.966,Vector2(480,840)],
 "Gongmin":[288,"Gongmin","고려",0.21,Vector2(835,723),1.015,Vector2(480,840)],
 "ChoeYeong":[288,"ChoeYeong","고려",0.79,Vector2(840,731),0.936,Vector2(480,840)],
}
var slots=[]
var posters=[]
var active=-1
var profile
var key:String
var fx
var behind
static func face(id):
 if id=="Dangun":return load("res://folio295/Dangun.res")
 return load(ROOT+PROFILES[id][1]+"_face.res")

func configure(id):
 key=id
 profile=PROFILES[id]
 var stem=profile[1]
 var group=str(profile[0])
 position=profile[4]
 scale=Vector2.ONE*profile[5]
 var corner=-profile[6]
 var mat=ShaderMaterial.new()
 mat.shader=MAT
 for suffix in ["_idle","_action"]:
  var path=ROOT+stem+suffix
  var v=VideoStreamPlayer.new()
  v.expand=true
  v.position=corner
  v.size=Vector2(960,960)
  v.mouse_filter=Control.MOUSE_FILTER_IGNORE
  v.material=mat
  v.stream=load(path+".ogv")
  v.loop=suffix=="_idle"
  v.hide()
  add_child(v)
  slots.append(v)
  var poster=TextureRect.new()
  poster.position=corner
  poster.size=v.size
  poster.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  poster.mouse_filter=v.mouse_filter
  if id=="Dangun":
   poster.texture=preload("res://rare289/Dangun_idle-start.png")
  else:
   poster.material=mat
   poster.texture=load(path+".res")
  poster.hide()
  add_child(poster)
  posters.append(poster)
 slots[1].finished.connect(play_slot.bind(0))
 if id=="Dangun":
  slots[1].add_child(preload("res://rare289/dangun_light.gd").new())
  play_slot(0)
  return
 var effect=load(ROOT+"glow"+group+".gd")
 var track=load(ROOT+"track"+group+".gd").AG[stem]
 fx=effect.new()
 behind=effect.new()
 for layer in [behind,fx]:
  layer.position=corner
  layer.rear=layer==behind
  layer.hero=stem
  layer.gems=track
  layer.video=slots[1]
  add_child(layer)
 move_child(behind,0)
 play_slot(1)

func _exit_tree():
 for v in slots:v.stop()

func _draw():
 draw_set_transform(Vector2(0,-7),0.,Vector2(1,.136))
 for k in range(20,0,-1):
  var r=k/20.
  draw_circle(Vector2.ZERO,256.*r,Color(.12,.057,.014,.035*(1.0-r*r)),true,-1,true)

func act():
 if active==0:play_slot(1)

func play_slot(i):
 if active>=0:
  slots[active].hide()
  slots[active].stop()
  posters[active].hide()
 active=i
 posters[i].show()
 slots[i].play()

func pause_playback(flag):
 if active>=0 and slots[active].paused!=flag:slots[active].paused=flag

func _process(_dt):
 if active<0:return
 var v=slots[active]
 if not v.visible and v.stream_position>=.041 and v.get_video_texture()!=null and v.get_video_texture().get_width()>0:
  v.show()
  posters[active].hide()
