extends Node2D
const LINKS=[preload("res://assets/ui/hunt-integrated-00117/uram_normal_v3_chest.png"),preload("res://assets/ui/hunt-integrated-00117/saebom_normal_v3_chest.png")]
const COLORS=[Color("ff5827"),Color("ffc135"),Color("54dfcb")]
const EYES=[Vector2(.626,.377),Vector2(.635,.492),Vector2(.498,.161)]
var frames=[]
func _init():
 var king_art=preload("res://assets/links211/Oath/king.png")
 for j in 3:
  var panel=ColorRect.new()
  panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  panel.size=Vector2(354,267)
  panel.material=ShaderMaterial.new()
  panel.material.shader=preload("res://scripts/yeol203/Oath/tri.gdshader")
  panel.material.set_shader_parameter("figure",king_art if j==2 else LINKS[j])
  panel.material.set_shader_parameter("index_id",float(j))
  panel.material.set_shader_parameter("hue",COLORS[j])
  panel.material.set_shader_parameter("eyes",EYES[j])
  panel.visible=false
  add_child(panel)
  frames.append(panel)
func sample(f):
 for j in 3:
  var panel=frames[j]
  var depart=smoothstep(157.+j*3.,171.+j*3.,f)
  var enter=smoothstep(72.+j*8.,85.+j*8.,f)
  panel.visible=enter>0. and depart<1.
  if not panel.visible:continue
  var time=f-(72.+j*8.)
  panel.position=Vector2(28.+j*275.,101.+(1.-enter)*21.-depart*29.)
  panel.material.set_shader_parameter("phase",time/90.)
  panel.material.set_shader_parameter("enter",enter)
  panel.material.set_shader_parameter("leave",depart)
