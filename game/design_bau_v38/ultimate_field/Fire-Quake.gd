extends Node2D
const DEPTH := .573576
const SPEED := 530.0
const GROUND := Vector2(1.0, DEPTH)
var rng := RandomNumberGenerator.new()
var branches: Array = []
var blocks: Array = []
var plumes: Array = []
var pebbles: Array = []
var age := -10.0
var plate:TextureRect
var viewport_size:Vector2
var impact_center:Vector2
var dust: Shader
var flame: Shader
var wave:=ColorRect.new()
var burst:=ColorRect.new()

func delay(offset:Vector2)->float:
 return (offset/GROUND).length()/SPEED

func configure(center:Vector2, size_px:Vector2, terrain:TextureRect):
 plate=terrain
 impact_center=center
 viewport_size=size_px
 rng.seed=941726
 var folder:String=get_script().resource_path.get_base_dir()
 dust = load(folder.path_join("Loosened-Soil.gdshader")) as Shader
 flame = load(folder.path_join("Fissure-Flame.gdshader")) as Shader
 var glyph_shader := load(folder.path_join("Fire-Brand-Wave.gdshader")) as Shader
 var glyph_mat:=ShaderMaterial.new()
 glyph_mat.shader=glyph_shader
 wave.material=glyph_mat
 wave.mouse_filter=Control.MOUSE_FILTER_IGNORE
 wave.size=size_px
 wave.position=-center
 glyph_mat.set_shader_parameter("field_size",size_px)
 glyph_mat.set_shader_parameter("center",center)
 glyph_mat.set_shader_parameter("speed",SPEED)
 glyph_mat.set_shader_parameter("depth",DEPTH)
 wave.visible=false
 add_child(wave)
 var impact_shader := load(folder.path_join("Totem-Impact.gdshader")) as Shader
 var impact_mat:=ShaderMaterial.new()
 impact_mat.shader=impact_shader
 burst.material=impact_mat
 burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
 burst.size=Vector2(360,206)
 burst.position=-burst.size*Vector2(.5,.63)
 burst.z_index=2
 burst.visible=false
 add_child(burst)
 # A dominant shear runs through the strike. Other faults start on uneven shoulders
 # of that break, split, change bearing and sometimes end blind under the soil.
 for angle in [.22,3.05,1.80,4.85,5.53,2.28]:
  grow_fault(Vector2.ZERO,angle,0,rng.randf_range(7.0,13.0))
 for i in 4:
  emit_plume(Vector2.from_angle(i*2.4)*Vector2(13,7),true)

func grow_fault(start:Vector2,bearing:float,depth:int,width:float):
 var p:=start
 var knots:=PackedVector2Array([p])
 var heading:=bearing
 var bend:=rng.randf_range(-.25,.25)
 var count:=110 if depth==0 else rng.randi_range(5,14) if depth==1 else rng.randi_range(3,7)
 var fork:=rng.randi_range(2,5)
 for i in count:
  if i%3==0:
   bend=rng.randf_range(-.84,.84)
  heading=lerp_angle(heading,bearing+bend,.48)+rng.randf_range(-.35,.35)
  var dir:=Vector2.from_angle(heading)
  var length_px:=rng.randf_range(11.,35.)*(.71 if depth>0 else 1.)
  var end:=p+dir*length_px
  var kink:=p.lerp(end,rng.randf_range(.30,.68))+dir.orthogonal()*rng.randf_range(-.19,.19)*length_px
  knots.append(kink)
  knots.append(end)
  p=end
  if i==fork and depth<2:
   var signed_turn:=rng.randf_range(.55,1.18)*(1. if rng.randf()>.50 else -1.)
   grow_fault(p,heading+signed_turn,depth+1,width*rng.randf_range(.28,.64))
   fork+=rng.randi_range(6,14)
  var screen:=p*GROUND+impact_center
  if not Rect2(Vector2(-85,-85),viewport_size+Vector2(170,170)).has_point(screen):break
 add_fault(knots,width,depth)

