extends RefCounted
# Lane -3..3, with the centre and former two flank directions retained.
const ANGLE_STEP:=17.
const TRAVEL_TIME:=1.025
static func progress(lane:float, age:float) -> float:
	return (age-absf(lane)*.009)/TRAVEL_TIME
static func ground(lane:float,t:float,at:Vector3,enemy:Vector3) -> Vector3:
	var side:=minf(absf(lane)*.5,1.)
	var old_end:=at.distance_to(enemy)*(.91-.15*side)
	var start:=.09
	var direction:=(enemy-at).normalized().rotated(Vector3.UP,deg_to_rad(lane*ANGLE_STEP))
	var u:=clampf(t,0.,1.)
	var progress:=u+.22*u*(1.-u)
	return at+direction*(start+5.*(old_end-start)*progress)

# Keep the launch pose fixed; shorten the ground-plane range before the flash.
static func shield_ground(lane:int,t:float,origin:Vector3,enemy:Vector3) -> Vector3:
	var previous:=ground(lane,t,origin,enemy)
	var scale_at_t:=lerpf(1.,.70,smoothstep(0.,.66,t))
	return origin.lerp(previous,scale_at_t)
