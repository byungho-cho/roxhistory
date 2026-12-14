extends RefCounted
## Two admitted workers, two depots and space for the next delivery.
static func prepare(model: GameState) -> bool:
	var s: Dictionary = model.state.duplicate(true)
	s.built=true;s.reward_claimed=true;s.chief_level=1;s.chief_position=[1098,600]
	s.resident_count=2;s.family_joined=true;s.resident_guide_seen=true
	s.family_next_at=Time.get_unix_time_from_system()+100000;s.pending_family_count=0
	s.homes=[{'uid':'h1','style':1,'claimed':true,'level':2,'position':[650,800],'cost':{'wood':20,'stone':10}}]
	s.facilities=[{'uid':'ws','kind':'wood_store','level':2,'position':[1100,1450],'cost':{'wood':20,'stone':20}}, {'uid':'ss','kind':'stone_store','level':2,'position':[1450,1450],'cost':{'wood':20,'stone':20}}]
	s.wood=50;s.stone=50
	return model.commit(s)
