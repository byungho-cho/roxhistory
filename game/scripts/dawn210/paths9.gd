extends Node2D
var traces=[]
var owners=[]
func crosses(shape,ignore):
 for i in traces.size():
  if owners[i]==ignore:continue
  var line=PackedVector2Array()
  for p in traces[i]:line.append(Vector2(p.x,p.y))
  if not Geometry2D.intersect_polyline_with_polygon(line,shape).is_empty():return true
 return false
var cache
var origin:Vector2
var dim:Vector2
const STEP=4.0
const FORESHORTENING=1.82
func link(points):
 var a=PackedVector3Array()
 for k in points:a.append(Vector3(k[0],k[1],k[2]))
 traces.append(a)

const UNIT=Vector2(16,8)
var missed=[]
var routes_by_id={}
var elapsed=0
var distance_grid={}
var blocked={}
var region:Rect2i
var seats=[]
var reserved=[]
var portals={}
var chief_cell
func cell(p):return Vector2i((p/UNIT).round())
func pos(c):return Vector2(c)*UNIT
func legal(c):
 return region.has_point(c) and not blocked.has(c) and bounds.has_point(pos(c)) and VillageLayout.ground_ok(pos(c)) and not Geometry2D.is_point_in_polygon(pos(c),water)
func open_segment(a,b):
 var ct=ceili(Vector2(a).distance_to(Vector2(b))*2.)
 for i in range(1,ct):
  if not legal(Vector2i(Vector2(a).lerp(Vector2(b),float(i)/ct).round())):return false
 return true
func clearance(pt):
 var value=999999.
 for obj in seats:
  var diff=(pt-obj.at).abs()
  value=minf(value,diff.x+diff.y*2.-obj.span*32.)
 return value
var obstacles=[]
var water=PackedVector2Array()
var bounds:Rect2
func routes(s):
 for obstacle in obstacles:
  var mid=cell(obstacle[0])
  var r=ceili(obstacle[1]/16.)+2
  for x in range(-r,r+1):
   for y in range(-r,r+1):
    var c=mid+Vector2i(x,y)
    var delta=(pos(c)-obstacle[0])*Vector2(1,2)
    if delta.length()<obstacle[1]+15.:blocked[c]=true
 seats=s
 var box=Rect2i(cell(s[0].at),Vector2i.ONE)
 for b in s+reserved:
  var v=cell(b.at)
  box=box.expand(v)
  var r=2*b.span+3
  for x in range(-r,r+1):
   for y in range(-r,r+1):
    var c=v+Vector2i(x,y)
    var d=(pos(c)-b.at).abs()
    if d.x+2*d.y<b.span*32+24:blocked[c]=true
 region=box.grow(18)
 var network={}
 var plan=s.slice(1)
 plan.sort_custom(func(a,b):return ((a.at-s[0].at)/UNIT).length_squared()<((b.at-s[0].at)/UNIT).length_squared())
 plan.push_front(s[0])
 for b in plan:
  var at=b.at
  var side=1. if b.get("east",false) else -1.
  var toward=-1. if b.get("kind","") in ["farm","hearth","shrine","stone_store"] else 1.
  var door=at+Vector2(side*.53,toward*.235)*(32.*b.span+34.)
  if b.id=="chief":door=at+Vector2(.25,.375)*(32.*b.span+34.)
  var best=INF
  var start=null
  var c0=cell(at)
  var r=b.span*2+4
  for x in range(-r,r+1):
   for y in range(-r,r+1):
    var c=c0+Vector2i(x,y)
    if not legal(c):continue
    var d=(pos(c)-at).abs()
    if d.x+d.y*2>b.span*32+62:continue
    var cost=((pos(c)-door)/UNIT).length_squared()
    if b.id!="chief":cost+=.32*((pos(c)-s[0].at)/UNIT).length_squared()
    if cost<best:start=c;best=cost
  if start==null:
   missed.append(b.id)
   continue
  portals[b.id]=pos(start)
  if network.is_empty():
   chief_cell=start
   network[start]=start
   continue
  var q=[start]
  var parent={start:start}
  var it=0
  var end=null
  while it<q.size():
   var h=q[it];it+=1
   if network.has(h):end=h;break
   for k in [Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1),Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
    var u=h+k
    if parent.has(u) or not legal(u):continue
    if k.x*k.y!=0 and (blocked.has(h+Vector2i(k.x,0)) or blocked.has(h+Vector2i(0,k.y))):continue
    parent[u]=h;q.append(u)
  if end==null:
   missed.append(b.id)
   continue
  var branch=[end]
  var tip=end
  while tip!=start:
   var next=parent[tip];network[next]=tip
   tip=next;branch.append(tip)
  var walk=PackedVector2Array()
  while tip!=chief_cell:
   walk.append(pos(tip))
   tip=network[tip]
  walk.append(pos(chief_cell))
  routes_by_id[b.id]=walk
  branch.reverse()
  var knots=[]
  var a=0
  while a<branch.size()-1:
   var stop=mini(a+12,branch.size()-1)
   while stop>a+1 and not open_segment(branch[a],branch[stop]):stop-=1
   knots.append(pos(branch[a]));a=stop
  knots.append(pos(end))
  var points=[]
  var width=24. if b.get("kind","") in ["farm","training","hut","hearth"] else 19.
  var v=(pos(start)-at).normalized()
  var edge=pos(start)-v*((pos(start)-at).length()*.26)
  points.append([edge.x,edge.y,width+2.])
  for j in knots.size():
   var p=knots[j]
   if j>0 and p.distance_to(knots[j-1])>73:
    var mid=p.lerp(knots[j-1],.51)
    var shift=Vector2(7.*sin(p.x*.1),6.*cos(p.y*.082))
    if clearance(mid+shift)>22. and legal(cell(mid+shift)) and open_segment(cell(mid+shift),cell(p)) and open_segment(cell(mid+shift),cell(knots[j-1])):mid+=shift
    points.append([mid.x,mid.y,width-1.])
   points.append([p.x,p.y,width+2.*sin(j*1.82)+(4. if j==knots.size()-1 else 0.)])
  owners.append(b.id)
  link(points)
 if chief_cell!=null:
  var top=pos(chief_cell)
  var foot=s[0].at
  var step=foot.lerp(top,.62)
  owners.append("chief")
  link([[step.x,step.y,28.],[top.x,top.y,31.]])
