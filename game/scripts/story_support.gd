extends Node2D

# One autonomous mid-fight cast. This node never joins units, HUDs or target selection.
var hero: String
var started := -1.
var applied := false
var portrait: Texture2D
var impact := Vector2.ZERO
var point := Vector2.ZERO
var age := 0.
const WARD_SECONDS = 5.
const CAST = .48

func _ready():
	z_index = 600
	name = "GuestSupport"
	portrait = load("res://assets/ui/hunt-roster-00110/"+hero+"_roster.png")
	hide()

func advance(b):
	if b.ended or not b.story_outcome.is_empty():
		hide()
		return
	var boss = b.units[b.ally_slots]
	if started<0:
		if boss.hp<=0 or boss.hp*2>boss.max_hp:return
		started=b.elapsed
		point=b.units[0].feet+Vector2(-30,-108)
		show()
	age=b.elapsed-started
	if not applied and age>=CAST:
		applied=true
		impact=boss.feet
		if hero=="gahui":
			for i in b.ally_slots:
				var ally=b.units[i]
				if ally.hp>0:ally.guest_shield=b.elapsed+WARD_SECONDS
		else:
			# Story guest only. Same guard and x2 break rules as the party.
			var amount=mini(int(HeroGrowth.stats_at("bau",13).skill),maxi(1,floori(boss.max_hp*.05)))
			for j in range(b.ally_slots,b.units.size()):
				if b.units[j].hp>0:b._subtract_hp_and_show(j,amount,-1,true)
	if age>CAST+(WARD_SECONDS if hero=="gahui" else 1.1):hide()
	if visible:queue_redraw()

func _process(_dt):
	if visible and (get_parent().ended or not get_parent().story_outcome.is_empty()):hide()

func _draw():
	var b=get_parent()
	var color=Color("87eeff") if hero=="gahui" else Color("ffa25b")
	var alpha=smoothstep(0.,.18,age)*(1.-smoothstep(.98,1.42,age))
	if alpha>0.:
		var at=point+Vector2(0,20*(1.-alpha))
		draw_circle(at,30,Color(.08,.07,.06,.86*alpha))
		draw_arc(at,30,0,TAU,56,Color(color,alpha),2.,true)
		draw_texture_rect(portrait,Rect2(at-Vector2(25,25),Vector2(50,50)),false,Color(1,1,1,alpha))
		var text="가희 · 보호막" if hero=="gahui" else "바우 · 광역 지원"
		draw_string(FigmaArt.BODY,at+Vector2(-76,-34),text,HORIZONTAL_ALIGNMENT_CENTER,152,17,Color(color,alpha))
	if not applied:return
	var t=age-CAST
	if hero=="gahui":
		for j in b.ally_slots:
			var ally=b.units[j]
			if ally.hp<=0 or b.elapsed>=ally.get("guest_shield",0.):continue
			var at=ally.feet-Vector2(0,38)
			var a=1.-smoothstep(WARD_SECONDS-.5,WARD_SECONDS,t)
			var radius=49.+6.*sin(minf(1.,t*2.)*PI)
			draw_circle(at,radius,Color(color,.09*a))
			for w in [8.,3.,1.4]:draw_arc(at,radius,0,TAU,64,Color(color,a*.95/w),w,true)
			draw_arc(at,radius-5.,PI+t*2.,PI+t*2.+.85,18,Color(.9,1,1,.84*a),2.,true)
	else:
		var r=smoothstep(0.,.57,t)
		var a=1.-smoothstep(.17,.85,t)
		draw_set_transform(impact,0.,Vector2(1,.43))
		for w in [23.,10.,2.]:draw_arc(Vector2.ZERO,12.+r*137.,0,TAU,64,Color(color,a*2./w),w,true)
		draw_set_transform(Vector2.ZERO)
		for i in 28:
			var v=Vector2.from_angle(i*2.4)
			var p=impact+Vector2(v.x,v.y*.43)*r*(58+64*absf(sin(i*8.)))-Vector2(0,absf(sin(i*23.))*89.*sin(PI*r))
			draw_line(p,p+Vector2(3*v.x,12*a),Color(color,a),3.,true)
