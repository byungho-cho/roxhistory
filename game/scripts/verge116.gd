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
			# Two small clumps leave a break in the middle of the shared strip.
			var length:=line.size.length()
			var rng:=RandomNumberGenerator.new()
			rng.seed=hash(line)
			var groups:=clampi(roundi(length),1,3)
			var flower_group:=rng.randi_range(0,groups-1)
			var side:=Vector2.RIGHT if line.size.x==0. else Vector2.DOWN
			var along:=line.size.normalized()
			for group in groups:
				var u:=(group+.5+rng.randf_range(-.09,.09))/groups
				var center:=line.position+line.size*u
				var flip:=1. if rng.randf()<.5 else -1.
				var offsets:=[Vector2(0.,-.075),Vector2(.22,.11),Vector2(-.24,.08)]
				var types:=[rng.randi_range(0,2)*5+(0 if group==flower_group else 1),rng.randi_range(0,2)*5+4,rng.randi_range(0,2)*5+2]
				for n in offsets.size():
					var delta:Vector2=offsets[n]*flip
					var pos:=VillageLayout.project((center+along*delta.x+side*delta.y)*2.)
					var tile:int=types[n]
					var sz:=rng.randf_range(24.,28.) if n==0 else rng.randf_range(15.,20.)
					var footprint:=minf(sz,18.)
					if not nature.clear_site(pos,footprint):continue
					var crowded:=false
					for p in placed:
						if pos.distance_squared_to(p)<170.:crowded=true;break
					if crowded:continue
					placed.append(pos)
					nature.anchors.append([pos,sz,tile,flip])
					nature.count_by_type[0 if tile%5 in [1,4] else (1 if tile%5 in [2,3] else 2)]+=1
		boxes.append(a)
	nature.set_meta("verge_count",placed.size())