func build(s):
 bake(s)
 activate()
# The walking graph and placement traces stay exact. Only round the paint.
var paint_paths=[]
func stroke_points(line):
 var curve=PackedVector3Array()
 for k in line.size():
  var p=line[k]
  if k==0 or k==line.size()-1:
   curve.append(p)
   continue
  var before=line[k-1]
  var after=line[k+1]
  var a=p.lerp(before,minf(.48,61./maxf(1.,before.distance_to(p))))
  var b=p.lerp(after,minf(.48,61./maxf(1.,after.distance_to(p))))
  var mid=(a+2.*p+b)*.25
  if clearance(Vector2(mid.x,mid.y))<18. or not legal(cell(Vector2(mid.x,mid.y))):
   curve.append(p)
   continue
  for step in 5:
   var f=step*.25
   curve.append(a.lerp(p,f).lerp(p.lerp(b,f),f))
 return curve

# Reconnect a grid junction to its smoothed parent in the projected soil mask only.
func connect_paint(stroke:PackedVector3Array):
 if stroke.size()<2 or paint_paths.is_empty():return
 var end=stroke[-1]
 var at=Vector2(end.x,end.y)
 if chief_cell!=null and at.is_equal_approx(pos(chief_cell)):return
 var stretch=Vector2(1.,FORESHORTENING)
 var target=at
 var best=76.
 for parent in paint_paths:
  for i in range(1,parent.size()):
   var a=parent[i-1]
   var b=parent[i]
   var foot=Geometry2D.get_closest_point_to_segment(at*stretch,Vector2(a.x,a.y)*stretch,Vector2(b.x,b.y)*stretch)/stretch
   var dist=((at-foot)*stretch).length()
   if dist<3.:return
   if dist>=best or clearance(foot)<17. or not legal(cell(foot)):continue
   if not open_segment(cell(at),cell(foot)):continue
   best=dist
   target=foot
 if not target.is_equal_approx(at):
  stroke.append(Vector3(target.x,target.y,end.z+1.))

