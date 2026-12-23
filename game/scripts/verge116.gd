extends RefCounted
# Vector2 in lot coordinates. One visible square is two steps of VillageLayout.
static func plot(kind:String,at:Vector2)->Rect2:
	var size:=Vector2.ONE*(VillageLayout.lot_span(kind)*.5)
	return Rect2(VillageLayout.unproject(at+VillageLayout.offset_for(kind))*.5-size*.5,size)

static func band(a:Rect2,b:Rect2,tolerance:=.0001)->Rect2:
	for axis in 2:
		var other:=1-axis
		var left:=a if a.position[axis]<b.position[axis] else b
		var right:=b if left==a else a
		var gap:=right.position[axis]-left.end[axis]
		if absf(gap-1.)>tolerance:continue
		var start:=maxf(a.position[other],b.position[other])
		var end:=minf(a.end[other],b.end[other])
		if end-start<.99999:continue
		var p:=Vector2.ZERO
		var s:=Vector2.ONE
		p[axis]=left.end[axis]+gap*.5
		p[other]=start
		s[axis]=0.
		s[other]=end-start
		return Rect2(p,s)
	return Rect2()

static func aim(world:DemoWorld,kind:String,at:Vector2)->Vector2:
	if not world.model.fixed_plots():return at
	var a:=plot(kind,at)
	var keys:=OwnedBuildingUpgrades.keys(world.model)
	if world.model.chief_level()>0:keys.append("chief")
	var best:=at
	var limit:=.12
	for key in keys:
		var bld:=world.model.lookup_building(key)
		var b:=plot(bld.kind,bld.position)
		var line:=band(a,b,limit)
		if line.size==Vector2.ZERO:continue
		var axis:=0 if line.size.x==0. else 1
		var step:=Vector2.ZERO
		step[axis]=b.end[axis]+1.-a.position[axis] if a.position[axis]>b.position[axis] else b.position[axis]-1.-a.end[axis]
		if absf(step[axis])<.00001:return at
		var target:=at+(VillageLayout.AXIS_X*step.x+VillageLayout.AXIS_Y*step.y)*2.
		if world.placement_requirement(kind,target).is_empty():
			best=target
			limit=absf(step[axis])
	return best

static func plant(nature:Node2D,m:GameState)->void:
	if not m.fixed_plots():return
	var keys:=OwnedBuildingUpgrades.keys(m)
	if m.chief_level()>0:keys.append("chief")
	var boxes:Array[Rect2]=[]
	var placed:Array[Vector2]=[]
	for key in keys:
		var bld:=m.lookup_building(key)
		var a:=plot(bld.kind,bld.position)
		for b in boxes:
			var line:=band(a,b)
			if line.size==Vector2.ZERO:continue
			var total:=ceili(line.size.length()*3.1)
			var rng:=RandomNumberGenerator.new()
			rng.seed=hash(line)
			for i in total:
				var f:=(i+.5)/total
				var pos:=VillageLayout.project((line.position+line.size*f)*2.)
				pos+=Vector2(rng.randf_range(-3.,3.),rng.randf_range(-1.7,1.7))
				var tile:int=[4,7,13,6,8,12,10,14,3,1][i%10]
				var sz:=rng.randf_range(21.,25.) if tile%5!=0 else 13.
				if not nature.clear_site(pos,minf(17.,sz)):continue
				var crowded:=false
				for p in placed:
					if pos.distance_squared_to(p)<225.:crowded=true;break
				if crowded:continue
				placed.append(pos)
				nature.anchors.append([pos,sz,tile,1. if i%2==0 else -1.])
				nature.count_by_type[0 if tile%5 in [1,4] else (1 if tile%5 in [2,3] else 2)]+=1
		boxes.append(a)
	nature.set_meta("verge_count",placed.size())
