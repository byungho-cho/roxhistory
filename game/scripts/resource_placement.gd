class_name ResourcePlacement
extends RefCounted
## Seeded placement independent of the renderer, with reserved future build sites.
static func plots_for(model:GameState)->Array:
	var plots:=VillageLayout.reservations(model)
	var keys:=OwnedBuildingUpgrades.keys(model)
	if model.chief_level()>0:keys.append("chief")
	for key in keys:
		var building:=model.lookup_building(key)
		if building.is_empty():continue
		var kind:String=building.kind
		plots.append({"at":building.position+VillageLayout.offset_for(kind),"span":VillageLayout.lot_span(kind)})
	return plots

# A 4x4 opening is eight internal steps across. Check each diamond, not the village bounding box.
static func fits_clearing(at:Vector2,plots:Array)->bool:
	for plot in plots:
		var d:Vector2=(at-plot.at).abs()
		if d.x+2*d.y<32*(8+int(plot.span)):return false
	return true

static func clear(at:Vector2,level:int,occupied:Array=[],reserved:Array=[],plots:Array=[])->bool:
	if not VillageBounds.rect_for_level(level).grow(-130).has_point(at):return false
	if not fits_clearing(at,plots):return false
	for home in reserved:
		if at.distance_to(home+Vector2(0,-40))<240:return false
	for point in occupied:
		if at.distance_to(point)<165:return false
	# Reserve the legacy river and its north bank, even on ground-only artwork.
	if at.x<470 and at.y<440:return false
	return true

static func generate(seed_value:int,level:int,count:int,occupied:Array=[],reserved:Array=[],plots:Array=[])->Array[Vector2]:
	var rng:=RandomNumberGenerator.new();rng.seed=seed_value
	var rect:=VillageBounds.rect_for_level(level).grow(-130)
	var taken:=occupied.duplicate();var result:Array[Vector2]=[]
	for attempt in 10000:
		if result.size()>=count:break
		var at:=Vector2(rng.randf_range(rect.position.x,rect.end.x),rng.randf_range(rect.position.y,rect.end.y))
		if not clear(at,level,taken,reserved,plots):continue
		result.append(at);taken.append(at)
	return result