func paint_entries():
 var plots=seats+reserved
 for lot in seats:
  if not portals.has(lot.id):continue
  var door=portals[lot.id]
  var d=door-lot.at
  var length=absf(d.x)+2.*absf(d.y)
  if length<1.:continue
  # An apron touches its own diamond without crossing a second plot.
  var edge=lot.at+d*((32.*lot.span-1.)/length)
  var span=door.distance_to(edge)
  var samples=maxi(1,ceili(span/3.))
  for k in samples+1:
   var u=float(k)/samples
   var point=door.lerp(edge,u)
   if not bounds.has_point(point) or not VillageLayout.ground_ok(point) or Geometry2D.is_point_in_polygon(point,water):break
   var free=true
   for other in plots:
    if other.get("id","")==lot.id:continue
    var delta=(point-other.at).abs()
    if delta.x+2.*delta.y<32.*other.span+12.:free=false;break
   if not free:break
   var size=23. if lot.id=="chief" else (20. if lot.get("kind","") in ["farm","training","hearth","hut"] else 17.)
   mark(point,size*(.98+.24*smoothstep(.32,1.,u)))
func bake(s):
 var time=Time.get_ticks_usec()
 routes(s)
 if traces.is_empty():return
 var area=Rect2(Vector2(traces[0][0].x,traces[0][0].y),Vector2.ZERO)
 for trace in traces:
  for k in trace:area=area.expand(Vector2(k.x,k.y))
 origin=area.position.floor()-Vector2(96,64)
 dim=(area.end-origin+Vector2(96,64)).ceil()
 cache=Image.create(ceili(dim.x/STEP),ceili(dim.y/STEP),false,Image.FORMAT_R8)
 dim=Vector2(cache.get_size())*STEP
 for line in traces:
  var stroke=stroke_points(line)
  connect_paint(stroke)
  paint_paths.append(stroke)
  for i in range(stroke.size()-1):
   var a=stroke[i]
   var b=stroke[i+1]
   var steps=maxi(1,ceili(a.distance_to(b)/3.8))
   for j in steps+1:
    var sample=a.lerp(b,float(j)/steps)
    var pt=Vector2(sample.x,sample.y)
    if legal(cell(pt)):mark(pt,sample.z*1.01)
 paint_entries()
 build_details()
 elapsed=(Time.get_ticks_usec()-time)/1000.
var road_display:Sprite2D
func activate():
 if not cache:return
 var trail=Sprite2D.new()
 road_display=trail
 trail.centered=false
 trail.texture=ImageTexture.create_from_image(cache)
 trail.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 trail.position=origin
 trail.scale=Vector2.ONE*STEP
 var soil=ShaderMaterial.new()
 soil.shader=load("res://scripts/dawn210/court_soil.gdshader")
 soil.set_shader_parameter("field_origin",origin)
 soil.set_shader_parameter("field_size",dim)
 soil.set_shader_parameter("earth",AssetCatalog.texture("GROUND-PAD-L1"))
 trail.material=soil
 add_child(trail)
 z_index=2
 name="GojoseonTrails"
 if not vertices.is_empty():
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=vertices
  arrays[Mesh.ARRAY_COLOR]=colors
  arrays[Mesh.ARRAY_INDEX]=indices
  details=ArrayMesh.new()
  details.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  vertices=PackedVector2Array()
  colors=PackedColorArray()
  indices=PackedInt32Array()
 queue_redraw()

func mark(p,r):
 var c=(p-origin)/STEP-Vector2(.5,.5)
 var w=(r+18.)/STEP
 var h=w/FORESHORTENING
 for y in range(maxi(0,floori(c.y-h)),mini(cache.get_height(),ceili(c.y+h)+1)):
  var yy=(y-c.y)*FORESHORTENING
  for x in range(maxi(0,floori(c.x-w)),mini(cache.get_width(),ceili(c.x+w)+1)):
   var d=sqrt((x-c.x)*(x-c.x)+yy*yy)*STEP
   var t=clampf(.5+(r*.89-d)/36.,0.,1.)
   if t>cache.get_pixel(x,y).r:cache.set_pixel(x,y,Color(t,0,0,1))