func add_fault(knots:PackedVector2Array,thickness:float,depth:int):
 var points:=PackedVector2Array()
 var rims:=PackedVector2Array()
 var widths:=PackedFloat32Array()
 var heat:=PackedFloat32Array()
 var vein:=rng.randf_range(0.,TAU)
 for i in knots.size():
  points.append(knots[i]*GROUND)
  var along:=(knots[mini(i+1,knots.size()-1)]-knots[maxi(i-1,0)]).normalized()
  rims.append(along.orthogonal()*GROUND)
  var endfade:=1.0 if depth==0 else lerpf(1.,.1,pow(float(i)/(knots.size()-1),1.8))
  widths.append(thickness*endfade*(.56+.25*sin(i*.48+vein)+rng.randf_range(.08,.44)))
  heat.append(smoothstep(.18,.88,.50+.5*sin(i*.32+vein))*(.67 if depth==0 else .38))
  if i%2==0 and i>0 and i+1<knots.size() and rng.randf()<(.62 if depth==0 else .23):
   var normal:=along.orthogonal()*(1. if rng.randf()>.48 else -1.)
   var side:=rng.randf_range(7.,22.)*clampf(thickness/7.,.45,1.28)
   var len_px:=rng.randf_range(11.,31.)
   var pos:=points[i]+normal*GROUND*widths[i]*.57
   var shape:=PackedVector2Array([pos-along*GROUND*len_px*.47,pos+along*GROUND*len_px*.48,pos+(along*len_px*.26+normal*side*.66)*GROUND,pos+(-along*len_px*.07+normal*side)*GROUND,pos+(-along*len_px*.51+normal*side*.42)*GROUND])
   if absf((shape[1]-shape[0]).cross(shape[3]-shape[0]))>2.:
    var uv:=PackedVector2Array()
    for v in shape: uv.append(terrain_uv(v))
    blocks.append([shape,uv,normal*GROUND*rng.randf_range(1.,3.5)+Vector2.UP*rng.randf_range(2.,5.5),delay(pos)])
  if i>0 and i%2==0:
   if rng.randf()<(.24 if depth==0 else .06):emit_plume(points[i],true)
   if heat[i]>.25 and rng.randf()<(.46 if depth==0 else .13):emit_plume(points[i],false)
   if rng.randf()<.19:pebbles.append([points[i],along*GROUND*rng.randf_range(-12.,16.),rng.randf_range(5.,18.),rng.randf_range(.65,1.45),rng.randf_range(0.,4.)])
 branches.append([points,rims,widths,heat])

func terrain_uv(p:Vector2)->Vector2:
 var pixels:=plate.texture.get_size()
 var scale_factor:=maxf(plate.size.x/pixels.x,plate.size.y/pixels.y)
 return (impact_center+p-plate.position+(pixels*scale_factor-plate.size)*.5)/(pixels*scale_factor)

func add_target(endpoint:Vector2):
 var best:=Vector2.ZERO
 for fault in branches:
  for p:Vector2 in fault[0]:
   if delay(p)<delay(endpoint)*.92 and p.distance_squared_to(endpoint)<best.distance_squared_to(endpoint):
    best=p
 var a:=best/GROUND
 var b:=endpoint/GROUND
 var normal:=(b-a).normalized().orthogonal()
 add_fault(PackedVector2Array([a,a.lerp(b,.28)+normal*6.,a.lerp(b,.69)-normal*7.,b,b+normal*5.]),3.5,1)
 emit_plume(endpoint,true)
 emit_plume(endpoint+Vector2(4.,1.),false)

func emit_plume(p:Vector2,is_dust:bool):
 var quad:=ColorRect.new()
 quad.mouse_filter=Control.MOUSE_FILTER_IGNORE
 quad.size=Vector2(rng.randf_range(32.,72.),rng.randf_range(22.,41.)) if is_dust else Vector2(rng.randf_range(19.,39.),rng.randf_range(31.,70.))
 var mat:=ShaderMaterial.new()
 mat.shader=dust if is_dust else flame
 mat.set_shader_parameter("seed_v",rng.randf_range(0.,127.))
 quad.material=mat
 quad.pivot_offset=quad.size*Vector2(.5,.76 if is_dust else 1.)
 quad.visible=false
 add_child(quad)
 plumes.append([quad,p,delay(p)+rng.randf_range(.01,.10),rng.randf_range(.51,.97),is_dust,rng.randf_range(-12.,12.)])

func present(center:Vector2,elapsed:float):
 age=elapsed
 position=center
 burst.visible=age>=0. and age<.72
 if burst.visible:burst.material.set_shader_parameter("sec",age)
 wave.visible=age>0. and age<2.8
 if wave.visible:wave.material.set_shader_parameter("sec",age)
 for entry in plumes:
  var q:ColorRect=entry[0]
  var u:float=(age-entry[2])/entry[3]
  q.visible=u>0. and u<1.
  if q.visible:
   var puff:bool=entry[4]
   var rise:=smoothstep(0.,.20,u)
   var fade:=1.-smoothstep(.19,1.,u)
   q.scale=Vector2.ONE*(.39+1.15*u) if puff else Vector2(.68+.32*rise,rise*(.49+.51*fade))
   q.position=entry[1]-q.pivot_offset
   if puff:q.position+=Vector2(entry[5],-14.)*u
   q.material.set_shader_parameter("power",rise*fade*(.83 if puff else .74))
   q.material.set_shader_parameter("time_s",age)
 queue_redraw()

# Preserve segment order and tint while submitting the fault bands in one draw.
var fault_vertices:=PackedVector2Array()
var fault_colors:=PackedColorArray()
var fault_indices:=PackedInt32Array()

