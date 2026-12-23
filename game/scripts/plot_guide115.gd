extends Node2D
# Test possible building centres, not the underlying terrain alone.
# Work in small batches; final confirmation always uses the live rule.
var samples:Dictionary={}
var queue:Array[Vector2i]=[]
var cursor:=0
var ticks:=0
var focus:=Vector2i(999,999)
var category:=""
var ignore:=""
const RADIUS:=6
const BUDGET_US:=580

func reset()->void:
	hide()
	if category.is_empty():return
	category=""
	samples.clear()
	queue.clear()
	cursor=0

func point(cell:Vector2i)->Vector2:
	return VillageLayout.project(Vector2(cell)*2.)
func show_near(world:DemoWorld,kind:String,at:Vector2,skip:String)->void:
	var anchor:=Vector2i((VillageLayout.unproject(at)*.5).round())
	var now:=Time.get_ticks_msec()
	if category!=kind or skip!=ignore:
		reset()
		category=kind
		ignore=skip
		focus=Vector2i(999,999)
	show()
	if focus!=anchor:
		focus=anchor
		queue.clear()
		cursor=0
		for cell:Vector2i in samples.keys():
			if cell.distance_squared_to(focus)>RADIUS*RADIUS:samples.erase(cell)
		for i in range(-RADIUS,RADIUS+1):
			for j in range(-RADIUS,RADIUS+1):
				var cell:=focus+Vector2i(i,j)
				if i*i+j*j<=RADIUS*RADIUS:queue.append(cell)
		queue.sort_custom(closer)
		queue_redraw()
	if cursor>=queue.size():
		if now<ticks:return
		cursor=0
	var before:=Time.get_ticks_usec()
	var dirty:=false
	for i in 8:
		var key:=queue[cursor]
		var ok:=world.placement_requirement(kind,point(key),skip).is_empty()
		if not samples.has(key) or samples[key]!=ok:
			dirty=true
			samples[key]=ok
		cursor+=1
		if cursor>=queue.size():
			ticks=now+260
			break
		if Time.get_ticks_usec()-before>BUDGET_US:break
	if dirty:queue_redraw()

func closer(a:Vector2i,b:Vector2i)->bool:
	if samples.has(a)!=samples.has(b):return not samples.has(a)
	return a.distance_squared_to(focus)<b.distance_squared_to(focus)

func _draw()->void:
	for id:Vector2i in samples:
		var pos:=point(id)
		var distance:=Vector2(id-focus).length()
		var strength:=1.-smoothstep(2.8,5.75,distance)
		if strength<=.001:continue
		var ok:bool=samples[id]
		var diamond:=PackedVector2Array([pos+Vector2.UP*29,pos+Vector2.RIGHT*58,pos+Vector2.DOWN*29,pos+Vector2.LEFT*58])
		var tile:=Color("267953") if ok else Color("a32c19")
		tile.a=(.135 if ok else .19)*strength
		draw_colored_polygon(diamond,tile)
		diamond.append(diamond[0])
		draw_polyline(diamond,Color(1.,.99,.82,.52*strength) if ok else Color(.61,.17,.08,.44*strength),1.7,true)
		if not ok and (distance>2.7 or distance<1.25):continue
		var ink:=Color(1.,.99,.89,.98*strength)
		draw_circle(pos,9.,Color(.09,.29,.23,.83*strength) if ok else Color(.53,.09,.06,.82*strength),true,-1,true)
		if ok:
			draw_circle(pos,4.5,ink,false,2.,true)
		else:
			for sign_x in [-1.,1.]:
				var d:=Vector2(sign_x*3.5,3.5)
				draw_line(pos-d,pos+d,ink,2.,true)