# Prepare geometry in the existing route worker. Submit one surface on the main
# thread, before the soil sprite, retaining the original seed and paint order.
var vertices:=PackedVector2Array()
var colors:=PackedColorArray()
var indices:=PackedInt32Array()
var details:ArrayMesh

func _draw():
 if details:draw_mesh(details,null)

func face(points:PackedVector2Array,color:Color):
 var base=vertices.size()
 vertices.append_array(points)
 for i in points.size():
  colors.append(color)
  if i>=2:indices.append_array(PackedInt32Array([base,base+i-1,base+i]))

func oval(at:Vector2,r:float,ratio:float,color:Color):
 var pts:=PackedVector2Array()
 for i in 12:
  pts.append(at+Vector2.from_angle(TAU*i/12.)*Vector2(r,r*ratio))
 face(pts,color)

func blade_line(a:Vector2,b:Vector2,color:Color,width:float):
 var offset=(b-a).orthogonal().normalized()*(width*.5)
 face(PackedVector2Array([a-offset,a+offset,b+offset,b-offset]),color)

func build_details():
 # Draw one stable set of details, with less wear in quiet side paths.
 var rng=RandomNumberGenerator.new()
 rng.seed=76119
 for trace in paint_paths:
  for i in range(trace.size()-1):
   var a=trace[i]
   var b=trace[i+1]
   var vec=Vector2(b.x-a.x,(b.y-a.y)*FORESHORTENING)
   var normal=Vector2(-vec.y,vec.x).normalized()/Vector2(1.,FORESHORTENING)
   var p=rng.randf_range(8.,28.)
   while p<vec.length()-3.:
    var q=a.lerp(b,p/vec.length())
    var pos=Vector2(q.x,q.y)+normal*(1 if rng.randf()<.5 else -1)*(q.z*.92+rng.randf_range(-.5,6.))
    var xy=Vector2i((pos-origin)/STEP)
    if cache.get_pixelv(xy).r<.67:
     for j in rng.randi_range(1,3):
      var at=pos+Vector2(rng.randf_range(-6,6),rng.randf_range(-3,3))
      if rng.randf()<.31:stone(at,rng.randf_range(1.7,4.3))
      else:tuft(at,rng.randf_range(3.5,9.),rng)
    p+=rng.randf_range(17.,41.)

func tuft(p,h,rng):
 oval(p,h*.76,.35,Color(.17,.18,.03,.28))
 for k in range(-2,3):
  var size=h*rng.randf_range(.5,1.)
  var dx=k*size*.37
  var tail=p+Vector2(dx*.34,0)
  var end=p+Vector2(dx,-size*.85+absf(dx)*.45)
  var mid=tail.lerp(end,.57)+Vector2(-dx*.24,-size*.12)
  face(PackedVector2Array([tail-Vector2(1.3,0),mid-Vector2(1.2,0),end,mid+Vector2(1.1,0),tail+Vector2(1.,0)]),Color(.36,.45,.052,.96))
  blade_line(end,mid+Vector2(.38,.54),Color(.84,.85,.18,.85),1.0)
  blade_line(mid,tail,Color(.53,.62,.052,.87),1.15)

func stone(at,r):
 oval(at+Vector2(.3,.54),r+1.,.54,Color(.28,.18,.066,.47))
 oval(at,r,.54,Color(.68,.506,.316))
 oval(at+Vector2(-.37,-.648),r*.8,.54,Color(.92,.759,.49))

func select_ground(clay:bool):
 if not is_instance_valid(road_display):return
 var shader=preload("res://shaders/road89.gdshader") if clay else preload("res://scripts/dawn210/court_soil.gdshader")
 var soil=road_display.material
 if soil.shader==shader:return
 soil.shader=shader
 soil.set_shader_parameter("field_origin",origin)
 soil.set_shader_parameter("field_size",dim)
 soil.set_shader_parameter("earth",AssetCatalog.texture("GROUND-PAD-L1"))
