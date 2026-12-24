extends Node2D
# The same geographic UVs drive terrain and all painted political masks.
const SHADER=preload("res://atlas263/relief267.gdshader")
const TERRAIN=preload("res://atlas263/terrain.png")
const DATA=preload("res://atlas263/data.gd")
var atlas
var dye:ShaderMaterial
var bounds=Vector3.ZERO
var screen=Vector2.ZERO
var phase=-1.
var origin_era=-1
var dest_era=-1
var start_grade=0.
var current_grade=0.

func _ready():
 atlas=get_parent()
 show_behind_parent=true
 dye=ShaderMaterial.new()
 dye.shader=SHADER
 material=dye
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func sync():
 if bounds!=atlas.camera or screen!=atlas.size:
  bounds=atlas.camera
  screen=atlas.size
  queue_redraw()
 var src=atlas.previous
 var dest=atlas.era
 if dest!=dest_era or src!=origin_era:
  dest_era=dest
  origin_era=src
  start_grade=current_grade if src!=dest else dest/6.
  var a=atlas.tex("area"+str(src)) if src>0 else TERRAIN
  var b=atlas.tex("area"+str(dest)) if dest>0 else TERRAIN
  dye.set_shader_parameter("old_lands",a)
  dye.set_shader_parameter("new_lands",b)
  dye.set_shader_parameter("weight",Vector2(DATA.MAP.opacity[src],DATA.MAP.opacity[dest]))
  phase=-1.
 if phase!=atlas.fade:
  phase=atlas.fade
  var f=smoothstep(.0,1.,phase)
  current_grade=lerpf(start_grade,dest/6.,f)
  dye.set_shader_parameter("era_time",current_grade)
  dye.set_shader_parameter("blend",f)

func _draw():
 draw_set_transform(Vector2.ZERO,0,atlas.size/atlas.SIZE)
 var cuts=DATA.MAP.raw
 for i in 3:
  var a=atlas.point(cuts[i],0)
  var b=atlas.point(cuts[i+1],atlas.EXTENT.y)
  draw_texture_rect_region(TERRAIN,Rect2(a,b-a),Rect2(cuts[i],0,cuts[i+1]-cuts[i],atlas.EXTENT.y))