func band(a:Vector2,b:Vector2,na:Vector2,nb:Vector2,left:float,right:float,col:Color):
 var p0:=a+na*left
 var p1:=b+nb*left
 var p2:=b+nb*right
 var p3:=a+na*right
 var cross1:=(p1-p0).cross(p2-p0)
 var cross2:=(p2-p0).cross(p3-p0)
 if absf(cross1)<.025 or absf(cross2)<.025:return
 var start:=fault_vertices.size()
 fault_vertices.append(p0);fault_vertices.append(p1);fault_vertices.append(p2)
 fault_colors.append(col);fault_colors.append(col);fault_colors.append(col)
 fault_indices.append(start);fault_indices.append(start+1);fault_indices.append(start+2)
 if cross1*cross2>0.:
  fault_vertices.append(p3);fault_colors.append(col)
  fault_indices.append(start);fault_indices.append(start+2);fault_indices.append(start+3)

func _draw():
 if age<=0. or age>4.1:return
 for block in blocks:
  var t:float=age-block[3]
  if t<=0. or t>=1.92:continue
  var pulse:=smoothstep(0.,.12,t)*(1.-smoothstep(.62,1.92,t))
  var shape:PackedVector2Array=block[0]
  var shift:Vector2=block[2]*pulse
  var displaced:=PackedVector2Array()
  for v in shape:displaced.append(v+shift)
  draw_colored_polygon(shape,Color(.22,.14,.083,.63*pulse))
  var tone:=plate.self_modulate.lightened(.085*pulse)
  tone.a=pulse
  draw_polygon(displaced,PackedColorArray([tone]),block[1],plate.texture)
 fault_vertices.clear();fault_colors.clear();fault_indices.clear()
 for fault in branches:
  var pts:PackedVector2Array=fault[0]
  for i in range(1,pts.size()):
   var a:=pts[i-1]
   var dt:=age-delay(a)
   if dt<=0. or dt>1.93:continue
   var f:=clampf(dt/maxf(.014,a.distance_to(pts[i])/SPEED),0.,1.)
   if f<.014:continue
   var b:=a.lerp(pts[i],f)
   var fade:=1.-smoothstep(.90,1.93,dt)
   var spread:=.12+.88*smoothstep(0.,.13,dt)
   var na:Vector2=fault[1][i-1]*fault[2][i-1]*spread
   var nb:Vector2=na.lerp(fault[1][i]*fault[2][i]*spread,f)
   band(a,b,na,nb,-.67,-.43,Color(.81,.60,.37,.77*fade))
   band(a,b,na,nb,-.43,.55,Color(.31,.198,.122,.84*fade))
   band(a,b,na,nb,-.13,.42,Color(.16,.11,.076,.87*fade))
   var glimmer:float=fault[3][i]*(1.-smoothstep(.10,.74,dt))*spread
   if glimmer>.018:band(a,b,na,nb,.10,.30,Color(1.,.61,.35,glimmer))
 if not fault_indices.is_empty():
  RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),fault_indices,fault_vertices,fault_colors)
 draw_impact_clods()
 for item in pebbles:
  var u:float=(age-delay(item[0]))/.57
  if u<=0. or u>=1.:continue
  var pos:Vector2=item[0]+item[1]*u-Vector2.DOWN*item[2]*sin(PI*u)
  draw_set_transform(pos,item[4]+u*3.,Vector2.ONE*item[3])
  draw_colored_polygon(PackedVector2Array([Vector2(-2,-1),Vector2(1,-2),Vector2(3,1),Vector2(-2,2)]),Color(.34,.245,.16,.90*(1.-u)))
  draw_set_transform(Vector2.ZERO)



# Angular chunks are ejected on contact and fall back sooner than the fine dirt.
func draw_impact_clods():
 if age<0. or age>.66:return
 for i in 23:
  var variation:=fmod(i*.61803,1.)
  var u:float=age/(.32+.30*variation)
  if u>=1.:continue
  var a:=i*2.39996
  var axis:=Vector2.from_angle(a)*GROUND
  var travel:=(1.-pow(1.-u,1.9))*(42.+80.*variation)
  var lift:=4.*u*(1.-u)*(12.+32.*fmod(i*.3819,1.))
  var pos:=axis*(11.+travel)-Vector2.DOWN*lift
  draw_set_transform(pos,a+u*(2.+3.*variation),Vector2.ONE*(.56+variation))
  var fade:=1.-smoothstep(.68,1.,u)
  var chip:=PackedVector2Array([Vector2(-4,-3),Vector2(1,-4),Vector2(5,-1),Vector2(3,3),Vector2(-3,2)])
  draw_colored_polygon(chip,Color(.28,.18,.125,fade))
  draw_colored_polygon(PackedVector2Array([chip[0],chip[1],chip[2],Vector2(-1,-1)]),Color(.77,.56,.34,fade))
  draw_set_transform(Vector2.ZERO)
