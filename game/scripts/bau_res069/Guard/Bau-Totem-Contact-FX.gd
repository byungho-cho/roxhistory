extends Node2D
## Positions and distances are in the review viewport's pixel coordinates.
var origin := Vector2.ZERO
var forward := Vector2.RIGHT
var age := -1.0
var parried := false

func present(at: Vector2, direction: Vector2, seconds_since_hit: float, success: bool) -> void:
 origin = at
 forward = direction.normalized()
 age = seconds_since_hit
 parried = success
 queue_redraw()

func arc_points(radius: float, half_angle: float) -> PackedVector2Array:
 var pts := PackedVector2Array()
 for i in 41:
  var angle := lerpf(-half_angle, half_angle, i / 40.0)
  pts.append(origin + forward * (radius * cos(angle)) + forward.orthogonal() * (radius * .86 * sin(angle)))
 return pts

func _draw() -> void:
 var duration := .58 if parried else .22
 if age < 0.0 or age >= duration: return
 var t := age / duration
 var fade := pow(1.0-t, 1.6)
 var glow := Color(1.0,.23,.025)
 var core := Color(1.0,.87,.52)
 var pulse := exp(-5.8*t)
 for i in range(9,0,-1):
  draw_circle(origin,1.5+i*(1.6 if parried else .8),Color(glow,.14*pulse))
 draw_circle(origin,1.7+3.0*pulse,Color(core,pulse))
 if parried:
  var flare := pow(1.-t,3.)
  var peak := origin+forward*(11.+26.*(1.-pow(1.-t,2.)))
  var normal := forward.orthogonal()
  var tongue := PackedVector2Array([origin-forward*3., origin+normal*5.*flare, peak, origin-normal*5.*flare])
  draw_colored_polygon(tongue,Color(glow,.90*flare))
  draw_line(origin,peak,Color(core,.92*flare),1.+2.*flare,true)
  for layer in 2:
   var delay := layer * .095
   if age < delay: continue
   var u := clampf((age-delay)/(duration-delay),0.,1.)
   var points := arc_points(6.+(46.-10.*layer)*(1.-pow(1.-u,2.)),1.05+.23*u)
   var strength := (1.-u)*(1.-u)
   draw_polyline(points,Color(glow,.61*strength),8.*strength+1.,true)
   draw_polyline(points,Color(core,.92*strength),1.+2.*strength,true)
 for i in (10 if parried else 4):
  var spread := lerpf(-1.32,1.32,(i+.5)/(10. if parried else 4.))
  var dir := forward.rotated(spread)
  var distance := (8.+(i*13%27))*(1.-pow(1.-t,2.))*(1.35 if parried else .5)
  var tip := origin + dir*distance + Vector2.DOWN*9.*t*t
  draw_line(tip-dir*(2.+7.*fade),tip,Color(core,fade),1.+fade,true)
