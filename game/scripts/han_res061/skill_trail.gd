extends "res://scripts/han_blade_afterglow.gd"

const TRACE_TIME:=.27

func record(tick:float,stroke:int,ends:PackedVector3Array,power:float)->void:
	clock=tick
	skill=true
	while times.size()>0 and tick-times[0]>TRACE_TIME:
		times.pop_front()
		tips.pop_front()
		edges.pop_front()
		distances.pop_front()
		energy.pop_front()
		stroke_starts.pop_front()
	if stroke>0 and ends.size()==2:
		var keep:=times.size()>0 and emitting and stroke==action
		distances.append(distances[-1]+tips[-1].distance_to(ends[1]) if keep else 0.)
		stroke_starts.append(stroke_starts[-1] if keep else tick)
		times.append(tick)
		edges.append(ends[0])
		tips.append(ends[1])
		energy.append(power)
		action=stroke
	emitting=stroke>0
	ribbon.clear_surfaces()
	visible=times.size()>1
	var start:=0
	while start<times.size():
		var last:=start
		while last+1<times.size() and stroke_starts[last+1]==stroke_starts[start]:
			last+=1
		if last>start:
			_draw_stroke(start,last,TRACE_TIME)
		start=last+1
