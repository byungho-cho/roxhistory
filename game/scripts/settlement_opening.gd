extends Node2D

# Close banks part first, higher ones linger near the edge. Touch passes through.
var view:Control
var time:=0.0
const BANKS:=[
	[VillageEntry.BANK_A,Vector2(.25,.13),Vector2(-.21,-.27),.87,-.11],
	[VillageEntry.BANK_B,Vector2(.75,.22),Vector2(1.24,-.19),.82,.08],
	[VillageEntry.PUFF,Vector2(.08,.46),Vector2(-.48,.34),.64,-.16],
	[VillageEntry.BANK_A,Vector2(.32,.73),Vector2(-.31,1.20),.97,.05],
	[VillageEntry.BANK_B,Vector2(.77,.67),Vector2(1.31,1.17),1.01,-.16],
	[VillageEntry.PUFF,Vector2(.94,.39),Vector2(1.48,.55),.55,.07],
	[VillageEntry.WISP,Vector2(.48,.41),Vector2(.85,-.21),.85,-.18],
]

func _draw() -> void:
	var viewport_size:=view.size
	draw_rect(Rect2(Vector2.ZERO,viewport_size),Color(.76,.89,.97,.73*(1-smoothstep(.0,.55,time))))
	for i in BANKS.size():
		var data:Array=BANKS[i]
		var tex:Texture2D=data[0]
		var u:=smoothstep(0.0,.82+.07*(i%4),time)
		var p:Vector2=data[1].lerp(data[2],u)*viewport_size
		var extent:=tex.get_size()*(float(data[3])*viewport_size.length()/tex.get_width())
		draw_set_transform(p,float(data[4]))
		draw_texture_rect(tex,Rect2(-extent*.5,extent),false,Color(1,1,1,(1-smoothstep(.26,.98,time))*(.55 if i==6 else .95)))
	draw_set_transform(Vector2.ZERO)
