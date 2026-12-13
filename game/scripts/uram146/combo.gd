extends RefCounted

const CLIPS := ["10_UramDouble","10_UramHeavy","10_UramRise"]
const CONTACTS := [[.32,.62],[.56],[.24,.65]]
const CUES := [["campaign_uram_right","campaign_uram_left"],["campaign_uram_heavy"],["campaign_uram_rise_left","campaign_uram_rise_right"]]
const RATE := 1.15
var bag: Array[int] = []
var mode := -1
var rng := RandomNumberGenerator.new()

func begin() -> int:
	if bag.is_empty():bag.assign([0,0,0,0,1,1,1,2,2,2])
	var options: Array[int] = []
	for i in bag.size():
		if bag[i]!=mode:options.append(i)
	mode=bag.pop_at(0 if options.is_empty() else options[rng.randi_range(0,options.size()-1)])
	return mode
