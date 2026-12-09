extends RefCounted
## World-space goals for the first approach only. Actor identity and combat targets
## are never reordered. Stable lateral order is taken from the preparation cells.
static func plan(center:Vector2,forward:Vector2,allies:PackedVector2Array,enemies:PackedVector2Array,standoff:float,clearance:float)->Dictionary:
	var axis:=forward.normalized() if not forward.is_zero_approx() else Vector2.RIGHT
	var side:=axis.orthogonal()
	# Read top-to-bottom consistently in the projected battlefield.
	if side.y<0.:side=-side
	var answer:={"allies":PackedVector2Array(),"enemies":PackedVector2Array()}
	for team in ["allies","enemies"]:
		var feet:PackedVector2Array=allies if team=="allies" else enemies
		var order:=range(feet.size())
		order.sort_custom(func(a,b):return feet[a].dot(side)<feet[b].dot(side))
		var goals:=PackedVector2Array();goals.resize(feet.size())
		for lane in order.size():
			var lateral:=(float(lane)-float(order.size()-1)*.5)*clearance
			goals[order[lane]]=center+axis*standoff*.5*(-1. if team=="allies" else 1.)+side*lateral
		answer[team]=goals
	return answer
