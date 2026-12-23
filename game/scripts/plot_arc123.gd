extends RefCounted
# Pick once on release. A walking resident must never move the target under a finger.
var anchor:=Vector2.INF
var saved:=Vector2.ZERO
var lower:=false
var window:=Rect2()
var size:=Vector2.ZERO

func avoid(app:Node,pad:Rect2,above:float,foot:float,preferred:bool,space:Rect2,extent:Vector2)->Vector2:
	var center:=pad.get_center()
	if anchor.distance_squared_to(center)<4. and space==window and size==pad.size:return saved
	anchor=center
	window=space
	size=pad.size
	var obstacles:Array[Rect2]=[]
	var w:DemoWorld=app.world
	var keys:=OwnedBuildingUpgrades.keys(app.model)
	if app.model.chief_level()>0:keys.append("chief")
	for key in keys:
		var sprite:=w.building_sprite(key)
		if not is_instance_valid(sprite) or not sprite.texture or not sprite.is_visible_in_tree():continue
		if sprite.get_global_transform_with_canvas().origin.distance_squared_to(center)>480.*480.:continue
		var box:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
		obstacles.append(box.grow(-minf(6.,box.size.x*.1)))
	var zoom:=clampf(w.get_global_transform_with_canvas().x.length(),.5,1.5)
	for unit in [w.player]+w.residents:
		if not is_instance_valid(unit) or not unit.is_visible_in_tree():continue
		var at:Vector2=unit.get_global_transform_with_canvas().origin
		if at.distance_squared_to(center)<380.*380.:
			obstacles.append(Rect2(at-Vector2(25.,95.)*zoom,Vector2(50.,100.)*zoom))
	var radar:Rect2=app.chrome.minimap_hit_rect()
	var gps:Rect2=app.chrome.gps_rect()
	var best:=INF
	var unit_size:=ConstructionHudArt.UNIT
	var radius:=22.5*unit_size
	for flip in [false,true]:
		var down:bool=not preferred if flip else preferred
		var y:=foot+2. if down else maxf(above-extent.y+8.,space.position.y)
		if flip and (y+extent.y>space.end.y or (not down and y+extent.y-14.>above)):continue
		var right:=space.end.x-94.-extent.x
		var left:=space.position.x+8.
		for shift in [0.,-.12,.12,-.22,.22,-.31,.31]:
			var x:=clampf(center.x+extent.x*(shift-.5),left,maxf(left,right))
			var pos:=ConstructionHudArt.place_group(app,Vector2(x,y),extent).round()
			var score:=absf(pos.x+extent.x*.5-center.x)*.45+(27. if flip else 0.)
			for c in [Vector2(34.5,36.5 if down else 68.5),Vector2(81.5,70.5 if down else 34.5),Vector2(145.5,68.5 if down else 36.5),Vector2(194.5,34.5 if down else 70.5)]:
				var p:Vector2=pos+c*unit_size
				if p.distance_to(radar.get_center())<radius+radar.size.x*.5+4. or gps.grow(radius+3.).has_point(p):
					score+=500.
				for box in obstacles:
					var dist:=p.distance_to(p.clamp(box.position,box.end))
					score+=maxf(0.,radius+4.-dist)*3.
			if score<best:
				best=score
				saved=pos
				lower=down
			if best<.5:return saved
	return saved
