class_name WorldObjectives
extends Node2D
var world: DemoWorld
var targets := {}
func _init(owner_world: DemoWorld) -> void: world=owner_world
func _ready() -> void:
	world.model.changed.connect(refresh)
	refresh()
func refresh() -> void:
	if (world.model.built_count()>=DemoConfig.MAX_RESIDENT_HOMES): targets.clear();return
	var nodes:=world.resource_layout_view()
	for kind in ["wood","stone"]:
		if world.model.state[kind]>=20: targets.erase(kind);continue
		targets.erase(kind)
		var best: Dictionary={};var distance:=INF
		for n in nodes:
			if n.kind!=kind or world.exhausted(n): continue
			var d: float=world.player.position.distance_to(DemoConfig.point(n.position))
			var other_distance:=INF
			for other in nodes:
				if other.kind!=kind and not world.exhausted(other) and world.model.state[other.kind]<20:
					other_distance=minf(other_distance,DemoConfig.point(n.position).distance_to(DemoConfig.point(other.position)))
			if is_finite(other_distance): d+=other_distance*0.65
			if d<distance: best=n;distance=d
		if not best.is_empty(): targets[kind]=best

func focus_point() -> Vector2:
	for kind in ["wood","stone"]:
		if targets.has(kind): return DemoConfig.point(targets[kind].position)
	return world.site.position
