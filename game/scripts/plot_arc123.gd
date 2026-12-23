extends RefCounted
# Only plot geometry and fixed HUD controls can displace the placement arc.
var anchor:=Vector2.INF
var saved:=Vector2.ZERO
var lower:=false
var window:=Rect2()
var size:=Vector2.ZERO
var last_zoom:=-1.
var last_roof:=-INF

static func clearance(factor:float)->float:
	return lerpf(20.,4.,smoothstep(DemoPlayer.MIN_ZOOM,DemoPlayer.MAX_ZOOM,factor))

func avoid(app:Node,pad:Rect2,above:float,foot:float,preferred:bool,space:Rect2,extent:Vector2)->Vector2:
	var center:=pad.get_center()
	var zoom:float=app.world.player.zoom_factor
	if anchor.distance_squared_to(center)<.25 and space==window and size==pad.size and is_equal_approx(zoom,last_zoom) and absf(last_roof-above)<.25:return saved
	anchor=center
	window=space
	size=pad.size
	last_zoom=zoom
	last_roof=above
	var radar:Rect2=app.chrome.minimap_hit_rect()
	var gps:Rect2=app.chrome.gps_rect()
	var best:=INF
	var unit_size:=ConstructionHudArt.UNIT
	var radius:=22.5*unit_size
	var left:=space.position.x+4.
	var right:=maxf(left,space.end.x-extent.x-4.)
	var centered:=clampf(center.x-extent.x*.5,left,right)
	var gap:=clearance(zoom)
	# Inner pair hugs the roof or south tip. The outer pair can sit on the
	# colored guide, but must leave the diamond itself available to drag.
	for flip in [false,true]:
		var down:bool=not preferred if flip else preferred
		var buttons:=[Vector2(34.5,36.5 if down else 68.5),Vector2(81.5,70.5 if down else 34.5),Vector2(145.5,68.5 if down else 36.5),Vector2(194.5,34.5 if down else 70.5)]
		for x in [centered,clampf(radar.position.x-extent.x-5.,left,right),clampf(gps.position.x-extent.x-5.,left,right),clampf(right-94.,left,right)]:
			var y:=foot+gap-46.*unit_size if down else above-gap-59.*unit_size
			for c in buttons:
				var dx:=maxf(0.,absf(x+c.x*unit_size-center.x)-radius)
				var tip:=minf(dx*pad.size.y/maxf(1.,pad.size.x),pad.size.y*.5)
				if down:
					y=maxf(y,pad.end.y-tip+3.-c.y*unit_size+radius)
				else:
					y=minf(y,pad.position.y+tip-3.-c.y*unit_size-radius)
					# A clamped outer button may now be directly over the ridge.
					if dx<18.:y=minf(y,above-3.-c.y*unit_size-radius)
			var wanted:=Vector2(x,y)
			var pos:=ConstructionHudArt.place_group(app,Vector2(x,maxf(y,space.position.y)),extent).round()
			var score:=absf(pos.x-centered)+(1. if flip else 0.)+maxf(0.,absf(wanted.y-pos.y)-.51)*8.
			for c in buttons:
				var p:Vector2=pos+c*unit_size
				if p.distance_to(radar.get_center())<radius+radar.size.x*.5+4. or gps.grow(radius+3.).has_point(p):score+=1000.
			if score<best:
				best=score
				saved=pos
				lower=down
			if best<=.51:return saved
	return saved
