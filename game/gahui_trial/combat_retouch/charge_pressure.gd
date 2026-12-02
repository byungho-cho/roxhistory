extends Node3D
# The two short pressure streaks bridge the combat spacing at the existing hit frame.
var lines:Array[MeshInstance3D]=[]
var strips:Array[ImmediateMesh]=[]
var material:=StandardMaterial3D.new()
func _ready():
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.vertex_color_use_as_albedo=true
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 for i in 2:
  var mesh:=ImmediateMesh.new();var line:=MeshInstance3D.new()
  line.mesh=mesh;line.material_override=material;line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(line);lines.append(line);strips.append(mesh)
func sample_flow(t:float, source:Vector3, dest:Vector3, viewdir:Vector3):
 visible=t>=.13 and t<=.49
 if not visible:return
 var nose:=smoothstep(.13,.4,t)
 var tail:=smoothstep(.23,.49,t)
 var crosswise:=(dest-source).cross(viewdir).normalized()
 for i in 2:
  var m:=strips[i];m.clear_surfaces()
  if nose-tail<=.001:continue
  m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for k in 23:
   var u:=k/22.;var f:float=lerp(tail,nose,u)
   var envelope:=sin(PI*f)
   var bow:= (.076 if i==0 else -.092)*envelope
   var pt:=source.lerp(dest,f)+crosswise*bow+Vector3.UP*(.045*envelope)
   var width:float=(.021 if i==0 else .011)*(.12+.88*sin(PI*u))
   m.surface_set_color(Color(.76,1.,.89,.82*(.15+.85*sin(PI*u))))
   m.surface_add_vertex(pt-crosswise*width);m.surface_add_vertex(pt+crosswise*width)
  m.surface_end()
