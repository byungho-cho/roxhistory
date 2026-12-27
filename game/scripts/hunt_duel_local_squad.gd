extends Node2D

const HanBasicClock := preload("res://scripts/han137/tempo.gd")

signal lesson_cast(slot:int,key:String)
signal skill_started(hero: String, move: String, cost: int)
var auto_skills := false
# Free hunts only. One ordinary cast per team beat. Portrait inputs stay manual.
const AutoMastery = preload("res://scripts/auto_mastery158.gd")
const ASSIST_INTERVAL := 6.0
const ASSIST_RECOVERY := 11.0
var assist_due := ASSIST_INTERVAL
var assist_slot := 0
var assist_count := 0
# Received damage under intact guard. One table per encounter, shared by all parties.
const GUARD_TAKEN := {5:.72, 10:.59, 15:.30, 20:.34, 25:.24, 30:.24, 35:.60, 40:.55, 45:.60, 50:.55, 55:.62, 60:.60}
const EarlyCurve = preload("res://scripts/hunt_early_curve.gd")
var easy_boss := false
var retry_charge := false
var partial_until := -1.
var armor_broken := false
var break_contact := false
var break_until := -1.
var brace_until := -1.
var resolved_charge := -1
var boss_guard := 1.0

# Shared by solo bosses. Apply the bonus once on Uram's counter, after scaling.
const FRACTURE_BONUS := .05

func _parry_feedback_enabled() -> bool:
	# Include the teaching boar without changing fixed formation or AUTO policy.
	return _free_hunt() or story_encounter.get("number",0) == 5

func _break_power() -> float:
	return 2.0

func _resolve_armor(blocked: bool) -> void:
	if boss_guard >= 1. or charge_count == resolved_charge: return
	resolved_charge = charge_count
	retry_charge = easy_boss and not blocked
	if blocked:
		partial_until = -1.
		armor_broken = true
		break_contact = true
		break_until = elapsed + (8.0 if int(story_encounter.number)%10 == 0 else 7.0)
		brace_until = -1.
	else:
		break_contact = false
		brace_until = elapsed + (EarlyCurve.BRACE if easy_boss else (5.0 if int(story_encounter.number)%10 == 0 else 3.0))

func _armor_multiplier() -> float:
	if elapsed < break_until: return _break_power()
	if _spent_guard(): return 1.0
	var value := .80 if armor_broken else boss_guard
	if easy_boss:
		if _exhausted(): value=maxf(value,boss_guard+.08)
		if elapsed < partial_until: return value + (1.0-value)*EarlyCurve.WEAKEN
		return value*.8 if elapsed < brace_until else value
	if stone.is_empty() and int(story_encounter.number) in [35,40,45,50,55,60]:
		if _exhausted():return minf(1.,boss_guard+.12)
		return value*.80 if elapsed < brace_until else value
	if _exhausted():
		# Leave a narrow finish for a support party after the chief spends all three specials.
		if story_encounter.number == 45: return .40
		if story_encounter.number == 50: return .43
		return maxf(.32, boss_guard + .08)
	return value * .5 if elapsed < brace_until else value

func _spent_guard() -> bool:
	return boss_guard < 1. and resolved_charge >= int(story_encounter.get("charges",3)) and elapsed >= maxf(brace_until,break_until) and float(story_encounter.seconds) - battle_elapsed() <= 15.

func _exhausted() -> bool:
	return boss_guard < 1. and resolved_charge >= int(story_encounter.get("charges", 3)) and elapsed >= brace_until and not armor_broken

# Free-hunt 15.6. A cast ticket is scoped to one attack, not a period of invulnerability.
var guard_serial := 0
var guard_stop := 0.0
var parry_impact_time := -100.
var recoil_axis := Vector2.RIGHT
var boss_impact := false
var manual_window := -1
var missed_openings := 0
var missed_sp := 0
var sp_warning := -1
var assist_used := false
var break_cast := false
var break_seen := false

# The guard belongs to the actual primary combatant, never to escorts.
func _armored_target(slot:int) -> bool:
	return slot == ally_slots and boss_guard < 1. and stone.is_empty()

# Display only. No displacement of feet, rings, aim or attack clocks.
func _small_contact(u:Dictionary, view:Node2D) -> void:
	var age := input_seconds - float(u.get("tap_at",-10.))
	if age < 0. or age >= .155 or u.move in ["skill","death"] or effect_level >= 2: return
	var strength := 1. if effect_level==0 else .55
	var weight:=int(u.get("tap_grade",0))
	var exposed:=bool(u.get("tap_exposed",false))
	var gleam := (1.-smoothstep(.012,.083+.017*weight,age))*strength
	var highlight := Vector3(.22,.16,.09) if not exposed else Vector3(.17,.30,.22)
	highlight *= gleam*(1.+.28*weight)
	view.modulate *= Color(1.+highlight.x,1.+highlight.y,1.+highlight.z)
	if u.move in ["idle","walk","run","attack"] and not u.has("close_basic_impulse") and u.get("visual_offset",Vector2.ZERO)==Vector2.ZERO:
		var impulse := smoothstep(0.,.035,age)*(1.-smoothstep(.035,.155,age))
		var reach:=2.5+weight*.85
		if _armored_target(int(u.slot)):reach=1.45+weight*.55
		view.position += Vector2(u.tap_dir)*(reach*strength*impulse)

# Restrained ground crescent on confirmed boss death. No full-screen pass.
func _boss_coda() -> void:
	if story_outcome!="win" or not _armored_target(last_defeated_prey) or han_cinema_active(): return
	var u := units[last_defeated_prey]
	# The low arc follows the portrait dissolve, within the original victory hold.
	var age := _effect_clock()-float(u.get("story_death_at",-10.))
	if prepared_special!=null and prepared_special.close_title:age-=.53
	if age<0. or age>=.36 or input_seconds-parry_impact_time < .72: return
	var p:Vector2=u.story_death_point
	var opacity := (1.-smoothstep(.025,.36,age))*(1. if effect_level==0 else .5)
	var radius := 18.+78.*(1.-pow(1.-age/.36,3.))
	for k in 2:
		var pts := PackedVector2Array()
		for j in 21:
			var a := .2+PI*k+(PI-.40)*j/20.
			pts.append(p+Vector2(cos(a),.37*sin(a))*radius)
		paint.draw_polyline(pts,Color("dc923b",opacity*.19),5.,true)
		paint.draw_polyline(pts,Color("ffdf9e",opacity*.80),1.5,true)


# Real-time presentation. The strike is already confirmed when this starts.
func parry_offset() -> Vector2:
	var t := input_seconds - parry_impact_time
	if not boss_impact or t<0. or t>=.23 or ended or input_paused or effect_level>=2 or han_cinema_active():return Vector2.ZERO
	var envelope := 1.-smoothstep(.008,.23,t)
	var force := -sin(t*54.)*5.2
	var side := sin(t*73.)*1.32
	return (recoil_axis*force+recoil_axis.orthogonal()*side)*envelope*(1. if effect_level==0 else .42)

# Integral of a .38x hold, then smooth recovery. Independent of render FPS.
func _parry_time_loss(t:float)->float:
	var x := clampf(t-.09,0.,.25)
	var u := clampf((x-.06)/.19,0.,1.)
	return .62*(x-.19*(u*u*u-.5*u*u*u*u))

var guard_note := ""
var guard_note_until := -1.
var guard_fx: Node2D
const Pulse156 = preload("res://scripts/parry_pulse_156.gd")

func _guard_time(source: int) -> float:
	return float(units[source].contact)-float(units[source].age)

var result_guard_log: Array[String] = []

func _guard_result(i:int, ok:bool) -> void:
	if not _parry_feedback_enabled(): return
	var source := units[i]
	var u := units[1]
	if ok:
		guard_note = "패링 성공"
		guard_stop = .09
		parry_impact_time = input_seconds
		boss_impact = _armored_target(i)
		if boss_impact and elapsed<break_until:break_seen=true
		recoil_axis = Vector2(u.feet).direction_to(source.feet)
		pose_transition = true
		if is_instance_valid(guard_fx):
			var pos := Vector2(u.feet)+Vector2(0,-41)+Vector2(u.feet).direction_to(source.feet)*27.
			guard_fx.strike(pos,input_seconds,hud_sound_enabled,effect_level,Vector2(u.feet).direction_to(source.feet),boss_impact)
	elif u.get("parry_try",-1) == source.get("parry_id",-2):
		guard_note = str(u.get("parry_error",""))
	else:
		guard_note = ""
		var serial := int(source.get("parry_id",-2))
		if not auto_skills and serial>=0 and u.hp>0:
			if serial == manual_window: missed_openings+=1
			elif serial == sp_warning and u.sp+.000001<3.: missed_sp+=1
	if not guard_note.is_empty() and not auto_skills: result_guard_log.append(guard_note)
	guard_note_until = input_seconds + (1.0 if ok else 1.12)
	if u.get("parry_try",-1) == source.get("parry_id",-2):
		u.erase("parry_try")
		u.erase("parry_error")

func _valid_guard(i:int, key:String, u:Dictionary) -> bool:
	if u.move!="chain" or bool(u.get("uram_ultimate_active",false)): return false
	if key!="skill" and _scheduled_charge_stage():return false
	if _parry_feedback_enabled() and local_melee_polish and uram_res072 != null and key=="skill":
		var source:=units[i]
		return (source.hp>0 and source.move=="skill" and source.victim==1
			and int(u.get("guard_source",-1))==i and not u.get("guarded",false)
			and u.get("parry_try",-1)==source.get("parry_id",-2) and u.get("parry_error","")=="")
	return u.age>URAM_GUARD_LATEST and u.age<minf(URAM_GUARD_EARLIEST,u.actor.duration) and (not local_melee_polish or (not bool(u.get("guarded",false)) and int(u.get("guard_source",-1))==i))

var link_banner: Control
var link_notice := ""
var link_until := -1.0
var assist_seen := false
var taunt_cast := false

func _suggest_taunt() -> bool:
	if auto_skills or taunt_cast or charge_count > 0 or story_encounter.get("number",0) not in [44,48,49]:
		return false
	var t := battle_elapsed()
	return t >= 2.0 and t < 7.0 and _free_to_cast(1) and story_allows(1,"skill") and story_allows(1,"chain") and float(units[1].get("uram_splash_stun_until",0.)) <= elapsed


func _signal_link(message: String, seconds: float) -> void:
	if not _free_hunt(): return
	link_notice = message
	link_until = input_seconds + seconds

func _guide_link() -> void:
	if auto_skills:assist_used=true
	if not (stag_practice or _parry_feedback_enabled()) or not is_instance_valid(hud_parent): return
	if not is_instance_valid(link_banner):
		link_banner = Control.new()
		link_banner.name = "HuntManualLink"
		link_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_parent.add_child(link_banner)
		link_banner.draw.connect(_paint_link)
	if _uses_skill_assist() and auto_skills != assist_seen:
		assist_seen = auto_skills
		if not chain_window.active() and link_until < input_seconds:
			var notice := "AUTO   일반 스킬 보조   ·   패링은 직접"
			if _scheduled_boss():
				notice = ("AUTO Lv.%d" % mastery) + "   ·   길게 눌러 숙련도 보기"
			_signal_link(notice if auto_skills else "직접 조작", 2.6 if auto_skills else 1.0)
	var message := link_notice if input_seconds < link_until else ""
	var hot := false
	var armor_notice := 0
	var source := _pending_uram_skill()
	var enabled := source>=ally_slots and story_allows(1,"chain")
	var left := _guard_time(source) if enabled else -1.
	var current := int(units[source].get("parry_id",-2)) if enabled else -2
	var attempting: bool = enabled and units[1].get("parry_try",-1)==current
	var can_press: bool = enabled and not attempting and not chain_window.active() and _role_ready(&"uram") and _free_to_cast(1)
	var valid: bool = can_press and _squad_guard_candidate()==source
	if not is_instance_valid(guard_fx) and huds.size()>1 and story_allows(1,"chain"):
		guard_fx=Pulse156.new()
		guard_fx.setup(self,huds[1])
	if is_instance_valid(guard_fx):guard_fx.sync(self,left,current,can_press,valid)
	if not chain_window.active():
		if enabled:
			message = ""
			if not attempting and left>URAM_GUARD_LATEST:
				if can_press:
					hot = valid
					message = ("실전 연습  ·  지금 패링!" if stag_practice else "지금 패링!") if hot else "패링 준비"
				elif units[1].get("parry_credit",-1)==charge_count and _pending_uram_skill()==source and units[1].sp+.000001>=1.:
					message = "도발 연계  ·  패링 준비"
				elif units[1].sp+.000001<3.:
					# Avoid a split-second SP warning when the gauge will fill before the window.
					var recharge := SkillCharge.remaining_seconds(units[1].sp, 3.)
					var ready_soon: bool = story_encounter.get("number",0) in [44,48,49] and recharge <= .35 and recharge < left - URAM_GUARD_EARLIEST
					message = "패링 준비" if ready_soon and _free_to_cast(1) else "패링   ·   3 SP 필요"
		elif input_seconds<guard_note_until and not guard_note.is_empty():
			message = guard_note
	if not enabled and not chain_window.active() and input_seconds < team_focus.notice_until and (message.is_empty() or message.begins_with("AUTO")):
		message = team_focus.notice
	if not enabled and not chain_window.active() and river351!=null and river351.watching(river351.owner_slot) and units[1].hp>0 and units[1].sp+.000001>=2. and _free_to_cast(1) and _taunt_target_for_uram()==river351.owner_slot:
		var name_352:String={"hangyeol":"한결","han":"한결","saebom":"새봄","bau":"바우","gahui":"가희"}.get(str(units[river351.mark].id),"아군")
		message = name_352+" 피격 위기  ·  우람 도발"
	elif message.is_empty() and not chain_window.active() and not enabled and _suggest_taunt():
		message = "우람으로 먼저 도발하세요" if units[1].sp + .000001 >= 2. else "도발 2 SP   ·   패링 3 SP"
	if boss_guard < 1. and units[ally_slots].hp > 0:
		if message.is_empty() and not chain_window.active() and not enabled:
			if elapsed < break_until:
				armor_notice = 1
				message = "방어 붕괴    피해 ×%s    %.1f초" % [str(_break_power()).trim_suffix(".0"), break_until - elapsed]
				hot = true
			elif elapsed < brace_until:
				armor_notice = -1
				message = "보스 방어 강화    %.1f초" % (brace_until - elapsed)
			elif elapsed < partial_until and not _spent_guard():
				message = "철벽 약화    %.1f초" % (partial_until - elapsed)
			elif _spent_guard() and float(story_encounter.seconds) - battle_elapsed() > 12.:
				message = "기력 소진    방어 해제"
			elif _exhausted() and elapsed < brace_until + 1.6:
				message = "지침    방어 약화"
			elif battle_elapsed() > 3. and battle_elapsed() < 6.:
				if units[1].hp > 0:
					message = "패링으로 철벽을 깨세요"
				elif boss_guard < 1.:
					message = "특수 공격 소진 후 방어 약화"
	if chain_window.active() and input_seconds<guard_note_until: message=guard_note
	# Let the second beat announce the damage window even during a chain.
	if boss_impact and elapsed<break_until and not enabled and units[ally_slots].hp>0 and guard_note=="패링 성공" and (message=="패링 성공" or message.is_empty()):
		if input_seconds-parry_impact_time>=.68 or input_seconds>=guard_note_until:
			armor_notice=1
			message="방어 붕괴"
			hot=true
	link_banner.visible = not message.is_empty() and not ended and not input_paused and not story_controls_locked()
	if link_banner.visible:
		# Party controls follow the bottom safe edge. Mirror that offset for the header.
		var bottom := hud_parent.get_parent().get_parent() as Control
		# Share the metal tip of the VS crest, keeping the clock and unit plates clear.
		var row_y := 91.0 if armor_notice != 0 else 94.0
		link_banner.position = Vector2(480., row_y - 2. * bottom.position.y if bottom else row_y)
		link_banner.set_meta("armor_notice", armor_notice)
		var wait_mark: bool = message=="패링 준비" and enabled and not attempting and not chain_window.active() and left>=URAM_GUARD_EARLIEST and units[source].get("delayed_blow",false)
		if wait_mark and message=="패링 준비":message="모아치기  ·  대기"
		link_banner.set_meta("wait_mark",wait_mark)
		if not auto_skills and current>=0 and not attempting:
			if valid and message=="지금 패링!":manual_window=current
			elif message=="패링   ·   3 SP 필요" and _free_to_cast(1) and left>URAM_GUARD_LATEST and left<URAM_GUARD_EARLIEST:sp_warning=current
		link_banner.set_meta("copy",message)
		link_banner.set_meta("hot",hot)
		link_banner.queue_redraw()

func _paint_link() -> void:
	var c := link_banner
	var copy := str(c.get_meta("copy",""))
	var hot := bool(c.get_meta("hot",false))
	var face := CHARGE_INK.typeface(800)
	var armor := int(c.get_meta("armor_notice",0))
	if armor != 0:
		_paint_armor_notice(c, face, armor > 0)
		return
	var success := copy.begins_with("패링 성공")
	var mistake := copy.begins_with("조금 ")
	var size_px := 17 if hot or success else (16 if c.get_meta("wait_mark",false) else 15)
	var text_width := ceilf(face.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x)
	var extra := 0.
	var marked := bool(c.get_meta("wait_mark",false))
	var signal_copy := marked or copy=="패링 준비" or copy=="지금 패링!" or success or mistake
	var show_stamp := signal_copy
	if show_stamp:extra += 21.
	var w := (text_width + extra) * .5 + 21.
	var tint := Color("ffda83") if hot else Color("94dbef")
	var panel := Color("563019",.98) if hot else Color("0c1d2a",.94)
	if copy=="지금 패링!":
		panel=Color("074659")
		tint=Color("87faff")
	if success:
		tint = Color("8dffe9")
		panel = Color("093c41")
	elif mistake:
		tint = Color("ffb489")
		panel = Color("482323")
	elif marked:
		panel=Color("302015",.97)
		tint=Color("ffc96c")
	elif copy=="패링 준비":
		tint=Color("f2ca83")
	var pts := PackedVector2Array([Vector2(-w,0),Vector2(12-w,-15),Vector2(w-12,-15),Vector2(w,0),Vector2(w-12,15),Vector2(12-w,15)])
	if signal_copy:
		for sign_x in [-1,1]:
			var x := float(sign_x)*w
			c.draw_line(Vector2(x,0),Vector2(x+sign_x*14,0),Color(tint,.74),1.,true)
			c.draw_circle(Vector2(x+sign_x*15,0),1.8,tint,true,-1.,true)
		c.draw_polyline(pts,Color("170f0b",.35),5.,true)
	c.draw_colored_polygon(pts,panel)
	if marked:
		var o := Vector2(28.-w,0.)
		var gold := Color("ffdf98")
		for side in [-1.,1.]:
			c.draw_line(o+Vector2(-6.5,side*8.),o+Vector2(6.5,side*8.),gold,2.1,true)
			c.draw_polyline(PackedVector2Array([o+Vector2(side*5.,-7.),o+Vector2(side*4.8,-4.4),o+Vector2(side*.85,0),o+Vector2(side*4.8,4.4),o+Vector2(side*5.,7.)]),gold,1.5,true)
		c.draw_colored_polygon(PackedVector2Array([o+Vector2(-3.6,-5),o+Vector2(3.6,-5),o+Vector2(0,-.4)]),tint)
		c.draw_colored_polygon(PackedVector2Array([o+Vector2(-4,6.5),o+Vector2(4,6.5),o+Vector2(0,3.5)]),tint)
		c.draw_line(o,o+Vector2(0.,4.),tint,1.,true)
	elif show_stamp:
		var center := Vector2(28.-w,0.)
		var outline := PackedVector2Array([Vector2(-7,-5),Vector2(0,-8),Vector2(7,-5),Vector2(6,3),Vector2(0,8),Vector2(-6,3),Vector2(-7,-5)])
		for i in outline.size():outline[i]+=center
		c.draw_colored_polygon(outline,Color(tint,.17))
		c.draw_polyline(outline,tint,1.4,true)
		if success:
			c.draw_polyline(PackedVector2Array([center+Vector2(-4,-1),center+Vector2(-1,2),center+Vector2(4,-3)]),tint,1.9,true)
		elif mistake:
			c.draw_line(center+Vector2(0,-4),center,tint,1.8,true)
			c.draw_circle(center+Vector2(0,3),1.1,tint)
		else:
			c.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-6),center+Vector2(5,-4),center+Vector2(4,2),center+Vector2(0,5)]),tint)
			if hot:
				var u := _pending_uram_skill()
				var ratio := clampf((_guard_time(u)-URAM_GUARD_LATEST)/(URAM_GUARD_EARLIEST-URAM_GUARD_LATEST),0.,1.) if u>=ally_slots else 0.
				var span := (w-13.)*ratio
				c.draw_line(Vector2(-span,14.),Vector2(span,14.),Color.WHITE,2.6,true)
	pts.append(pts[0])
	c.draw_polyline(pts,tint,1.4 if hot else 1.,true)
	var y := (face.get_ascent(size_px)-face.get_descent(size_px))*.5
	c.draw_string(face, Vector2(21.-w+extra,roundf(y)),copy,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color("fff2d6"))


# Stable columns keep the title and multiplier still as tenths change.
func _paint_armor_notice(c: Control, face: Font, opened: bool) -> void:
	var chief := int(story_encounter.number) % 10 == 0
	var seconds := (break_until if opened else brace_until) - elapsed
	var duration := (8.0 if chief else 7.0) if opened else (5.0 if chief else 3.0)
	var accent := Color("80f8bf") if opened else Color("ffa982")
	var edge := Color("e8bd75")
	var panel := Color("100f10", .90)
	var frame := PackedVector2Array([Vector2(-151,0),Vector2(-137,-16),Vector2(137,-16),Vector2(151,0),Vector2(137,16),Vector2(-137,16)])
	c.draw_polyline(frame,Color("251407",.44),4.,true)
	c.draw_colored_polygon(frame,panel)
	frame.append(frame[0])
	c.draw_polyline(frame,edge,1.1,true)
	for side in [-1.,1.]:
		var tip := Vector2(139.*side,0)
		c.draw_colored_polygon(PackedVector2Array([tip+Vector2(-3,0),tip+Vector2(0,-3),tip+Vector2(3,0),tip+Vector2(0,3)]),edge)
	for x in [-28.,59.]:
		c.draw_line(Vector2(x,-8),Vector2(x,7),Color(edge,.48),1.,true)
	var crest := PackedVector2Array([Vector2(-127,-8),Vector2(-118,-10),Vector2(-109,-8),Vector2(-111,2),Vector2(-118,8),Vector2(-125,2),Vector2(-127,-8)])
	c.draw_colored_polygon(crest,Color(accent,.14))
	c.draw_polyline(crest,accent,1.4,true)
	if opened:
		c.draw_polyline(PackedVector2Array([Vector2(-116,-10),Vector2(-120,-2),Vector2(-116,-2),Vector2(-120,7)]),accent,1.6,true)
	else:
		c.draw_line(Vector2(-118,-6),Vector2(-118,4),accent,2.,true)
		c.draw_line(Vector2(-123,-2),Vector2(-113,-2),accent,2.,true)
	var baseline := roundf((face.get_ascent(17)-face.get_descent(17))*.5)-1.
	c.draw_string(face,Vector2(-105,baseline),"방어 붕괴" if opened else "방어 강화",HORIZONTAL_ALIGNMENT_CENTER,74,17,Color("fff2d9"))
	var power := "피해 ×" + str(_break_power()).trim_suffix(".0") if opened else "피해 감소"
	c.draw_string(face,Vector2(-26,baseline),power,HORIZONTAL_ALIGNMENT_CENTER,83,17,accent)
	var clock := "%.1f초" % (maxf(1.,ceilf(seconds*10.))*.1)
	c.draw_string(face,Vector2(61,baseline),clock,HORIZONTAL_ALIGNMENT_CENTER,70,17,Color("ffda92"))
	c.draw_rect(Rect2(-131,12,262,2),Color("020b12"))
	c.draw_rect(Rect2(-131,12,262*clampf(seconds/duration,0.,1.),2),accent if opened else Color("fff4cd"))


func _free_hunt() -> bool:
	return int(story_encounter.get("number", 0)) >= 6

# The 1-5 lesson keeps its fixed party and first charge, but uses the same
# counted ordinary casts as every other boss. No portrait taps from AUTO.
func _uses_skill_assist() -> bool:
	return _free_hunt() or _scheduled_boss() or (stone.is_empty() and bool(story_encounter.get("free_replay",false)) and int(story_encounter.get("number",0)) in [1,2,3,4])

var ordinary_gap:=6.
var mastery := 0
func _assist_step() -> void:
	if not auto_skills or not _uses_skill_assist() or battle_elapsed() < assist_due: return
	if mastery == 0 and boss_guard < 1. and units[1].hp > 0 and charge_count < int(story_encounter.get("charges",3)) and battle_elapsed() + 6.0 >= next_charge: return
	if chain_window.active() or _pending_uram_skill() >= ally_slots or input_paused or ended: return
	var first:int = team_focus.preferred_skill(self)
	for offset in range(-1 if first >= 0 else 0, ally_slots):
		var i := first if offset < 0 else (assist_slot + offset) % ally_slots
		if offset >= 0 and i == first: continue
		if mastery>0 and _scheduled_boss() and i==1 and charge_count<int(story_encounter.get("charges",3)):continue
		var u: Dictionary = units[i]
		if u.sp + .000001 < 2.0 or not _free_to_cast(i) or not story_allows(i, "skill"): continue
		if float(u.get("uram_splash_stun_until", 0.0)) > elapsed: continue
		var charge := float(u.sp)
		_request("skill", i, false, true, true)
		if float(u.sp) < charge:
			team_focus.pending_order = false
			assist_count += 1
			assist_due = battle_elapsed() + (ASSIST_RECOVERY if assist_count % 2 == 0 else ASSIST_INTERVAL)
			if mastery>0:
				var gap := float([0.,3.65,2.8,.48][mastery])
				assist_due=battle_elapsed()+gap
			if ordinary_gap>0 and line21.active and line21.assist(self) and not _scheduled_boss():assist_due=minf(assist_due,battle_elapsed()+ordinary_gap)
			assist_slot = (i + 1) % ally_slots
			return


const MotionTiming := preload("res://scripts/motion_timing.gd")
const Tempo := preload("res://scripts/combat_action_tempo.gd")
const SkillCharge := preload("res://scripts/hunt_skill_charge.gd")


signal parry_spotlight_started
signal uram_ordinary_impact
signal story_uram_entrance_impact
signal story_deer_shove_impact

const Actor = preload("res://scripts/hunt_actor_pose.gd")
const Hunt = preload("res://scripts/deer_hunt_screen.gd")
const BoarChargeView := preload("res://scripts/res056/boar_charge_view.gd")
const DeerCollar := preload("res://scripts/res056/deer_basic_collar.gd")
const DeerMotionRetouch := preload("res://scripts/res067/motion.gd")
var parry_cue
const ChainWindow = preload("res://scripts/hunt_production_chain_window.gd")
var chain_window := ChainWindow.new()
var input_seconds := 0.0
var guard_source_slot := -1
var committing_skill := false

const StoryHan := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const HanBladeAfterglow := preload("res://scripts/han_blade_afterglow.gd")
const HanCrescents := preload("res://scripts/han_res061/crescents.gd")
const HanRes070 := preload("res://scripts/han_res070/cast.gd")
const HanContactPose := preload("res://scripts/han_res066/contact_pose.gd")
const HanBasicTrail := preload("res://scripts/han_hunt_motion/basic_trail.gd")
const HanCastMotion := preload("res://scripts/han_hunt_motion/cast_motion.gd")
const HanCutContact := preload("res://scripts/han_hunt_motion/contact_fx.gd")
const HanDashEcho := preload("res://scripts/han_hunt_motion/dash_echo.gd")
const BattleToon := preload("res://scripts/battle_toon.gd")
const HanGroundedDeath := preload("res://scripts/han_res066/grounded_death.gd")
const HanHuntGrip := preload("res://scripts/han_hunt_motion/hip_blade_draw.gd")
var story_han_grip: HanHuntGrip
var han_entry_draw_at := INF
# R5 already carries the blade. Only settle the final footstep before the first swing.
const HAN_READY_SETTLE := .10
const HanBossKnockdown := preload("res://scripts/han_res066/boss_knockdown.gd")
var han_grounded_death := HanGroundedDeath.new()
const HanCinema := preload("res://scripts/han_3sp_approved/cinematic.gd")
const HanSkillImpact := preload("res://scripts/han_skill_impact.gd")
var han_cinema: HanCinema
var han_cinema_pose_delta := 0.0
var han_cinema_outro_age := 0.0
var han_cinema_forward := Vector2.RIGHT
var han_chain_frames: Array[Texture2D] = []
const ChapterEnemyLevels = preload("res://scripts/hunt_chapter_one_catalog.gd")
const FrontlineActions = preload("res://scripts/hunt_production_frontline_actions.gd")
const Presenter = preload("res://scripts/duel_motion_presenter.gd")
const HUD = preload("res://scripts/duel_skill_hud.gd")
const UramCounterWave=preload("res://scripts/duel_uram_counter_wave.gd")
var river351
var line21=preload("res://scripts/formation_line.gd").new()

var team_focus=preload("res://scripts/team_focus.gd").new()

func _init() -> void:
	# A preview squad can be discarded when the party changes before setup.
	add_child(line21)
	add_child(team_focus)

const RolePlate = preload("res://scripts/battle_role_plate.gd")
const Head = preload("res://scripts/battle_head_hud.gd")
const CastHud=preload("res://scripts/hunt_production_hunt_presentation.gd")
const CastArt=preload("res://scripts/hunt_production_prey_effects.gd")
const HEROES := ["hangyeol","uram","saebom","gahui","bau"]
const FormationPolicy = preload("res://scripts/hunt_formation_policy.gd")
var ally_slots := 3
var neutral_actor_frame := 1.0
var opening_center:=Vector2.INF
var opening_goals:Dictionary={}
var opening_ready:=false
var opening_duration:=0.0
var opening_age:=0.0
var campaign_walk_speed := Hunt.FIRST_HUNT_WALK_SPEED
var han_approach := Hunt.HanApproach.new()
const RES060Parry := preload("res://scripts/res060/uram_parry.gd")
const UramArt := preload("res://scripts/uram_combat_presentation.gd")
const RES060Shield := preload("res://scripts/res060/uram_shield_effects.gd")
const RES060ShieldMesh := preload("res://scripts/res060/uram_shield_mesh_effects.gd")
var approved_shield_mesh: RES060ShieldMesh
var approved_bash_event := {}
const UramRes072 := preload("res://scripts/uram_res072.gd")
var uram_res072: UramRes072
const UramCombatEffects := preload("res://scripts/uram_combat_effects.gd")
var uram_combat_effects: UramCombatEffects
var uram_basic_v6
const UramCombo = preload("res://scripts/uram146/combo.gd")
var uram_combo := UramCombo.new()
var approved_parry: RES060Parry
var approved_parry_event := {}
var approved_taunt_event := {}
const Stone = preload("res://scripts/stone218/run.gd")
var stone:Dictionary={}
var story_encounter: Dictionary = {}
var story_allied_growth: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var story_party_stats: Array[Dictionary] = []
var story_outcome := ""
const WildlifeAudio := preload("res://scripts/hunt_wildlife_audio.gd")
var wildlife_audio: WildlifeAudio
var victory_age := -1.0
var victory_allies:Dictionary={}
var last_defeated_prey := -1
signal story_contact_audio(cue: String, priority: int)
signal story_audio_clock(hero:String,move:String,authored_age:float)
const DeathArt := preload("res://scripts/model_death_effect.gd")
const BASIC_CONTACT := preload("res://assets/ui/hunt-impact/basic-contact.svg")
const STORY_JOIN_SECONDS := 2.5
const STORY_CUTIN_SECONDS := 1.42
var story_join_slot := -1
var story_demo:RefCounted
# Already-mapped native ground positions, in Han / Uram / Saebom order.
var story_allied_placement := PackedVector2Array()
var story_allied_cells:Array[int]=[]
var story_enemy_placement := PackedVector2Array()
var story_team_forward := Vector2.ZERO
var battlefield_angles := Hunt.BattlefieldCamera.DEFAULT_ANGLES
var pc_prepared_actor_scales := PackedFloat32Array()
var pc_prepared_body_heights := PackedFloat32Array()
var story_entry_clock := 0.0
var story_entry_done := false
enum JoinCast { NONE, STAG, URAM, HAN_WAIT, SAEBOM, HAN_FINISH }
var join_cast := JoinCast.NONE
var join_wait := 0.0
var join_presentation_seconds := 0.0
# Chapter 1-3's reinforcing tank owns only each living deer's next basic.
var story_uram_opening_targets: Dictionary = {}
const STORY_URAM_APPROACH_RATE := 1.65
const STORY_URAM_LANDING := .22
const STORY_URAM_WAVE_CONTACT := STORY_URAM_LANDING + .18
const STORY_URAM_ENTRANCE := 1.06 # Last .24s holds the posed frame before combat eases in again.
var story_deer_shove_clock := -1.0
var story_deer_shove_wall_clock := 0.0
var story_deer_shove_done := false
var story_deer_shove_attacker := -1
var story_deer_shove_han := Vector2.ZERO
var story_deer_shove_han_end := Vector2.ZERO
var story_deer_shove_deer := Vector2.ZERO
const StoryFrontFx = preload("res://scripts/hunt_production_frontline_vfx.gd")
var story_uram_entrance_clock := -1.0
var story_uram_approach_seconds := 0.0
var story_uram_approach_start := Vector2.ZERO
var story_uram_approach_end := Vector2.ZERO
var story_han_stand_up: RefCounted
var story_uram_old_headings: Dictionary = {}
var story_uram_dust_layer: Node2D
var story_uram_entrance_front = StoryFrontFx.new()
var story_uram_entrance_art: RefCounted
var story_uram_opening_hit_at := -INF
var story_uram_stun_art := RES060Parry.new()
var story_first_charge_resolved := false
var story_taught_parry := false

const CHARGE_INK := preload("res://scripts/hunt_guide_ink.gd")
const CHARGE_VARIATION := {40: 0.12, 45: 0.20, 50: 0.20}
var charge_count := 0
var next_charge := 20.0
var charge_interval := 20.0
var charge_rng := RandomNumberGenerator.new()

var stag_practice := false

func _reserve_practice_guard(i:int) -> bool:
	return i == 1 and stag_practice and units[ally_slots].hp > 0 and _stag_lesson_pending()


# First Saebom lesson only. Release the last HP on counter, impact or interruption.
func _stag_lesson_pending() -> bool:
	if story_join_slot != 2 or story_encounter.get("number",0) != 4 or units[1].hp <= 0:return false
	if not stag_practice:return story_demo_active()
	if charge_count == 0:return battle_elapsed() <= next_charge + 1.0
	var stag:=units[ally_slots]
	return stag.move == "skill" and stag.age < stag.contact and not chain_window.guard_confirmed

func schedule_stag_practice() -> void:
	if ended or story_join_slot != 2 or story_encounter.get("number",0) != 4 or units[ally_slots].hp <= 0 or stag_practice:return
	stag_practice = true
	story_encounter.charges = 1
	for slot in ally_slots:
		if units[slot].hp > 0: units[slot].sp = maxf(units[slot].sp, 2.17)
	var stag:Dictionary = units[ally_slots]
	var windup := float(stag.actor.preview.length("req046_skill_anticipation")) + .14
	charge_interval = maxf(0., 5.95 - maxf(0., windup - URAM_GUARD_EARLIEST))
	stag.next = elapsed + charge_interval
	next_charge = battle_elapsed() + charge_interval

func _scheduled_charge_stage() -> bool:
	return stag_practice or story_encounter.has("schedule") or story_encounter.get("number", 0) in [5, 6, 7, 8, 9, 10]

func _scheduled_boss() -> bool:
	return story_encounter.get("number", 0) in AutoMastery.BOSSES

func _finish_charge() -> void:
	if charge_count < int(story_encounter.get("charges",3)) and not ended:
		if retry_charge:
			charge_interval = EarlyCurve.RETRY[floori((int(story_encounter.number)-1)/10.)]
			retry_charge = false
		elif _scheduled_boss():
			charge_interval=charge_rng.randf_range(12.,15. if int(story_encounter.number)>=41 else 16.)
		elif story_encounter.has("schedule"):
			charge_interval=charge_rng.randf_range(story_encounter.schedule[1],story_encounter.schedule[2])
		else:
			charge_interval = charge_rng.randf_range(20., 50. if story_encounter.number == 10 else 40.)
		next_charge = battle_elapsed() + charge_interval

func _enemy_skill_turn(i:int, u:Dictionary) -> bool:
	if i < ally_slots or not _story_enemy_can_use_skill(u):return false
	if _scheduled_charge_stage():
		if charge_count >= int(story_encounter.get("charges",3)) or battle_elapsed() + .000001 < next_charge:return false
		return true
	return int(elapsed*1.45+i)%4==0

func _story_teaching_first_charge() -> bool:
	if story_encounter.is_empty() or story_first_charge_resolved or units.size() < 4:
		return false
	return int(story_encounter.number) == 5 and bool(story_encounter.get("first_visit", true)) and units[1].hp > 0 and units[ally_slots].hp > 0

func _story_opening_charge(i: int) -> float:
	return 1.0

func configure_story_encounter(row: Dictionary) -> bool:
	if not units.is_empty() or not story_encounter.is_empty():
		return false
	var stage_number := int(row.get("number", 0))
	var party: Array = row.get("party", [])
	var prey: Array = row.get("prey", [])
	var free_replay := bool(row.get("free_replay", false))
	var free_formation := bool(row.get("free_formation", false))
	var valid_party := (free_formation and FormationPolicy.valid(party,FormationPolicy.HEROES)) or party in [["han"], ["han","uram"], ["han","uram","saebom"]] or (free_replay and party in [["han","saebom"],["saebom"]])
	if stage_number < 1 or (stage_number == 1 and not free_replay and not free_formation) or stage_number > HuntChapterOneCatalog.ALL_KEYS.size() or not valid_party or prey.is_empty() or prey.size() > 3:
		return false
	for species: String in prey:
		if species not in ["forest", "stag", "juvenile", "adult"]:
			return false
	var opening: Array = row.get("opening_party",party)
	var joins: Array = row.get("story_join",[])
	if opening.is_empty() or opening != party.slice(0,opening.size()) or joins != party.slice(opening.size()) or joins.size() > 1:
		return false
	if not joins.is_empty(): story_join_slot = opening.size()
	ally_slots = 5 if free_formation else 3
	story_encounter = row.duplicate(true)
	stone=story_encounter.get("stone",{})
	var members := party.duplicate()
	if "han" in members: members[members.find("han")] = "hangyeol"
	special_choice = LinkBook.new().choose(members)
	if prey.size() == 1:
		boss_guard = float(GUARD_TAKEN.get(stage_number, 1.0))
		if not stone.is_empty() and stage_number==40:boss_guard=.23
	if row.has("schedule"):next_charge=float(row.schedule[0])
	easy_boss = prey.size()==1 and stage_number in EarlyCurve.BOSSES
	if easy_boss:
		boss_guard = EarlyCurve.GUARD[stage_number]
	# Count opportunities per encounter, never per enemy. Keep authored lessons untouched.
	if _asadal():
		charge_interval = next_charge
	elif stage_number>=5 and _scheduled_charge_stage():
		charge_interval = minf(next_charge,SkillCharge.remaining_seconds(_story_opening_charge(1),3.)+2.)
		next_charge = charge_interval
	chain_window = ChainWindow.new(row.get("parry_roles",ChainWindow.DEFAULT_ROLES))
	manual_generation = -1
	if special_choice.get("id") == "gaegukseoyak":
		if not row.get("dangun_recruited",false) or row.get("dangun_protection",{}).is_empty():
			special_choice = {}
		else:
			chain_window = ChainWindow.new(special_choice.members)
	return true

func story_allows(i: int, move: String) -> bool:
	return move in ["skill", "chain"] and i in range(ally_slots) and i < units.size() and units[i].hp > 0 and not bool(units[i].get("story_dormant",false))

func _asadal()->bool:
	var n:=int(story_encounter.get("number",0))
	return stone.is_empty() and n>=51 and n<=60

func _field_charge_source()->int:
	# Alternate lines. Fall back to a living unit if the announced attacker falls.
	if _asadal() and story_encounter.number in range(56,60):
		var turns:Array=[[0,1],[0,2],[1,2],[0,2,1]][story_encounter.number-56]
		for offset in turns.size():
			var j:int=ally_slots+turns[(charge_count+offset)%turns.size()]
			if j<units.size() and units[j].hp>0:return j
		for j in range(ally_slots,units.size()):
			if units[j].hp>0:return j
		return -1
	if _asadal():
		var rear:int=line21.rear
		if charge_count>0 and rear>=ally_slots and units[rear].hp>0:return rear
		for j in range(ally_slots,units.size()):
			if units[j].hp>0 and j!=rear:return j
		if rear>=ally_slots and units[rear].hp>0:return rear
		return -1
	var best:=-1
	var score:=-1
	for j in range(ally_slots,units.size()):
		var foe:=units[j]
		if foe.hp<=0 or foe.get("rear_protected",false):continue
		var rank:=2 if j-ally_slots in story_encounter.get("dangerous",[0]) else 0
		if not foe.get("special_used",false):rank+=1
		if rank>score:
			best=j
			score=rank
	return best

func _story_enemy_can_use_skill(unit: Dictionary) -> bool:
	if Stone.modern(stone) and (stone.wave!=3 or unit.slot!=ally_slots):return false
	if story_encounter.is_empty():
		return true
	if stag_practice:return unit.slot == ally_slots
	if _scheduled_charge_stage() and not _scheduled_boss():
		return unit.slot==_field_charge_source()
	if story_encounter.has("dangerous"):
		if unit.slot-ally_slots not in story_encounter.dangerous:return false
		if not _scheduled_boss() and unit.get("special_used",false):return false
		return true
	if _scheduled_charge_stage() and unit.slot != ally_slots:return false
	return (story_encounter.enemy_skill == "juvenile_charge" and unit.id == "juvenile") or (story_encounter.enemy_skill == "adult_successive_charge" and unit.id == "adult")
const HERO_SLOTS := [0,5,3,1,2]
const DEER_SLOTS := [4,2,3]
const MAX_HP := 100
const STEP := 1.0/120.0
const SaebomMelee=preload("res://scripts/combat_sources/pose_helpers.gd")
const Knife=preload("res://scripts/duel_saebom_stone_knife.gd")
var knife_events:Array[Dictionary]=[]
const HAN_DEFAULT_3SP_DAMAGE := 38
const HAN_3SP_SPLASH_FRACTION:=.60
const CampaignSaebom := preload("res://scripts/saebom_approved/field_rig.gd")
var arc_echo:Texture2D
var arc_origin:=Vector2.INF
const ArcReview := preload("res://scripts/saebom_approved/arc_review.gd")
const CampaignSaebomFx := preload("res://scripts/hunt_campaign_saebom_fx.gd")
const SaebomRes071 := preload("res://scripts/saebom_approved/res071_fx.gd")
const SaebomRes073 := preload("res://scripts/saebom_approved/res073_fx.gd")
const CAMPAIGN_URAM_TAUNT := preload("res://assets/ui/d0071-hud/uram-taunt.png")
var approved_saebom
var campaign_saebom: CampaignSaebom
var gold_rally := preload("res://scripts/saebom_approved/party_rally.gd").new()
var gold_shots := preload("res://scripts/saebom_approved/projectile_fx.gd").new()
var campaign_far_wing: Node2D
var campaign_cast_slot := -1
var campaign_cast_move := ""
var campaign_rally_facing := 1.0
var warp_departures:Array[Dictionary]=[]
var crane_rest_at:float=-INF
var crane_rest_feet:=Vector2.ZERO
var crane_rest_target:=Vector2.ZERO
var campaign_bolts: Array[Dictionary] = []
var campaign_echoes: Array[Dictionary] = []
const NEAR_SAE_2SP=preload("res://assets/ui/saebom-melee/stone-knife-2sp.png")
var local_melee_polish:=false
var rear_support
var followup
var ranged_alignment_contact:=Callable()
var units:Array[Dictionary]=[]
var huds:Array=[]
var missiles:Array[Dictionary]=[]
var hits:Array[Dictionary]=[]
var glints:Array[Dictionary]=[]
var gong_draw:Callable
var authored_draw:Callable
var ring_project:Callable
var weapon_draw:Callable
var story_han_weapon_draw:Callable
var story_han_view: StoryHan
var story_han_blade: HanBladeAfterglow
var story_han_crescents: HanCrescents
var story_han_res070: HanRes070
const FloorRing = preload("res://scripts/han137/rings.gd")
const GuardDust = preload("res://scripts/han137/dust.gd")
const HanFinisher = preload("res://scripts/han137/stage2.gd")
const HAN_FINISH_HIT := 211. / 60.
const HAN_FINISH_END := 5.85
var han_finish
var prepared_han_finish:HanFinisher

# The hidden squad owns this through the VS handoff and all subsequent casts.
func _warm_finisher() -> void:
	if is_instance_valid(prepared_han_finish):return
	prepared_han_finish=HanFinisher.new()
	prepared_han_finish.hide()
	add_child(prepared_han_finish)
	prepared_han_finish.prepare()
	if DisplayServer.get_name()=="headless":return
	# A hidden summon prepares resources but never submits its mesh to GLES.
	# Exercise both atlas pages on the shared grid without advancing a cast.
	var target:=SubViewport.new()
	target.size=Vector2i(4,4)
	target.disable_3d=true
	target.gui_disable_input=true
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(target)
	var anchor:=Node2D.new()
	target.add_child(anchor)
	HanBladeAfterglow.prime(target)
	anchor.draw.connect(HanRes070.HuntQuickdraw.warm_numbers.bind(anchor))
	var source=prepared_han_finish.spirit.drawing
	for page in source.textures.size():
		var probe:=preload("res://scripts/han_res070/ultimate/bound_mesh.gd").new()
		anchor.add_child(probe)
		probe.mesh=source.mesh
		probe.textures=source.textures
		probe.texture_filter=source.texture_filter
		probe.use_atlas=true
		probe.material=source.material.duplicate()
		probe.scale=Vector2.ONE*.01
		probe.position=Vector2(2,2)
		probe.pose(page*4,Vector2.ZERO,.1)
	RenderingServer.frame_post_draw.connect(target.queue_free,CONNECT_ONE_SHOT)

var guard_dust
var han_patterns: Array[int] = []
var pattern_rng := RandomNumberGenerator.new()
var story_han_basic_v6
var story_han_trail: HanBasicTrail
var story_han_contact: HanCutContact
var story_han_echo: HanDashEcho
var story_han_cast_motion := HanCastMotion.new()
var story_han_swish_played := false
var story_han_cut_origin := Vector2.INF
const StoryFoot = preload("res://scripts/hunt_production_hunt_presentation.gd")
const GroundArt := preload("res://scripts/hunt_production_prey_effects.gd")
var story_ground_art: GroundArt
var bom_hit_draw:Callable
var bom_trail_draw:Callable
const RallyCloud := preload("res://scripts/saebom_rally_cloud.gd")
var bom_cloud_origin:=Vector2.INF
var bom_cloud_at:=-INF
const RallySilver := preload("res://scripts/saebom_rally_silver_vfx.gd")
var rally_silver_back:Node2D
var rally_silver_cast_at:=-INF
# An expired canvas needs one final redraw to discard its retained commands.
enum DirtyLayer { URAM=1, HAN=2, DUST=4, PARRY=8, STARS=16, WINGS=32 }
var previous_fx_layers:=0
var bom_wings_draw:Callable
var bom_ally_draw:Callable
var bom_pose:Callable
var group_bom_hits:Array[Dictionary]=[]
var group_bom_ally_events:Array[Dictionary]=[]
var heavy_visual_length:=1.15
var silver_draw:Callable
var silver_impact:Callable
var silver_hits:Array[Dictionary]=[]
var deer_wakes:Array[Array]=[[],[],[]]
var authored_events:Array[Dictionary]=[]
var heavy_draw:Callable
var heavy_windup:Callable
var heavy_events:Array[Dictionary]=[]
var gong_events:Array[Dictionary]=[]
var last_gong_cast:=-INF
var elapsed:=0.0
var rally_veil := preload("res://scripts/saebom_approved/rally_golden_veil.gd").new()
var rally_veil_last_clock := 0.0
var acc:=0.0
var ended:=false
const URAM_GUARD_EARLIEST:=.62
const URAM_GUARD_LATEST:=.07
const URAM_BORDER_LEAD:=.50
const URAM_BORDER_RATE:=3.0
var uram_ground_draw:=Callable()
var uram_ground_sound:=Callable()
var uram_ground_events:Array[Dictionary]=[]
var uram_ordinary_wave:Dictionary={}
const UramCombined := preload("res://scripts/hunt_uram_3sp_combined.gd")
var uram_combined := UramCombined.new()
var uram_short_fans:Array[Dictionary]=[]
const URAM_SPLASH_DAMAGE:=9
const URAM_STUN_SECONDS:=1.15
const CAMPAIGN_URAM_STUN_SECONDS := 3.0
var uram_wave_pop:Dictionary={}
var uram_ground_layer:Node2D
var input_paused:=false
var hud_sound_enabled:=false
var hud_charge_rate:=1.0
var hud_clock_scale:=1.0
var hud_parent:Control
const HanGround = preload("res://scripts/hunt_han_3sp_ground.gd")
var han_ground := HanGround.new()
var han_ground_layer: Node2D
var han_ground_events: Array[Dictionary] = []
var effect_level := 0
var paint:Node2D
var bars_paint:Node2D
var protection_layer:Node2D
var duel_started := false
var damage_numbers := preload("res://scripts/hunt_damage_numbers.gd").new()
var protection_style:RefCounted
var parry_front:Node2D
var parry_ground:Node2D
var parry_dust:Callable
var parry_light:Callable
var parry_stars:Callable
var spotlight_clock:=-1.0
var spotlight_duration:=2.4
var spotlight_strength:=.228
var spotlight_attacker:=-1
var spotlight_defender:=-1
var spotlight_floor:=Vector2.ZERO
var spotlight_contact:=Vector2.ZERO
var spotlight_forward:=Vector2.RIGHT
var combo_opener:=-1
var squad_stuns:Dictionary={}

var aim:=Presenter.new()
var launch_dust_draw:Callable
var launch_dust_layer:Node2D
var launch_dust_events:Array[Dictionary]=[]

# Build the same actors over preparation frames. Keep them out of the
# simulation until the actual formation, camera and clocks are committed.
var staged_actors:Array[Actor]=[]
var staging_rig:=false

func _prepare_layers()->void:
	if paint!=null:return
	if story_join_slot >= 1: story_uram_entrance_art = CastArt.new()
	var party: Array = story_encounter.get("party", ["han","uram","saebom"])
	if "uram" in party:uram_combined.prepare()
	if launch_dust_draw.is_valid():
		launch_dust_layer=Node2D.new()
		add_child(launch_dust_layer)
		launch_dust_layer.draw.connect(_draw_launch_dust)
	if "han" in party:han_ground.prepare()
	han_ground_layer = Node2D.new()
	add_child(han_ground_layer)
	han_ground_layer.draw.connect(_draw_han_ground)
	if local_melee_polish and "saebom" in party:RallySilver.prepare()
	rally_silver_back=Node2D.new()
	rally_silver_back.name="SaebomRallyWingForeground"
	add_child(rally_silver_back)
	rally_silver_back.draw.connect(_paint_rally_silver_wings)
	add_child(rally_veil)
	rally_veil.configure(0, 598)
	paint=Node2D.new();paint.z_index=600;add_child(paint)
	paint.draw.connect(_paint)
	bars_paint=Node2D.new();bars_paint.self_modulate.a=.8;bars_paint.z_index=601;add_child(bars_paint)
	bars_paint.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bars_paint.draw.connect(_paint_bars)
	damage_numbers.z_index = 604
	add_child(damage_numbers)
	if not story_encounter.is_empty(): damage_numbers.protected_top = 104.0
	if local_melee_polish:
		protection_style=CastHud.new(CastArt.new())
		protection_layer=Node2D.new()
		protection_layer.name="SquadProtectionStatus"
		protection_layer.z_index=603
		add_child(protection_layer)
		protection_layer.draw.connect(_paint_protection_status)

func _create_actor(id:String,dormant:bool)->Actor:
	var actor:=Actor.new()
	actor.campaign_dormant=dormant and id not in story_encounter.get("story_join", [])
	actor.create(self,id)
	actor.configure(true,battlefield_angles)
	if not actor.campaign_dormant and id in ["gahui", "bau"] and DisplayServer.get_name() != "headless":
		_prime_guest_effects(actor.preview, id == "bau")
	return actor

# The guest rigs build their shader variants at runtime. Prime only the
# participating actors, matching the canvas geometry used by each effect.
func _prime_guest_effects(view: Node, with_totem: bool) -> void:
	if with_totem:
		# Fallback for direct encounters without the normal loading screen.
		preload("res://scripts/hunt_guest_actor.gd").prime_totem(self)
	var pending: Array[CanvasItem] = []
	var seen := {}
	for item in view.find_children("*", "CanvasItem", true, false):
		var mat := item.material as ShaderMaterial
		if mat == null or mat.shader == null:
			continue
		var polygon := item is Polygon2D
		var key := Vector2i(mat.shader.code.hash(), int(polygon))
		if seen.has(key):
			continue
		seen[key] = true
		pending.append(item)
	_prime_canvas_batch(pending, with_totem)

# A one-shot connection owned by this battle is cancelled on teardown.
# Queue only nodes, never a live material on a suspended coroutine stack.
func _prime_canvas_batch(pending: Array[CanvasItem], stagger: bool) -> void:
	if pending.is_empty() or not is_inside_tree() or is_queued_for_deletion():return
	var target := SubViewport.new()
	target.size = Vector2i(4,4)
	target.disable_3d = true
	target.gui_disable_input = true
	target.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(target)
	RenderingServer.frame_post_draw.connect(target.queue_free, CONNECT_ONE_SHOT)
	while not pending.is_empty():
		var item: CanvasItem = pending.pop_front()
		if not is_instance_valid(item):continue
		var mat := item.material
		if item is Polygon2D:
			var quad := Polygon2D.new()
			quad.polygon = PackedVector2Array([Vector2.ZERO, Vector2(4,0), Vector2(4,4), Vector2(0,4)])
			quad.uv = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
			quad.material = mat
			target.add_child(quad)
		else:
			var rect := ColorRect.new()
			rect.size = Vector2(4,4)
			rect.material = mat
			target.add_child(rect)
		if stagger and not pending.is_empty():
			RenderingServer.frame_post_draw.connect(_prime_canvas_batch.bind(pending, true), CONNECT_ONE_SHOT)
			break

func _install_rig(actor:Actor,i:int,id:String)->void:
	if actor.campaign_dormant:return
	if id=="uram" and _story_uram_tank():
		var tank_view:=actor.preview as HybridCharacter
		tank_view.enable_campaign_right_shield()
		if tank_view.combat_art != null:
			approved_shield_mesh = RES060ShieldMesh.new()
			approved_shield_mesh.z_index = 599
			add_child(approved_shield_mesh)
		if _story_uram_tank():
			uram_res072 = UramRes072.new()
			uram_res072.install(paint)
			if int(story_encounter.get("number",0))>=5 and not parry_cue:
				approved_parry=RES060Parry.new()
				approved_parry.install(paint)
				parry_cue=preload("res://scripts/wildlife/parry.gd").new()
				add_child(parry_cue)
			uram_combat_effects=UramCombatEffects.new()
			uram_combat_effects.b=self
			add_child(uram_combat_effects)
			uram_basic_v6=preload("res://scripts/uram_00129/rich_fists.gd").new()
			uram_basic_v6.setup(self,i)
			add_child(uram_basic_v6)
	if id=="hangyeol" and not story_encounter.is_empty() and actor.preview.has_method("install_han_production_motion"):
		actor.preview.call("install_han_production_motion")
		var presentation := StoryHan.new()
		presentation.duel_binding = true
		presentation.tune_duel_attacks = true
		actor.preview.add_child(presentation)
		presentation.hunt137 = true
		if presentation.bind_duel(actor.preview.pivot, null, actor.preview.camera):
			_warm_finisher()
			story_han_view = presentation
			story_han_grip = HanHuntGrip.new(presentation, actor.preview.camera)
			story_han_grip.screen_point = func(point: Vector3) -> Vector2:
				return get_viewport().get_final_transform() * (get_global_transform_with_canvas() * _project_actor_point(actor.preview, point))
			story_han_trail = HanBasicTrail.new()
			story_han_trail.z_index = paint.z_index
			add_child(story_han_trail)
			story_han_basic_v6=preload("res://scripts/han137/edge.gd").new()
			story_han_basic_v6.setup(self,i)
			add_child(story_han_basic_v6)
			story_han_basic_v6.prepare_contacts()
			story_han_contact = HanCutContact.new()
			story_han_contact.z_index = paint.z_index
			add_child(story_han_contact)
			story_han_echo = HanDashEcho.new()
			story_han_echo.z_index = paint.z_index
			add_child(story_han_echo)
			story_han_blade = HanBladeAfterglow.new()
			story_han_blade.z_index = paint.z_index
			story_han_blade.projection = func(point: Vector3) -> Vector2: return _project_actor_point(actor.preview, point)
			add_child(story_han_blade)
			story_han_crescents = HanCrescents.new()
			add_child(story_han_crescents)
			story_han_blade.readable_basic = true
		else:
			presentation.queue_free()
	if i == 2 and story_encounter.get("party", []).has("saebom"):
		campaign_saebom = CampaignSaebom.new(actor.preview)
		campaign_saebom.projection=_project_actor_point
		if not campaign_saebom.uses_v3():gold_shots.install(self)
		if campaign_saebom.uses_v3():
			approved_saebom=preload("res://scripts/combat_retouch_00125/presentation.gd").new()
			approved_saebom.install(self)
		campaign_far_wing = Node2D.new()
		campaign_far_wing.name = "CampaignSaebomFarWing"
		add_child(campaign_far_wing)
		campaign_far_wing.draw.connect(_paint_campaign_wing.bind(campaign_far_wing, false))

func _add_skill_hud(i:int)->void:
	if hud_parent==null:
		hud_parent=Control.new();hud_parent.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(hud_parent)
	var hud:=HUD.new()
	hud.hunt_han_portraits = not story_encounter.is_empty()
	hud.position=Vector2(359+88*i,437);hud_parent.add_child(hud)
	hud.enable_duel_ready_feedback();hud.reset(HEROES[i],not story_encounter.is_empty())
	if i == 1 and _story_uram_tank():
		hud.badge_art.texture = HUD.ORDINARY.uram
		hud.badge_button.accessibility_name = "우람 2SP 도발 · %d초" % int(URAM_TAUNT_SECONDS)
	if local_melee_polish:
		hud.enable_portrait_damage_feedback()
		hud.place_local_combat_hud(480.+128.*float(i-1))
	hud.requested.connect(_request.bind(i))
	huds.append(hud)

func stage_next_actor(dust:Callable)->void:
	if staged_actors.size()>=ally_slots+story_encounter.prey.size() and not staging_rig:
		if huds.size()<ally_slots:_add_skill_hud(huds.size())
		return
	if paint==null:
		local_melee_polish=true
		launch_dust_draw=dust
		_prepare_layers()
		return
	var i:=staged_actors.size()
	if staging_rig:
		var actor:=staged_actors.back() as Actor
		_install_rig(actor,i-1,actor.key)
		actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		staging_rig=false
		return
	var id:String=HEROES[i] if i<ally_slots else story_encounter.prey[i-ally_slots]
	var dormant:bool=i<ally_slots and Hunt.FORMATION_HERO_IDS[i] not in story_encounter.get("opening_party",story_encounter.party)
	var actor:=_create_actor(id,dormant)
	if not actor.campaign_dormant:actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	staged_actors.append(actor)
	staging_rig=i<3 and not actor.campaign_dormant

func setup(dust_draw:Callable=Callable(),gong:Callable=Callable(), heavy:Callable=Callable(), windup:Callable=Callable(),authored:Callable=Callable(),silver:Callable=Callable(),impact:Callable=Callable(),ring_projection:Callable=Callable(),weapon:Callable=Callable(),heavy_seconds:=1.15,bom_hit:Callable=Callable(),bom_trail:Callable=Callable(),bom_wings:Callable=Callable(),bom_ally:Callable=Callable(),bom_pose_hook:Callable=Callable(),melee_polish:=false)->void:
	local_melee_polish=melee_polish
	bom_hit_draw=bom_hit
	bom_trail_draw=bom_trail
	bom_wings_draw=bom_wings
	bom_ally_draw=bom_ally
	bom_pose=bom_pose_hook
	weapon_draw=weapon
	heavy_visual_length=heavy_seconds
	ring_project=ring_projection
	silver_draw=silver
	silver_impact=impact
	authored_draw=authored
	heavy_draw=heavy
	heavy_windup=windup
	gong_draw=gong
	launch_dust_draw=dust_draw
	_prepare_layers()
	var opening_party: Array = story_encounter.get("opening_party", story_encounter.get("party", []))
	for i in ally_slots+3:
		var ally:=i < ally_slots
		if not story_encounter.is_empty() and not ally and i - ally_slots >= story_encounter.prey.size():
			break
		var id: String
		if ally: id = HEROES[i]
		else: id = "forest" if story_encounter.is_empty() else story_encounter.prey[i - ally_slots]
		var dormant := not story_encounter.is_empty() and ally and Hunt.FORMATION_HERO_IDS[i] not in opening_party
		var home:Vector2
		if ally:
			home=Hunt.HUNTER_BATTLE_CENTER+(Hunt.ALLY_CELLS[HERO_SLOTS[i]]-Hunt.FORMATION_CENTER)*.62
			if not story_encounter.is_empty() and story_allied_placement.size()>=ally_slots:
				home=story_allied_placement[i]
		elif i - ally_slots < story_enemy_placement.size():
			home = story_enemy_placement[i - ally_slots]
		else:
			var enemy_seat: int = Hunt.ENEMY_FRONT_FILL[i-ally_slots] if not story_encounter.is_empty() else DEER_SLOTS[i-ally_slots]
			home=Hunt.DEER_SLOT+Vector2(111,-9)+(Hunt.ENEMY_CELLS[enemy_seat]-Hunt.ENEMY_CELLS[4])*.86
		var actor:Actor
		if i<staged_actors.size():
			actor=staged_actors[i]
			actor.configure(true,battlefield_angles)
			if not actor.campaign_dormant:actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			if staging_rig and i==staged_actors.size()-1:_install_rig(actor,i,id)
		else:
			actor=_create_actor(id,dormant)
			_install_rig(actor,i,id)
		if i==0 and story_han_crescents!=null:
			story_han_crescents.configure(story_han_blade.projection, neutral_actor_frame, paint.z_index, paint.z_index, true, true)
		var visual_multiplier:=Hunt.BATTLEFIELD_MODEL_MULTIPLIER if not story_encounter.is_empty() else 1.0
		if not story_encounter.is_empty() and id=="juvenile": visual_multiplier *= Hunt.HUNT_JUVENILE_BOAR_MODEL_SCALE
		actor.preview.scale=Vector2.ONE*([.76588,1.08,.90,.90,.90][i] if ally else .82588)*visual_multiplier
		if not story_encounter.is_empty() and pc_prepared_actor_scales.size() > i:
			actor.preview.scale = Vector2.ONE*pc_prepared_actor_scales[i]
		if not story_encounter.is_empty() and pc_prepared_body_heights.size() > i:
			var combat_rig: Skeleton3D = campaign_saebom.rig if i==2 and campaign_saebom!=null else null
			if i == 0 and story_han_view != null: combat_rig = story_han_view.rig
			var actual := Hunt.projected_body_height(actor.preview,combat_rig)
			if pc_prepared_body_heights[i] > .001 and actual > .001:
				actor.preview.scale *= pc_prepared_body_heights[i] / actual
		var ring: Node2D
		if story_encounter.is_empty():
			var outline := Line2D.new()
			outline.width = 1.65
			outline.antialiased = true
			outline.default_color = Head.duel_team_color(ally)
			for j in 41: outline.add_point(Vector2.from_angle(TAU*float(j)/40)*Vector2(22,8))
			ring = outline
		else:
			ring = Node2D.new()
			if story_ground_art == null: story_ground_art = GroundArt.new()
			var radius := Hunt.PREP_RING_RADIUS
			var ring_bounds := StoryFoot.ground_rect(actor.preview.camera, Vector2.ZERO, radius)
			var glow := FloorRing.create(ally)
			FloorRing.place(glow,ring_bounds)
			ring.add_child(glow)
			if id=='adult' and story_encounter.get('number',0)==10:
				glow.scale*=1.32
				glow.modulate=Color(1.,.47,.33,.94)
				ring.add_child(preload('res://scripts/boss_mark_review.gd').new())
		add_child(ring)
		var u:Dictionary={"actor":actor,"id":id,"slot":i,"home":home,"feet":home,"hp":MAX_HP,"sp":1.0,"move":"idle","age":0.0,"next":.52+float(i%3)*.17,"contact":-1.0,"victim":-1,"ring":ring,"rally":0.0}
		if not story_encounter.is_empty():
			var team_direction:Vector2=FORWARD
			u.team_heading=_ground_heading(actor.preview.camera,team_direction if ally else -team_direction)
			actor.preview.pivot.rotation.y=float(u.team_heading)
			u.story_dormant = dormant
			if ally:
				u.max_hp=int(_campaign_ally_stats(i).hp)
			else:
				var n:=int(story_encounter.number)
				var stats:=Stone.stats(stone,i-ally_slots) if Stone.modern(stone) else Stone.legacy_boss_wave(i-ally_slots) if not stone.is_empty() and n==40 else ChapterEnemyLevels.Expansion.stats(n,i-ally_slots) if n>10 else ChapterEnemyLevels.field_stats(n,id,story_encounter.get("free_replay",false))
				if n>10:u.next+=.37*(i-ally_slots)
				u.max_hp=int(stats.hp)
				u.level=int(stats.level)
				u.basic_damage=int(stats.attack)
				u.skill_damage=int(stats.skill)
			u.hp = 0 if dormant else u.max_hp
			if not stone.is_empty():
				if ally:
					u.stone_shield=0
					if not dormant:
						var snap:Dictionary=stone.units[Hunt.FORMATION_HERO_IDS[i]]
						u.hp=snap.hp
						u.max_hp=snap.max_hp
						u.stone_shield=snap.shield
				else:
					var scale_pair:Array=[100,100] if Stone.modern(stone) else Stone.TUNING[int(stone.wave)-1]
					u.max_hp=maxi(1,roundi(u.max_hp*scale_pair[0]*.01*(100-stone.effects.get("WOU",0))*.01))
					u.hp=u.max_hp
					u.basic_damage=roundi(u.basic_damage*scale_pair[1]*.01)
					u.skill_damage=roundi(u.skill_damage*scale_pair[1]*.01)
			u.sp = _story_opening_charge(i) if ally and not dormant else 0.0
			if i == 2: u.bom_close = false
		if i==0 and story_han_view!=null and story_han_view.hunt137 and story_join_slot!=1:
			u.next=0.0 # The entry gate below starts at melee range, independent of spawn distance.
		if not story_encounter.is_empty() and not ally and ApprovedDeerPose.supports(id):
			BattleToon.apply(actor.preview.camera, .72)
			var jade := preload("res://scripts/wildlife/deer.gd").new()
			add_child(jade)
			u.jade = jade
		elif not story_encounter.is_empty() and id in ["juvenile","adult"]:
			var sweep := preload("res://scripts/wildlife/deer.gd").new()
			add_child(sweep)
			u.tusk_fx = sweep
		var role := RolePlate.Roles.hero_role(id) if ally else "enemy-melee"
		var displayed_level := int(_campaign_ally_stats(i).get("level",1)) if ally else int(u.get("level",1))
		if not ally and story_encounter.get("forest_species",[]).slice(i-ally_slots,i-ally_slots+1)==["Archer"]:role="enemy-ranged"
		u.focus_role=role
		# Focus is evaluated before the campaign swaps the animation keys.
		if id=="saebom" and not story_encounter.is_empty():
			u.attack_profile={"untargeted":["skill"],"point_cast":["chain"]}
		u.role_plate = RolePlate.make(role,displayed_level)
		units.append(u)
		_play(u,"idle")
	staged_actors.clear()
	team_focus.reset()
	team_focus.z_index=150
	if not story_encounter.is_empty():
		for i in range(ally_slots + story_enemy_placement.size(), units.size()):
			var unit := units[i]
			unit.feet = _campaign_entry_clear(unit.feet, false)
		units[0].actor.preview.pivot.rotation.y=float(units[0].team_heading)
	rear_support=preload("res://scripts/hunt_rear_support.gd").new(self)
	followup=preload("res://scripts/hunt_followup_00133.gd").new(self)
	_setup_opening_lanes()
	line21.setup(self)
	if stone.is_empty() and int(story_encounter.get("number",0)) in range(42,61):
		river351=preload("res://scripts/river_tactics351.gd").new()
		add_child(river351)
	for i in ally_slots:
		if i>=huds.size():_add_skill_hud(i)
		var hud:HUD=huds[i]
		if not story_encounter.is_empty():
			hud.visible = not bool(units[i].get("story_dormant", false))
			var visible_count := opening_party.size()
			if story_encounter.party.size()==1 and i==0:
				hud.position.x=447.
			if story_join_slot>=0:
				hud.place_local_combat_hud(480.+128.*(float(i)-float(visible_count-1)*.5))
			elif bool(story_encounter.get("free_replay", false)) and hud.visible and visible_count > 1:
				var position_in_party := opening_party.find(Hunt.FORMATION_HERO_IDS[i])
				hud.place_local_combat_hud(480.+128.*(float(position_in_party)-float(visible_count-1)*.5))
	_draw_pose(0.0)

func configure_spotlight(dust:Callable,flash:Callable,stars:Callable,duration:float,strength:float)->void:
	parry_dust=dust;parry_light=flash;parry_stars=stars
	spotlight_duration=duration;spotlight_strength=strength
	parry_ground=Node2D.new();add_child(parry_ground);move_child(parry_ground,0)
	parry_ground.draw.connect(_paint_parry_ground)
	parry_front=Node2D.new();parry_front.z_index=602;add_child(parry_front)
	parry_front.draw.connect(_paint_parry_front)

func _paint_uram_ground()->void:
	for fan in uram_short_fans:
		if bool(fan.get("shout",false)):continue
		if bool(fan.get("combined", false)):
			uram_combined.draw(uram_ground_layer,fan.from,fan.axis,elapsed-float(fan.at))
		else:UramCounterWave.draw_fan(uram_ground_layer,fan.from,fan.ground,fan.axis,fan.reach,(elapsed-float(fan.at))/float(fan.span),false,true)
	for event in uram_ground_events:
		uram_ground_draw.call(event.origin,event.end,elapsed-float(event.at),uram_ground_layer)

func _pose_uram_ground(u:Dictionary,actor)->void:
	var view:HybridCharacter=actor.preview
	if not is_instance_valid(view.club):return
	var target:Vector2=units[u.victim].feet
	var heading:=_ground_heading(view.camera,u.feet.direction_to(target))
	var axis:=Vector3(sin(heading),0.,cos(heading))
	var clock:float=u.age
	var sk:Skeleton3D=view.skeleton
	var visible_at:=SaebomMelee.uram_floor_visible_age(clock,float(u.get("floor_impact_age",-1.)),actor.duration)
	if absf(visible_at-clock)>.00001:actor.sample(visible_at,false)
	SaebomMelee.weight_uram_floor_pose(view,visible_at)
	var pins:Dictionary=u.get("floor_pins",{})
	var inverse:=sk.global_transform.affine_inverse()
	for joint in pins:
		sk.set_bone_global_pose(joint,inverse*pins[joint])
		sk.force_update_all_bone_transforms()
	view.update_equipment()
	var ground_y:float=u.get("floor_y",view.pivot.global_position.y)
	SaebomMelee.aim_uram_floor_club(view,axis,visible_at,ground_y)
	var tip:Vector3=view.club.to_global(Vector3(view.club.get_aabb().end.x*.85,0.,0.))
	if clock<SaebomMelee.URAM_FLOOR_CONTACT or float(u.get("floor_cast_at",-1.))>=0.:return
	u.floor_cast_at=elapsed
	u.floor_impact_age=clock
	if uram_ground_sound.is_valid():uram_ground_sound.call()
	tip=SaebomMelee.uram_ground_screen_mark(view.camera,tip,ground_y)
	var floor_mark:=view.position+(view.display.position+view.camera.unproject_position(tip)*view.display.scale)*view.scale
	# Preserve the legacy single target/range rule in _resolve. Draw direction
	# from the grounded club only, not a second impact flash at the receiver.
	uram_ground_events.append({"origin":floor_mark,"end":floor_mark+(target-floor_mark).limit_length(77.0),"at":elapsed})

func spotlight_dim()->float:
	if spotlight_clock<0.:return 0.
	return spotlight_strength*smoothstep(0.,.22,spotlight_clock)*(1.-smoothstep(1.57,spotlight_duration,spotlight_clock))

func _spotlight_parry(attacker:int,defender:int,contact_point:Vector2)->void:
	if not parry_dust.is_valid() or spotlight_clock>=0.:return
	spotlight_attacker=attacker;spotlight_defender=defender
	var incoming:Vector2=units[attacker].feet
	var held:Vector2=units[defender].feet
	spotlight_floor=held.lerp(incoming,.35)
	spotlight_contact=contact_point
	spotlight_forward=held.direction_to(incoming)
	spotlight_clock=0.
	combo_opener=attacker
	parry_spotlight_started.emit()

func _paint_parry_ground()->void:
	if spotlight_clock<0.:return
	parry_dust.call(spotlight_floor,spotlight_forward,spotlight_clock,parry_ground)

func _paint_parry_front()->void:
	if spotlight_clock>=0.:
		parry_light.call(spotlight_contact,spotlight_forward,spotlight_clock,parry_front)
		var attacker:=units[spotlight_attacker]
		if int(attacker.hp)>0 and squad_stuns.has(spotlight_attacker):
			parry_stars.call(_deer_tip(attacker)-Vector2(6.,25.),clampf(spotlight_clock/2.25,0.,1.),parry_front)
	for index in squad_stuns:
		if index!=spotlight_attacker and int(units[index].hp)>0:
			parry_stars.call(_deer_tip(units[index])-Vector2(6.,25.),clampf((elapsed-float(squad_stuns[index]))/1.15,0.,1.),parry_front)

func place_bottom_hud(shift:float)->void:
	if not local_melee_polish:return
	for hud in huds:hud.position.y=406.+shift

func _update_saebom_range()->void:
	if line21.active:return
	if not local_melee_polish or units[2].hp<=0:return
	var target:=_target(2)
	if target<0:return
	var u:=units[2]
	_sample_saebom_mode(u,target)
	if u.move in ["attack","skill","chain"]:
		huds[2].set_saebom_distance_icon(bool(u.get("bom_shove",false)) if u.move=="attack" else bool(u.get("bom_near_skill",false)) if u.move=="skill" else bool(u.get("bom_close",false)),NEAR_SAE_2SP)
		return
	huds[2].set_saebom_distance_icon(bool(u.get("bom_close",false)),NEAR_SAE_2SP)

const SAEBOM_MELEE_ENTER := 65.0

func _remember_saebom_proximity(u:Dictionary,target:int)->void:
	if campaign_saebom != null:return
	if not bool(u.get("saebom_melee_pending",false)) and target >= ally_slots and target<units.size():
		var enter := SAEBOM_MELEE_ENTER if story_encounter.is_empty() else _campaign_standoff() + (SAEBOM_MELEE_ENTER - 59.0)
		u.saebom_melee_pending=(u.feet as Vector2).distance_to(units[target].feet)<=enter

func _sample_saebom_mode(u:Dictionary,target:int)->void:
	if campaign_saebom != null:return
	if bool(u.get("bom_close",false)) or u.move=="death":return
	_remember_saebom_proximity(u,target)
	if not bool(u.get("saebom_melee_pending",false)) or float(u.get("saebom_switch_hit_until",-INF))>elapsed or u.move not in ["idle","walk","run"]:return
	for stone in missiles:
		if int(stone.from)==2:return # A released projectile may outlast its caster pose.
	for j in range(ally_slots,units.size()):
		var foe:=units[j]
		if foe.hp>0 and foe.victim==2 and foe.move in ["attack","skill"] and foe.contact>=0.:return
	u.bom_close=true

func set_input_paused(value:bool)->void:
	input_paused=value
	_draw_pose(0.0)

func grant_sp()->void:
	for i in ally_slots:
		if units[i].hp>0:units[i].sp=3.0
	_draw_pose(0.0)

func _play(u:Dictionary,key:String)->void:
	if u.slot == 0:
		u.erase("parry_finisher")
		u.erase("single_finisher")
		u.erase("refund_due")
		u.erase("break_locked")
	if u.id=="dangun":u.erase("oath_cast")
	if int(u.slot)>=ally_slots and _parry_feedback_enabled():
		guard_serial += 1
		u.parry_id = guard_serial
	if u.slot == 1:
		_uram_ready_cached = false
		u.erase("parry_try")
		u.erase("parry_error")
	pose_transition = true
	# End of recovery or interruption, never the contact frame.
	if u.slot == ally_slots and u.move == "skill" and key != "skill":
		if _scheduled_boss() and u.hp > 0:
			# A cancelled special spent its slot, but neither hit nor earned a parry.
			if boss_guard < 1. and charge_count > 0 and resolved_charge < charge_count:
				resolved_charge = charge_count
				brace_until = elapsed
			_finish_charge()
		if story_encounter.get("number",0) == 5:story_first_charge_resolved = true
	if chain_window.active() and not chain_window.guard_confirmed:
		if int(u.slot)==guard_source_slot or StringName(u.id)==chain_window.order[0]:
			chain_window.fail_guard(chain_window.generation)
	if u.id=="saebom" and campaign_saebom!=null and u.move=="skill" and key!="skill" and u.age<u.actor.duration:
		story_contact_audio.emit("campaign_bom_cancel",2)
	if int(u.slot)==1 and key=="idle" and u.move in ["walk","run"]:
		u.uram_ready_at=elapsed
	if campaign_saebom!=null and u.id=="saebom":
		if key=="idle" and u.move=="skill" and u.age>=u.actor.duration and int(u.get("warp_hit",0))==5:
			crane_rest_at=_effect_clock()
			crane_rest_feet=u.feet
			crane_rest_target=units[int(u.victim)].feet
		elif key in ["skill","chain","hit","death"]:
			crane_rest_at=-INF
			warp_departures.clear()
	if uram_res072 != null and int(u.slot) == 1 and key in ["hit", "death"]:
		if not uram_res072.basic.is_empty() and elapsed < float(uram_res072.basic.at) + UramRes072.BASIC_RELEASE:
			uram_res072.basic.clear()
		if not uram_res072.taunt.has("hit_at"):
			uram_res072.taunt.clear()
		uram_res072.slam.clear()
		uram_res072.parry.clear()
		if key=="death":
			uram_res072.parry_hint.clear()
			u.erase("uram_parry_ready_at")
			u.erase("uram_parry_attempted")
		elif not uram_res072.parry_hint.is_empty():
			uram_res072.parry_hint.expected_contact=elapsed
			uram_res072.parry_hint.cancelled=true
		if uram_combat_effects != null: uram_combat_effects.clear()
	if uram_basic_v6!=null and int(u.slot)==1 and key in ["hit","death","skill","chain"]:uram_basic_v6.clear()
	if int(u.slot)==1 and key!="chain":
		u.uram_ultimate_active=false
		if uram_res072 != null: uram_res072.slam.clear()
	if wildlife_audio != null and int(u.slot) >= ally_slots:
		wildlife_audio.cancel(int(u.slot))
	if story_han_basic_v6!=null and int(u.slot)==0 and key in ["hit","death","skill","chain"]:story_han_basic_v6.clear()
	if story_han_trail != null and int(u.slot) == 0:
		story_han_trail.clear()
		if key == "death":
			_clear_han_dash_echo()
	if u.has("jade") and u.jade.last!="":u.jade.reset()
	var charge := u.get("charge_fx") as BoarChargeView
	if charge != null:
		if key == "skill":
			u.erase("charge_hit_at")
			charge.begin_cast(u.actor.preview.length("req046_skill_anticipation"))
		elif key == "idle" and u.move == "skill" and u.age >= u.actor.duration:
			charge.end_cast()
		elif u.move == "skill" or key == "death":
			charge.clear()
	if u.id=="saebom" and campaign_saebom!=null:
		if key in ["walk","run"]:
			u.approved_drawn=false
			u.erase("draw_started")
		elif key=="idle" and not u.get("approved_drawn",false) and not u.has("draw_started"):
			var slowdown:=campaign_saebom.span("stop") if u.move=="run" else 0.
			u.draw_started=elapsed+slowdown
		elif key in ["attack","skill","chain","hit","death"]:
			u.approved_drawn=true
		if key in ["attack","skill","chain","death"]:
			u.erase("charge_recoil_at")
	if u.id=="saebom" and campaign_saebom!=null and u.move=="chain" and u.contact>=0. and key!="chain":
		rally_silver_cast_at=-INF
		if approved_saebom!=null and rally_veil.landed_at>elapsed:rally_veil.land(elapsed-.5)
	if key in ["skill","chain"] and u.id in ["bau","gahui"] and u.move=="attack" and (u.contact>=0. or u.id=="gahui"):
		_carry_launched(u)
	u.actor.play(key);u.move=key;u.age=0.0;u.contact=-1.0
	if int(u.slot)<huds.size() and (key=="skill" if huds[int(u.slot)].protection_first else key in ["chain","counter"]):
		huds[int(u.slot)].notify_skill_started("chain")
	if u.id=="saebom" and campaign_saebom!=null and key=="death":u.actor.duration=campaign_saebom.span("death")
	if local_melee_polish and u.id=="saebom" and key=="chain":
		rally_silver_cast_at=elapsed
		if u.get("story_arrival_rally",false) and approved_saebom!=null and rally_veil.approved_mode and (followup==null or not followup.has_protection()):
			rally_veil.land(elapsed+2.60/Tempo.rate("saebom","chain"))
	if u.id=="saebom" and key not in ["attack","skill"]:
		u.bom_shove=false;u.bom_near_skill=false

func _action_rate(unit:Dictionary)->float:
	if unit.id=="hangyeol" and unit.move=="chain" and not defer_finisher_audio and not unit.has("parry_finisher") and not story_controls_locked(): return 1.0
	if unit.id=="bau" and unit.move=="attack":return 1.0
	# v22 already authors its compressed2.6s clock; battle2X still owns dt once.
	if approved_saebom!=null and unit.id=="saebom" and unit.move in ["skill","attack"]:return 1.0
	var parry:bool=unit.id=="uram" and unit.move in ["chain","counter"] and not unit.get("uram_ultimate_active",false)
	var rate := Tempo.rate(str(unit.id),str(unit.move),parry)
	return HanBasicClock.attack_rate() if unit.slot == 0 and story_han_view != null and unit.move == "attack" else rate

func _free_to_cast(i:int)->bool:
	return not input_paused and not story_controls_locked() and not ended and units[i].hp>0 and units[i].move in ["idle","run","walk","attack","hit"]

func _role_index(role:StringName)->int:
	for i in ally_slots:
		if StringName(units[i].id)==role:return i
	return -1

func _role_ready(role:StringName)->bool:
	var index:=_role_index(role)
	if index<0:return false
	var u:=units[index]
	return story_allows(index,chain_window.skills[role]) and (u.sp+.000001>=3. or _taunt_credit(index)) and not u.has("han_boss_knockdown") and float(u.get("uram_splash_stun_until",0.))<=elapsed

func _guard_contact(defender:Dictionary,attacker:int,blocked:bool)->void:
	if not chain_window.active() or chain_window.guard_confirmed or attacker!=guard_source_slot:return
	var token:=int(defender.get("guard_generation",-1))
	if not blocked:
		chain_window.fail_guard(token)
		return
	var ready:=[]
	for role in chain_window.order.slice(1):ready.append(_role_ready(role))
	chain_window.confirm_guard(input_seconds,token,ready)

func _request(key:String,i:int,tutorial:=false,automatic:=false,within_step:=false)->void:
	if committing_skill or i<0 or i>=ally_slots:return
	if key=="skill" and _reserve_practice_guard(i):return
	if automatic and _uses_skill_assist() and key != "skill": return
	var u:=units[i]
	var role:=StringName(u.id)
	var participant:bool=not tutorial and not story_encounter.is_empty() and chain_window.order.has(role) and chain_window.skills.get(role)==key
	var starter:bool=participant and role==chain_window.order[0]
	var source:=_squad_guard_candidate() if starter else -1
	var attempt:bool=starter and (source>=ally_slots or _pending_uram_skill()>=ally_slots)
	var accepted:=false
	committing_skill=true
	if participant and (chain_window.active() or attempt):
		if not automatic or not chain_window.active():
			var manual_special := not automatic and manual_generation == chain_window.generation and not special_choice.is_empty()
			defer_finisher_audio = manual_special and role == &"hangyeol"
			var step:=chain_window.accept(role,input_seconds,func(id):return _role_ready(id) and _cast(key,i,false))
			accepted=not step.is_empty()
			if accepted and not automatic and soft_field() and effect_level<2 and i<huds.size() and int(step.index)>0:
				huds[i].chain_focus.confirm_link()
			if i==0 and key=="chain" and step.get("full",false) and step.get("finished",false):
				# Snapshot only this accepted finisher. At 2X the rally can expire during the cut.
				_lock_parry_finisher(u,manual_special)
				if defer_finisher_audio:
					u.single_finisher = true
					u.contact = float(special_choice.contact)/special_choice.rate
					if not _begin_special(u):story_contact_audio.emit("han_finish196",3)
			elif manual_special and role == &"dangun" and step.get("full",false) and step.get("finished",false):
				u.oath_cast = true
				u.grace_done = false
				u.contact = float(special_choice.contact)/special_choice.rate
				_begin_special(u)
			defer_finisher_audio = false
			if step.get("await_guard",false):
				manual_generation = -1 if automatic else int(step.generation)
				u.guard_generation=step.generation
				guard_source_slot=source
				if source<ally_slots:chain_window.fail_guard(step.generation)
	else:
		var trio:bool=tutorial and i==0 and key=="chain" and story_demo_active() and story_demo.allow_next_chain and story_demo.number==4 and special_choice.get("id")=="suhosamgyeol"
		defer_finisher_audio=trio
		accepted=_cast(key,i,tutorial)
		if accepted and trio:
			_lock_parry_finisher(u,true)
			u.single_finisher=true
			u.contact=float(special_choice.contact)/special_choice.rate
			if not _begin_special(u):story_contact_audio.emit("han_finish196",3)
		defer_finisher_audio=false
	committing_skill=false
	if not accepted:return
	if not tutorial:_cast_feedback(i,key,automatic)
	if not tutorial and not automatic and not within_step:lesson_cast.emit(i,key)
	# Manual input precedes the battle tick. Update the buttons immediately,
	# then present the squad once in that tick, like automatic requests.
	if within_step:
		pose_transition=true
	elif not tutorial and story_encounter.get("number",0) >= 5 and not story_controls_locked():
		pose_transition=true
		_sync_skill_huds(0.)
	else:
		_draw_pose(0.)

func _cast(key:String,i:int,tutorial:bool)->bool:
	var cost:=2 if key=="skill" else 3
	var credit:bool=key=="chain" and not tutorial and _taunt_credit(i)
	# A successful taunt counts toward this one correctly timed guard only.
	if credit:cost=1
	if units[i].has("han_boss_knockdown") or (i == 0 and is_finite(han_entry_draw_at) and story_han_view != null and not story_han_view.hunt137 and elapsed < han_entry_draw_at + HanHuntGrip.DURATION):
		return false
	var demonstrated:bool=tutorial and story_demo_active() and story_demo.accepts_request(i)
	if (not demonstrated and (not story_allows(i,key) or not _free_to_cast(i))) or units[i].sp+0.000001<float(cost):return false
	var target:=_default_target(i)
	if not tutorial and not chain_window.active() and team_focus.accepts(self,i,units[i].focus_role,key):target=team_focus.slot
	if target<0:return false
	units[i].sp=maxf(0.,units[i].sp-float(cost))
	if credit:units[i].erase("parry_credit")
	skill_started.emit(str(units[i].id), key, cost)
	if units[i].id=="saebom" and not story_encounter.is_empty():
		# Use the existing animation keys for both manual practice and regular combat.
		key="skill" if key=="chain" else "chain"
	if uram_res072 != null and i == 1 and key == "chain":
		if demonstrated and int(story_encounter.number)==3:_begin_uram_slam(target)
		else:_begin_uram_spirit_parry(target)
	elif local_melee_polish and i==1 and key=="chain":
		var guard_index:=_squad_guard_candidate()
		_begin(i, "chain" if guard_index >= 0 else "counter", target)
		units[i].guard_source = guard_index
	else:_begin(i,key,target)
	if i==2 and key=="skill":
		_update_saebom_range()
	return true

func _squad_guard_candidate(lead:=0.0)->int:
	var id:=-1
	var delay:=URAM_GUARD_EARLIEST+lead
	for i in range(ally_slots,units.size()):
		var u:=units[i]
		if _scheduled_charge_stage() and u.move != "skill":continue
		var remaining:=float(u.contact)-float(u.age)
		if u.hp>0 and u.victim==1 and u.move in ["skill","attack"] and remaining>URAM_GUARD_LATEST and remaining<delay:
			delay=remaining
			id=i
	return id

const URAM_TAUNT_SECONDS := 5.0
const URAM_TAUNT_RANGE := 99.0
const URAM_TAUNT_MIN_DOT := .45

func _story_uram_tank()->bool:
	return not story_encounter.is_empty()

static func _uram_tank_damage(amount:int,taunt:bool,stats:Dictionary)->int:
	var taken := 5000 if taunt else int(stats.get("damage_taken_bp", 7000))
	return floori(maxi(0,amount)*taken/10000.0)

func _taunt_target_for_uram()->int:
	var uram:=units[1]
	var ground:Vector2=uram.feet
	var aiming:int=uram.victim
	var forward:=Vector2.RIGHT
	if aiming >= ally_slots and aiming<units.size():
		var aim:Vector2=units[aiming].feet
		if not ground.is_equal_approx(aim):forward=ground.direction_to(aim)
	# When several enemies are in the cone, take the nearest incoming
	# parry opportunity in time, then use the existing ordinary priorities.
	var limit:=_enemy_reach(URAM_TAUNT_RANGE)+.0001
	var urgent:=-1
	var soonest:=INF
	for j in range(ally_slots,units.size()):
		var candidate:=units[j]
		if candidate.hp<=0 or candidate.get("story_dormant",false):continue
		var windup:bool=candidate.move=="skill" and float(candidate.contact)>float(candidate.age)
		if windup:
			if _charge_defender(j)!=1:continue
		elif candidate.move not in ["idle","walk","run"] or _charge_preview_target(j)!=1:continue
		var delta:Vector2=candidate.feet-ground
		if delta.length()>=limit or delta.normalized().dot(forward)<URAM_TAUNT_MIN_DOT:continue
		var delay:=float(candidate.contact)-float(candidate.age) if windup else INF
		if urgent<0 or delay<soonest:
			urgent=j
			soonest=delay
	if urgent>=0:return urgent
	var selected:=-1
	var distance := limit
	var fallback:=-1
	var fallback_gap:=distance
	for j in range(ally_slots,units.size()):
		var enemy:=units[j]
		if int(enemy.hp)<=0 or enemy.get("story_dormant",false):continue
		var committed:bool=enemy.move in ["attack","skill","chain","counter"] and float(enemy.contact)>=0.0
		var current:int=int(enemy.victim) if committed else _target(j)
		var offset:Vector2=enemy.feet-ground
		var gap:=offset.length()
		if offset.normalized().dot(forward)<URAM_TAUNT_MIN_DOT:continue
		if river351!=null and river351.watching(j) and gap<=_enemy_reach(URAM_TAUNT_RANGE):return j
		if gap>=distance:continue
		if current==1:
			if gap<fallback_gap:
				fallback=j
				fallback_gap=gap
			continue
		selected=j
		distance=gap
	return selected if selected>=0 else fallback

func _resolve_uram_taunt()->void:
	if uram_res072 != null:
		_resolve_uram_spirit_taunt()
		return
	var uram:=units[1]
	var target:=_taunt_target_for_uram()
	var ground:Vector2=uram.feet
	var forward:=Vector2.RIGHT
	if int(uram.victim) >= ally_slots and int(uram.victim)<units.size():
		forward=ground.direction_to(units[uram.victim].feet)
		if forward.is_zero_approx():forward=Vector2.RIGHT
	if is_instance_valid(paint):
		var view:HybridCharacter=uram.actor.preview
		if view.combat_art != null:
			var target_feet: Vector2 = units[int(uram.victim)].feet if int(uram.victim) >= ally_slots else ground + forward * URAM_TAUNT_RANGE
			approved_taunt_event = {"target": target_feet, "at": elapsed}
		else:
			var sk:Skeleton3D=view.skeleton
			var head:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("head")).origin)
			var mouth := Knife.project(view, head + view.pivot.global_basis.z.normalized() * .13 + Vector3.UP * .045)
			uram_short_fans.append({"from":mouth,"axis":forward,"at":elapsed,"span":.96 / .70 + .40,"shout":true})
		paint.queue_redraw()
	if not story_encounter.is_empty():story_contact_audio.emit("campaign_uram_skill",2)
	if target<0:return
	var enemy:=units[target]
	enemy.uram_taunted_until=elapsed+URAM_TAUNT_SECONDS
	uram.uram_taunt_guard_until=elapsed+URAM_TAUNT_SECONDS
	if not (enemy.move=="skill" and enemy.contact>=0. and _charge_defender(target)==1):
		_play(enemy, "walk" if (enemy.feet as Vector2).distance_to(ground) > _gap(target) + 2.0 else "idle")
	enemy.victim=1
	enemy.next=maxf(float(enemy.next),elapsed+.18)
	var hit_power=int(_campaign_ally_stats(1).attack)
	_subtract_hp_and_show(target,line21.resolve(self,1,target,hit_power,"taunt") if line21.active else hit_power,-1,false,false,false,"skill", 1)
	if enemy.hp <= 0: _play(enemy, "death")
	else:_credit_next_guard(enemy)
	hits.append({"from":1,"target":target,"type":"taunt","result":"redirected","hp":enemy.hp})


func _resolve_uram_spirit_taunt() -> void:
	var cast := uram_res072.taunt
	if cast.is_empty() or cast.has("hit_at"):
		return
	var index: int = cast.target
	if index < ally_slots or units[index].hp <= 0:
		return
	var enemy := units[index]
	cast.point = _ranged_impact_anchor(enemy, enemy.feet - Vector2(0, 25))
	cast.hit_at = elapsed
	var stats:=_campaign_ally_stats(1)
	var taunt_power:=int(stats.get("taunt",roundi(float(stats.skill)*.5)))
	_subtract_hp_and_show(index, line21.resolve(self,1,index,taunt_power,"taunt") if line21.active else taunt_power,-1,false,false,false,"skill", 1)
	story_contact_audio.emit("campaign_uram_skill", 2)
	if enemy.hp <= 0:
		_play(enemy, "death")
		return
	var charging:bool=enemy.move=="skill" and enemy.contact>=0. and _charge_defender(index)==1
	if not charging:
		_play(enemy, "idle")
		enemy.contact = -1.0
	enemy.victim=1
	_credit_next_guard(enemy)
	enemy.uram_spirit_taunt_hit = elapsed
	story_contact_audio.emit("campaign_uram_alert",2)
	enemy.uram_spirit_taunt_scale = cast.scale
	enemy.uram_spirit_turn_from = enemy.actor.preview.pivot.rotation.y
	enemy.uram_spirit_taunt_start = elapsed if charging else elapsed + UramRes072.TAUNT_SETTLE
	enemy.uram_taunted_until = float(enemy.uram_spirit_taunt_start) + UramRes072.TAUNT_SECONDS
	enemy.next = maxf(float(enemy.next), float(enemy.uram_spirit_taunt_start))
	# The target lock and the existing five-second damage reduction have separate durations.
	units[1].uram_taunt_guard_start = enemy.uram_spirit_taunt_start
	units[1].uram_taunt_guard_until = float(enemy.uram_spirit_taunt_start) + URAM_TAUNT_SECONDS
	hits.append({"from": 1, "target": index, "type": "taunt", "result": "hit", "hp": enemy.hp})


func _begin_uram_spirit_parry(fallback: int) -> void:
	var committed := _squad_guard_candidate()
	# A late or early input can still show the pre-contact ghost for an incoming attack.
	var incoming := committed if committed >= ally_slots else _squad_guard_candidate(1.05)
	if incoming < ally_slots: incoming=_pending_uram_skill()
	if incoming < ally_slots:
		_begin_uram_slam(fallback)
		return
	var expected: float = INF
	if incoming >= ally_slots:
		expected = elapsed + float(units[incoming].contact) - float(units[incoming].age)
	var target := incoming if incoming >= ally_slots else fallback
	_begin(1, "chain", target)
	var uram := units[1]
	uram.guard_source = committed
	if _parry_feedback_enabled() and incoming >= ally_slots and units[incoming].move=="skill":
		uram.parry_try = int(units[incoming].get("parry_id",-1))
		uram.parry_error = "" if committed == incoming else ("조금 빨랐어요" if _guard_time(incoming)>=URAM_GUARD_EARLIEST else "조금 늦었어요")
	uram.contact = -1.0
	uram.actor.duration = maxf(1.57, expected - elapsed + .28) if is_finite(expected) else 1.57
	uram_res072.parry = {"at": elapsed, "expected_contact": expected, "source": incoming, "sign_x": _uram_spirit_direction(target), "scale": _uram_spirit_scale()}
	if not uram.has("uram_parry_ready_at"): uram.uram_parry_ready_at=elapsed
	uram.uram_parry_attempted=true
	if uram_res072.parry_hint.is_empty():
		uram_res072.parry_hint={"at":float(uram.uram_parry_ready_at),"expected_contact":expected,"origin":uram.feet,"scale":_uram_spirit_scale(),"sign_x":_uram_spirit_direction(target)}

func _pending_uram_skill() -> int:
	var selected := -1
	var first := INF
	for index in range(ally_slots,units.size()):
		var unit: Dictionary=units[index]
		var remaining:=float(unit.contact)-float(unit.age)
		if unit.hp>0 and unit.move=="skill" and unit.victim==1 and unit.contact>=0.0 and remaining>0.0 and float(unit.get("uram_splash_stun_until",0.0))<=elapsed and remaining<first:
			selected=index
			first=remaining
	return selected

func _sync_uram_anticipation() -> void:
	if uram_res072==null or units[1].hp<=0: return
	var unit: Dictionary=units[1]
	if unit.move=="chain": return
	var source:=_pending_uram_skill()
	if source >= ally_slots:
		var enemy: Dictionary=units[source]
		var started:=float(enemy.get("uram_threat_at",elapsed-float(enemy.age)))
		var hint:=uram_res072.parry_hint
		if hint.is_empty() or int(hint.get("source",-1))!=source or absf(float(hint.at)-started)>.001:
			unit.uram_parry_ready_at=started
			unit.uram_parry_attempted=false
			uram_res072.parry_hint={"at":started,"source":source,"expected_contact":started+float(enemy.contact),"origin":unit.feet,"scale":_uram_spirit_scale(),"sign_x":_uram_spirit_direction(source)}
		else:
			hint.origin=unit.feet
	elif not uram_res072.parry_hint.is_empty():
		var hint:=uram_res072.parry_hint
		if not hint.get("cancelled",false):
			hint.expected_contact=minf(float(hint.expected_contact),elapsed)
			hint.cancelled=true
		if elapsed>float(hint.expected_contact)+.56:
			uram_res072.parry_hint.clear()
			unit.erase("uram_parry_ready_at")
			unit.erase("uram_parry_attempted")

func _begin_uram_slam(target: int) -> void:
	_begin(1,"chain",target)
	var unit: Dictionary=units[1]
	unit.contact=-1.0
	unit.actor.duration=2.95
	unit.next=elapsed+2.95/Tempo.rate("uram","chain")+.4
	unit.uram_ultimate_active=true
	unit.uram_slam_at=elapsed
	unit.guard_source=-1
	unit.erase("uram_parry_ready_at")
	uram_res072.parry.clear()
	uram_res072.parry_hint.clear()
	uram_res072.slam={"at":elapsed,"expected_contact":elapsed+1.62/Tempo.rate("uram","chain"),"tempo":Tempo.rate("uram","chain"),"origin":unit.feet,"scale":_uram_spirit_scale(),"sign_x":_uram_spirit_direction(target),"target":target}

func _advance_uram_slam() -> void:
	if uram_res072==null or uram_res072.slam.is_empty(): return
	var unit: Dictionary=units[1]
	var cast:=uram_res072.slam
	if ended or unit.hp<=0 or unit.move!="chain" or not unit.get("uram_ultimate_active",false):
		cast.clear()
		return
	if elapsed<float(cast.at)+1.62/float(cast.get("tempo",1.0)) or cast.has("hit_at"): return
	cast.hit_at=elapsed
	unit.actor.preview.combat_art.sample_review_slam(1.62)
	var plate: Node3D=unit.actor.preview.combat_art.shield
	if plate.has_meta("review_ground_point"): cast.wave_origin=_project_actor_point(unit.actor.preview,plate.get_meta("review_ground_point"))
	_apply_uram_story_counter(int(cast.target),true)
	uram_ordinary_impact.emit()
	story_contact_audio.emit("campaign_uram_counter",3)


func _uram_spirit_direction(target: int) -> float:
	return -1.0 if target >= ally_slots and units[target].feet.x < units[1].feet.x else 1.0


func _advance_uram_spirit_parry() -> void:
	var cast := uram_res072.parry
	if not cast.has("hit_at") or cast.has("counter_applied") or elapsed + .000001 < float(cast.hit_at) + UramRes072.PARRY_SHOVE:
		return
	cast.counter_applied = true
	if is_instance_valid(guard_fx) and _parry_feedback_enabled():
		var enemy := units[int(cast.source)]
		if enemy.hp > 0:
			guard_fx.shatter(Vector2(enemy.feet) - Vector2(0,38),input_seconds,hud_sound_enabled)
	uram_ordinary_impact.emit()
	story_contact_audio.emit("campaign_uram_counter", 3)
	_apply_uram_story_counter(int(cast.source))

func _target(i:int)->int:
	if i>=0 and i<ally_slots and team_focus.slot>=0:
		var order:int=team_focus.melee_order(self,i)
		if order>=0:return order
	if team_focus.slot>=0 and i>=0 and i<ally_slots and units[i].hp>0 and team_focus.accepts(self,i,units[i].focus_role):
		return team_focus.slot
	return _default_target(i)

# Only combat actions with a real charge block belong here. Tank labels and
# combo membership alone do not guarantee a guard. SP is checked at input.
const CHARGE_PARRY_MOVES := {&"uram": "chain"}

func _charge_defender(i:int)->int:
	if i<ally_slots or i>=units.size() or not _scheduled_charge_stage():return -1
	var choice:=-1
	var priority:=-1
	for k in ally_slots:
		var member:=units[k]
		var action:String=CHARGE_PARRY_MOVES.get(StringName(member.id),"")
		if action.is_empty() or not story_allows(k,action):continue
		# A second active defender takes precedence over a stunned one.
		# Ties preserve the engagement, then use deployment order.
		var mobile:bool=not member.has("han_boss_knockdown") and float(member.get("uram_splash_stun_until",0.))<=elapsed
		var rank:=(2 if mobile else 0)+(1 if k==int(units[i].victim) else 0)
		if rank>priority:
			choice=k
			priority=rank
	return choice

func _charge_preview_target(i:int)->int:
	if i<ally_slots or not stone.is_empty() or next_charge-battle_elapsed()>1.55:return -1
	var stage:=int(story_encounter.get("number",0))
	if stage<41 or stage>60 or charge_count>=int(story_encounter.get("charges",3)):return -1
	if not _story_enemy_can_use_skill(units[i]):return -1
	return _charge_defender(i)

func _taunt_credit(i:int)->bool:
	if i!=1 or not units[1].has("parry_credit") or units[1].hp<=0 or units[1].sp+.000001<1.:return false
	var src:=_squad_guard_candidate()
	return src>=ally_slots and units[1].parry_credit==charge_count and units[src].move=="skill"

func _credit_next_guard(enemy:Dictionary)->void:
	var stage:=int(story_encounter.get("number",0))
	if stage<41 or stage>60 or not stone.is_empty() or enemy.hp<=0 or not _scheduled_charge_stage():return
	units[1].parry_credit=charge_count if _pending_uram_skill()>=ally_slots else charge_count+1

func _default_target(i:int)->int:
	var guard_target:=_charge_preview_target(i)
	if guard_target>=0:return guard_target
	if line21.active and i<ally_slots:
		var front:int=line21.front(self,i)
		if front>=0:return front
	if i >= ally_slots:
		if _story_uram_tank() and units[1].hp>0 and float(units[i].get("uram_spirit_taunt_start",0.))<=elapsed and float(units[i].get('uram_taunted_until',0.))>elapsed:return 1
		if stag_practice and charge_count == 0 and i == ally_slots and units[1].hp>0:return 1
		if story_uram_opening_targets.has(i) and units[1].hp>0:return 1
		if i == ally_slots and _story_teaching_first_charge():
			return 1
		return _local_enemy_target(i)
	if i == 1 and _story_teaching_first_charge():
		return ally_slots
	# Allied targeting keeps its original opening lane and nearest fallback.
	var assigned: int = ally_slots + i % maxi(1,units.size()-ally_slots)
	var assigned_alive: bool = assigned < units.size() and units[assigned].hp > 0
	if assigned_alive and (story_encounter.is_empty() or (units[i].feet as Vector2).distance_to(units[assigned].feet) <= _gap(i) + 8.0):
		return assigned
	var best:=-1
	var nearest:=INF
	for j in range(ally_slots,units.size()):
		if units[j].hp<=0:continue
		var d:float=units[i].feet.distance_squared_to(units[j].feet)
		if d<nearest:nearest=d;best=j
	if assigned_alive and nearest > pow(_gap(i) + 8.0, 2.0):
		return assigned
	return best

func _begin(i:int,key:String,target:int)->void:
	if key=="skill" and i>=ally_slots:
		var defender:=_charge_defender(i)
		if defender>=0:target=defender
	if i == 2 and followup != null:
		if key == "attack": followup.first_attack()
	if i==1 and key=="counter" and uram_res072!=null:
		_begin_uram_slam(target)
		return
	var u:=units[i]
	if i < ally_slots and u.id in ["gahui","bau"]:
		_begin_guest(i,key,target)
		return
	if i < ally_slots and not story_encounter.is_empty() and key in ["skill", "chain"]:
		campaign_cast_slot = i
		campaign_cast_move = key
	if i==2 and local_melee_polish and target>=0:_sample_saebom_mode(u,target)
	if i==1 and key=="skill" and not _story_uram_tank() and uram_ground_draw.is_valid():
		var view:HybridCharacter=u.actor.preview
		var sk:Skeleton3D=view.skeleton
		var pins:Dictionary={}
		for name in ["foot.L","foot.R"]:
			var foot:=sk.find_bone(name)
			if foot<0:continue
			var knee:=sk.get_bone_parent(foot)
			var hip:=sk.get_bone_parent(knee) if knee>=0 else -1
			for joint in [hip,knee,foot]:
				if joint>=0:pins[joint]=sk.global_transform*sk.get_bone_global_pose(joint)
		u["floor_pins"]=pins
		u["floor_y"]=view.pivot.global_position.y
	_play(u,key)
	if i==1 and key in ["attack","skill"] and _story_uram_tank():
		var view: HybridCharacter = u.actor.preview
		if view.combat_art != null:
			var clip := "10_SingleBash" if key == "attack" else "11_GroundPress"
			u.actor.duration = view.combat_art.authored_length(clip)
		else:
			var committed_duration: float = u.actor.duration
			u.actor.play("chain")
			u.actor.duration = committed_duration
	u.victim=target
	if river351!=null and i>=ally_slots:river351.begin(self,i,key,target)
	if i>=ally_slots and rear_support!=null:
		if line21.active and units[i].get("rear_protected",false):
			if key=="attack":units[i].shot_count=int(units[i].get("shot_count",0))+1
		# One opportunistic strike must not replace the ongoing frontline engagement.
		elif river351==null or i!=river351.owner_slot or river351.done or not is_finite(river351.committed):
			rear_support.remember(i,target)
	if i >= ally_slots and key=="skill":u.uram_threat_at=elapsed
	if key=="attack" and target==1:story_uram_opening_targets.erase(i)
	var dur:float=u.actor.duration
	u.contact=dur*.54
	if i == 0 and story_han_view != null:
		if key == "attack":
			if story_han_basic_v6!=null:story_han_basic_v6.begin()
			if han_patterns.is_empty():
				var pick := pattern_rng.randi_range(0,1)
				han_patterns.assign([1-pick,pick])
			u.pattern = han_patterns.pop_back()
			u.last_blade_age = 0.
			dur = HanBasicClock.ATTACK_LENGTH
			u.actor.duration = dur
			u.contact = HanBasicClock.FIRST_CONTACT
			story_han_swish_played = false
			story_han_cut_origin = Vector2.INF
		elif key in ["skill", "chain"]:
			var ultimate := key == "chain"
			u.short_solo = ultimate and not defer_finisher_audio and not chain_window.active() and not story_controls_locked()
			dur = (2.85 if u.short_solo else HAN_FINISH_END) if ultimate else HanRes070.SKILL_END
			u.actor.duration = dur
			u.contact = (1.8 if u.short_solo else HAN_FINISH_HIT) if ultimate else HanCastMotion.hit_time(false, 0)
			if ultimate:
				u.single_lock = target
				u.single_done = false
			u.erase("han_cast_damage")
			u.han_cast_hit = 0
			_start_story_han_res070(u, target, ultimate)
	if i == 1 and key in ["attack", "skill"] and approved_shield_mesh != null:
		u.contact = UramArt.BASH_IMPACT if key == "attack" else UramArt.TAUNT_IMPACT
	if i == 1 and uram_res072 != null:
		if key == "attack":
			var pattern:=uram_combo.begin()
			var times:Array=UramCombo.CONTACTS[pattern]
			u.uram_pattern=pattern
			story_contact_audio.emit(["campaign_uram_swing","campaign_uram_weight","campaign_uram_up"][pattern],1)
			u.contact=times[0]/UramCombo.RATE
			if uram_basic_v6!=null:uram_basic_v6.begin(pattern,times)
			u.uram_combo_hit=0
			var power:=float(_campaign_ally_stats(i).attack) if not story_encounter.is_empty() else float(RallyCloud.SQUAD_BASE)*float(story_allied_growth[i])
			if u.rally>elapsed:power*=1.20 if local_melee_polish else 1.25
			u.uram_combo_total=roundi(power)
			u.actor.duration = UramRes072.BASIC_END
			uram_res072.basic = {"at": elapsed, "tempo":Tempo.rate("uram","attack"), "target": target, "point": units[target].feet - Vector2(0, 25), "sign_x": _uram_spirit_direction(target), "scale": _uram_spirit_scale()}
		elif key == "skill":
			story_contact_audio.emit("campaign_uram_breath",1)
			u.contact = UramRes072.TAUNT_CONTACT
			u.actor.duration = UramRes072.TAUNT_END
			var selected := _taunt_target_for_uram()
			if selected >= ally_slots:
				u.victim = selected
			var point := _ranged_impact_anchor(units[u.victim], units[u.victim].feet - Vector2(0, 25))
			taunt_cast = true
			uram_res072.taunt = {"at": elapsed, "tempo":Tempo.rate("uram","skill"), "target": selected, "point": point, "sign_x": _uram_spirit_direction(u.victim), "scale": _uram_spirit_scale()}
		dur = u.actor.duration
	if local_melee_polish and i==1:
		if key=="chain":
			u.guarded=false
			u.contact=minf(URAM_GUARD_EARLIEST,dur)
		elif key=="counter":u.contact=minf(.46,dur)
	if i==1 and key=="skill" and not _story_uram_tank() and uram_ground_draw.is_valid():
		u["floor_cast_at"]=-1.0;u["floor_impact_age"]=-1.0
	if i >= ally_slots and key=="skill":
		u.contact=float(u.actor.preview.length("req046_skill_anticipation"))+.14
		# charge_count counts previous starts. Only the second cast changes.
		var extra:float = CHARGE_VARIATION.get(int(story_encounter.get("number",0)), 0.) if i==ally_slots and charge_count==1 else 0.
		u.delayed_blow = extra > 0.
		u.contact += extra
		u.actor.duration += extra
		dur += extra
	if i >= ally_slots and key in ["attack","skill"]:u.visual_contact=maxf(.05,u.contact)
	if u.has("jade") and key in ["attack", "skill"]:
		u.deer_contact = u.contact
	if u.has("tusk_fx") and key=="attack":
		u.tusk_fx.reset()
		u.tusk_contact = u.contact
	if i==2 and key!="chain":u.contact=dur*.61
	if i==2 and local_melee_polish and target>=0:
		var gap:float=u.feet.distance_to(units[target].feet)
		u.bom_shove=key=="attack" and u.bom_close
		u.bom_hop=clampf(82.-gap,0.,24.) if key=="skill" and u.bom_close else 0.
		u.bom_near_skill=key=="skill" and u.bom_close
		u.bom_strike=0
		if u.bom_near_skill:
			u.bom_hop=0.
			u.contact=Knife.contacts[0]
			dur=Knife.DURATION
		u.bom_origin=u.feet
		var away:Vector2=u.feet-units[target].feet
		u.bom_dir=away.normalized()
		if u.bom_shove:
			u.contact=dur*.48
			u["close_basic_edge"]=Vector2.INF
	if i==2 and campaign_saebom!=null and key in ["attack","skill","chain"]:
		u.actor.duration=campaign_saebom.span(key)
		match key:
			"attack":
				u.contact=13./30.
				if approved_saebom!=null:
					var adapter=campaign_saebom.v3_adapter
					adapter.style=adapter.rng.randi_range(0,2)
			"skill":
				u.contact = ArcReview.HITS[0]/ArcReview.ACTION_FPS
				if approved_saebom!=null:u.contact/=Tempo.rate("saebom","skill") # Preserve the previous damage snapshot clock.
				if approved_saebom!=null:u.bom_near_skill=false
				u.warp_hit=0
				u.erase("warp_damage")
				u.actor.duration = 2.10 if approved_saebom!=null else SaebomRes071.SKILL_SECONDS/ArcReview.SPEED
			"chain":
				u.contact = SaebomRes071.RALLY_CONTACT
				u.actor.duration += SaebomRes071.RALLY_MOTION_START
				campaign_rally_facing = _campaign_saebom_facing(u)
		# These clips follow the authored ranged animation rather than the final impact.
		if not story_encounter.is_empty():
			if key=="attack" and not bool(u.get("bom_shove",false)):
				story_contact_audio.emit("campaign_bom_"+["arc","solo","rise"][campaign_saebom.v3_adapter.style] if approved_saebom!=null else "campaign_bom_basic",2)
			elif key=="skill" and not bool(u.get("bom_near_skill",false)):
				story_contact_audio.emit("campaign_bom_skill",2)
			elif key=="chain" and not bool(u.get("story_arrival_rally",false)):
				story_contact_audio.emit("campaign_bom_chain",3)
	u.next = elapsed + (dur+HanBasicClock.BASIC_RECOVERY if i == 0 and key == "attack" and story_han_view != null else FrontlineActions.recurring_attack_period(dur))
	if key=="attack" and (i==2 or (i==ally_slots and story_encounter.get("party",[])==["saebom"] and units.size()==4)):u.next=elapsed+float(u.actor.duration)+(.40 if i==2 else .44)
	if i==1 and key=="attack" and uram_res072!=null: u.next=elapsed+float(u.actor.duration)+.40
	if i>=ally_slots and key=="attack" and (charge_count==0 or (_asadal() and charge_count<int(story_encounter.charges))) and not stag_practice and _scheduled_charge_stage() and _story_enemy_can_use_skill(u):
		u.next = minf(u.next,elapsed+maxf(0.,next_charge-battle_elapsed()))
	if i >= ally_slots and key == "skill" and _scheduled_charge_stage():
		u.special_used=true
		charge_count += 1
		# Normal fights measure between starts. Boss cooldown begins in _play.
		if not _scheduled_boss() and charge_count < int(story_encounter.get("charges",3)):
			charge_interval = charge_rng.randf_range(story_encounter.schedule[1],story_encounter.schedule[2]) if _asadal() else charge_rng.randf_range(14., 18.)
			next_charge = battle_elapsed() + charge_interval
	if wildlife_audio != null and i >= ally_slots:
		var chapter := int(story_encounter.get("chapter",1))
		var final_boss := int(story_encounter.get("number",0)) in [10,20,30,40,50] and i==ally_slots
		var kit:String=_sound_role183(i)
		wildlife_audio.begin(i, kit, key, chapter if final_boss else 0)

	if i < ally_slots and key in ["attack","skill","chain"]:
		u.next=elapsed+Tempo.period(float(u.actor.duration),float(u.next)-elapsed,_action_rate(u))

func _campaign_standoff() -> float:
	return Hunt.campaign_standoff(neutral_actor_frame)

func _enemy_reach(previous_range: float) -> float:
	return previous_range if story_encounter.is_empty() else _campaign_standoff() + previous_range - 49.0

func _saebom_ranged_gap() -> float:
	if line21.active:return 480.
	if rear_support!=null and rear_support.enabled():return rear_support.attack_range()
	return 124.0 if story_encounter.is_empty() else _campaign_standoff() + (124.0 - 59.0)

func _gap(i: int) -> float:
	if line21.active and line21.long_range(self,i):return 480.
	if i==2 and rear_support!=null and rear_support.enabled():return rear_support.attack_range()
	if i == 2 and not bool(units[2].get("bom_close", false)):
		return _campaign_standoff() if campaign_saebom != null else _saebom_ranged_gap()
	return _campaign_standoff() if not story_encounter.is_empty() else 59.0 if i in [0, 2] else 49.0

const AGGRO_ROLE_RADIUS := 98.0 # Twice the existing 49 px enemy basic standoff.
const AGGRO_MIN_DISTANCE := .01
const AGGRO_ROLE_WEIGHTS := {"uram":1.2,"hangyeol":1.1,"saebom":1.0}
const AGGRO_SLOT_GAP := 48.0

func _within_uram_aggro(i:int)->bool:
	return units[1].hp>0 and (units[i].feet as Vector2).distance_to(units[1].feet)<=_enemy_reach(AGGRO_ROLE_RADIUS)

func _local_enemy_target(i:int)->int:
	if rear_support!=null:
		var guard:int=rear_support.guard(i)
		if line21.active and units[i].get("rear_protected",false) and guard>=0 and int(units[i].get("shot_count",0))%2==1:
			for k in ally_slots:
				if units[k].hp>0 and units[k].focus_role=="ally-tank" and units[i].feet.distance_to(units[k].feet)<=units[i].feet.distance_to(units[guard].feet)*1.2:return k
		if guard>=0 and not units[guard].get("story_dormant",false):return guard
	var feet:Vector2=units[i].feet
	var best:=-1
	var highest:=-INF
	for ally in ([1,0,2,3,4] if ally_slots == 5 else [1,0,2]):
		var candidate:=units[ally]
		if candidate.hp<=0 or candidate.get("story_dormant",false):continue
		var distance:=feet.distance_to(candidate.feet)
		var weight:=float(AGGRO_ROLE_WEIGHTS.get(candidate.id,1.)) if distance<=_enemy_reach(AGGRO_ROLE_RADIUS) else 1.
		var score:=weight/maxf(AGGRO_MIN_DISTANCE,distance)
		if score>highest:
			best=ally
			highest=score
	return best

const AGGRO_CLEARANCE := 34.0

func _enemy_slot(i:int,target:int)->Vector2:
	# Hold three fixed lanes on the enemy-facing side. The upper and lower
	# spawn lanes approach each flank without crossing the middle route.
	var angle:float=0.0 if units.size()==ally_slots+1 else clampf(asin(clampf(Vector2(units[i].feet-units[target].feet).dot(CROSS_AXIS)/_campaign_standoff(),-.58,.52)),-.67,.67)
	var gap := AGGRO_SLOT_GAP if story_encounter.is_empty() else _campaign_standoff()
	return (units[target].feet as Vector2)+FORWARD.rotated(angle)*gap

func _enemy_slot_ready(i:int,target:int)->bool:
	var feet:Vector2=units[i].feet
	return feet.distance_to(units[target].feet)<=_gap(i)+2. and feet.distance_to(_enemy_slot(i,target))<=12.

func _approach_enemy_slot(i:int,target:int,dt:float)->void:
	var u:=units[i]
	var feet:Vector2=u.feet
	var delta:=_enemy_slot(i,target)-feet
	var forward:=delta.normalized()
	if not story_encounter.is_empty():
		_campaign_step(i, forward, minf(campaign_walk_speed * dt, delta.length()))
		return
	var step := minf(104.0 * dt, delta.length())
	# Take the direct step if it fits; if blocked, skirt the blocker. Prefer
	# the flank's outside so two deer do not both choose the middle gap.
	var outside:=1. if i==ally_slots else -1.
	for angle in [0.,.55*outside,-.55*outside,1.05*outside,-1.05*outside,1.55*outside,-1.55*outside,1.9*outside,-1.9*outside]:
		var candidate:=feet+forward.rotated(angle)*step
		var clear:=true
		for j in units.size():
			if j==i or units[j].hp<=0:continue
			var other:Vector2=units[j].feet
			# If an allied step put the bodies close, permit only separation.
			var minimum:=minf(AGGRO_CLEARANCE,feet.distance_to(other))
			if candidate.distance_to(other)<minimum-.001:
				clear=false
				break
		if clear:
			u.feet=candidate
			return

func _approach(i:int,target:Vector2,dt:float)->void:
	var u:=units[i]
	var delta:Vector2=target-u.feet
	var speed := campaign_walk_speed if not story_encounter.is_empty() else 98.0 if i < ally_slots else 104.0
	var remaining := maxf(0.0,delta.length()-_gap(i))
	if i==0 and not story_encounter.is_empty():speed=Hunt.HanApproach.speed(remaining,campaign_walk_speed)
	var step := minf(speed * dt, remaining)
	if not story_encounter.is_empty():
		_campaign_step(i, delta.normalized(), step)
		return
	var intended: Vector2 = u.feet + delta.normalized() * step
	# Do not let six ground anchors walk through one another.
	for j in units.size():
		if j==i or units[j].hp<=0:continue
		var diff:Vector2=intended-units[j].feet
		if diff.length_squared()<34.0*34.0 and diff.length_squared()>.0001:
			intended=units[j].feet+diff.normalized()*34.0
	u.feet=intended

# Only search after a blocked approach. Sample short arcs around allies and
# take each waypoint at normal walk speed, with the usual collision checks.
func _flank_path(i:int,t:int)->Array:
	var start:Vector2=units[i].feet
	var goal:Vector2=units[t].feet
	var gap:=_campaign_standoff()
	var todo:=[Vector2i.ZERO]
	var parent:={Vector2i.ZERO:Vector2i.ZERO}
	var best:=Vector2i.ZERO
	var score:=start.distance_to(goal)
	var cursor:=0
	while cursor<todo.size() and cursor<500 and score>gap+7.:
		var cell:Vector2i=todo[cursor]
		cursor+=1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]:
			var n:Vector2i=cell+d
			if parent.has(n):continue
			var at:=start+Vector2(n)*9.
			if at.y<86. or at.y>397. or at.x<50. or at.x>910.:continue
			var side:=1. if i>=ally_slots else -1.
			if (at-LANE_CENTER).dot(FORWARD)*side<minf((start-LANE_CENTER).dot(FORWARD)*side,gap*.22):continue
			var clear:=true
			for k in units.size():
				if k==i or units[k].hp<=0:continue
				var dist:=AGGRO_CLEARANCE if (k<ally_slots)==(i<ally_slots) else gap
				if at.distance_to(units[k].feet)<minf(dist,start.distance_to(units[k].feet))+.15:
					clear=false
					break
			if not clear:continue
			parent[n]=cell
			todo.append(n)
			var distance:=at.distance_to(goal)
			if distance<score:
				score=distance
				best=n
	var path:=[]
	while best!=Vector2i.ZERO:
		path.push_front(start+Vector2(best)*9.)
		best=parent[best]
	return path

func _flank_step(i:int,t:int,dt:float)->bool:
	var u:Dictionary=units[i]
	if u.get("route_target",-1)!=t or elapsed>float(u.get("walking_at",-1.))+.15:
		u.flank=[]
		u.route_target=t
		u.check_at=elapsed+.32
		u.was_at=u.feet
	u.walking_at=elapsed
	if elapsed>=u.check_at and u.flank.is_empty():
		if u.was_at.distance_to(u.feet)<9.:
			u.flank=_flank_path(i,t)
		u.check_at=elapsed+.45
		u.was_at=u.feet
	if u.flank.is_empty():return false
	var delta:Vector2=u.flank[0]-u.feet
	var old:Vector2=u.feet
	_campaign_step(i,delta.normalized(),minf(campaign_walk_speed*dt,delta.length()))
	if u.feet.distance_to(u.flank[0])<.1:u.flank.pop_front()
	elif u.feet.distance_to(u.flank[0])>=delta.length()-.001 or old==u.feet:u.flank.clear()
	return true

func _campaign_step(index: int, heading: Vector2, step: float) -> void:
	if step <= 0.0:
		return
	var feet: Vector2 = units[index].feet
	# An assigned lane may be behind a different opponent's exclusion circle.
	# Try an angled step around either side, without moving either anchor inside it.
	var side := 1.0 if index % 2 == 0 else -1.0
	var opposed_gap := _campaign_standoff()
	for angle in [0.0, .50 * side, -.50 * side, .95 * side, -.95 * side, 1.42 * side, -1.42 * side]:
		var candidate := feet + heading.rotated(angle) * step
		if index < ally_slots and (candidate-LANE_CENTER).dot(FORWARD) > maxf((feet-LANE_CENTER).dot(FORWARD),-opposed_gap*.22):continue
		if index >= ally_slots and (candidate-LANE_CENTER).dot(FORWARD) < minf((feet-LANE_CENTER).dot(FORWARD),opposed_gap*.22):continue
		if candidate.y>maxf(397.,feet.y):continue
		var clear := true
		for other in units.size():
			if other == index or units[other].hp <= 0:
				continue
			var anchor: Vector2 = units[other].feet
			var gap := AGGRO_CLEARANCE if (index < ally_slots) == (other < ally_slots) else opposed_gap
			if candidate.distance_to(anchor) < minf(gap, feet.distance_to(anchor)) - .00001:
				clear = false
				break
		if clear:
			units[index].feet = candidate
			return

func _setup_opening_lanes()->void:
	opening_goals.clear();opening_ready=false;opening_age=0.;opening_duration=0.
	if not opening_center.is_finite() or story_encounter.is_empty():return
	var teams:=[PackedVector2Array(),PackedVector2Array()]
	var slots:=[[],[]]
	for i in units.size():
		if units[i].hp<=0 or units[i].get("story_dormant",false):continue
		var team:=0 if i<ally_slots else 1
		teams[team].append(units[i].feet);slots[team].append(i)
	if teams[0].is_empty() or teams[1].is_empty():return
	var goals:=_horizontal_goals(teams)
	for team in 2:
		var points:PackedVector2Array=goals.allies if team==0 else goals.enemies
		for lane in slots[team].size():
			var i:int=slots[team][lane]
			var distance:float=units[i].feet.distance_to(points[lane])
			opening_goals[i]={"feet":points[lane],"distance":distance}
			# Rear actors can run; their real motion is retained, not a new clip.
			opening_duration=maxf(opening_duration,distance/(campaign_walk_speed*1.5 if team==0 else campaign_walk_speed))
	if rear_support!=null:rear_support.adjust_opening()
	opening_duration=0.
	for i in opening_goals:
		var distance:float=Vector2(units[i].feet).distance_to(opening_goals[i].feet)
		opening_goals[i].distance=distance
		opening_duration=maxf(opening_duration,distance/(campaign_walk_speed*1.5 if i<ally_slots else campaign_walk_speed))
	opening_duration=maxf(.01,opening_duration)
	opening_ready=true

func _opening_step(i:int,dt:float)->bool:
	if not opening_ready or not opening_goals.has(i):return false
	if opening_age>opening_duration+.25:opening_goals.clear();return false
	var u:Dictionary=units[i]
	# A real skill/hit interrupts the staging goal; never move a committed cast.
	if u.hp<=0 or u.move not in ["idle","walk","run"]:
		opening_goals.erase(i);return false
	var goal:Dictionary=opening_goals[i]
	var distance:float=u.feet.distance_to(goal.feet)
	if opening_age>opening_duration+.24 or distance<2.:
		if u.move!="idle":_play(u,"idle")
		goal.arrived=true
		var all_arrived:=true
		for pending in opening_goals.values():
			if not pending.get("arrived",false):all_arrived=false
		if all_arrived:opening_goals.clear()
		if i == 2 and rear_support != null and rear_support.enabled():
			var target := _target(i)
			if target >= ally_slots and Vector2(u.feet).distance_to(units[target].feet) <= _gap(i)+2.:
				opening_goals.erase(i)
				followup.range_entered()
				return false
		return true
	var rate:float=float(goal.distance)/opening_duration
	var wait:float=maxf(0.,opening_duration-float(goal.distance)/maxf(.01,campaign_walk_speed)) if i<ally_slots else 0.
	if i<ally_slots and rate<campaign_walk_speed*.55 and opening_age<wait:
		if u.move!="idle":_play(u,"idle")
		return true
	var speed:float=maxf(campaign_walk_speed,rate) if i<ally_slots else campaign_walk_speed
	var gait:="run" if i<ally_slots and speed>campaign_walk_speed*1.12 else "walk"
	if u.move!=gait:_play(u,gait)
	_campaign_step(i,(Vector2(goal.feet)-Vector2(u.feet)).normalized(),minf(distance,speed*dt))
	return true


func _campaign_entry_clear(spot: Vector2, ally: bool) -> Vector2:
	var gap := _campaign_standoff()
	var x := spot.x
	var blocked := false
	for i in units.size():
		if (i < ally_slots) == ally or units[i].hp <= 0:
			continue
		var opponent: Vector2 = units[i].feet
		blocked = blocked or spot.distance_squared_to(opponent) < gap * gap
		var dy := absf(spot.y - opponent.y)
		if dy < gap:
			var dx := sqrt(gap * gap - dy * dy)
			x = minf(x, opponent.x - dx) if ally else maxf(x, opponent.x + dx)
	return Vector2(x, spot.y) if blocked else spot

func han_cinema_active() -> bool:
	return han_cinema != null and han_cinema.active()

func han_res070_ultimate_active() -> bool:
	return is_instance_valid(han_finish) and han_finish.visible

func _start_story_han_res070(unit: Dictionary, target: int, ultimate: bool) -> void:
	if is_instance_valid(story_han_res070) and story_han_res070.active: story_han_res070.cancel()
	story_han_blade.clear_history()
	story_han_crescents.finish_pose()
	if ultimate:
		_end_han_finish()
		_warm_finisher()
		han_finish = prepared_han_finish
		var point: Vector2 = units[target].feet if target >= ally_slots and target < units.size() else unit.feet
		han_finish.setup(unit.feet, point)
		if not defer_finisher_audio:story_contact_audio.emit("han_solo285" if unit.get("short_solo",false) else "han_finish196",3)
		return
	story_han_res070 = HanRes070.new()
	story_han_res070.approved_hunt_motion = true
	story_han_cast_motion.reset()
	story_han_swish_played = false
	han_ground_layer.add_child(story_han_res070)
	var floor_point: Vector2 = units[target].feet if target >= ally_slots and target < units.size() else unit.feet
	story_han_res070.begin(ultimate,elapsed,elapsed,story_han_view,unit.actor.preview.camera,story_han_blade.projection,floor_point,600)
	story_han_res070.set_caster_depth(int(unit.feet.y))
	story_contact_audio.emit(HanRes070.ULTIMATE_SOUND if ultimate else HanRes070.SKILL_SOUND,3)

func _sample_story_han_res070(unit: Dictionary, pose_actor := true) -> bool:
	if not is_instance_valid(story_han_res070) or not story_han_res070.active: return false
	if unit.hp <= 0 or (story_han_res070.contact_at < 0.0 and unit.move not in ["skill","chain"]):
		story_han_res070.cancel()
		story_contact_audio.emit("res070_han_cancel",0)
		return false
	var target := int(unit.victim)
	if target >= ally_slots and target < units.size(): story_han_res070.follow_target(units[target].feet)
	story_han_res070.set_caster_depth(int(unit.feet.y))
	story_han_res070.sample(_effect_clock(),pose_actor)
	return story_han_res070.active

# A slow frame or 2X playback runs several simulation steps per display frame.
# Keep the input, contact and audio clocks on each step, but sample the rigs
# once per displayed frame unless an action changes or a cinematic owns time.
var pending_pose_time := 0.0
var pose_transition := false

func tick(delta:float,paused:bool,real_delta:float=-1.0,input_delta:float=-1.0,final_step:=true)->void:
	if paused:return
	var wall_delta:=delta if real_delta<0.0 else real_delta
	var reading_delta := wall_delta if input_delta < 0. else input_delta
	var reading:bool = story_entry_active() or (story_demo_active() and story_demo.reading())
	if not input_paused and not ended and not reading:
		input_seconds += reading_delta
		chain_window.advance(input_seconds)
	# Stop only the battle simulation; input time, settings, and sound stay live.
	var hit_age := input_seconds-parry_impact_time
	var active_delta := reading_delta
	if guard_stop>0. and not input_paused and not ended:
		var taken := minf(guard_stop,reading_delta)
		guard_stop -= taken
		if guard_stop<.000001:guard_stop=0.
		if reading_delta<=taken+.000001:
			_sync_skill_huds(0.)
			return
		delta *= 1.-taken/reading_delta
		active_delta-=taken
	if not input_paused and not ended and active_delta>0. and hit_age-active_delta<.34 and not han_cinema_active():
		var loss := _parry_time_loss(hit_age)-_parry_time_loss(hit_age-active_delta)
		delta *= clampf(1.-loss/active_delta,.38,1.)
	if _tick_story_deer_shove(wall_delta) or _tick_story_han_stand_up(wall_delta) or _tick_story_entry(reading_delta if reading else wall_delta):return
	if story_demo_active():
		story_demo.tick(reading_delta if reading else wall_delta)
		return
	if join_cast != JoinCast.NONE:
		_tick_join_cast(wall_delta)
		return
	var in_cinema := han_cinema_active()
	han_cinema_pose_delta = delta
	if in_cinema:
		han_cinema_pose_delta = han_cinema.step(delta)
		delta = han_cinema_pose_delta
		if not story_outcome.is_empty():
			han_cinema_outro_age += delta
			if units[0].move == "chain":
				units[0].age += delta
				if float(units[0].age) >= HanCinema.ATTACK_DURATION:
					_play(units[0], "idle")
	if wall_delta>0.:hud_clock_scale=delta/wall_delta
	acc+=minf(delta,.10)
	if spotlight_clock>=0.:
		spotlight_clock+=maxf(0.,delta)
		if spotlight_clock>=spotlight_duration:
			spotlight_clock=-1.;spotlight_attacker=-1;spotlight_defender=-1;combo_opener=-1
	while acc>=STEP:
		acc-=STEP;_step(STEP)
		if guard_stop>0.:
			acc=0.
			break
	pending_pose_time += delta
	if not final_step and not pose_transition and not in_cinema and not han_cinema_active() and not ended and story_outcome.is_empty() and story_encounter.get("number",0) >= 5 and not story_controls_locked():
		_emit_pose_audio()
		return
	var pose_time := pending_pose_time
	pending_pose_time = 0.0
	pose_transition = false
	_draw_pose(pose_time)
	_present_han_cinema()


func _present_han_cinema() -> void:
	if han_cinema_active():
		var han := units[0]
		var view: HybridCharacter = han.actor.preview
		if han.hp > 0 and han.move == "chain" and int(han.victim) >= 3 and int(han.victim) < units.size():
			var target := _deer_tip(units[int(han.victim)])
			var project := func(point: Vector3) -> Vector2: return _project_actor_point(view, point)
			HanContactPose.land(story_han_view, view.camera, project, target, han_cinema.wall)
		var tip := _project_actor_point(view, story_han_view.approved_weapon.to_global(StoryHan.APPROVED_BLADE_TIP))
		if han.hp <= 0 and han_cinema.landed < 0.0:
			han_cinema.finish()
		else:
			if han.move == "chain" and han_cinema.landed < 0.0:
				han_cinema.sample_aura(view.position, tip, float(han.age) / HanCinema.ATTACK_DURATION)
			han_cinema.present(tip)

# Keep Han's one-shot visible; only the presentation advances after combat ends.
func _present_story_ally_death(u: Dictionary) -> void:
	var actor=u.actor
	var duration: float = actor.duration
	actor.resident_sample("death",minf(u.age,duration-.00001))
	var grave_age := maxf(0.0, float(u.age) - duration)
	actor.preview.modulate.a = DeathArt.model_alpha(grave_age)
	if u.id == "hangyeol" and story_han_view != null:
		han_grounded_death.sample(story_han_view, actor.preview.camera, u.age, duration)
	if u.id=="saebom" and campaign_saebom!=null:campaign_saebom.sync("death",u.age)
	actor.death_effect.position = u.feet
	actor.death_effect.z_index = 598
	actor.death_effect.sample(grave_age)
	actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick_ally_death_outro(delta: float) -> bool:
	var complete := true
	for i in mini(ally_slots, units.size()):
		var u := units[i]
		if u.move != "death": continue
		u.age += maxf(0.0, delta)
		_present_story_ally_death(u)
		complete = complete and float(u.age) >= float(u.actor.duration) + DeathArt.ALLY_RESULT_HOLD
	return complete

func _sync_rally_veil() -> void:
	# Use the sampled pose, including the return frame, without pausing either buff.
	var away := 0
	for slot in [0, 2]:
		if slot >= units.size(): continue
		var u := units[slot]
		if u.move != "skill" or u.hp <= 0 or u.get("story_dormant", false): continue
		if slot == 2 and (approved_saebom == null or not approved_saebom.was_skill): continue
		var offset: Vector2 = u.actor.preview.position - u.feet
		# Allow the small wind-up step. Hide only once the actor leaves the ring.
		if offset.length_squared() > 12.0 * 12.0 or u.actor.preview.modulate.a < 0.95:
			away |= 1 << slot
	if followup != null: followup.sync()
	if not is_instance_valid(rally_veil):
		return
	var step := maxf(0.0, elapsed - rally_veil_last_clock)
	if elapsed < rally_veil_last_clock or not story_outcome.is_empty():
		rally_veil.clear()
	rally_veil_last_clock = elapsed
	if not story_outcome.is_empty():
		return
	var feet := PackedVector2Array()
	var heads := PackedVector2Array()
	var remaining := PackedFloat32Array()
	for i in mini(ally_slots, units.size()):
		var ally := units[i]
		var foot: Vector2 = ally.feet
		if approved_saebom!=null and i==2 and approved_saebom.was_skill:foot=approved_saebom.general.current_ground
		var active := int(ally.hp) > 0 and not bool(ally.get("story_dormant", false))
		var time_left := maxf(0.0, maxf(float(ally.get("grace_until",0.)),maxf(float(ally.rally),float(ally.get("protected_until",0.)))) - elapsed) if active else 0.0
		feet.append(foot)
		var head: Vector2 = aim.bone_point(ally.actor, "head") if active else foot - Vector2(0, 88)
		heads.append(head)
		remaining.append(time_left)
	for i in feet.size():
		if i>=rally_veil.recipient_ids.size():
			rally_veil.recipient_ids.append(units[i].id)
		elif rally_veil.recipient_ids[i]!=units[i].id:
			rally_veil.recipient_ids[i]=units[i].id
			rally_veil.stable_heights.erase(i)
	rally_veil.present(step, feet, heads, remaining, effect_level, elapsed, away)


func present_victory(delta: float) -> void:
	if story_outcome.is_empty():return
	if followup != null: followup.finish()
	rally_veil.clear()
	if victory_age < 0.0:
		victory_age = 0.0
		input_paused = true
		for i in units.size():
			var u:=units[i]
			if u.hp<=0 or bool(u.get("story_dormant",false)):continue
			var rig:Skeleton3D=u.actor.preview.skeleton
			victory_allies[i]={"pose":CastHud.snapshot_pose(rig),"yaw":float(u.actor.preview.pivot.rotation.y),"pivot":u.actor.preview.pivot.position}
			u.actor.play("idle")
	else:
		victory_age += delta
	if story_han_crescents != null: story_han_crescents.clear_cast_effects()
	_sample_story_han_res070(units[0],false)
	for i:int in victory_allies:
		var u:=units[i]
		var view:Node2D=u.actor.preview
		var state:Dictionary=victory_allies[i]
		var blend:=smoothstep(0.0,CastHud.VICTORY_IDLE_BLEND,victory_age)
		u.actor.sample(victory_age,false)
		if blend<1.0:CastHud.blend_pose(view.skeleton,state.pose,blend)
		view.pivot.position=(state.pivot as Vector3).lerp(view.pivot.position,blend)
		view.pivot.rotation.y=float(state.yaw)
		if i == 0 and story_han_view != null:
			story_han_view.v14_attacking=false
			story_han_trail.clear()
			story_han_contact.clear()
			_clear_han_dash_echo()
			HanHuntGrip.ordinary_idle(story_han_view, victory_age)
		if i == 2 and campaign_saebom != null:
			campaign_saebom.sync("rest", victory_age)
		view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	for i in range(ally_slots,units.size()):
		_present_story_prey_death(units[i])
	paint.queue_redraw()
	bars_paint.queue_redraw()
	han_ground_layer.queue_redraw()
	rally_silver_back.queue_redraw()
	if is_instance_valid(campaign_far_wing):campaign_far_wing.queue_redraw()
	if is_instance_valid(launch_dust_layer):launch_dust_layer.queue_redraw()


func _present_story_prey_death(u: Dictionary) -> void:
	if not u.has("story_death_at"):return
	var death_age := maxf(0.0,_effect_clock()-float(u.story_death_at))
	var actor = u.actor
	if u.has("animal_view"):
		actor.death_effect.z_index=598
		u.animal_view.death(death_age,actor.death_effect,self)
		return
	actor.preview.modulate.a = DeathArt.model_alpha(death_age)
	actor.death_effect.position = u.story_death_point
	actor.death_effect.z_index = 598
	actor.death_effect.sample(death_age)


func _effect_clock() -> float:
	return elapsed + han_cinema_outro_age + maxf(0.0,victory_age)


func story_demo_active()->bool:
	return story_demo!=null and story_demo.active

func ordered_skill_huds()->Array:
	var ordered:Array=[]
	for id in ["uram","saebom","hangyeol","gahui","bau"]:
		for i in huds.size():
			if units[i].id==id:ordered.append(huds[i])
	return ordered

func story_entry_active()->bool:
	return story_join_slot>=0 and not story_entry_done and not ended and story_deer_shove_clock<0.0 and story_han_stand_up == null and story_entry_clock>=STORY_JOIN_SECONDS

func story_controls_locked() -> bool:
	return story_deer_shove_clock >= 0.0 or story_han_stand_up != null or story_entry_active() or join_cast != JoinCast.NONE or story_demo_active()


func story_uram_entrance_controls_locked() -> bool:
	return story_join_slot == 1 and story_controls_locked()


func battle_elapsed() -> float:
	return maxf(0.0, elapsed - join_presentation_seconds)

func story_entry_fraction()->float:
	return clampf((story_entry_clock-STORY_JOIN_SECONDS)/STORY_CUTIN_SECONDS,0.0,1.0)

func _story_position_clear(spot:Vector2)->bool:
	for unit in units:
		if unit.hp>0 and spot.distance_squared_to(unit.feet)<36.0*36.0:return false
	return true

func _story_assigned_join_spot(preferred:Vector2)->Vector2:
	if _story_position_clear(preferred):return preferred
	# Preserve the assigned lane unless a moving active unit has occupied it.
	# Search successively wider local rings, retaining preset placement otherwise.
	for radius:float in [38.,52.,68.,88.]:
		for i in 16:
			var spot:=preferred+Vector2.from_angle(TAU*float(i)/16.+PI)*radius
			if Rect2(40.,105.,880.,298.).has_point(spot) and _story_position_clear(spot):return spot
	return _story_entry_spot()

func _story_entry_spot()->Vector2:
	var han:Vector2=units[0].feet
	var offsets: Array = [Vector2(-26,31),Vector2(-39,-15),Vector2(-49,20),Vector2(-65,-16)] if story_join_slot==1 else [Vector2(-51,-19),Vector2(-52,28),Vector2(-75,-18),Vector2(-89,14)]
	var best:Vector2=han+offsets[0]
	var best_clearance:=-1.0
	for offset:Vector2 in offsets:
		var spot:=han+offset
		spot.x=clampf(spot.x,40.,920.)
		spot.y=clampf(spot.y,105.,403.)
		var clearance:=INF
		for u in units:
			if u.hp>0: clearance=minf(clearance,spot.distance_to(u.feet))
		if clearance>=36.0:return spot
		if clearance>best_clearance:
			best_clearance=clearance
			best=spot
	return best

func _start_story_deer_shove()->bool:
	story_deer_shove_done=true
	if units[0].hp<=0:return false
	for i in range(ally_slots,units.size()):
		if units[i].hp>0:
			story_deer_shove_attacker=i
			break
	if story_deer_shove_attacker<0:return false
	var han:=units[0]
	var deer:=units[story_deer_shove_attacker]
	story_deer_shove_clock=0.0
	story_deer_shove_wall_clock=0.0
	story_deer_shove_han=han.feet
	# Slide along the actual charge axis. Limit distance, not individual axes.
	var recoil:Vector2=Vector2(deer.feet).direction_to(han.feet)
	var travel:=STORY_SHOVE_AIR_TRAVEL+STORY_SHOVE_GROUND_EXTRA
	if recoil.x<-.001:travel=minf(travel,(han.feet.x-165.)/-recoil.x)
	if recoil.x>.001:travel=minf(travel,(785.-han.feet.x)/recoil.x)
	if recoil.y>.001:travel=minf(travel,(370.-han.feet.y)/recoil.y)
	if recoil.y<-.001:travel=minf(travel,(145.-han.feet.y)/recoil.y)
	story_deer_shove_han_end=story_deer_shove_han+recoil*maxf(0.,travel)
	story_deer_shove_deer=deer.feet
	if story_han_view != null:
		guard_dust = GuardDust.new()
		add_child(guard_dust)
		guard_dust.start = story_deer_shove_han
		guard_dust.end = story_deer_shove_han_end
		guard_dust.z_index = int(han.feet.y)-1
		guard_dust.frame = -1
	han.actor.play("hit")
	deer.actor.play("attack")
	return true

const HAN_STORY_SHOVE_FLY_UP: Animation = preload("res://assets/characters/res050/han-story-deer-shove-fly-up.res")

const HanStoryStandUp := preload("res://scripts/hunt_han_story_stand_up.gd")
var han_story_floor := 0.0

const STORY_SHOVE_LAND := .87
const STORY_SHOVE_CONTACT := .29
const STORY_SHOVE_HANDOFF := 1.38
const STORY_SHOVE_AIR_TRAVEL := 253.
const STORY_SHOVE_GROUND_EXTRA := 18.
const STORY_SHOVE_SLIDE_END := 1.09
const STORY_URAM_ENTRY_ADVANCE := 30.

static func _story_han_shove_pose_time(wall:float)->float:
	const RAMP := 1.50
	const SLOW := .01
	if wall<=STORY_SHOVE_CONTACT:return maxf(0.,wall)
	var x:=clampf(wall-STORY_SHOVE_CONTACT,0.,RAMP)
	# Integrate the speed ramp so the result is independent of frame rate.
	return minf(STORY_SHOVE_HANDOFF,STORY_SHOVE_CONTACT+SLOW*x+(1.-SLOW)*x*x/(2.*RAMP)+maxf(0.,wall-STORY_SHOVE_CONTACT-RAMP))

func _story_han_shove_air_path(t:float)->Vector2:
	var original_end:=Vector2(maxf(165.,story_deer_shove_han.x-STORY_SHOVE_AIR_TRAVEL),story_deer_shove_han_end.y)
	var flight:=clampf((t-STORY_SHOVE_CONTACT)/.65,0.,1.)
	return story_deer_shove_han.lerp(original_end,1.-pow(1.-flight,1.28))

func _tick_story_deer_shove(real_delta:float)->bool:
	if story_deer_shove_clock<0.0:return false
	var old:=story_deer_shove_clock
	# Slow at contact, returning smoothly to real time over 1.5 seconds.
	story_deer_shove_wall_clock+=maxf(0.,real_delta)
	story_deer_shove_clock=_story_han_shove_pose_time(story_deer_shove_wall_clock)
	var t:=story_deer_shove_clock
	var han:=units[0]
	var deer:=units[story_deer_shove_attacker]
	var away:=story_deer_shove_deer.direction_to(story_deer_shove_han)
	deer.feet=story_deer_shove_deer+away*24.*smoothstep(.02,STORY_SHOVE_CONTACT,t)*(1.-smoothstep(.38,.81,t))
	var at := clampf((story_deer_shove_wall_clock-STORY_SHOVE_CONTACT)*60.,0.,103.)
	var slide := lerpf(GuardDust.progress[floori(at)], GuardDust.progress[ceili(at)],at-floorf(at))
	han.feet=story_deer_shove_han.lerp(story_deer_shove_han_end,slide)
	if is_instance_valid(guard_dust):
		guard_dust.frame = floori((story_deer_shove_wall_clock-STORY_SHOVE_CONTACT)*60.)
		guard_dust.visible = effect_level < 2
		guard_dust.queue_redraw()
	if old < STORY_SHOVE_CONTACT and t >= STORY_SHOVE_CONTACT:
		_play(han, "hit")
		_clear_story_entry_casts()
		story_deer_shove_impact.emit()
	_draw_pose(0.0)
	if t < STORY_SHOVE_CONTACT:
		deer.actor.sample(lerpf(.03,.78,smoothstep(.01,.64,t))*deer.actor.duration,false)
	else:
		_sample_story_deer_idle(t - maxf(old, STORY_SHOVE_CONTACT))
	# Keep the original event handoff, replacing both the flight and recovery.
	if t>=STORY_SHOVE_HANDOFF and story_deer_shove_wall_clock >= STORY_SHOVE_HANDOFF + .7425 + HanStoryStandUp.STAND_UP.length:
		deer.feet=story_deer_shove_deer
		han.feet=story_deer_shove_han_end
		story_deer_shove_clock=-1.0
		if is_instance_valid(guard_dust): guard_dust.queue_free()
		_play(han,"idle")
	return true


func _sample_story_deer_idle(delta: float) -> void:
	for i in range(ally_slots, units.size()):
		var deer := units[i]
		if deer.hp <= 0 or deer.move != "idle": continue
		deer.age += delta
		deer.actor.sample(deer.age, false)
		ApprovedDeerPose.apply(deer.actor.preview.skeleton, "hunt_idle", deer.age)


func _tick_story_han_stand_up(real_delta: float) -> bool:
	if story_han_stand_up == null:
		return false
	_sample_story_deer_idle(real_delta)
	if story_han_stand_up.sample(real_delta):
		_play(units[0], "idle")
		story_han_stand_up = null
	return true

func _tick_story_entry(real_delta:float)->bool:
	if story_join_slot<0 or story_entry_done or ended or not story_outcome.is_empty():return false
	var was_before_guide := story_entry_clock < STORY_JOIN_SECONDS
	story_entry_clock=minf(story_entry_clock+maxf(0.0,real_delta),STORY_JOIN_SECONDS+STORY_CUTIN_SECONDS)
	if int(story_encounter.number)==3 and story_entry_clock>=STORY_JOIN_SECONDS and not story_deer_shove_done and _start_story_deer_shove():return true
	if was_before_guide and story_entry_active():
		for i in range(ally_slots):
			if units[i].hp > 0:
				_play(units[i], "idle")
				units[i].victim = -1
		_clear_story_entry_casts()
		_draw_pose(0.0)
	return story_entry_active()

func _clear_story_entry_casts() -> void:
	# End pre-guide cast visuals before the story freezes the combat clock.
	for i in range(ally_slots, units.size()):
		var prey := units[i]
		if prey.hp <= 0: continue
		_play(prey, "idle")
		prey.victim = -1
		deer_wakes[i - ally_slots].clear()
	if story_han_crescents != null: story_han_crescents.clear_cast_effects()
	if is_instance_valid(story_han_res070) and story_han_res070.active:
		story_han_res070.cancel()
		story_contact_audio.emit("res070_han_cancel", 0)
	if story_han_blade != null: story_han_blade.clear_history()
	if story_han_basic_v6!=null:story_han_basic_v6.clear()
	if story_han_trail != null: story_han_trail.clear()
	if story_han_contact != null: story_han_contact.clear()
	_clear_han_dash_echo()
	units[0].erase(HanStrongHitVisual.START)
	missiles.clear()
	glints.clear()
	silver_hits.clear()
	authored_events.clear()
	han_ground_events.clear()
	uram_ordinary_wave.clear()
	uram_short_fans.clear()
	uram_wave_pop.clear()
	approved_taunt_event.clear()
	approved_bash_event.clear()
	approved_parry_event.clear()
	if uram_res072 != null:
		uram_res072.clear()
		units[1].uram_ultimate_active=false
		units[1].erase("uram_parry_ready_at")
		units[1].erase("uram_parry_attempted")
		if uram_combat_effects!=null:uram_combat_effects.clear()
	if approved_parry != null: approved_parry.set_impact(Vector2.ZERO, Vector2.ZERO, -1.0)
	gong_events.clear()
	if is_instance_valid(protection_layer): protection_layer.queue_redraw()

func _story_reform_uram_frontline()->void:
	var han:Dictionary=units[0]
	var center:Vector2=han.feet if han.hp>0 else units[1].feet
	center=Vector2(clampf(center.x,160.,755.),clampf(center.y,155.,375.))
	if story_deer_shove_done and story_deer_shove_han_end!=Vector2.ZERO and han.hp>0:
		var old_landing_x:=maxf(165.,story_deer_shove_han.x-STORY_SHOVE_AIR_TRAVEL)
		center.x=clampf(old_landing_x,160.,755.)
	var tank:=center+Vector2(33.5+STORY_URAM_ENTRY_ADVANCE,-8.)
	units[1].feet = _campaign_entry_clear(tank, true)
	story_uram_opening_targets.clear()
	for i in range(ally_slots,units.size()):
		var deer:=units[i]
		if deer.hp<=0:continue
		story_uram_opening_targets[i]=true
		deer.victim=1

func _start_story_uram_entrance()->void:
	story_uram_entrance_clock=0.0
	story_uram_old_headings.clear()
	var uram := units[1]
	story_uram_approach_start = uram.feet
	story_uram_approach_end = story_uram_approach_start
	var nearest := INF
	var standoff := _campaign_standoff()
	for i in story_uram_opening_targets:
		var deer := units[i]
		if story_join_slot != 1:
			story_uram_old_headings[i] = deer.actor.preview.pivot.rotation.y
		var feet: Vector2 = deer.feet
		var distance := story_uram_approach_start.distance_to(feet)
		if distance < nearest:
			nearest = distance
			story_uram_approach_end = story_uram_approach_start.move_toward(feet, maxf(0.0, distance - standoff))
	var travel := story_uram_approach_start.distance_to(story_uram_approach_end)
	story_uram_approach_seconds = travel / (campaign_walk_speed * STORY_URAM_APPROACH_RATE)
	if story_uram_approach_seconds > 0.0:
		_play(uram, "run")
	if not is_instance_valid(story_uram_dust_layer):
		story_uram_dust_layer=Node2D.new()
		story_uram_dust_layer.z_index=int(units[1].feet.y)+1
		add_child(story_uram_dust_layer)
		story_uram_dust_layer.draw.connect(_paint_story_uram_entrance)

func _paint_story_uram_entrance()->void:
	var fly := story_uram_entrance_clock - story_uram_approach_seconds - STORY_URAM_LANDING
	if fly < 0.0 or story_uram_opening_targets.is_empty(): return
	var age := fly * 5.7
	story_uram_entrance_front.draw_uram_gong_dust(story_uram_dust_layer,story_uram_entrance_art.soft,units[1].feet+Vector2(9,3),age)
	if fly<.20:
		var center:=Vector2.ZERO
		for i in story_uram_opening_targets:center+=units[i].feet
		center/=float(story_uram_opening_targets.size())
		var floor:Vector2=units[1].feet
		UramCounterWave.draw(story_uram_dust_layer,floor+Vector2(16.,-3.),center,fly/.20)

func _pose_story_uram_entrance()->void:
	var age := story_uram_entrance_clock - story_uram_approach_seconds
	var actor=units[1].actor
	var floor:Vector2=units[1].feet
	var reveal := smoothstep(0.0,.12,story_uram_entrance_clock)
	if age >= 0.0 and age < STORY_URAM_ENTRANCE:
		var clip_length:float=actor.span("guard")
		actor.resident_sample("guard",lerpf(.04,.63,smoothstep(.04,STORY_URAM_LANDING,age))*clip_length)
		if is_zero_approx(story_uram_approach_seconds):
			actor.preview.position=floor+Vector2(0.,-8.*(1.-smoothstep(.05,STORY_URAM_LANDING,age)))
	actor.preview.modulate.a=reveal
	units[1].ring.modulate.a=reveal
	for i in story_uram_old_headings:
		var pivot:Node3D=units[i].actor.preview.pivot
		pivot.rotation.y = lerp_angle(story_uram_old_headings[i], pivot.rotation.y, smoothstep(.10,.33,story_uram_entrance_clock))

func _tick_story_uram_entrance(wall_delta:float)->bool:
	if story_uram_entrance_clock<0.0:return false
	var previous := story_uram_entrance_clock - story_uram_approach_seconds
	var finish := story_uram_approach_seconds + STORY_URAM_ENTRANCE
	story_uram_entrance_clock = minf(finish, story_uram_entrance_clock + maxf(0.0,wall_delta))
	var age := story_uram_entrance_clock - story_uram_approach_seconds
	if story_uram_approach_seconds > 0.0:
		var uram := units[1]
		var approach := clampf(story_uram_entrance_clock / story_uram_approach_seconds, 0.0, 1.0)
		uram.feet = story_uram_approach_start.lerp(story_uram_approach_end, approach)
		if age < 0.0:
			uram.age = story_uram_entrance_clock
		elif uram.move == "run":
			_play(uram, "idle")
	if previous < STORY_URAM_LANDING and age >= STORY_URAM_LANDING and not story_uram_opening_targets.is_empty():
		story_uram_entrance_impact.emit()
	if previous < STORY_URAM_WAVE_CONTACT and age >= STORY_URAM_WAVE_CONTACT:
		var target := _target(1)
		if target >= ally_slots:
			if story_join_slot == 1: story_uram_opening_hit_at = elapsed
			_apply_uram_story_counter(target)
	if age > STORY_URAM_WAVE_CONTACT:
		_advance_join_pose(age - maxf(previous, STORY_URAM_WAVE_CONTACT))
	_draw_pose(0.0)
	if story_uram_entrance_clock < finish: _pose_story_uram_entrance()
	else: story_uram_entrance_clock = -1.0
	story_uram_dust_layer.queue_redraw()
	return true

func dismiss_story_entry()->bool:
	if not story_entry_active() or not story_outcome.is_empty():return false
	if story_join_slot == 1:
		_clear_story_entry_casts()
	var u:=units[story_join_slot]
	var chosen: Vector2 = _story_assigned_join_spot(u.home) if story_allied_placement.size() >= ally_slots else _story_entry_spot()
	u.feet = _campaign_entry_clear(chosen, true)
	story_entry_done=true
	u.story_dormant=false
	u.hp=u.max_hp
	u.sp=_story_opening_charge(story_join_slot)
	u.next=elapsed+.10
	_play(u,"idle")
	for i in story_encounter.party.size():
		huds[i].place_local_combat_hud(480.+128.*(float(i)-float(story_encounter.party.size()-1)*.5))
	for actor in units:
		if actor.hp > 0:
			_play(actor, "idle")
			actor.victim = -1
	if int(story_encounter.number) in [3,4]:
		huds[story_join_slot].show();u.actor.preview.show()
		story_demo=preload("res://scripts/hunt_story_skill_demo.gd").new(self)
		story_demo.begin(int(story_encounter.number),story_join_slot)
		return true
	if story_join_slot == 1:
		_story_reform_uram_frontline()
		_start_story_uram_entrance()
		join_cast = JoinCast.URAM
	huds[story_join_slot].show()
	u.actor.preview.show()
	_draw_pose(0.0)
	if story_uram_entrance_clock>=0.0:_pose_story_uram_entrance()
	if story_join_slot == 2:
		if units[ally_slots].id == ChapterEnemyLevels.STAG and units[ally_slots].hp > 0:
			join_cast = JoinCast.STAG
			_begin(ally_slots, "skill", 1 if units[1].hp > 0 else _target(ally_slots))
		else:
			_start_join_uram_stun()
	return true


func _start_join_uram_stun() -> void:
	if units[1].hp <= 0 or _target(1) < 0:
		_start_join_saebom_rally()
		return
	for i in range(ally_slots, units.size()):
		if units[i].hp > 0: story_uram_opening_targets[i] = true
	_start_story_uram_entrance()
	join_cast = JoinCast.URAM


func _start_join_saebom_rally() -> void:
	story_uram_opening_targets.clear()
	var target := _target(2)
	if target < 0:
		_finish_join_cast()
		return
	units[2].story_arrival_rally = true
	_begin(2, "chain", target)
	join_cast = JoinCast.SAEBOM


func _start_join_han_finisher() -> void:
	var target := _target(0)
	if units[0].hp <= 0 or target < 0:
		_finish_join_cast()
		return
	_begin(0, "chain" if story_join_slot == 1 else "skill", target)
	join_cast = JoinCast.HAN_FINISH


func _finish_join_cast() -> void:
	join_cast = JoinCast.NONE
	for unit in units:
		unit.next = maxf(float(unit.next), elapsed + .2)
	_check_battle_end()


func _advance_join_pose(delta: float) -> void:
	elapsed += delta
	join_presentation_seconds += delta
	for unit in units:
		if unit.move in ["idle", "hit", "death"]:
			unit.age += delta
			if unit.move == "hit" and float(unit.age) >= float(unit.actor.duration):
				_play(unit, "idle")


func _tick_join_cast(delta: float) -> void:
	if join_cast == JoinCast.URAM:
		_tick_story_uram_entrance(delta)
		if story_uram_entrance_clock < 0.0:
			if story_join_slot == 1:
				join_wait = 1.0
				join_cast = JoinCast.HAN_WAIT
			else:
				_start_join_saebom_rally()
		return

	# Authored effects and buff durations use the simulation clock. The stage
	# timer and star thresholds exclude this scripted presentation time.
	han_cinema_pose_delta = han_cinema.step(delta) if han_cinema_active() else delta
	var pose_delta := han_cinema_pose_delta
	# A slow frame must not carry the joining sequence past its contact boundary.
	if join_cast == JoinCast.HAN_WAIT:
		pose_delta = minf(pose_delta, join_wait)
	elif join_cast == JoinCast.HAN_FINISH and story_join_slot == 1 and float(units[0].contact) >= 0.0:
		pose_delta = minf(pose_delta, maxf(0.0, float(units[0].contact) - float(units[0].age)))
	_advance_join_pose(pose_delta)

	if join_cast == JoinCast.HAN_WAIT:
		join_wait -= pose_delta
		if join_wait <= .00001: _start_join_han_finisher()
	else:
		var index := ally_slots if join_cast == JoinCast.STAG else 2 if join_cast == JoinCast.SAEBOM else 0
		var unit := units[index]
		unit.age += pose_delta
		if unit.contact >= 0.0 and unit.age + .000001 >= unit.contact:
			unit.contact = -1.0
			_resolve(index)
			if join_cast == JoinCast.HAN_FINISH and unit.contact < 0.0: _finish_join_cast()
		if unit.age >= unit.actor.duration and join_cast in [JoinCast.STAG, JoinCast.SAEBOM]:
			_play(unit, "idle")
			if join_cast == JoinCast.STAG: _start_join_uram_stun()
			else: _start_join_han_finisher()

	_expire_squad_stuns()
	_draw_pose(pose_delta)
	_present_han_cinema()


var guest_support

func prepare_support(id:String)->void:
	if is_instance_valid(guest_support):return
	guest_support=preload("res://scripts/story_support.gd").new()
	guest_support.hero=id
	add_child(guest_support)

var retry_meter
var field_quota_started:=false
func _step(dt:float)->void:
	if not field_quota_started:
		field_quota_started=true
		if int(story_encounter.get("number",0))>=5 and _scheduled_charge_stage() and not _asadal():
			# Preloaded encounter must still equal the catalogue until combat starts.
			story_encounter.charges=int(story_encounter.get("charges",3))+1
	if easy_boss and units.size()>ally_slots and units[1].id=="uram" and not ended:
		if retry_meter==null:
			retry_meter=preload("res://scripts/retry_meter.gd").new()
			retry_meter.install(self)
		retry_meter.before()
		_step_inner(dt)
		retry_meter.after()
	else:
		_step_inner(dt)
func _step_inner(dt:float)->void:
	if not story_outcome.is_empty():return
	elapsed+=dt
	line21.step(self,dt)
	if river351!=null:river351.pulse(self)
	strike_cues.clear()
	if guest_support!=null:guest_support.advance(self)
	if not carried_shots.is_empty():_advance_launched()
	var demonstrating:=story_demo_active()
	var practicing:bool = stag_practice and (charge_count == 0 or units[ally_slots].move == "skill" or chain_window.active())
	if not demonstrating and not practicing: _assist_step()
	if stag_practice and charge_count == 0 and battle_elapsed() >= next_charge and units[1].hp > 0 and units[ally_slots].hp > 0 and not ended:
		_begin(ally_slots,"skill",1)
	if demonstrating:join_presentation_seconds+=dt
	opening_age+=dt
	if uram_res072 != null:
		_advance_uram_slam()
		_sync_uram_anticipation()
		_advance_uram_spirit_parry()
	_update_saebom_range()
	for i in units.size():
		if demonstrating and not story_demo.advances(i):continue
		var u:=units[i];u.age+=dt*_action_rate(u)
		if line21.advancing(i):continue
		# Snap accumulated step error at authored Gahui events (21 frames for the single).
		if u.id == "gahui" and u.move in ["attack","skill","chain"]:
			if absf(u.age-u.actor.duration) < .000001: u.age=u.actor.duration
			if absf(u.age-u.contact) < .000001: u.age=u.contact
		if ended or u.hp<=0:continue
		if i >= ally_slots and units[1].hp > 0 and float(u.get("uram_spirit_taunt_start", 0.0)) > elapsed:
			continue
		if float(u.get("uram_splash_stun_until",0.))>elapsed:continue
		if i < ally_slots and not demonstrating:
			u.sp = SkillCharge.advance(u.sp, dt)
			if not practicing and not _uses_skill_assist() and auto_skills and _free_to_cast(i) and not (chain_window.active() and chain_window.order.has(StringName(u.id))):
				var chain_ready: bool = (u.sp + .000001 >= 3.0 or _taunt_credit(i)) and story_allows(i, "chain")
				if i == 1: chain_ready = chain_ready and _squad_guard_candidate() >= 0
				if chain_ready: _request("chain", i, false, true, true)
				elif u.sp + .000001 >= 2.0: _request("skill", i, false, false, true)
		if not demonstrating and _opening_step(i,dt):continue
		if line21.bow183 and i==line21.second and not u.has("stagger183"):
			u.stagger183=true
			u.next=maxf(elapsed,float(u.next))+.38
		var target:=_target(i)
		if target<0:continue
		var ours:Vector2=u.feet
		var theirs:Vector2=units[target].feet
		if u.move in ["attack","skill","chain","counter"]:
			if wildlife_audio != null and i >= ally_slots and u.contact >= 0.0:
				if u.victim < 0 or units[int(u.victim)].hp <= 0:
					wildlife_audio.cancel(i)
				else:
					wildlife_audio.advance(i, float(u.contact) - float(u.age), float(u.contact))
			if story_encounter.is_empty() and i==2 and u.move=="skill" and float(u.get("bom_hop",0.))>0.:
				var hop:=float(u.bom_hop)*SaebomMelee.saebom_hop_envelope(float(u.age)/maxf(.01,float(u.actor.duration)))
				var candidate:Vector2=u.bom_origin+u.bom_dir*hop
				var open:=true
				for k in units.size():
					if k!=i and units[k].hp>0 and candidate.distance_to(units[k].feet)<30.0 and candidate.distance_to(units[k].feet)<u.feet.distance_to(units[k].feet):open=false
				if open:u.feet=candidate
			if launch_dust_draw.is_valid() and i >= ally_slots and u.id=="forest" and u.move=="skill" and u.contact>=0.0:
				var launch:float=u.actor.preview.length("req046_skill_anticipation")
				if launch>0 and float(u.age)-dt<launch and float(u.age)>=launch:
					launch_dust_events.append({"at":elapsed,"origin":u.feet,"unit":i})
			if i == 2 and campaign_saebom != null and u.move == "skill" and not bool(u.get("bom_near_skill", false)):
				_advance_campaign_throw(u, dt*_action_rate(u))
			while u.contact>=0 and u.age>=u.contact:
				u.contact=-1.0
				_resolve(i)
				if i != 2 or campaign_saebom == null or u.move != "skill" or bool(u.get("bom_near_skill", false)):
					break
			var extra:=SaebomMelee.URAM_FLOOR_HOLD if i==1 and u.move=="skill" and float(u.get("floor_cast_at",-1.))>=0. else 0.
			if u.age>=(Knife.DURATION if i==2 and u.move=="skill" and bool(u.get("bom_near_skill",false)) else float(u.actor.duration))+extra and not (i==1 and u.move=="counter" and not uram_ordinary_wave.is_empty()):_play(u,"idle")
			continue
		if u.move=="hit":
			if u.has("han_boss_knockdown"):
				var pushed: Vector2 = u.han_knockdown_start.lerp(u.han_knockdown_end, HanBossKnockdown.slide_progress(u.age))
				var anchor: Vector2 = u.feet
				_campaign_step(i, anchor.direction_to(pushed), anchor.distance_to(pushed))
				if u.age >= HanBossKnockdown.DURATION:
					u.erase("han_boss_knockdown")
					_play(u, "idle")
			elif u.age>=u.actor.duration:
				_play(u,"idle")
			continue
		if demonstrating:continue
		# An already committed attack may land. Hold Han and his opponents in
		# combat ready after recovery until the approved effect has finished.
		if han_cinema_active() and (i == 0 or i >= ally_slots):
			if u.move != "idle": _play(u, "idle")
			continue
		if line21.active and i<ally_slots and not line21.long_range(self,i) and line21.front(self,i)<0 and line21.phase!=2:continue
		if not line21.active and i==2 and rear_support!=null and rear_support.enabled() and rear_support.position_step(target,dt):continue
		var ordinary_enemy:=i >= ally_slots
		if ordinary_enemy and river351!=null:
			var order:int=river351.advance(self,i,dt)
			if order == -2:continue
			if order>=0:
				target=order
				theirs=units[target].feet
		var taunt_walk:=i >= ally_slots and target==1 and _story_uram_tank() and float(u.get("uram_taunted_until",0.))>elapsed
		var first_boar_charge := i == ally_slots and int(story_encounter.get("number", 0)) == 5 and _story_teaching_first_charge()
		# A charge can launch from regular reach without first filling a melee formation slot.
		var formation_aggro:=ordinary_enemy and not first_boar_charge and not taunt_walk and target==1 and _within_uram_aggro(i)
		if i>=ally_slots and (charge_count==0 or (_asadal() and charge_count<int(story_encounter.charges))) and 0.<next_charge-battle_elapsed() and next_charge-battle_elapsed()<1.55 and elapsed>=u.next and not stag_practice and _scheduled_charge_stage() and _story_enemy_can_use_skill(u):
			if u.move!="idle":_play(u,"idle")
			continue
		var arrival_pending:bool=not _enemy_slot_ready(i,target) if formation_aggro else ours.distance_to(theirs)>_gap(i)+2.0
		if ordinary_enemy and story_encounter.has("schedule"):arrival_pending=ours.distance_to(theirs)>_gap(i)+8.
		if arrival_pending and _charge_preview_target(i)>=0 and _enemy_skill_turn(i,u):arrival_pending=false
		if arrival_pending and i == ally_slots and u.id == "juvenile" and story_encounter.get("number",0) == 6:
			arrival_pending = ours.distance_to(theirs) > _gap(i) + 8.
		# A preferred lane is a movement goal, not an attack prerequisite.
		# A deer stopped by another body may already be in valid melee reach.
		if arrival_pending and not story_encounter.is_empty() and (i<=1 or (i >= ally_slots and u.id in ["forest","stag"])):
			var reach:=_gap(i)+8.0 # Same as the normal basic resolver below.
			if ours.distance_squared_to(theirs)<=reach*reach:
				arrival_pending=false
		if i == 2 and not arrival_pending and followup != null: followup.range_entered()
		if arrival_pending:
			# Ordinary campaign travel uses the same gait and pace as the existing walk lane.
			var gait := "run" if story_encounter.is_empty() else "walk"
			if i==0 and not story_encounter.is_empty():
				if u.move not in ["walk","run"]:han_approach.reset()
				gait="run" if Hunt.HanApproach.blend(ours.distance_to(theirs)-_gap(i),campaign_walk_speed)>.5 else "walk"
			if u.move!=gait:_play(u,gait)
			if not story_encounter.is_empty() and (i>=ally_slots or i==0) and _flank_step(i,target,dt):pass
			elif formation_aggro or (taunt_walk and units.size()==ally_slots+3):_approach_enemy_slot(i,target,dt)
			else:_approach(i,theirs,dt)
			# Keep .517 contact reach even when a preferred slot is blocked.
			if ordinary_enemy and u.id == "adult" and story_encounter.get("number", 0) == 10 and elapsed >= u.next:
				if u.feet.distance_to(theirs) <= _gap(i) + 8.0:
					_begin(i, "skill" if _enemy_skill_turn(i,u) else "attack", target)
		elif i == 0 and story_han_view != null and story_join_slot != 1 and elapsed < han_entry_draw_at + (HAN_READY_SETTLE if story_han_view.hunt137 else HanHuntGrip.DURATION):
			if not is_finite(han_entry_draw_at):
				han_entry_draw_at = elapsed
			if u.move != "idle":
				_play(u, "idle")
		elif not duel_started and story_encounter.get("party",[])==["saebom"] and units.size()==4:
			if i==ally_slots and units[2].get("approved_drawn",false) and ours.distance_to(theirs)<=_gap(ally_slots)+8.:
				duel_started=true
				_begin(2,"attack",ally_slots)
				_begin(ally_slots,"attack",2)
			elif u.move!="idle":_play(u,"idle")
		elif elapsed>=u.next:
			# Only arm the one-shot delay once movement and attack gates have cleared.
			if i == ally_slots + 2 and u.id == "stag" and story_encounter.get("number",0) == 9 and not u.has("stag_ready_at"):
				u.stag_ready_at = elapsed
				u.next = elapsed + 3.
				_play(u,"idle")
				continue
			_begin(i,"skill" if _enemy_skill_turn(i,u) else "attack",target)
		elif u.move!="idle":_play(u,"idle")
	_update_projectiles(dt)
	while not campaign_bolts.is_empty() and elapsed - float(campaign_bolts[0].at) > 1.50:
		campaign_bolts.pop_front()
	while not campaign_echoes.is_empty() and elapsed - float(campaign_echoes[0].at) > 1.35:
		campaign_echoes.pop_front()
	while not knife_events.is_empty() and elapsed-float(knife_events[0].at)>Knife.ECHO_SECONDS:knife_events.pop_front()
	_advance_uram_ordinary_wave()
	_advance_uram_short_fans()
	_expire_squad_stuns()
	for k in range(launch_dust_events.size()-1,-1,-1):
		if elapsed-float(launch_dust_events[k].at)>=2.5:launch_dust_events.remove_at(k)
	for k in range(group_bom_ally_events.size()-1,-1,-1):
		if elapsed-float(group_bom_ally_events[k].at)>=2.24:group_bom_ally_events.remove_at(k)
	for k in range(group_bom_hits.size()-1,-1,-1):
		if elapsed-float(group_bom_hits[k].at)>=1.24:group_bom_hits.remove_at(k)
	for k in range(silver_hits.size()-1,-1,-1):
		if elapsed-float(silver_hits[k].at)>=.67:silver_hits.remove_at(k)
	for k in range(han_ground_events.size()-1,-1,-1):
		if elapsed - float(han_ground_events[k].at) >= HanGround.DURATION:
			han_ground_events.remove_at(k)
	for k in range(authored_events.size()-1,-1,-1):
		if elapsed-float(authored_events[k].at)>=1.20:authored_events.remove_at(k)
	for k in range(uram_ground_events.size()-1,-1,-1):
		if elapsed-float(uram_ground_events[k].at)>=1.04:uram_ground_events.remove_at(k)
	for k in range(heavy_events.size()-1,-1,-1):
		if elapsed-float(heavy_events[k].at)>=heavy_visual_length:heavy_events.remove_at(k)
	for k in range(gong_events.size()-1,-1,-1):
		if elapsed-float(gong_events[k].at)>=1.6:gong_events.remove_at(k)
	for j in range(glints.size()-1,-1,-1):
		if elapsed-float(glints[j].at)>.45:glints.remove_at(j)
	_check_battle_end()


func _check_battle_end() -> void:
	if story_demo_active():return
	var left:=_target(ally_slots)
	var right:=_target(0)
	ended=left<0 or right<0
	if not story_encounter.is_empty():
		if left < 0 or battle_elapsed() >= float(story_encounter.seconds) - (0.000001 if stone.is_empty() and int(story_encounter.number)<=50 else 0.):
			story_outcome = "loss"
			ended = true
		elif right < 0:
			story_outcome = "win"
		if ended:
			for u in units:
				var charge := u.get("charge_fx") as BoarChargeView
				if charge != null: charge.clear()
	if ended and chain_window.active():chain_window.reset()
	if ended and campaign_saebom != null:
		# Restore the temporary dash tilt before sampling result/rest poses.
		if approved_saebom != null:approved_saebom.end_presentation()
		var saebom := units[2]
		if saebom.hp > 0 and saebom.move in ["skill", "chain"]:
			_play(saebom, "idle")
		warp_departures.clear()
		crane_rest_at = -INF
		saebom.actor.preview.display.visible = true
		saebom.actor.preview.display.self_modulate = Color.WHITE
		saebom.actor.preview.position = saebom.feet
		campaign_saebom.sync("idle" if saebom.hp > 0 else "death", float(saebom.age))
	if ended and wildlife_audio != null:
		for i in range(ally_slots, units.size()): wildlife_audio.cancel(i)

# One resolve invocation represents one strike, independently of the rendered frame.
var strike_cues:Dictionary={}
func _resolve(i:int)->void:
	var outer:=strike_cues
	strike_cues={}
	_resolve_strike(i)
	strike_cues=outer

func _resolve_strike(i:int)->void:
	var u:=units[i]
	if i < ally_slots and u.id=="dangun" and u.get("oath_cast",false):
		if not ended and not u.get("grace_done",false):
			u.grace_done = true
			Blessing.grant(units,ally_slots,elapsed,story_encounter.dangun_protection)
		return
	var j:int=u.victim
	if i < ally_slots and u.id in ["gahui","bau"]:
		_resolve_guest(i)
		return
	if i == 0 and story_han_view != null and u.move in ["skill", "chain"]:
		_resolve_story_han_cast(u)
		return
	if i==1 and u.move=="skill" and _story_uram_tank():
		_resolve_uram_taunt()
		return
	if i == ally_slots and u.move == "skill" and _story_teaching_first_charge():
		story_first_charge_resolved = true
	if i==2 and u.move=="chain":
		if int(u.hp)<=0 or _target(i)<0:return
		# The protection animation also serves the scripted arrival.
		if u.get("story_arrival_rally",false):
			if followup != null: followup.grant_protection()
			u.erase("story_arrival_rally")
		else:
			_grant_basic_boost(i)
		return
	# The ground strike reaches all living enemies on the existing contact beat.
	if i == 0 and u.move == "chain":
		var campaign := not story_encounter.is_empty()
		var power := float(_campaign_ally_stats(0).chain) if campaign else HAN_DEFAULT_3SP_DAMAGE * story_allied_growth[0]
		if u.rally > elapsed:
			power *= 1.20 if local_melee_polish else 1.25
		var amount := roundi(power)
		if campaign:
			var story_targets := _story_skill_targets(j)
			if not story_targets.is_empty() and is_instance_valid(story_han_res070):
				story_han_res070.follow_target(units[story_targets[0]].feet)
				story_han_res070.hit(elapsed)
			if u.has("parry_finisher"):
				_resolve_parry_finisher(j,u.parry_finisher)
				return
			for rank in story_targets.size():
				var target_index := story_targets[rank]
				_damage(0,target_index,ChapterEnemyLevels.shared_damage(amount,story_targets.size(),rank),"chain" if target_index == j else "han_chain_splash")
			return
		var primary_alive := j >= ally_slots and j < units.size() and int(units[j].hp) > 0
		if primary_alive:
			_damage(0, j, amount, "chain")
		else:
			# A defeated target cannot redirect the full hit to another lane.
			var floor_point: Vector2 = units[j].feet if j >= ally_slots and j < units.size() else u.feet
			han_ground_events.append({"at":elapsed, "floor":floor_point})
		# Lv. 1 keeps the original splash rule. Grown hits round only at contact.
		var splash := roundi((power if story_allied_growth[0] > 1.0 else float(amount)) * HAN_3SP_SPLASH_FRACTION)
		for enemy in range(ally_slots, units.size()):
			if enemy != j and int(units[enemy].hp) > 0:
				_damage(0, enemy, splash, "han_chain_splash")
		return
	if j<0:
		if wildlife_audio != null and i >= ally_slots: wildlife_audio.cancel(i)
		return
	if units[j].hp<=0 and not (local_melee_polish and i==1 and u.move=="counter"):
		if wildlife_audio != null and i >= ally_slots: wildlife_audio.cancel(i)
		return
	if i==1 and u.move=="chain":
		if uram_res072 != null:
			return
		if local_melee_polish and not bool(u.get("guarded",false)):
			_begin(i,"counter",j)
		return
	if local_melee_polish and i==1 and u.move=="counter":
		if u.feet.distance_to(units[j].feet)<=_enemy_reach(76.0):
			_start_uram_short_fan(j,_uram_shield_origin())
			_finish_uram_ordinary_counter(j)
		else:
			var view:HybridCharacter=u.actor.preview
			var shield:Node3D=view.shield
			var origin:=view.position+(view.display.position+view.camera.unproject_position(shield.global_position)*view.display.scale)*view.scale
			var destination:=_deer_tip(units[j])
			_start_uram_short_fan(j,origin)
			uram_ordinary_wave={"to":j,"locked":units[j].actor,"from":origin,"at":elapsed,"span":UramCounterWave.duration(origin,destination)}
		return
	if i==2 and u.move=="skill" and bool(u.get("bom_near_skill",false)):
		var beat:int=u.bom_strike
		if beat>=Knife.contacts.size():return
		u.bom_strike=beat+1
		if beat+1<Knife.contacts.size():u.contact=Knife.contacts[beat+1]
		var amount := Knife.damage_at(beat, u.rally > elapsed, story_allied_growth[i])
		if not story_encounter.is_empty():
			amount = Knife.damage_at(beat, u.rally > elapsed, 1.0, int(_campaign_ally_stats(i).skill))
		_resolve_saebom_near(i,j,amount,beat)
		return
	var damage:=RallyCloud.SQUAD_BASE if u.move=="attack" else FrontlineActions.HAN_STORY_2SP_DAMAGE if u.move=="skill" and i==0 else 27 if u.move=="skill" else 38
	var growth := story_allied_growth[i] if i < ally_slots else 1.0
	if i >= ally_slots and not story_encounter.is_empty():
		damage = int(u.basic_damage) if u.move == "attack" else int(u.skill_damage)
	elif i >= ally_slots:
		damage = 11 if u.move == "attack" else 23
	elif not story_encounter.is_empty():
		var stats := _campaign_ally_stats(i)
		damage = int(stats.attack) if u.move == "attack" else int(stats.skill)
		growth = 1.0
	var power := float(damage) * growth
	if u.rally > elapsed: power *= 1.20 if local_melee_polish else 1.25
	damage = roundi(power)
	if i==1 and u.move=="attack" and uram_res072!=null:
		var beat:=int(u.get("uram_combo_hit",0))
		var times:Array=UramCombo.CONTACTS[u.uram_pattern]
		if beat>=times.size():return
		var total:=int(u.uram_combo_total)
		var first:=floori(total*.5)
		var part:=total if times.size()==1 else (first if beat==0 else total-first)
		if beat+1<times.size():u.contact=times[beat+1]/UramCombo.RATE
		u.uram_combo_hit=beat+1
		if u.feet.distance_to(units[j].feet)>_gap(i)+8.0:
			_miss(i,j,"attack")
			return
		if part>0: _damage(i,j,part,"attack")
		return
	if i==2 and campaign_saebom!=null and u.move=="skill" and not bool(u.get("bom_near_skill",false)):
		if not u.has("warp_damage"):
			u.warp_damage = damage
		damage = int(u.warp_damage)
		if approved_saebom!=null:
			if float(u.age)<(55./30.)-.000001:
				u.contact=(55./30.);return # Snapshot only; no early damage or number.
			u.warp_hit=5
			story_contact_audio.emit("campaign_bom_touch3",2)
			if damage>0:_damage(i,j,damage,"skill")
			return
		var beat:int=u.warp_hit
		# Visual cuts precede a single existing-damage hit at frame 64.
		if beat<4:u.contact=ArcReview.HITS[beat+1]/ArcReview.ACTION_FPS
		u.warp_hit=beat+1
		if beat==4 and damage>0:_damage(i,j,damage,"skill")
		return
	var start:Vector2=u.feet-Vector2(0,30)
	var finish:Vector2=units[j].feet-Vector2(0,25)
	if i==2 and not (u.move=="attack" and bool(u.get("bom_shove",false))):
		if start.distance_to(finish) > _saebom_ranged_gap() + (149.0 - 124.0):_miss(i,j,"projectile");return
		var campaign_throw := campaign_saebom != null
		var paired_presentation:=campaign_throw
		var release:Vector2=start
		if campaign_throw:
			var release_time := SaebomRes073.RELEASE if u.move == "skill" else 13.0 / 30.0
			campaign_saebom.sync(u.move, release_time - 1.0 / 30.0)
			release = campaign_saebom.palm()
		# Original simulation uses start/destination; only the visible launch point changes.
		missiles.append({"from":i,"target":j,"point":start,"destination":finish,"damage":damage,"kind":u.move,"trace":PackedVector2Array([release]),"origin":start,"paired_presentation":paired_presentation,"release":release,"rendered":release,"launched_at":elapsed,"tempo":_action_rate(u),"campaign_throw":campaign_throw})
		if campaign_throw and u.move == "skill":
			var hip := campaign_saebom.point("Hips")
			missiles.back().spirit_palm = SaebomRes073.palm(hip, SaebomRes073.RELEASE_FRAME, neutral_actor_frame, _campaign_saebom_facing(u))
			if approved_saebom!=null:missiles.back().tone=campaign_saebom.v3_adapter.style
			missiles.back().spirit_floor = units[j].feet
		return
	var range_px := _gap(i) + 8.0 + (14.0 if u.move != "attack" else 0.0)
	if i == 2 and u.move == "attack" and bool(u.get("bom_shove", false)):
		range_px = 80.0 if story_encounter.is_empty() else _campaign_standoff() + (80.0 - 59.0)
	var story_range_free: bool = u.move == "skill" and not story_encounter.is_empty() and (i in [0,1] or (join_cast == JoinCast.STAG and i == ally_slots))
	if not story_range_free and u.feet.distance_to(units[j].feet)>range_px:_miss(i,j,u.move);return
	if i==2 and _uses_close_basic_pose(u,j):
		# Capture the receiver pose before damage initializes the native hit clip.
		var target:Dictionary=units[j]
		Knife.show_basic(u,target,.48)
		target["close_basic_impulse"]=Vector2(signf((target.feet as Vector2).x-(u.feet as Vector2).x),0.)
		var receiver:Skeleton3D=target.actor.preview.skeleton
		target["close_basic_neck_pose"]=receiver.get_bone_pose_rotation(receiver.find_bone("neck"))
		target["close_basic_head_pose"]=receiver.get_bone_pose_rotation(receiver.find_bone("head"))
	_damage(i,j,damage,u.move)

# The trio pays 3 SP each. Combine their attacks on the original single
# contact, before rally, solo-target and armor scaling. No extra hit or timer.
const SOLO_CLOCK := [0.0, 2.5, 5.0, 7.5, 10.0, 12.5, 15.0, 17.5, 20.0, 22.5, 25.0, 27.5, 30.0, 31.545454545454547, 33.09090909090909, 34.63636363636364, 36.18181818181818, 37.72727272727273, 39.27272727272727, 40.81818181818182, 42.36363636363636, 43.90909090909091, 45.45454545454545, 47.0, 48.111111111111114, 49.22222222222222, 50.333333333333336, 51.44444444444444, 52.55555555555556, 53.666666666666664, 54.77777777777778, 55.888888888888886, 57.0, 58.54545454545455, 60.09090909090909, 61.63636363636364, 63.18181818181818, 64.72727272727272, 66.27272727272728, 67.81818181818181, 69.36363636363636, 70.9090909090909, 72.45454545454545, 74.0, 75.18181818181819, 76.36363636363636, 77.54545454545455, 78.72727272727273, 79.9090909090909, 81.0909090909091, 82.27272727272728, 83.45454545454545, 84.63636363636364, 85.81818181818181, 87.0, 88.45454545454545, 89.9090909090909, 91.36363636363636, 92.81818181818181, 94.27272727272728, 95.72727272727272, 97.18181818181819, 98.63636363636364, 100.0909090909091, 101.54545454545455, 103.0, 104.36363636363636, 105.72727272727273, 107.0909090909091, 108.45454545454545, 109.81818181818181, 111.18181818181819, 112.54545454545455, 113.9090909090909, 115.27272727272727, 116.63636363636364, 118.0, 119.22222222222223, 120.44444444444444, 121.66666666666667, 122.88888888888889, 124.11111111111111, 125.33333333333333, 126.55555555555556, 127.77777777777777, 129.0, 130.5, 132.0, 133.5, 135.0, 143.71428571428572, 152.42857142857142, 161.14285714285714, 169.85714285714286, 178.57142857142856, 187.28571428571428, 196.0, 197.5, 199.0, 200.5, 202.0, 203.125, 204.25, 205.375, 206.5, 207.625, 208.75, 209.875, 211.0, 213.57142857142858, 216.14285714285714, 218.71428571428572, 221.28571428571428, 223.85714285714286, 226.42857142857144, 229.0, 231.875, 234.75, 237.625, 240.5, 243.375, 246.25, 249.125, 252.0, 253.2, 254.4, 255.6, 256.8, 258.0, 259.2, 260.4, 261.6, 262.8, 264.0, 265.2, 266.4, 267.6, 268.8, 270.0, 271.2, 272.4, 273.6, 274.8, 276.0, 277.2307692307692, 278.46153846153845, 279.6923076923077, 280.9230769230769, 282.15384615384613, 283.38461538461536, 284.61538461538464, 285.84615384615387, 287.0769230769231, 288.3076923076923, 289.53846153846155, 290.7692307692308, 292.0, 293.73333333333335, 295.46666666666664, 297.2, 298.93333333333334, 300.6666666666667, 302.4, 304.1333333333333, 305.8666666666667, 307.6, 309.3333333333333, 311.06666666666666, 312.8, 314.53333333333336, 316.26666666666665, 318.0]
func _solo_source_frame(at:float)->float:
	var t:=clampf(at*60.,0.,171.)
	var a:=floori(t)
	return lerpf(SOLO_CLOCK[a],SOLO_CLOCK[mini(171,a+1)],t-a)



func _pay_suho()->void:
	if not units[0].get("refund_due",false):return
	units[0].erase("refund_due")
	for id in [&"uram",&"saebom",&"hangyeol"]:
		var slot:=_role_index(id)
		if slot<0 or units[slot].hp<=0 or units[slot].get("story_dormant",false):continue
		var member:=units[slot]
		var prior:=float(member.sp)
		member.sp=minf(SkillCharge.MAX_SP,prior+1.)


func _lock_parry_finisher(han:Dictionary, manual_special:bool)->void:
	if manual_special and special_choice.get("id") == "suhosamgyeol" and _scheduled_boss() and units.size() == ally_slots + 1:
		var partner := _role_index(&"saebom")
		if partner >= 0:
			han.refund_due = true
			# The 3.5s cut-in may outlast the break, especially at 2X.
			han.break_locked = elapsed < break_until
	han.parry_finisher = _han_chain_power(han)

func _han_chain_power(han:Dictionary)->float:
	var power := float(_campaign_ally_stats(0).chain)
	if han.rally > elapsed:power *= 1.20 if local_melee_polish else 1.25
	return power

func _resolve_parry_finisher(primary:int, power:float)->void:
	# A defeated lock never transfers its full strike. Survivors still receive the wave.
	for enemy in _story_skill_targets(primary):
		var direct := enemy==primary
		if not direct and units[0].get("single_finisher",false):continue
		var factor := 1.0 if direct else .5
		var prior:=int(units[enemy].hp)
		_damage(0,enemy,roundi(power*factor),"chain" if direct else "han_chain_splash")
		if direct and int(units[enemy].hp)<prior:_pay_suho()

func _resolve_story_han_cast(han: Dictionary) -> void:
	if han.move == "chain":
		han.contact = -1.
		if han.get("single_done",true): return
		han.single_done = true
		var locked := int(han.single_lock)
		if locked < ally_slots or locked >= units.size(): return
		if han.has("parry_finisher"):
			_resolve_parry_finisher(locked,han.parry_finisher)
		elif units[locked].hp>0:
			_damage(0,locked,roundi(_han_chain_power(han)),"chain")
		return
	var fractions := HanCastMotion.SKILL_FRACTIONS
	var hit_index := int(han.han_cast_hit)
	var primary := int(han.victim)
	if hit_index == 0:
		var stats := _campaign_ally_stats(0)
		var power := float(stats.skill)
		if han.rally > elapsed:
			power *= 1.20 if local_melee_polish else 1.25
		var totals := {}
		if primary >= ally_slots and primary < units.size() and units[primary].hp > 0:
			totals[primary] = roundi(power)
		han.han_cast_damage = totals
		if not totals.is_empty() and is_instance_valid(story_han_res070):
			story_han_res070.hit(elapsed)
	var remaining := false
	for target in han.han_cast_damage:
		if units[target].hp <= 0:
			continue
		var amount := HanCastMotion.hit_damage(int(han.han_cast_damage[target]), fractions, hit_index)
		if amount > 0:
			_damage(0, target, amount, "skill")
		remaining = remaining or units[target].hp > 0
	han.han_cast_hit = hit_index + 1
	if remaining and int(han.han_cast_hit) < fractions.size() - 1:
		han.contact = HanCastMotion.hit_time(false, int(han.han_cast_hit))

func _campaign_ally_stats(index: int) -> Dictionary:
	if index < story_party_stats.size(): return story_party_stats[index]
	return HeroGrowth.stats_at(HeroGrowth.HEROES[index], 1)


func _story_skill_targets(primary: int) -> Array[int]:
	var targets: Array[int] = []
	if primary >= ally_slots and primary < units.size() and units[primary].hp > 0:
		targets.append(primary)
	for j in range(ally_slots,units.size()):
		if j != primary and units[j].hp > 0:
			targets.append(j)
	return targets


func _apply_uram_story_counter(primary: int, ordinary_slam:=false) -> void:
	var targets := _story_skill_targets(primary)
	var total := int(_campaign_ally_stats(1).skill)
	for i in targets.size():
		var j := targets[i]
		var amount := ChapterEnemyLevels.shared_damage(total,targets.size(),i)
		_damage(1,j,amount,"counter" if j == primary else "counter_splash")
		if units[j].hp > 0:
			_play(units[j],"hit")
			units[j].next = maxf(float(units[j].next), elapsed + CAMPAIGN_URAM_STUN_SECONDS)
			units[j].uram_splash_stun_until = elapsed + CAMPAIGN_URAM_STUN_SECONDS
			if ordinary_slam and easy_boss and j==ally_slots and elapsed>=break_until and not _spent_guard():
				partial_until = elapsed + EarlyCurve.PARTIAL
				brace_until = -1.
			squad_stuns[j]=elapsed


func _expire_squad_stuns() -> void:
	for index in squad_stuns.keys():
		var deadline := float(squad_stuns[index]) + URAM_STUN_SECONDS if story_encounter.is_empty() else float(units[index].uram_splash_stun_until)
		if elapsed >= deadline:
			squad_stuns.erase(index)


func _finish_uram_ordinary_counter(j:int)->void:
	uram_ordinary_impact.emit()
	if not story_encounter.is_empty():
		story_contact_audio.emit("campaign_uram_counter",3)
		_apply_uram_story_counter(j)
		return
	if j < ally_slots or j>=units.size() or units[j].hp<=0:
		_apply_uram_field_hit(-1)
		return
	_damage(1,j,roundi(Hunt.RULES.URAM_SHIELD_COUNTER_DAMAGE * story_allied_growth[1]),"counter")
	if int(units[j].hp)>0:
		_play(units[j],"hit")
		units[j].next=maxf(float(units[j].next),elapsed+1.15)
		squad_stuns[j]=elapsed
		units[j].uram_splash_stun_until=elapsed+URAM_STUN_SECONDS
	_apply_uram_field_hit(j)

func _advance_uram_ordinary_wave()->void:
	if uram_ordinary_wave.is_empty():return
	var to:int=uram_ordinary_wave.to
	if units[1].hp<=0:
		uram_ordinary_wave.clear()
		return
	if elapsed-float(uram_ordinary_wave.at)+1e-6<float(uram_ordinary_wave.span):return
	var primary_valid:bool=to >= ally_slots and to<units.size() and units[to].hp>0 and units[to].actor==uram_ordinary_wave.locked
	if primary_valid:uram_wave_pop={"at":elapsed,"point":_deer_tip(units[to])}
	uram_ordinary_wave.clear()
	_finish_uram_ordinary_counter(to if primary_valid else -1)

func _uram_shield_origin()->Vector2:
	var u:=units[1]
	var view:HybridCharacter=u.actor.preview
	if not is_instance_valid(view.shield):return (u.feet as Vector2)-Vector2(0.,25.)
	return view.position+(view.display.position+view.camera.unproject_position(view.shield.global_position)*view.display.scale)*view.scale

func _start_uram_short_fan(primary:int,shield:Vector2,parried:=false)->void:
	var origin:Vector2=units[1].feet
	var destination:Vector2=units[primary].feet
	var forward:=origin.direction_to(destination)
	if forward.is_zero_approx():forward=Vector2.RIGHT
	var reach:=UramCounterWave.fan_range(origin,destination,true)
	var combined := not parried and uram_combined.frames.size() == UramCombined.FRAME_COUNT
	uram_short_fans.append({"ground":origin,"from":shield,"axis":forward,"reach":reach,"at":elapsed,"span":UramCombined.SECONDS if combined else UramCounterWave.FIELD_SECONDS,"combined":combined})

func _apply_uram_field_hit(exclude_primary:int)->void:
	# The shield wave is battlefield-wide. Neither the visual axis nor the
	# distance to Uram/primary filters or delays any secondary damage/stun.
	for j in range(ally_slots,units.size()):
		var recipient:=units[j]
		if j==exclude_primary or recipient.hp<=0:continue
		_damage(1,j,roundi(URAM_SPLASH_DAMAGE * story_allied_growth[1]),"counter_splash")
		if int(recipient.hp)>0:
			_play(recipient,"hit")
			recipient.next=maxf(float(recipient.next),elapsed+URAM_STUN_SECONDS)
			recipient.uram_splash_stun_until=elapsed+URAM_STUN_SECONDS
			squad_stuns[j]=elapsed

func _advance_uram_short_fans()->void:
	for i in range(uram_short_fans.size()-1,-1,-1):
		var fan := uram_short_fans[i]
		if elapsed-float(fan.at)>=float(fan.span):
			uram_short_fans.remove_at(i)

func _resolve_saebom_near(i:int,j:int,amount:int,beat:int)->void:
	var u:=units[i]
	var v:=units[j]
	var final:=beat==Knife.contacts.size()-1
	if v.hp <= 0 or u.feet.distance_to(v.feet) > (72.0 if story_encounter.is_empty() else _campaign_standoff() + (72.0 - 59.0)):
		if final:_miss(i,j,"saebom_melee_2sp_4")
		return
	var edge:=Knife.shoulder(v,u.feet)+Vector2(0.,[-2.,3.,-1.,0.][beat])
	var fan: Vector2 = u.feet.direction_to(v.feet)
	var arc_point := edge
	if campaign_saebom != null and not final:
		Knife.sample_skill(u, v, float(u.age))
		_sync_campaign_saebom(u)
		arc_point = campaign_saebom.palm()
	knife_events.append({"at":elapsed,"point":arc_point,"feet":v.feet,"beat":beat,"forward":fan})
	if final:
		_damage(i,j,amount,"saebom_melee_2sp_4",edge)
		return
	# Preserve the early arc-only motion response, while committing actual HP.
	_subtract_hp_and_show(j,line21.resolve(self,i,j,amount,"blade") if line21.active else amount,-1,false,false,false,"skill", i)
	hits.append({"from":i,"target":j,"type":"saebom_melee_2sp_%d"%(beat+1),"result":"hit","hp":v.hp})
	if v.hp<=0:_play(v,"death")

func _miss(i:int,j:int,key:String)->void:
	if j>=0 and j<ally_slots:_guard_contact(units[j],i,false)
	if wildlife_audio != null and i >= ally_slots: wildlife_audio.cancel(i)
	hits.append({"from":i,"target":j,"type":key,"result":"miss"})

static func gap_factor(n:int, gap:int, outgoing:bool, opened:bool)->float:
	if n<5 or n>50 or n%5!=0 or absi(gap)<2 or (outgoing and opened and gap<0):return 1.0
	var steps:=clampi(absi(gap)-1,0,3)
	var cap:=(0.15 if n%10==0 else 0.20) if outgoing else 0.10
	return 1.0 + signi(gap)*steps*cap*(1.0 if outgoing else -1.0)/3.0

const HuntImpact180=preload("res://scripts/hunt_impact180.gd")
var impact180:Node2D

func _accent180(j:int,src:int,action:String)->void:
	if effect_level!=0 or (story_encounter.is_empty() and stone.is_empty()):return
	if j<ally_slots or j>=units.size() or src<0 or src>=ally_slots:return
	var u:Dictionary=units[j]
	if not is_instance_valid(u.get("actor")) or not is_instance_valid(u.actor.preview):return
	var rank:=HuntImpact180.tier(story_encounter,stone,j-ally_slots)
	var dir:=Vector2(units[src].feet).direction_to(u.feet)
	if dir.is_zero_approx():dir=Vector2.RIGHT
	var species:Array=story_encounter.get("forest_species",[])
	var id:String=species[j-ally_slots] if j-ally_slots<species.size() else u.id
	var human:=id in ["Captain","Chief","Spearman","Shield","Archer"]
	var height:=42. if human else (31. if rank>0 else 22.)
	var point:=Vector2(u.feet)-Vector2(0,height)
	if not human:
		var candidate:=_ranged_impact_anchor(u,point)
		if candidate.is_finite() and candidate.distance_to(u.feet)<66. and candidate.y<u.feet.y-8.:point=candidate
	point-=dir*(17. if rank>0 and not human else 7.)
	if action=="guard":point=Vector2(units[src].feet).lerp(u.feet,.38)-Vector2(0,29)
	if not is_instance_valid(impact180):
		impact180=HuntImpact180.new()
		add_child(impact180)
	impact180.hit(j,u.actor.preview,point,u.feet,dir,action,src,rank)

func _subtract_hp_and_show(j: int, amount: int, han_cut_index := -1, large := false, shatter := false, break_locked := false, move_kind:="skill", src:=-1) -> void:
	var target:=units[j]
	if not stone.is_empty():
		amount=Stone.hit(amount,stone.effects,j>=ally_slots,move_kind)
	var hp_before := int(target.hp)
	var raw_damage := amount
	if j < ally_slots and elapsed < maxf(float(target.get("protected_until",0.)),float(target.get("guest_shield",0.))):
		amount = preload("res://scripts/hunt_followup_00133.gd").protected_damage(amount)
	var level_mul:=1.0
	if stone.is_empty() and src>=0 and src<units.size() and (src<ally_slots)!=(j<ally_slots) and not story_encounter.is_empty():
		var outgoing:=src<ally_slots
		var ally_lv:=int(_campaign_ally_stats(src if outgoing else j).get("level",1))
		var enemy_lv:=int(units[j if outgoing else src].get("level",ally_lv))
		var opened:=j==ally_slots and boss_guard<1. and (elapsed<break_until or break_locked)
		level_mul=gap_factor(int(story_encounter.number),ally_lv-enemy_lv,outgoing,opened)
	if j == ally_slots and boss_guard < 1. and amount > 0:
		amount = maxi(1, roundi(amount * level_mul * (_break_power() if break_locked else _armor_multiplier())))
		# One visible counter hit. The fracture itself never crits or chains.
		if shatter and break_contact and elapsed < break_until:
			break_contact = false
			amount += roundi(float(target.max_hp) * FRACTURE_BONUS)
			large = true
	elif amount>0 and level_mul!=1.0:
		amount=maxi(1,roundi(amount*level_mul))
	if j < ally_slots and target.has("grace_until"):
		amount = Blessing.damage(target,elapsed,raw_damage,amount)
	if not stone.is_empty() and j<ally_slots:amount=Stone.absorb(target,amount)
	if j == ally_slots and amount >= hp_before and hp_before > 0 and _stag_lesson_pending():
		amount = hp_before - 1
		if amount == 0:return
	target.hp=maxi(0,hp_before-amount)
	if target.hp<hp_before and j>=ally_slots and src>=0 and src<ally_slots:
		_accent180(j,src,"finish" if target.hp==0 else ("basic" if move_kind=="attack" else "heavy"))
	if river351!=null and j>=ally_slots and src>=0 and src<ally_slots:
		river351.incoming(self,j,src,hp_before-int(target.hp))
	if target.hp<hp_before and target.hp>0 and src>=0 and src<ally_slots and target.has("animal_view"):
		var impulse:=5.6 if move_kind=="attack" else 9.
		if _armored_target(j) and elapsed>=break_until:impulse*=.4
		target.animal_view.receive(_effect_clock(),Vector2(units[src].feet).direction_to(target.feet),impulse)
	if target.hp<hp_before and src>=0 and src<ally_slots and j>=ally_slots and stone.is_empty() and _parry_feedback_enabled():
		if _armored_target(j):
			if (elapsed<break_until or break_locked) and move_kind in ["skill","chain","han_chain_splash"]:break_cast=true
		# Use confirmed damage and existing large-hit flags only. No invented critical rolls.
		var exposed:=_armored_target(j) and elapsed<break_until
		var grade:=2 if large or move_kind=="chain" else (0 if move_kind=="attack" else 1)
		if target.hp>0 and effect_level<2 and target.move not in ["skill","death"] and not shatter and (not _armored_target(j) or exposed):
			var gap:=input_seconds-float(target.get("tap_at",-1.))
			if gap>.19 or (gap>.06 and grade>int(target.get("tap_grade",0))):
				target.tap_at=input_seconds
				target.tap_grade=grade
				target.tap_exposed=exposed
				target.tap_dir=Vector2(units[src].feet).direction_to(target.feet)
	if j >= ally_slots and hp_before > 0 and target.hp == 0 and not story_encounter.is_empty():
		last_defeated_prey = j
		target.story_death_at = elapsed
		target.story_death_point = target.feet
		if not _asadal() or story_encounter.number!=60:story_contact_audio.emit("enemy_death",4)
	var anchor: Vector2
	if story_encounter.is_empty():
		anchor = aim.bone_point(target.actor, "head")
		anchor.y = minf(anchor.y, float(target.feet.y) - 76.0) - 9.0
		anchor.x = float(target.feet.x)
	else:
		var radius := Hunt.PREP_RING_RADIUS
		var ring := StoryFoot.ground_rect(target.actor.preview.camera, Vector2.ZERO, radius)
		var side := -1.0 if j < ally_slots else 1.0
		anchor = Vector2(target.feet) + ring.get_center() + Vector2(side * ring.size.x * .42, ring.size.y * .49 + 5.0)
	if han_cut_index >= 0 and is_instance_valid(story_han_res070) and story_han_res070.avatar is HanCastMotion.Quickdraw:
		story_han_res070.avatar.show_cut_damage(han_cut_index, hp_before - int(target.hp), anchor)
	else:
		damage_numbers.show_loss(j, hp_before, int(target.hp), anchor, j < ally_slots, not story_encounter.is_empty(),large)

const OrdinaryHitAccent = preload("res://scripts/hunt_ordinary_hit_accent.gd")
const HanStrongHitVisual = preload("res://scripts/hunt_han_strong_hit_visual.gd")

static func saebom_per_mille(level:int)->int:
	return 200+clampi(level-1,0,9)*10+clampi(level-10,0,20)*5+clampi(level-30,0,5)*2

func _grant_basic_boost(slot:int)->void:
	var boost:=saebom_per_mille(int(_campaign_ally_stats(slot).get("level",1)))
	for k in ally_slots:
		var ally:=units[k]
		if ally.hp>0 and not ally.get("story_dormant",false):
			ally.basic_bonus=boost
			ally.basic_until=elapsed+10.

func _damage(i:int,j:int,amount:int,key:String,stone_impact:=Vector2.INF)->void:
	if line21.active:
		amount=line21.resolve(self,i,j,amount,key)
		if amount==0:return
	if i>=0 and i<ally_slots and j>=ally_slots and key=="attack" and amount>0 and elapsed<float(units[i].get("basic_until",0.)):
		amount+=roundi(amount*int(units[i].basic_bonus)/1000.)
	var target:=units[j]
	if target.hp<=0:return
	if _story_uram_tank() and j==1 and amount<=0:return
	if i == 1 and key == "attack" and approved_shield_mesh != null and uram_res072 == null:
		approved_bash_event = {"point": _deer_tip(target), "forward": (units[i].feet as Vector2).direction_to(target.feet), "at": elapsed}
	if j==1 and _valid_guard(i,key,target):
		_accent180(i,j,"guard")
		if wildlife_audio != null and i >= ally_slots: wildlife_audio.cancel(i)
		if key == "skill" and units[i].has("charge_fx"):
			units[i].charge_fx.clear()
		if units[i].has("jade"):
			units[i].jade.reset()
		if local_melee_polish:target.guarded=true
		hits.append({"from":i,"target":j,"type":key,"result":"parried"})
		if units[i].has("animal_view"):
			units[i].animal_view.parried(_effect_clock(),units[i].feet,target.feet.direction_to(units[i].feet))
		if i == ally_slots and key == "skill": _resolve_armor(true)
		if key == "skill":
			if followup!=null:followup.last_parry=elapsed
			_guard_result(i,true)
		_guard_contact(target,i,true)
		if not story_encounter.is_empty() and i == ally_slots and int(story_encounter.number) == 5:
			story_taught_parry = true
		if uram_res072 != null and not uram_res072.parry.is_empty():
			var cast := uram_res072.parry
			cast.hit_at = elapsed
			cast.source = i
			cast.contact_point = _uram_spirit_shield()
			cast.wave_origin = Vector2(target.feet).lerp(units[i].feet, .60)
			_play(units[i], "idle")
			units[i].contact = -1.0
			units[i].next = maxf(float(units[i].next), elapsed + UramRes072.PARRY_SHOVE)
			target.actor.duration = float(target.age) + 1.72
			story_contact_audio.emit("campaign_uram_parry", 3)
			return
		var cast_at:=elapsed-float(target.age)
		var new_guard:=absf(cast_at-last_gong_cast)>.03
		if new_guard:
			last_gong_cast=cast_at
			if not story_encounter.is_empty():story_contact_audio.emit("campaign_uram_parry",3)
			var shield:Node3D=target.actor.preview.shield
			var point:Vector2=target.feet-Vector2(0,25)
			if is_instance_valid(shield):
				var view:HybridCharacter=target.actor.preview
				point=view.position+(view.display.position+view.camera.unproject_position(shield.global_position)*view.display.scale)*view.scale
				if view.combat_art != null:
					view.combat_art.sample_authored("12_Intercept", UramArt.PARRY_IMPACT)
					point = _project_actor_point(view, view.combat_art.shield.global_position)
					if approved_parry == null:
						approved_parry = RES060Parry.new()
						approved_parry.install(paint)
					approved_parry_event = {"point": point, "enemy": i, "forward": (target.feet as Vector2).direction_to(units[i].feet), "at": elapsed}
			if local_melee_polish and i >= ally_slots:_start_uram_short_fan(i,point,true)
			if parry_dust.is_valid():_spotlight_parry(i,j,point)
			elif gong_draw.is_valid():
				var base:Vector2=target.feet
				var incoming:Vector2=units[i].feet
				gong_events.append({"at":elapsed,"point":point,"forward":base.direction_to(incoming)})
		if not parry_dust.is_valid() and not gong_draw.is_valid():
			glints.append({"at":elapsed,"point":target.feet-Vector2(0,25),"tint":Color("65e4cf")})
		if not story_encounter.is_empty() and local_melee_polish:
			_apply_uram_story_counter(i)
			return
		var counter_primary:bool=units[i].hp>0 and target.feet.distance_to(units[i].feet)<76.0
		if counter_primary:
			_damage(j,i,roundi(Hunt.RULES.URAM_SHIELD_COUNTER_DAMAGE * story_allied_growth[1]),"counter")
			if local_melee_polish and int(units[i].hp)>0:
				_play(units[i],"hit")
				units[i].next=maxf(float(units[i].next),elapsed+URAM_STUN_SECONDS)
				units[i].uram_splash_stun_until=elapsed+URAM_STUN_SECONDS
				squad_stuns[i]=elapsed
		if local_melee_polish and new_guard and i >= ally_slots:_apply_uram_field_hit(i if counter_primary else -1)
		return
	if i == ally_slots and key == "skill" and j < ally_slots and amount > 0: _resolve_armor(false)
	if j == 1 and i >= ally_slots and key=="skill" and amount>0: _guard_result(i,false)
	_guard_contact(target,i,false)
	var impact_point := stone_impact
	if impact_point == Vector2.INF:
		impact_point = target.feet-Vector2(0,23)
		if not story_encounter.is_empty():impact_point = _ranged_impact_anchor(target,impact_point)
	if j == 1 and _story_uram_tank():
		var taunt_guard := elapsed >= float(target.get("uram_taunt_guard_start", 0.0)) and elapsed < float(target.get("uram_taunt_guard_until", 0.0))
		amount = _uram_tank_damage(amount, taunt_guard, _campaign_ally_stats(1))
	if _story_uram_tank() and j==1 and amount<=0:return
	var hp_before := int(target.hp)
	var han_cut_index := int(units[i].get("han_cast_hit", -1)) if i == 0 and key == "skill" else -1
	if amount>0 and units[i].has("animal_view"):units[i].animal_view.landed(_effect_clock(),target.feet)
	var big_hit := i==2 and campaign_saebom!=null and key=="skill" and not bool(units[i].get("bom_near_skill",false))
	var locked := false
	if i==0 and key=="chain" and units[i].has("parry_finisher"):
		big_hit=true
		locked = units[i].get("break_locked",false) and j==units[i].get("single_lock",-1)
		units[i].erase("break_locked")
	_subtract_hp_and_show(j, amount, han_cut_index, big_hit, i == 1 and key == "counter", locked, key, i)
	if uram_res072 != null and i == 1 and key == "attack" and not uram_res072.basic.is_empty() and target.hp < hp_before:
		uram_res072.basic.hit_at = elapsed
		if not uram_res072.basic.has("origin"):
			uram_res072.basic.point = impact_point
	var res070_hit := i == 0 and j >= ally_slots and story_han_crescents != null and key in ["attack","skill","chain","han_chain_splash"]
	if res070_hit and key == "skill" and is_instance_valid(story_han_res070) and target.hp < hp_before:
		story_han_res070.follow_target(target.feet)
		story_han_res070.hit(elapsed)
	if key == "skill" and units[i].has("charge_fx"):
		units[i].charge_hit_at = elapsed
	if j == 0 and key != "attack":
		target.erase(HanStrongHitVisual.START)
	if key == "attack" and target.hp < hp_before and story_han_contact != null and (i == 0 or j == 0) and not (i==0 and story_han_basic_v6!=null):
		story_han_contact.mark(impact_point, j == 0)
	var saebom_switch_hit:=false
	if j==2 and target.hp<hp_before and local_melee_polish and not bool(target.get("bom_close",false)):
		_remember_saebom_proximity(target,_target(2))
		target.saebom_switch_hit_until=elapsed+OrdinaryHitAccent.END
		saebom_switch_hit=bool(target.get("saebom_melee_pending",false))
	if i==1 and key=="attack" and uram_basic_v6!=null:
		uram_basic_v6.shatter(j, int(units[i].get("uram_combo_hit",1))-1)
	hits.append({"from":i,"target":j,"type":key,"result":"hit","hp":target.hp})
	var approved_wildlife := i >= ally_slots and wildlife_audio != null and WildlifeAudio.replaces(_sound_role183(i), key)
	if approved_wildlife:
		wildlife_audio.contact(i, _sound_role183(i), key)
	if not story_encounter.is_empty():
		var source := ["han","uram","bom","gahui","bau"][i] as String if i < ally_slots else "boar" if units[i].id in ["juvenile","adult"] else "deer"
		if key in ["attack","skill","chain"]:
			var ranged_bom_cue := i==2 and campaign_saebom!=null and ((key=="attack" and not bool(units[i].get("bom_shove",false))) or (key=="skill" and not bool(units[i].get("bom_near_skill",false))))
			if units[i].id not in ["bau","gahui"] and not approved_wildlife and not ranged_bom_cue and not res070_hit and not (i==0 and key=="attack" and story_han_basic_v6!=null):
				var cue := source+("_basic" if key=="attack" else "_"+key)
				if i==1 and key=="attack" and uram_basic_v6!=null:
					cue=UramCombo.CUES[units[i].uram_pattern][int(units[i].uram_combo_hit)-1]
				elif i==0 or (i==1 and key=="attack"):
					cue="campaign_"+cue
				story_contact_audio.emit(cue,2)
		if j==0 and target.hp<hp_before:
			var heavy: bool = i >= ally_slots and key in ["skill","chain"] and target.move in ["idle","run","walk"] and story_deer_shove_clock<0.0
			story_contact_audio.emit("campaign_han_death" if target.hp<=0 else "campaign_han_heavy_hit" if heavy else "campaign_han_hit",4 if target.hp<=0 else 2 if heavy else 1)
		elif target.hp>0 and j!=0 and not res070_hit:
			var sound:="ally_hit" if j < ally_slots else "boar_hit" if target.id in ["juvenile","adult"] else "deer_hit"
			var wave:=key.trim_suffix("_splash").trim_prefix("han_")
			if i>=ally_slots or key=="attack" or not strike_cues.has([i,wave,sound]):
				story_contact_audio.emit(sound,1)
				if i<ally_slots and key!="attack":strike_cues[[i,wave,sound]]=true
	if i == 0 and key == "chain" and not res070_hit:
		if han_cinema_active():
			han_cinema.hit(target.feet)
			impact_point = _deer_tip(target)
		var factor := han_cinema.size_factor if han_cinema_active() else 1.0
		han_ground_events.append({"at":elapsed,"floor":target.feet,"scale":factor})
	# Other campaign basics keep their original contact, sound and motion.
	var skip_saebom_flash := (campaign_saebom != null and (j == 2 or i == 2)) or (not story_encounter.is_empty() and key=="attack")
	if res070_hit:
		pass
	elif i == 0 and j >= ally_slots and key == "attack" and story_han_view != null and story_han_basic_v6==null and authored_draw.is_valid():
		authored_events.append({"tag":"han_basic","at":elapsed,"point":_deer_tip(target),"forward":Vector2.ZERO})
	elif skip_saebom_flash:
		pass
	elif bom_hit_draw.is_valid() and i==2 and key=="skill":
		var feet:Vector2=target.feet
		var from:Vector2=units[i].feet
		group_bom_hits.append({"at":elapsed,"point":impact_point if not story_encounter.is_empty() else (feet-Vector2(0,25) if stone_impact==Vector2.INF else stone_impact),"forward":from.direction_to(feet)})
	elif silver_impact.is_valid() and i >= ally_slots and key=="skill":
		var ground:Vector2=target.feet
		silver_hits.append({"at":elapsed,"center":impact_point,"floor_point":ground,"unit":i})
	elif authored_draw.is_valid() and ((i==0 and key in ["skill","chain"]) or (i==2 and key=="skill")):
		var base:Vector2=units[i].feet
		var ground:Vector2=target.feet
		var tag:="saebom_hit" if i==2 else "han_skill" if key=="skill" else "han_chain"
		authored_events.append({"tag":tag,"at":elapsed,"point":impact_point,"forward":base.direction_to(ground)})
	elif uram_ground_draw.is_valid() and i==1 and key=="skill":pass
	elif heavy_draw.is_valid() and i==1 and key=="skill":
		var from:Vector2=units[i].feet
		var ground:Vector2=target.feet
		heavy_events.append({"at":elapsed,"point":impact_point,"ground":ground,"forward":from.direction_to(ground)})
	elif key!="han_chain_splash" and not (i==2 and (key=="saebom_melee_2sp_4" or (key=="attack" and _uses_close_basic_pose(units[i],j)))):
		glints.append({"at":elapsed,"point":impact_point,"tint":Color("ffc971") if i < ally_slots else Color("f0ffe8"),"saebom_projectile":i==2 and key=="attack" and stone_impact.is_finite()})
	if target.hp<=0:
		target.erase("han_boss_knockdown")
		_play(target,"death")
	elif j == 0 and i >= ally_slots and story_han_view != null and key == "skill" and units[i].id == "adult" and story_encounter.get("rank") == "finalboss" and int(target.hp) < hp_before and target.move in ["idle", "walk", "run", "hit"]:
		if not target.has("han_boss_knockdown"):
			var attacker: Vector2 = units[i].feet
			var anchor: Vector2 = target.feet
			var away := attacker.direction_to(anchor)
			target.han_boss_knockdown = HanBossKnockdown.new(story_han_view)
			target.han_knockdown_start = anchor
			target.han_knockdown_end = anchor + away * HanBossKnockdown.SLIDE_DISTANCE
			_play(target, "hit")
	elif key != "attack" or story_encounter.is_empty():
		var resting:bool=target.move in ["idle","run","walk"]
		target.ordinary_resting_hit=resting and (key=="attack" or saebom_switch_hit)
		if key=="attack" or saebom_switch_hit:OrdinaryHitAccent.on_hit(target.actor.preview.skeleton,elapsed,resting)
		else:OrdinaryHitAccent.clear(target.actor.preview.skeleton)
		var charge_reaction:bool=j==2 and campaign_saebom!=null and i >= ally_slots and units[i].id in ["juvenile","adult"] and key=="skill" and target.hp<hp_before
		if charge_reaction and not resting and target.move!="hit":
			# A surviving cast keeps its paid skill, projectile and recovery clock.
			target.charge_recoil_at=elapsed
		if resting or (charge_reaction and target.move=="hit"):
			_play(target,"hit")
			if target.id in ["gahui","bau"] and key in ["skill","chain"]:
				target.actor.motion = "heavy"
				if target.id == "gahui":target.actor.duration = target.actor.span("heavy")
			if j==2 and campaign_saebom!=null:
				target.approved_heavy=charge_reaction
				target.actor.duration=campaign_saebom.span("heavy" if charge_reaction else "hit")
			if j >= ally_slots and ApprovedDeerPose.supports(target.id):
				target.deer_large_hit_pose=key in ["skill","chain","han_chain_splash","counter"]
			if j==0 and i >= ally_slots and target.hp<hp_before and key in ["skill","chain"] and not story_encounter.is_empty() and story_deer_shove_clock<0.0:
				target[HanStrongHitVisual.START]=elapsed

func _update_projectiles(dt:float)->void:
	while not warp_departures.is_empty() and elapsed-float(warp_departures[0].at)>=.5:warp_departures.pop_front()
	for index in range(missiles.size()-1,-1,-1):
		var m:=missiles[index]
		if m.get("campaign_throw",false):
			var frames := SaebomRes073.GROUND_FRAME - SaebomRes073.RELEASE_FRAME if m.has("spirit_palm") else 3
			m.point=(m.origin as Vector2).lerp(m.destination,clampf((elapsed-float(m.launched_at))*float(m.get("tempo",1.0))*30./frames,0.,1.))
		else:m.point=m.point.move_toward(m.destination,340.0*dt*float(m.get("tempo",1.0)))
		var paired:bool=m.paired_presentation
		var render_projected: bool = paired or (not story_encounter.is_empty() and bom_trail_draw.is_valid() and m.kind == "skill")
		if render_projected:
			var destination:Vector2=m.destination
			var origin:Vector2=m.origin
			var now:Vector2=m.point
			var ratio:=1.-now.distance_to(destination)/maxf(.001,origin.distance_to(destination))
			var target_now:Dictionary=units[m.target]
			var visible_aim := destination
			if target_now.hp > 0 and destination.distance_to(target_now.feet - Vector2(0, 25)) <= 19.0:
				visible_aim = aim.bone_point(target_now.actor, "head") if m.get("campaign_throw", false) else _ranged_impact_anchor(target_now,destination)
			m.visual_end = visible_aim
			m.visual_progress = clampf(ratio, 0.0, 1.0)
			var progress: float = m.visual_progress
			m.rendered=Vector2(m.release).lerp(visible_aim,progress)
		var drawn:Vector2=m.rendered if render_projected else m.point
		if bom_trail_draw.is_valid() and m.kind=="skill":
			var trace:PackedVector2Array=m.trace
			if trace[-1].distance_squared_to(drawn)>.28:trace.append(drawn)
			while trace.size()>16:trace.remove_at(0)
			m.trace=trace
		if m.point.distance_squared_to(m.destination)>.01:continue
		var u:=units[m.target]
		var landed:bool=u.hp>0 and m.destination.distance_to(u.feet-Vector2(0,25))<=19.0
		if landed:
			_damage(m.from,m.target,m.damage,m.kind,drawn if render_projected else Vector2.INF)
			if m.has("tone"):story_contact_audio.emit("campaign_bom_touch"+str(m.tone),2)
			if paired and ranged_alignment_contact.is_valid():ranged_alignment_contact.call(String(u.id))
		else:_miss(m.from,m.target,m.kind)
		if m.get("campaign_throw", false):
			campaign_echoes.append({"at": elapsed, "from": m.release, "to": drawn, "strong": m.kind == "skill",
				"landed": landed, "floor": u.feet if landed else drawn})
		missiles.remove_at(index)

func _ground_heading(cam:Camera3D,d:Vector2)->float:
	var p:=cam.unproject_position(Vector3.ZERO)
	var x:=cam.unproject_position(Vector3.RIGHT)-p
	var z:=cam.unproject_position(Vector3.BACK)-p
	var det:=x.cross(z)
	if absf(det)<.0001:return atan2(d.x,d.y)
	var world:=Vector2(d.cross(z),x.cross(d))/det
	return atan2(world.x,world.y)

const ApprovedDeerPose := preload("res://scripts/hunt_deer_approved_pose.gd")

func setup_chapter_charge_fx(ring: Texture2D) -> void:
	for u in units:
		if u.id not in ["juvenile", "adult"]: continue
		var ground := Node2D.new()
		ground.name = "BoarChargeGround"
		add_child(ground)
		move_child(ground, 0)
		var charge := BoarChargeView.new()
		add_child(charge)
		charge.setup(paint, ground, paint, u.id == "adult", ring)
		u.charge_fx = charge

func _pose_chapter_charge(u: Dictionary, view: HybridCharacter) -> void:
	# The founder casts from a planted stance. No animal windup, tusks or leap.
	if u.has("animal_view") and u.animal_view.king183:return
	if u.move != "skill" or int(u.victim) < 0: return
	var target: Vector2 = units[int(u.victim)].feet
	var toward := target - (u.feet as Vector2)
	var windup: float = float(u.contact) - .14
	var hold := .60 if u.id == "adult" else .30
	var age: float = u.age
	var steps := 4.0 * clampf(age / maxf(.01, windup - hold), 0.0, 1.0)
	var retreat := (floorf(steps) + smoothstep(0.0, 1.0, fposmod(steps, 1.0))) / 4.0
	retreat *= 1.0 - smoothstep(windup, windup + .14, age)
	# Only the authored boar impact advances the visible floor anchor. The
	# resolver retains the baseline position through the charge and recovery.
	var contact := windup + .14
	if u.victim==1 and u.contact>age and _pending_uram_skill()==int(u.slot):
		var boss_fx=preload("res://scripts/wildlife/boss_parry.gd")
		var grade:int=boss_fx.tier(self,u)
		if grade>0:boss_fx.pose(view,contact-age,grade)
	var lunge := smoothstep(contact - .09, contact, age) * (1.0 - smoothstep(contact, contact + .16, age))
	var reach := maxf(0.0, toward.length() - _campaign_standoff() * (85.0 / 160.0))
	if u.has("animal_view") and u.animal_view.BEATS.has(u.animal_view.d.id):
		view.position+=u.animal_view.charge_path(self,view,toward,age,contact,reach)
		return
	view.position += toward.normalized() * (reach * lunge - minf(72.0, toward.length()) * retreat)

func _sample_retouch_deer(u: Dictionary, view: HybridCharacter) -> void:
	var move: String = u.move
	var age: float = u.age
	if move in ["walk", "run"]:
		DeerMotionRetouch.gait(view.skeleton, u.id, move, age)
	elif move == "idle":
		ApprovedDeerPose.apply(view.skeleton, "hunt_idle", age)
	elif move == "hit" and squad_stuns.get(int(u.slot), INF) == story_uram_opening_hit_at:
		view.skeleton.reset_bone_poses()
		ApprovedDeerPose.apply(view.skeleton, "heavy_hit", .74 * age / maxf(.01, u.actor.duration))


func _sample_chapter_charge(u: Dictionary, view: HybridCharacter) -> void:
	# The founder casts from a planted stance. No animal windup, tusks or leap.
	if u.has("animal_view") and u.animal_view.king183:return
	var charge: BoarChargeView = u.charge_fx
	if ended or u.move != "skill" or int(u.victim) < 0:
		charge.advance_tail(elapsed)
		return
	var target: Vector2 = units[int(u.victim)].feet
	var forward := (u.feet as Vector2).direction_to(target)
	var heading := _ground_heading(view.camera, forward)
	var world_forward := Vector3(sin(heading), 0.0, cos(heading))
	var boss: bool = u.id == "adult"
	var eye := _project_actor_point(view, BoarChargeView.head_anchor(view.skeleton, view.camera, boss, true))
	var tusk := _project_actor_point(view, BoarChargeView.head_anchor(view.skeleton, view.camera, boss, false))
	var since_hit := elapsed - float(u.charge_hit_at) if u.has("charge_hit_at") else -1.0
	charge.sample_pose(elapsed, u.age, u.ring.position, eye, tusk, forward, BoarChargeView.camera_heading(view.camera, world_forward), since_hit)

func _clear_han_dash_echo() -> void:
	if story_han_echo != null and story_han_echo.t >= 0.0:
		story_han_echo.t = -1.0
		story_han_echo.queue_redraw()


func _sample_story_han(u: Dictionary) -> void:
	if story_han_view == null:
		HanStrongHitVisual.display(u, elapsed, not story_encounter.is_empty() and not input_paused and not ended)
		return
	var view: HybridCharacter = u.actor.preview
	if int(u.hp) <= 0:
		_sample_story_han_res070(u, false)
		story_han_blade.clear_history()
		story_han_crescents.finish_pose()
		return
	var move: String = u.move
	var age: float = u.age
	var hit_age := elapsed - float(u.get(HanStrongHitVisual.START, -INF))
	var heavy_duration: float = StoryHan.APPROVED_HEAVY_RECOIL.length
	var casting := _sample_story_han_res070(u, false)
	if not casting or move != "skill" or age > HanCastMotion.DASH_END:
		_clear_han_dash_echo()
	if u.has("han_boss_knockdown"):
		u.han_boss_knockdown.sample(age)
	elif casting and move == "skill" and age <= HanCastMotion.DASH_END:
		var dash_age := age - HanCastMotion.DASH_START
		var target: Vector2 = story_han_res070.target
		story_han_grip.sample_dash_return(dash_age, elapsed)
		view.position = HanCastMotion.dash_position(u.feet, target, dash_age)
		view.modulate.a = HanCastMotion.dash_alpha(dash_age)
		story_han_echo.home = u.feet
		story_han_echo.prey = target
		story_han_echo.runner = view.position
		story_han_echo.t = dash_age
		story_han_echo.queue_redraw()
		if dash_age >= HanBasicTrail.TRACE_BEGIN and not story_han_swish_played:
			story_han_swish_played = true
			story_contact_audio.emit(HanRes070.BASIC_SOUND, 3)
	elif move == "chain" and is_instance_valid(han_finish):
		pass
	else:
		story_han_blade.clear_history()
		story_han_crescents.finish_pose()
		if move == "attack":
			var phase := HanBasicTrail.phase(age, float(u.actor.duration))
			story_han_grip.show_single_cut(phase, elapsed)
			# v6 owns the two visual sweeps and second-contact cue; the existing
			# single HP event/contact clock remains unchanged.
			story_han_trail.hide()
		elif move in ["hit", "idle"] and hit_age < heavy_duration:
			story_han_view.show_duel_motion("heavy_hit", hit_age, heavy_duration, true)
		elif move in ["walk", "run"]:
			var target := _target(0)
			var remaining := 0.0 if target < 0 else (u.feet as Vector2).distance_to(units[target].feet) - _gap(0)
			han_approach.sample(story_han_view, u.feet, remaining, campaign_walk_speed, story_han_blade.projection)
			story_han_grip.walk_pose(han_approach.phase, elapsed)
		elif move == "idle" and (story_han_view.hunt137 or not is_finite(han_entry_draw_at)) and story_join_slot != 1:
			HanHuntGrip.ordinary_idle(story_han_view, elapsed)
		else:
			var entry_age := elapsed - han_entry_draw_at if move == "idle" and is_finite(han_entry_draw_at) else 2.0
			story_han_grip.sample(entry_age, elapsed)
	BattleToon.apply(view.camera, 1.15 if casting else .62)
	view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


# Uram's 09_Ready is a held frame. Only reuse the 3D texture, never the
# world position, targeting, overlay, or parry timing.
var _uram_ready_cached := false
var _uram_ready_pivot: Transform3D
var _uram_ready_camera: Transform3D

func _sample_approved_uram(u: Dictionary) -> void:
	var view: HybridCharacter = u.actor.preview
	var age: float = u.age
	var held:bool = uram_res072 != null and u.move == "idle" and u.hp > 0 and not u.has("uram_parry_ready_at") and not input_paused and not ended
	if held and _uram_ready_cached and view.viewport.render_target_update_mode == SubViewport.UPDATE_ONCE \
			and _uram_ready_pivot == view.pivot.transform and _uram_ready_camera == view.camera.transform:
		return
	_uram_ready_cached = held
	if held:
		_uram_ready_pivot = view.pivot.transform
		_uram_ready_camera = view.camera.transform
	if uram_res072 != null and _sample_uram_spirit(u, view, age):
		view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	var bash_age := -INF
	var muzzle := Vector2.INF
	match u.move:
		"attack":
			view.combat_art.sample_authored("10_SingleBash", age)
			bash_age = age - UramArt.BASH_IMPACT
			if int(u.victim) >= ally_slots:
				muzzle = _deer_tip(units[int(u.victim)])
		"skill":
			view.combat_art.sample_authored("11_GroundPress", age)
		"chain", "counter":
			var mark := UramArt.PARRY_IMPACT
			var impact_age := elapsed - float(approved_parry_event.get("at", -INF))
			var time := mark + impact_age if impact_age < 1.6 and bool(u.get("guarded", false)) else age
			var attacker := int(u.get("guard_source", -1))
			if impact_age >= 1.6 and attacker >= ally_slots:
				var enemy: Dictionary = units[attacker]
				if float(enemy.contact) >= 0.0:
					time = clampf(mark - (float(enemy.contact) - float(enemy.age)), 0.0, mark)
			view.combat_art.sample_authored("12_Intercept", time)
		"walk", "run":
			view.combat_art.sample(String(u.move), age)
		_:
			var impact_age := elapsed - float(approved_parry_event.get("at", -INF))
			if u.move == "idle" and impact_age < 1.40 and bool(u.get("guarded", false)):
					view.combat_art.sample_authored("12_Intercept", UramArt.PARRY_IMPACT + impact_age)
			else:
				u.actor.sample(age, false)
	var taunt_cast := float(approved_taunt_event.get("at", -INF))
	var taunt_target: Vector2 = approved_taunt_event.get("target", Vector2.INF)
	approved_shield_mesh.present(view, view.combat_art.shield, bash_age, muzzle, elapsed - taunt_cast, taunt_target, taunt_cast)
	view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _sample_uram_spirit(unit: Dictionary, view: HybridCharacter, age: float) -> bool:
	var art=view.combat_art
	match String(unit.move):
		"attack":art.sample_spirit_bash(age,UramCombo.CLIPS[unit.get("uram_pattern",0)])
		"skill":art.sample_spirit_taunt(age)
		"chain":
			if bool(unit.get("uram_ultimate_active",false)):
				art.sample_review_slam(age)
			else:
				var cast:=uram_res072.parry
				if cast.is_empty():return false
				var ready_age:=elapsed-float(unit.get("uram_parry_ready_at",elapsed-age))
				art.sample_review_parry(ready_age,elapsed-float(cast.get("hit_at",INF)),cast.has("hit_at"),unit.has("uram_parry_ready_at"))
		"idle":
			if unit.has("uram_parry_ready_at") and not bool(unit.get("uram_parry_attempted",false)) and not uram_res072.parry_hint.is_empty():
				art.sample_review_parry(elapsed-float(unit.uram_parry_ready_at),-INF,false,true)
			elif elapsed-float(unit.get("uram_ready_at",-INF))<.44:art.sample_review_ready(elapsed-float(unit.uram_ready_at))
			else:art.sample_review_idle(age)
		"walk","run":art.sample_review_walk(age,unit.move=="run")
		_:return false
	return true


func _uram_spirit_shield() -> Vector2:
	var view: HybridCharacter = units[1].actor.preview
	if view.combat_art == null:
		return units[1].feet - Vector2(0, 35)
	return _project_actor_point(view, view.combat_art.shield.global_position)


func _uram_spirit_scale() -> float:
	var view: HybridCharacter = units[1].actor.preview
	if view.combat_art == null:
		return neutral_actor_frame / 120.0
	return view.combat_art.projected_shield_height(view.camera) * view.display.scale.y * view.scale.y * Hunt.ally_display_correction(view.display) / 65.0


func _draw_uram_spirit() -> void:
	var unit := units[1]
	var view: HybridCharacter = unit.actor.preview
	var visual_scale := _uram_spirit_scale()
	var belt: Vector2 = unit.feet - Vector2(0, 41) * visual_scale
	if view.combat_art != null:
		var sk: Skeleton3D = view.combat_art.skeleton
		var joint := sk.find_bone("Hips")
		if joint >= 0:
			belt = _project_actor_point(view, sk.to_global(sk.get_bone_global_pose(joint).origin))
	if effect_level == 0:
		var hit_at:float=uram_res072.slam.get("hit_at",-INF)
		for index in squad_stuns:
			var applied:float=squad_stuns[index]
			var age:=elapsed-applied
			if index<ally_slots or units[index].hp<=0 or absf(applied-hit_at)>.06 or age<0 or age>=.42:continue
			var fade:=1.-smoothstep(.11,.42,age)
			paint.draw_set_transform(units[index].feet,0.,Vector2(1.,.43))
			var radius:=22.+12.*smoothstep(.0,.19,age)
			for width in [14.,7.,3.]:
				paint.draw_arc(Vector2.ZERO,radius,0.,TAU,48,Color(1.,.44,.04,fade*3./width),width,true)
			paint.draw_arc(Vector2.ZERO,radius,0.,TAU,48,Color(1.,.96,.75,fade),2.,true)
			paint.draw_set_transform(Vector2.ZERO)
		uram_res072.draw(paint, elapsed, _uram_spirit_shield(), belt, unit.feet)
	for i in range(ally_slots, units.size()):
		var enemy := units[i]
		if enemy.hp <= 0 or unit.hp <= 0 or not enemy.has("uram_spirit_taunt_hit") or elapsed >= float(enemy.uram_taunted_until):
			continue
		var pose:=status_pose(enemy,'taunt',elapsed-float(enemy.uram_spirit_taunt_hit))
		uram_res072.draw_taunt_mark(paint,elapsed,float(enemy.uram_spirit_taunt_hit),float(enemy.uram_spirit_taunt_start),float(enemy.uram_taunted_until),Vector2(pose.x,pose.y),pose.z)


func _track_uram_spirit_targets() -> void:
	for cast in [uram_res072.basic, uram_res072.taunt]:
		if not cast.is_empty() and not cast.has("hit_at") and int(cast.target) >= ally_slots:
			var enemy := units[int(cast.target)]
			if enemy.hp > 0 and not cast.has("range_px"):
				cast.point = _ranged_impact_anchor(enemy, enemy.feet - Vector2(0, 25))

func _campaign_cast_caster() -> Dictionary:
	if campaign_cast_slot < 0 or ended or not story_outcome.is_empty():
		return {}
	var caster := units[campaign_cast_slot]
	if caster.hp <= 0 or caster.get("story_dormant", false):
		return {}
	if caster.move != campaign_cast_move:
		return {}
	return caster


# One visual envelope per fight. Never reset at a change of caster.
var field_focus := 0.0
var field_casts := 0
var readout_slot := -1

func _cast_feedback(i:int,key:String,automatic:bool)->void:
	if not soft_field() or i>=huds.size():return
	field_casts+=1
	if automatic or effect_level>=2 or story_demo_active():return
	var cue=huds[i].chain_focus
	if key=="chain" and cue.visible and not cue.guarding and cue.link_step>0:return
	if readout_slot>=0 and readout_slot<huds.size():huds[readout_slot].chain_focus.clear_receipt()
	readout_slot=i
	var button:Button=huds[i].portrait_button if key=="chain" else huds[i].badge_button
	cue.receipt(str(units[i].id),key,button.get_rect(),input_seconds)



func soft_field() -> bool:
	return stone.is_empty() and _parry_feedback_enabled()

func field_depth() -> float:
	# Lower the ceiling progressively. Keep the manual guard and chain distinct.
	var boss:=boss_guard<1.
	var depth:=.33 if boss else .18
	if not soft_field():return depth
	var fatigue:=smoothstep(2.,7.,float(field_casts))
	var floor_factor:=.80 if boss else .69
	return depth*lerpf(1.,floor_factor,fatigue)*(.58 if auto_skills else 1.)

func advance_field_light(seconds: float) -> void:
	if not soft_field():return
	var dt := maxf(0.,seconds)
	if prepared_special != null:prepared_special.settle(dt*(maxf(1.,hud_charge_rate) if story_outcome=="win" else 1.))
	if effect_level == 2 or han_cinema_active():
		field_focus = 0.
		return
	var goal := 0.
	if chain_window.active() and chain_window.guard_confirmed and not ended and story_outcome.is_empty():
		# The middle member can use a support skill. Carry the same contrast through it.
		goal = 1.
	elif not _campaign_cast_caster().is_empty():
		goal = .43 if campaign_cast_move=="skill" else 1.
		# An assisted 2SP cast is a normal beat. No fullscreen exposure change.
		if auto_skills:goal=minf(goal,.25)
		elif boss_guard>=1. and field_casts>1:goal*=.87
	# Leave a short bridge between consecutive casts. Death releases immediately.
	elif chain_window.active() and not ended and story_outcome.is_empty():
		goal = field_focus
	field_focus = move_toward(field_focus,goal,dt/(.34 if goal>field_focus else .32))

func campaign_cast_dim() -> float:
	if effect_level == 2:
		return 0.0
	if soft_field():
		return field_depth()*smoothstep(0.,1.,field_focus)
	var caster := _campaign_cast_caster()
	if caster.is_empty(): return 0.0
	var age := float(caster.age)
	var duration := float(caster.actor.duration)
	return (.15 if campaign_cast_move == "skill" else .60) * smoothstep(0.0, .30, age) * (1.0 - smoothstep(maxf(.30, duration - .45), maxf(.31, duration), age))


func _campaign_cast_lights(index: int, caster: Dictionary) -> bool:
	if caster.is_empty(): return false
	if index == campaign_cast_slot: return true
	if campaign_cast_move == "chain":
		if campaign_cast_slot==1 and bool(units[1].get("uram_ultimate_active",false)):return index >= ally_slots and units[index].hp>0
		if campaign_cast_slot == 3 and ally_slots == 5: return index < ally_slots and units[index].hp > 0
		if campaign_cast_slot == 4 and ally_slots == 5: return index >= ally_slots and units[index].hp > 0
		if campaign_cast_slot == 2: return index < ally_slots and units[index].hp > 0
		if campaign_cast_slot == 0: return index >= ally_slots and units[index].hp > 0
		if uram_res072 != null and uram_res072.parry.has("hit_at"):
			return index >= ally_slots and units[index].hp > 0
	return index == int(caster.victim) and units[index].hp > 0


const WildlifeView = preload("res://scripts/wildlife164/presentation.gd")

# Forest encounters explicitly supply species in prey order. Combat roles stay in the encounter.
func _prepare_wildlife(i:int, u:Dictionary) -> void:
	if not u.has("animal_view"):
		var species:String = u.id
		var forest:Array = story_encounter.get("forest_species",[])
		if i-ally_slots < forest.size() and WildlifeView.FOREST.has(forest[i-ally_slots]):
			species = forest[i-ally_slots]
		if story_encounter.number==15 and species=="adult":species="Boar"
		var grade := 0 if Stone.modern(stone) and i>ally_slots else 2 if story_encounter.number%10==0 else (1 if story_encounter.number%10==5 else 0)
		var view := WildlifeView.new()
		add_child(view)
		view.configure_story(int(story_encounter.get("number",0)) if stone.is_empty() else 0,species)
		view.setup(u.actor.preview,u.actor.preview,species,grade)
		u.animal_view=view
	u.animal_view.restore()

func _sound_role183(i:int)->String:
	if _asadal() and i>=ally_slots:
		if story_encounter.number==60:return "Trial183"
		if line21.is_bow(i):return "Bow183"
		if story_encounter.number in [57,58,59]:return "Spear183"
	return units[i].id

func _emit_pose_audio() -> void:
	for index in mini(ally_slots,units.size()):
		var voice_unit:Dictionary=units[index]
		story_audio_clock.emit(str(voice_unit.id),str(voice_unit.move),float(voice_unit.age))

# Check the finished camera and pose, including pans while paused. Only
# defer one-shot texture updates. Simulation and all world effects still run.
var _deferred_views:Dictionary={}

func _enter_tree()->void:
	RenderingServer.frame_pre_draw.connect(_cull_actor_textures)

func _exit_tree()->void:
	RenderingServer.frame_pre_draw.disconnect(_cull_actor_textures)
	_resume_deferred_views()

func _resume_deferred_views()->void:
	for target in _deferred_views:
		if is_instance_valid(target) and target.render_target_update_mode==SubViewport.UPDATE_DISABLED:
			target.render_target_update_mode=SubViewport.UPDATE_ONCE
	_deferred_views.clear()

func _cull_actor_textures()->void:
	if prepared_special != null and special_view == null and not ended:
		prepared_special.prime_next()
	if ended or units.is_empty() or story_encounter.is_empty():
		if not _deferred_views.is_empty():_resume_deferred_views()
		return
	var screen:=get_viewport_rect().grow(2.)
	for u in units:
		if u.get("hp",0)<=0 or u.get("story_dormant",false) or not is_instance_valid(u.get("actor")):continue
		var view:HybridCharacter=u.actor.preview
		if not is_instance_valid(view) or not view.viewport or not view.display:continue
		var target:=view.viewport
		var pending:=_deferred_views.has(target)
		if target.render_target_update_mode!=SubViewport.UPDATE_ONCE:
			if not pending:continue
			if target.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
				_deferred_views.erase(target)
				continue
		var sprite:=view.display
		var visible_now:=sprite.is_visible_in_tree() and view.modulate.a>0. and sprite.self_modulate.a>0. and screen.intersects(sprite.get_global_transform_with_canvas()*sprite.get_rect())
		if visible_now:
			if pending:
				_deferred_views.erase(target)
				target.render_target_update_mode=SubViewport.UPDATE_ONCE
		else:
			target.render_target_update_mode=SubViewport.UPDATE_DISABLED
			_deferred_views[target]=true

const LinkBook = preload("res://scripts/yeol203/link_book.gd")
const SamhonView = preload("res://scripts/yeol203/union.gd")
var prepared_special:SamhonView
var special_view:SamhonView
var special_choice:Dictionary = {}
const Blessing = preload("res://scripts/yeol203/blessing.gd")
var manual_generation := -1
var defer_finisher_audio := false

func prepare_special() -> void:
	if special_choice.is_empty() or prepared_special != null or DisplayServer.get_name()=="headless":
		return
	var view := SamhonView.new()
	if not view.bind(self,special_choice,-1):
		view.free()
		return
	prepared_special = view
	add_child(view)
	view.prepare(true)

func _begin_special(caster:Dictionary)->bool:
	var view := prepared_special
	var locked:int = caster.get("single_lock",-1)
	if view == null:
		view = SamhonView.new()
		if not view.bind(self,special_choice,locked) or not view.active():
			view.free()
			return false
		add_child(view)
		view.prepare(effect_level==0 and DisplayServer.get_name()!="headless")
		prepared_special = view
	else:
		view.target = locked
		if not view.active():return false
	special_view = view
	view.launch()
	return true

func _draw_pose(dt:float)->void:
	team_focus.refresh(self)
	if special_view != null: special_view.restore()
	if ally_slots>4 and units.size()>4 and units[4].get("actor")!=null and is_instance_valid(units[4].actor.preview) and units[4].actor.preview.dust!=null:
		units[4].actor.preview.dust.reset()
	if approved_saebom!=null:approved_saebom.restore()
	_emit_pose_audio()
	if han_cinema_active():
		han_cinema.show_effects = effect_level < 2
		han_cinema.clear_offset()
	var hide_effects := effect_level == 2
	for effect in [story_han_blade, story_han_crescents, story_han_trail, story_han_contact, story_han_echo,
			story_uram_dust_layer, launch_dust_layer, uram_ground_layer, parry_ground, parry_front]:
		if is_instance_valid(effect):
			effect.modulate.a = 0.0 if hide_effects else 1.0
	if is_instance_valid(story_han_res070):
		story_han_res070.effect_level = effect_level
	if is_instance_valid(story_han_crescents):
		for spirit in story_han_crescents.basic.get_children():
			spirit.visible = effect_level == 0
	if story_han_crescents != null: story_han_crescents.advance(_effect_clock())
	_update_saebom_range()
	var active_caster := _campaign_cast_caster()
	var dim := spotlight_dim() if story_encounter.is_empty() else campaign_cast_dim()
	var ambient := Color.WHITE.lerp(Color.BLACK, dim)
	for i in units.size():
		var u:=units[i];var actor=u.actor
		if bool(u.get("story_dormant", false)):
			u.ring.hide()
			actor.preview.hide()
			continue
		# The corpse has finished dissolving. Only the independent loot sprite
		# still animates. Do not submit the hidden skeleton or reset its material.
		if i >= ally_slots and u.hp <= 0 and u.has("animal_view") and u.animal_view.gone and not actor.preview.visible:
			actor.preview.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_present_story_prey_death(u)
			continue
		var isolated := spotlight_attacker == i or spotlight_defender == i or _campaign_cast_lights(i, active_caster)
		var tint:=Color.WHITE if isolated else ambient
		actor.preview.modulate=tint
		u.ring.modulate=tint
		if i == 1 and approved_shield_mesh != null:
			approved_shield_mesh.modulate = tint
		if i>=ally_slots and not story_encounter.is_empty():_prepare_wildlife(i,u)
		actor.preview.position=u.feet
		if i < ally_slots and u.id in ["gahui","bau"]:
			actor.preview.effect_delta = dt
			if u.id == "gahui":
				actor.preview.source.rig.combat = true
			var guest_target: int = int(u.victim) if int(u.victim) >= ally_slots else _target(i)
			actor.preview.target = units[guest_target].feet if guest_target >= ally_slots else Vector2.INF
			actor.preview.allies.clear()
			for peer in ally_slots:
				if units[peer].hp > 0: actor.preview.allies.append(units[peer].feet)
		if i==2:actor.preview.display.visible=u.move!="skill" or ArcReview.present(float(u.age)*ArcReview.ACTION_FPS)
		if i==2:actor.preview.display.self_modulate=Color(1.,1.,1.,1.-ArcReview.avatar_alpha(float(u.age)*ArcReview.ACTION_FPS) if u.move=="skill" and (campaign_saebom==null or not campaign_saebom.uses_v3()) else 1.)
		if i==2 and u.move=="skill" and int(u.victim) >= ally_slots:
			var frame:=float(u.age)*ArcReview.ACTION_FPS
			actor.preview.position=ArcReview.path(frame,u.feet,units[int(u.victim)].feet)
		var silhouette := float(Hunt.ActorSize.SQUAD_PREY_IDLE.get(u.id, 0.0))
		if u.id=='adult' and story_encounter.get('number',0)==10:silhouette=2.086/1.1
		if u.id == "bau" and i < ally_slots: silhouette = actor.preview.silhouette
		if not u.has("animal_view") or not u.animal_view.gone:
			Hunt.ActorSize.apply(actor.preview, u.id, neutral_actor_frame, silhouette)
		actor.preview.z_index=int(actor.preview.position.y)
		u.ring.position=u.feet;u.ring.visible=u.hp>0
		if ring_project.is_valid() and u.ring is Line2D and u.hp>0 and i!=1:
			u.ring.position=Vector2.ZERO
			u.ring.points=ring_project.call(actor.preview,u.feet)
		if u.move!="death":
			var j:int=u.victim if u.move in ["skill","chain","attack","counter"] else _target(i)
			var taunt_start := float(u.get("uram_spirit_taunt_start", -INF))
			if i >= ally_slots and taunt_start > elapsed and units[1].hp > 0:
				var direction: Vector2 = units[1].feet - u.feet
				var turn := smoothstep(taunt_start - .20, taunt_start, elapsed)
				actor.preview.pivot.rotation.y = lerp_angle(float(u.uram_spirit_turn_from), _ground_heading(actor.preview.camera, direction), turn)
			elif j>=0:
				var d:Vector2=units[j].feet-u.feet
				var heading:=_ground_heading(actor.preview.camera,d)
				var facing:=heading
				if i >= ally_slots and story_join_slot == 1:
					actor.preview.pivot.rotation.y = facing if j == 0 else rotate_toward(actor.preview.pivot.rotation.y, facing, TAU * maxf(0.,dt))
				elif i >= ally_slots and j == 1 and float(u.get("uram_taunted_until", 0.0)) > elapsed:
					actor.preview.pivot.rotation.y = rotate_toward(actor.preview.pivot.rotation.y, facing, TAU * maxf(0., dt))
				elif not story_encounter.is_empty() and u.move in ["idle","walk","run","attack","hit"]:
					# Keep team-forward while the target is already in front, and progressively aim outside the cone.
					var team_heading:=float(u.team_heading)
					var angle:=absf(angle_difference(team_heading,heading))
					var bias:=0.0
					var turn_weight:=smoothstep(deg_to_rad(37.),deg_to_rad(52.),angle)
					facing=lerp_angle(team_heading,heading,turn_weight)-bias
					actor.preview.pivot.rotation.y=rotate_toward(actor.preview.pivot.rotation.y,facing,TAU*maxf(0.,dt))
				else:
					actor.preview.pivot.rotation.y=facing
		if i==2 and u.move=="skill" and int(u.victim) >= ally_slots:
			actor.preview.pivot.rotation.y=_ground_heading(actor.preview.camera,ArcReview.direction(float(u.age)*ArcReview.ACTION_FPS,u.feet,units[int(u.victim)].feet))
		var show_basic:=i==2 and _uses_close_basic_pose(u,int(u.victim))
		if i < ally_slots and u.move == "death" and not story_encounter.is_empty():
			_present_story_ally_death(u)
			if i == 1 and approved_shield_mesh != null:
				approved_shield_mesh.clear()
		elif i==1 and approved_shield_mesh != null and _story_uram_tank():
			_sample_approved_uram(u)
		elif i==1 and _story_uram_tank() and u.move=="skill":
			actor.resident_sample("idle",.12)
			actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		elif not show_basic:actor.sample(_ranged_visible_age(u) if i==2 else float(u.age),false)
		if u.has("charge_fx"): _pose_chapter_charge(u, actor.preview)
		if u.has("tusk_fx"):
			u.tusk_fx.visible=not hide_effects and not ended
			if u.hp>0 and not ended and u.move=="attack" and u.victim>=0 and u.has("tusk_contact"):
				u.tusk_fx.sample_tusk(u,units[u.victim])
			elif u.tusk_fx.last!="":
				u.tusk_fx.reset()
		elif u.has("jade"):
			u.jade.visible=not hide_effects and not ended
			if u.hp>0 and not ended and u.move in ["skill","attack"] and u.victim>=0 and u.has("deer_contact"):
				u.jade.sample(u,units[u.victim])
			else:
				if u.jade.last!="":u.jade.reset()
				if u.hp>0:_sample_retouch_deer(u, actor.preview)
		if i==0 and u.move=="run" and not story_encounter.is_empty():
			var target:=_target(i)
			if target>=0:
				var distance:float=u.feet.distance_to(units[target].feet)-(_gap(i)+2.0)
				u.han_gait=actor.preview.present_han_approach_finish(1.0-clampf(distance/52.,0.,1.),maxf(0.,9.-distance)/98.)
		elif i==0:
			u.han_gait=u.move
		if i==2 and u.move=="run" and actor.preview.has_method("present_saebom_approach_finish"):
			var target:=_target(i)
			var remaining:=INF
			if target>=0:
				remaining=maxf(0.0,u.feet.distance_to(units[target].feet)-(_gap(i)+2.0))/98.0
			actor.preview.present_saebom_approach_finish(remaining<=.68,dt,remaining)
		if i >= ally_slots and u.hp <= 0 and not story_encounter.is_empty():_present_story_prey_death(u)
		if i >= ally_slots and u.move=="hit" and u.has("close_basic_impulse"):
			var away:Vector2=u.close_basic_impulse
			var ride:=smoothstep(0.,.07,u.age)*(1.0-smoothstep(.10,.39,u.age))
			actor.preview.position+=away*6.1*ride
			# During the brief separation the head stays in its pre-impact
			# alignment. Stock hit timing, reactions and damage do not change.
			var receiver:Skeleton3D=actor.preview.skeleton
			var keep:=1.-smoothstep(.085,.235,u.age)
			var neck:=receiver.find_bone("neck")
			var head:=receiver.find_bone("head")
			receiver.set_bone_pose_rotation(neck,receiver.get_bone_pose_rotation(neck).slerp(u.close_basic_neck_pose,keep))
			receiver.set_bone_pose_rotation(head,receiver.get_bone_pose_rotation(head).slerp(u.close_basic_head_pose,keep))
			receiver.force_update_all_bone_transforms()
		if i >= ally_slots and u.move!="hit":u.erase("close_basic_impulse")
		if i==1 and approved_shield_mesh == null and _story_uram_tank() and u.move in ["attack","skill"]:
			var tank_view:=actor.preview as HybridCharacter
			var phase:=clampf(float(u.age)/maxf(.001,float(actor.duration)),0.,1.)
			if u.move=="attack":tank_view.present_campaign_shield_bash(phase)
			else:tank_view.present_campaign_taunt_roar(float(u.age),float(actor.duration))
		elif i==1 and approved_shield_mesh == null and u.move=="skill" and uram_ground_draw.is_valid():_pose_uram_ground(u,actor)
		if i==1 and ring_project.is_valid() and u.ring is Line2D and u.hp>0:
			# Sample the visual boots after this frame's final stance/skill pose.
			var view:HybridCharacter=actor.preview
			var sk:Skeleton3D=view.skeleton
			var l:=sk.find_bone("foot.L")
			var r:=sk.find_bone("foot.R")
			var ground:=sk.to_global((sk.get_bone_global_pose(l).origin+sk.get_bone_global_pose(r).origin)*.5)
			ground.y=0.
			var canvas_center:=view.position+(view.display.position+view.camera.unproject_position(ground)*view.display.scale)*view.scale
			u.ring.position=Vector2.ZERO
			u.ring.points=ring_project.call(view,canvas_center)
		if i==2 and u.move=="skill" and float(u.get("bom_hop",0.))>0.:SaebomMelee.saebom_hop_pose(actor,float(u.age)/maxf(.01,float(actor.duration)),float(u.bom_hop)/24.)
		if i==2 and u.hp>0 and u.move=="skill" and bool(u.get("bom_near_skill",false)) and int(u.victim)>=0:
			Knife.sample_skill(u,units[int(u.victim)],float(u.age))
		elif i==2 and u.move=="attack" and bool(u.get("bom_shove",false)):
			if show_basic:
				var target:Dictionary=units[int(u.victim)]
				var p:=clampf(float(u.age)/maxf(.01,float(actor.duration)),0.,1.)
				if p<.43 or not is_finite((u.get("close_basic_edge",Vector2.INF) as Vector2).x):
					u.close_basic_edge=Knife.shoulder(target,u.feet)
				Knife.show_basic(u,target,p)
				actor.preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
			else:
				SaebomMelee.saebom_shove_pose(actor,float(u.age)/maxf(.01,float(actor.duration)))
				Knife.blade(actor.preview,Vector2.ZERO,0.,0.)
		if i==2 and not (u.move=="attack" and bool(u.get("bom_shove",false))) and not (u.move=="skill" and bool(u.get("bom_near_skill",false))):
			if u.hp>0 and bool(u.get("bom_close",false)) and u.move in ["idle","walk","run","hit"]:
				Knife.blade(actor.preview,Vector2.ZERO,0.,0.)
			elif actor.preview.has_meta("saebom_melee_blade"):actor.preview.remove_meta("saebom_melee_blade")
		if i==2 and campaign_saebom==null and bom_pose.is_valid():bom_pose.call(actor,float(u.age) if u.move=="chain" and u.hp>0 else -1.0)
		if i==0:aim.anchor_root(actor)
		if not story_encounter.is_empty() and u.hp>0:
			var view: HybridCharacter = actor.preview
			u.ring.position = view.position
			if i==2 and u.move=="skill":u.ring.visible=float(u.age)*ArcReview.ACTION_FPS<7. or float(u.age)*ArcReview.ACTION_FPS>=56.
		OrdinaryHitAccent.display(actor.preview.skeleton,elapsed,u.hp>0,bool(u.get("ordinary_resting_hit",false)) and u.move=="hit",elapsed-float(u.age))
		if i == 2 and campaign_saebom != null:
			_sync_campaign_saebom(u)
		if i == 0:
			if story_han_view!=null:story_han_view.v14_attacking=u.hp>0 and u.move in ["attack","skill","chain"]
			_sample_story_han(u)
			if han_cinema_active() and u.hp > 0 and u.move == "chain":
				var view: HybridCharacter = actor.preview
				var phase := float(u.age) / HanCinema.ATTACK_DURATION
				var travel := _campaign_standoff() * Hunt.FOREST_DUEL_CHAIN_ADVANCE * smoothstep(.29, .47, phase) * (1.0 - smoothstep(.625, .84, phase))
				view.position += han_cinema_forward * travel
				u.ring.position = view.position
				han_cinema.offset_body(view.display, self)
		if u.has("charge_fx"):
			_sample_chapter_charge(u, actor.preview)
			if u.id=="adult" and story_encounter.get("number",0)==10:
				var active:bool=u.move=="skill" and u.contact>0 and u.victim>=0
				u.ring.get_child(1).update_mark(u.age/u.contact if active else -1.,Vector2(units[u.victim].feet)-u.ring.position if active else Vector2.LEFT,elapsed)
			u.charge_fx.set_effect_level(effect_level)
		elif silver_draw.is_valid() and i >= ally_slots and not u.has("jade"):
			var wake:Array=deer_wakes[i-ally_slots]
			while not wake.is_empty() and elapsed-float(wake[0].at)>.53:wake.pop_front()
			if dt>0.0 and u.hp>0 and u.move=="skill" and float(u.age)>=float(actor.preview.length("req046_skill_anticipation")) and u.age<float(actor.preview.length("req046_skill_anticipation"))+.52:
				var tip:=_deer_tip(u)
				if wake.is_empty() or tip.distance_squared_to(wake[-1].tip)>2.0:
					wake.append({"at":elapsed,"foot":u.feet,"tip":tip})
				if wake.size()>20:wake.pop_front()
		if u.has("animal_view") and u.hp>0:u.animal_view.squad(self,u)
		if i>=ally_slots and u.hp>0 and u.has("tap_at"):_small_contact(u,actor.preview)
		actor.death_effect.modulate.a = 0.0 if hide_effects else 1.0

	if not story_encounter.is_empty() and units.size()>ally_slots and uram_res072!=null:
		if not parry_cue and _pending_uram_skill()>=ally_slots:
			parry_cue=preload("res://scripts/wildlife/parry.gd").new()
			add_child(parry_cue)
		if parry_cue:
			parry_cue.step(self)
	if story_han_basic_v6!=null:
		story_han_basic_v6.sample()
		_sample_approved_han(units[0],dt)
	if approved_saebom!=null:approved_saebom.sync()
	if ally_slots>4 and units.size()>4 and units[4].get("actor")!=null and is_instance_valid(units[4].actor.preview) and units[4].actor.preview.dust!=null and not ended:
		units[4].actor.preview.dust.tick()
	if special_view != null:
		var frame_time:float = units[special_view.slots[2]].age * special_choice.rate
		if frame_time >= special_view.end_frame or not special_view.active():
			special_view.stop(soft_field() and effect_level==0)
			special_view = null
		else:
			special_view.frame(frame_time)
	_sync_skill_huds(dt)
	_sync_rally_veil()
	var active:=0
	if not uram_ground_events.is_empty() or not uram_short_fans.is_empty():active|=DirtyLayer.URAM
	if not han_ground_events.is_empty():active|=DirtyLayer.HAN
	if not launch_dust_events.is_empty():active|=DirtyLayer.DUST
	if spotlight_clock>=0.:active|=DirtyLayer.PARRY|DirtyLayer.STARS
	if not squad_stuns.is_empty():active|=DirtyLayer.STARS
	if is_finite(rally_silver_cast_at) or approved_saebom==null:active|=DirtyLayer.WINGS
	var redraw:=active|previous_fx_layers
	previous_fx_layers=active
	if is_instance_valid(uram_ground_layer):
		uram_ground_layer.self_modulate=ambient
		if redraw & DirtyLayer.URAM:uram_ground_layer.queue_redraw()
	paint.self_modulate=ambient if story_encounter.is_empty() else Color.WHITE
	if uram_res072 != null:
		_track_uram_spirit_targets()
		uram_res072.sync_wave(elapsed)
		if uram_combat_effects!=null:uram_combat_effects.sync()
		if uram_basic_v6!=null:uram_basic_v6.sync()
		uram_res072.wave.visible = uram_res072.wave.visible and not hide_effects
	if redraw & DirtyLayer.HAN:han_ground_layer.queue_redraw()
	# Keep foreground wing feathers ahead of foes and behind HP/skill HUD.
	rally_silver_back.z_index=int(units[2].feet.y)-1 if story_encounter.is_empty() else 599
	if campaign_saebom != null:
		campaign_far_wing.z_index = campaign_saebom.view.z_index - 1
		if redraw & DirtyLayer.WINGS:campaign_far_wing.queue_redraw()

	if redraw & DirtyLayer.WINGS:rally_silver_back.queue_redraw()
	paint.queue_redraw()
	bars_paint.queue_redraw()
	if is_instance_valid(launch_dust_layer):
		launch_dust_layer.self_modulate=ambient
		if redraw & DirtyLayer.DUST:launch_dust_layer.queue_redraw()
	if is_instance_valid(parry_front):
		if redraw & DirtyLayer.PARRY:parry_ground.queue_redraw()
		if redraw & DirtyLayer.STARS:parry_front.queue_redraw()

func _sync_skill_huds(dt:float)->void:
	_guide_link()
	var focus := -1
	if not input_paused and not ended and not story_controls_locked() and not story_encounter.is_empty() and not chain_window.order.is_empty():
		if chain_window.active():
			if chain_window.guard_confirmed and _role_ready(chain_window.actionable()):
				focus=_role_index(chain_window.actionable())
		elif _pending_uram_skill()>=ally_slots and _squad_guard_candidate()==_pending_uram_skill():
			focus=_role_index(chain_window.order[0])
	for i in huds.size():
		var u:=units[i]
		huds[i].chain_border_speed=URAM_BORDER_RATE if i==1 and local_melee_polish and not input_paused and not ended and _squad_guard_candidate(URAM_BORDER_LEAD)>=0 else 1.0
		var skill_allowed:=story_encounter.is_empty() or story_allows(i,"skill")
		var demonstrated:bool=story_demo_active() and story_demo.is_ready_slot(i)
		var chain_allowed:=demonstrated if story_demo_active() else story_encounter.is_empty() or story_allows(i,"chain")
		huds[i].chain_allowed=chain_allowed
		# A temporarily locked button retains its charge and completed absorption animation.
		var can_input:=chain_allowed and (_free_to_cast(i) or demonstrated)
		if demonstrated and not story_demo.waiting_for_input():can_input=false
		if not demonstrated and chain_window.active() and chain_window.order.has(StringName(u.id)):
			can_input=can_input and i==focus
		var context:={"chain_focus":i==focus,"chain_remaining":chain_window.deadline-input_seconds if chain_window.active() else -1.0,"charge_rate":hud_charge_rate*hud_clock_scale,"paused":input_paused,"sound_enabled":hud_sound_enabled,
			"normal_unlocked":skill_allowed and not story_controls_locked(),
			"ultimate_unlocked":chain_allowed and (not story_controls_locked() or demonstrated),
			"incapacitated":u.has("han_boss_knockdown") or float(u.get("uram_splash_stun_until",0.))>elapsed,
			"ended":ended}
		if soft_field():
			var cue=huds[i].chain_focus
			cue.link_step=chain_window.phase+1 if i==focus and chain_window.guard_confirmed else 0
			cue.link_total=chain_window.order.size()
			cue.update_ack(input_seconds,ended or effect_level==2 or u.hp<=0 or input_paused)
			context["precision"]=true
			context["quiet_auto"]=auto_skills
		if _taunt_credit(i):context["guard_credit"]=true
		huds[i].sync(u.sp,u.hp,MAX_HP if story_encounter.is_empty() else u.max_hp,u.hp>0,_free_to_cast(i) and skill_allowed and not _reserve_practice_guard(i),dt,can_input,context)
		if not skill_allowed:huds[i].badge.hide()

func _draw_launch_dust()->void:
	for event in launch_dust_events:
		launch_dust_draw.call(event.origin,_effect_clock()-float(event.at),launch_dust_layer)

func _paint_protection_status()->void:
	if not story_outcome.is_empty(): return
	if followup != null: followup.draw_protection_icon(protection_layer)

func _squad_hp_anchor(u: Dictionary) -> Vector2:
	var height:=float({"adult":122.,"juvenile":97.,"forest":106.,"stag":122.,"uram":122.,"bau":122.}.get(u.id,111.))
	var x := 20.
	# Keep each solo boss plate and its status icons clear of the raised weapon.
	if u.slot==ally_slots and units.size()==ally_slots+1:
		match int(story_encounter.get("number",0)):
			40:
				height+=26.
				x-=54.
			55,60:
				return Vector2(minf(u.feet.x+177.,get_viewport_rect().size.x-73.),maxf(100.,u.feet.y-124.))
			45,50:
				height+=35.
				x-=38.
	elif u.slot>=ally_slots and story_encounter.get("number",0) in [45,50,55,60]:
		height+=35.
	var top := 50.
	var chapter_five := int(story_encounter.get("number",0)) >= 41
	if story_encounter.get("number",0) in range(11,41):
		if u.slot==1:
			x-=34.
			if units.size()>ally_slots+1:
				height-=25.
				x+=9.
		if u.has("wild_plate") and units.size()>ally_slots+1:
			match u.animal_view.d.id:
				"Marten","Weasel","ForestFox":
					height=68.
					x+=45.
				_:
					height=112. if u.animal_view.d.id=="BlackBear" else 99.
					x+=24.
	if u.slot >= ally_slots and chapter_five and units.size() > ally_slots+1:
		# Chapter 5 foot soldiers share wildlife slot IDs; use their actual stature.
		height = 122.
		top = 16.
		x += 8.
		for index in range(ally_slots,units.size()):
			var other: Dictionary = units[index]
			if other.hp<=0:continue
			var dy := float(u.feet.y-other.feet.y)
			if dy<=0. or dy>128.:continue
			var near := clampf(90.-float(u.feet.x-other.feet.x),0.,85.)
			x = maxf(x, 19.+near*(1.-smoothstep(100.,128.,dy)))
			top=maxf(top,maxf(16.,other.feet.y-127.)+24.)
	elif u.slot < ally_slots:
		x += 10.
		for index in ally_slots:
			var other: Dictionary = units[index]
			if index==u.slot or other.hp<=0:continue
			var dy := float(u.feet.y-other.feet.y)
			if dy<=0. or dy>=130.:continue
			var dx := float(u.feet.x-other.feet.x)
			x += clampf(80.-absf(dx),0.,54.)*clampf(dx/24.,-1.,1.)*smoothstep(22.,53.,dy)*(1.-smoothstep(85.,130.,dy))
	return Vector2(u.feet.x+x,maxf(top,u.feet.y-height-5.))+u.get("wild_plate",u.get("visual_offset",Vector2.ZERO))

func status_pose(u:Dictionary,kind:String,age:float)->Vector3:
	var names:Array=[]
	var slot:=int(u.slot)
	if slot>=ally_slots and float(u.get("uram_taunted_until",0.))>elapsed and units[1].hp>0:names.append("taunt")
	if slot==2 and float(u.get("protected_until",0.))>elapsed:names.append("protection")
	if squad_stuns.has(slot):names.append("stars")
	if parry_cue!=null and parry_cue.live and slot in [1,parry_cue.source]:names.append("warning")
	if not names.has(kind):names.append(kind)
	var anchor:=_squad_hp_anchor(u)
	var rise:=1.-pow(1.-clampf(age/.11,0.,1.),3.)
	var land:=smoothstep(.11,.36,age)
	var dest:=Vector2(-18.6+21.*names.find(kind),-13.)
	var pos:=anchor+Vector2(0.,-22.-10.*rise).lerp(dest,land)
	return Vector3(pos.x,pos.y,2.-land)

func _paint_bars()->void:
	damage_numbers.charge_rect=Rect2()
	for i in units.size():
		var u := units[i]
		if u.hp<=0:continue
		if i==2 and approved_saebom==null and (u.move=="skill" and not ArcReview.present(float(u.age)*ArcReview.ACTION_FPS)):continue
		var at:Vector2=u.feet-Vector2(9.6,81) if story_encounter.is_empty() else _squad_hp_anchor(u) - Vector2(27.6,0)
		RolePlate.paint(bars_paint,at+Vector2(0,5),u.role_plate)
		var back:=Rect2(at,Vector2(55.2,10))
		bars_paint.draw_rect(back,Color("211f23"))
		var allied: bool = (u.id != "forest") if story_encounter.is_empty() else i < ally_slots
		var color := Color("68c8ff") if allied else Color("ff8176")
		bars_paint.draw_rect(Rect2(at+Vector2.ONE,Vector2(53.2*float(u.hp)/float(u.get("max_hp", MAX_HP)),8)),color)

		if allied and float(u.get("basic_until",0.))>elapsed and effect_level!=2:
			var center:=at+Vector2(48,-12)
			var fraction:=clampf((float(u.basic_until)-elapsed)/10.,0.,1.)
			var col:=Color("ffdb78")
			bars_paint.draw_circle(center,9.,Color("472911"))
			bars_paint.draw_arc(center,8.6,-PI/2,TAU*fraction-PI/2,36,col,1.5,true)
			for y in [-3.,1.]:
				bars_paint.draw_polyline(PackedVector2Array([center+Vector2(-4,y+2),center+Vector2(0,y-1),center+Vector2(4,y+2)]),col,1.9,true)
		if i == ally_slots and boss_guard < 1. and not ended:
			_paint_guard(at)
		if _shows_charge_clock(i, u):
			if retry_meter!=null and not stag_practice:retry_meter.clock_face(bars_paint,at+Vector2(27.6,14))
			else:_paint_charge_clock(at + Vector2(0,12))
	if retry_meter!=null:retry_meter.paint()

func _paint_guard(at: Vector2) -> void:
	if _spent_guard(): return
	var open := elapsed < break_until
	var tough := elapsed < brace_until
	var fractured := armor_broken or _exhausted() or elapsed < partial_until
	var tint := Color("40ff8a") if open else (Color("e6ceae") if fractured else Color("9ae1ff"))
	if tough: tint = Color("ff9575")
	var pos := at + Vector2(67,4)
	var pts := PackedVector2Array([Vector2(-8,-6),Vector2(0,-9),Vector2(8,-6),Vector2(7,3),Vector2(0,10),Vector2(-7,3)])
	for k in pts.size(): pts[k] += pos
	bars_paint.draw_colored_polygon(pts, Color("182435"))
	pts.append(pts[0])
	bars_paint.draw_polyline(pts, tint,1.5,true)
	if open and soft_field() and effect_level<2:
		var flash_age:=input_seconds-float(units[ally_slots].get("tap_at",-1.))
		if flash_age>=0. and flash_age<.17:
			var hit_alpha:=(1.-smoothstep(.0,.17,flash_age))*.76
			bars_paint.draw_polyline(pts,Color("fff1b2",hit_alpha),3.,true)
	if open:
		var u := float(1.-smoothstep(.0,.52,(8. if int(story_encounter.number)%10==0 else 7.)-(break_until-elapsed)))
		if u>0.:
			for side in [-1,1]:
				var r := float(side)*(12.+(1.-u)*16.)
				bars_paint.draw_line(pos+Vector2(r,-5),pos+Vector2(r*1.4,-8),Color(tint,u),2.,true)
				bars_paint.draw_line(pos+Vector2(r,4),pos+Vector2(r*1.25,7),Color(tint,u),1.5,true)
	if (fractured or open) and not tough:
		bars_paint.draw_polyline(PackedVector2Array([pos+Vector2(2,-8),pos+Vector2(-3,0),pos+Vector2(3,-1),pos+Vector2(-2,8)]),tint,2.,true)
	else:
		bars_paint.draw_line(pos+Vector2(0,-4),pos+Vector2(0,5),tint,2.,true)
		if tough: bars_paint.draw_line(pos+Vector2(-4,0),pos+Vector2(4,0),tint,2.,true)
	if open or tough:
		var span := (8. if int(story_encounter.number)%10 == 0 else 7.) if open else (EarlyCurve.BRACE if easy_boss else (5. if int(story_encounter.number)%10 == 0 else 3.))
		var fill := clampf(((break_until if open else brace_until)-elapsed)/span,0.,1.)
		bars_paint.draw_rect(Rect2(at+Vector2(0,-6),Vector2(55.2,5)),Color("0b211b") if open else Color("211f23"))
		bars_paint.draw_rect(Rect2(at+Vector2(1,-5),Vector2(53.2*fill,3)),tint)

func _shows_charge_clock(i:int, u:Dictionary)->bool:
	if i < ally_slots or ended or u.hp <= 0 or u.move == "skill":return false
	if charge_count >= int(story_encounter.get("charges",3)):return false
	return _scheduled_charge_stage() and _story_enemy_can_use_skill(u)

func _paint_charge_clock(at:Vector2)->void:
	var left := maxf(0., next_charge - battle_elapsed())
	var seconds := ceili(left - .000001)
	var action := "천둥" if story_encounter.get("number",0)==60 else "강타" if story_encounter.get("number",0) in [45,50,55,60] else "돌진"
	if _asadal() and line21.active and line21.is_bow(_field_charge_source()):action="조준"
	var text := action+" %d초" % seconds if seconds > 0 else action+" 대기"
	var tint := Color("ffcc60") if seconds > 3 else Color("fff195")
	var size := 14 if seconds > 3 else 16
	bars_paint.draw_rect(Rect2(at,Vector2(55.2,4)),Color("211f23"))
	bars_paint.draw_rect(Rect2(at+Vector2.ONE,Vector2(53.2*clampf(left/charge_interval,0.,1.),2)),tint)
	var font := CHARGE_INK.typeface(850)
	var width := 82
	var pos := at + Vector2((55.2-width)*.5,20)
	damage_numbers.charge_rect=Rect2(at+Vector2((55.2-width)*.5,5),Vector2(width,20))
	bars_paint.draw_rect(damage_numbers.charge_rect,Color("180f0a") if seconds>3 else Color("701c0c"))
	bars_paint.draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,width,size,3,Color("211f23"))
	bars_paint.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,width,size,tint)
	if story_encounter.get("number",0) in range(56,61):
		var total:int=story_encounter.charges
		for j in total:
			var loc:=at+Vector2(27.6+(j-(total-1)*.5)*11.,25.)
			var chip:=PackedVector2Array([loc+Vector2.UP*3.,loc+Vector2.RIGHT*3.,loc+Vector2.DOWN*3.,loc+Vector2.LEFT*3.])
			bars_paint.draw_circle(loc,4.1,Color("2b1712"),true,-1.,true)
			bars_paint.draw_colored_polygon(chip,Color("886958") if j<charge_count else (tint if j==charge_count else Color("cc934a")))

func _paint_rally_silver_wings()->void:
	if campaign_saebom != null:
		_paint_campaign_wing(rally_silver_back, true)
	elif local_melee_polish and units.size()>2 and units[2].hp>0:
		RallySilver.wings(rally_silver_back,units[2].feet,_effect_clock()-rally_silver_cast_at)

func _paint_campaign_wing(layer: Node2D, near: bool) -> void:
	var now:=_effect_clock()
	var age:float=(now-rally_silver_cast_at)*Tempo.rate("saebom","chain")
	if age<0. or (approved_saebom!=null and not is_finite(age)):return
	var caster:Dictionary=units[2]
	var feet:Vector2=caster.feet
	var chest:=campaign_saebom.point("Spine")
	var head:=campaign_saebom.point("Head")-Vector2(0,14)
	if approved_saebom!=null:
		age=age*(SaebomRes071.RALLY_CONTACT/2.60) if age<=2.60 else SaebomRes071.RALLY_CONTACT+(age-2.60)*.84
	var pose_age := age - SaebomRes071.RALLY_MOTION_START
	var targets:=PackedVector2Array()
	var chests:=PackedVector2Array()
	for i in ally_slots:
		if i == 2: continue
		var ally:Dictionary=units[i]
		if ally.hp<=0 or ally.get("story_dormant",false):continue
		targets.append(ally.feet)
		chests.append(aim.bone_point(ally.actor,"chest"))
	if effect_level == 0 and caster.hp>0 and pose_age>=0.0 and pose_age<campaign_saebom.span("chain"):
		if near:gold_rally.draw_front(layer,story_ground_art.soft,2,pose_age,chest,chest,feet,targets,chests,head)
		else:gold_rally.draw_under(layer,story_ground_art.soft,2,pose_age,chest,feet,targets,chests,head)
	if near and effect_level < 2:
		for i in ally_slots:
			var ally:Dictionary=units[i]
			var remaining:float=float(ally.rally)-now
			if ally.hp<=0 or remaining<=0. or ally.get("story_dormant",false):continue
			var marker:=head if i==2 else aim.bone_point(ally.actor,"head")-Vector2(0,14)
			if approved_saebom==null:gold_rally.draw_strength_mark(layer,story_ground_art.soft,marker,5.-remaining)
		if effect_level == 0 and caster.hp > 0:
			SaebomRes071.draw_rally(layer, age, feet, neutral_actor_frame, campaign_rally_facing, story_join_slot==2 and story_encounter.get("number",0)==4 and feet.y<220.)

func _paint()->void:
	if effect_level == 2:
		return
	if not story_encounter.is_empty():
		if last_defeated_prey>=0:_boss_coda()
		for hit in glints:
			if hit.get("saebom_projectile",false):continue # Approved projectile owns its contact flash.
			var age := _effect_clock()-float(hit.at)
			if age >= .30:continue
			var tint: Color = hit.tint
			tint.a = 1.0-smoothstep(.04,.30,age)
			paint.draw_texture_rect(BASIC_CONTACT,Rect2(hit.point-Vector2(22,17),Vector2(44,34)),false,tint)
	if story_han_weapon_draw.is_valid() and not units.is_empty() and units[0].hp>0:
		var han:=units[0]
		var charge:=clampf(float(han.age)/float(han.contact),0.0,1.0) if han.move=="skill" and han.contact>0.0 else -1.0
		var tip := aim.bone_point(han.actor,"hand.R")
		var hand := tip
		if story_han_view != null and story_han_view.duel_model.visible:
			var view: HybridCharacter = han.actor.preview
			tip = _project_actor_point(view, story_han_view.approved_weapon.to_global(StoryHan.APPROVED_BLADE_TIP))
			hand = _project_actor_point(view, story_han_view.bone_world(story_han_view.hand_index).origin)
		story_han_weapon_draw.call(tip,hand,han.feet,_effect_clock(),charge,paint)
	if local_melee_polish:
		for i in mini(ally_slots,units.size()):
			var u:=units[i]
			if u.hp>0 and float(u.rally)>_effect_clock():
				if campaign_saebom==null:
					RallySilver.aura(paint,u.feet,float(u.rally)-_effect_clock(),5.0)
	if campaign_saebom != null:
		_paint_campaign_saebom()
		var caster:Dictionary=units[2]
		if caster.move=="hit" and not caster.get("approved_heavy",false):
			gold_shots.hit_accent(paint,campaign_saebom.point("RightArm"),caster.age)
	elif units.size()>2 and units[2].hp>0:
		Knife.draw_blade(paint,units[2].actor.preview)
	for ev in knife_events:
		var age := _effect_clock() - float(ev.at)
		if campaign_saebom != null and int(ev.beat) < 3:
			CampaignSaebomFx.rising_slash(paint, ev.point, ev.forward, age)
		else:
			Knife.draw_event(paint,int(ev.beat),ev.point,ev.feet,age)
	for fan in uram_short_fans:
		if bool(fan.get("shout",false)):_draw_uram_shout(fan)
		elif not bool(fan.get("combined", false)):UramCounterWave.draw_fan(paint,fan.from,fan.ground,fan.axis,fan.reach,(_effect_clock()-float(fan.at))/float(fan.span),true,false)
	if not uram_wave_pop.is_empty():
		UramCounterWave.draw_pop(paint,uram_wave_pop.point,_effect_clock()-float(uram_wave_pop.at))
	if campaign_saebom==null:RallyCloud.draw(paint,bom_cloud_origin,_effect_clock()-bom_cloud_at)
	var bom_active:=false
	for m in (missiles if victory_age < 0.0 else []):
		var use_projected: bool = m.paired_presentation or (not story_encounter.is_empty() and bom_trail_draw.is_valid() and m.kind == "skill")
		var drawn:Vector2=m.rendered if use_projected else m.point
		if m.get("campaign_throw", false):
			if m.has("spirit_palm"):
				var frame := SaebomRes071.frame_at((_effect_clock() - float(m.launched_at))*float(m.get("tempo",1.0)) + SaebomRes073.RELEASE)
				if effect_level == 0:
					SaebomRes073.draw_blade(paint, frame, m.spirit_palm, m.spirit_floor, neutral_actor_frame)
			else:
				var finish: Vector2 = m.get("visual_end", m.destination)
				if approved_saebom==null:gold_shots.flight(paint,m.release,finish,float(m.get("visual_progress",0.)),false)
			continue
		if weapon_draw.is_valid() and m.from==2:
			bom_active=true
			if bom_trail_draw.is_valid() and m.kind=="skill":
				bom_trail_draw.call(m.trace,1.0,paint)
				continue
			weapon_draw.call(units[2].actor,drawn,false,paint)
		paint.draw_circle(drawn,3.0,Color("ffdf9c"))
	if weapon_draw.is_valid():
		if units[1].hp>0:weapon_draw.call(units[1].actor,Vector2.INF,false,paint)
	if not _story_uram_tank() and victory_age < 0.0 and heavy_windup.is_valid() and units.size()>1 and units[1].move=="skill" and float(units[1].contact)>0:
		var view:HybridCharacter=units[1].actor.preview
		var club:MeshInstance3D=view.club
		if is_instance_valid(club):
			var tip:=club.to_global(Vector3(club.get_aabb().end.x*.89,0,0))
			var mark:=view.position+(view.display.position+view.camera.unproject_position(tip)*view.display.scale)*view.scale
			heavy_windup.call(mark,clampf(float(units[1].age)/float(units[1].contact),0,1),paint)
	if authored_draw.is_valid():
		for event in authored_events:
			var age := _effect_clock() - float(event.at)
			if event.tag == "han_chain" and han_cinema != null and age < HanSkillImpact.CHAIN_SECONDS:
				HanSkillImpact.draw_chain(paint, han_chain_frames, event.point, age, han_cinema.size_factor)
			else:
				authored_draw.call(event.tag, event.point, event.forward, age, paint)
	if not local_melee_polish:
		if authored_draw.is_valid() and units.size()>2 and units[2].move=="chain" and units[2].hp>0:
			var bom:=units[2]
			if bom_wings_draw.is_valid():bom_wings_draw.call(bom.feet,float(bom.age),paint)
			else:authored_draw.call("saebom_chain",bom.feet,Vector2.ZERO,float(bom.age)*3.5/maxf(.01,float(bom.actor.duration)),paint)
		if bom_ally_draw.is_valid():
			for ev in group_bom_ally_events:
				var ally:=units[int(ev.unit)]
				if ally.hp>0:bom_ally_draw.call(ally.feet,.96+_effect_clock()-float(ev.at),paint)
	if bom_hit_draw.is_valid():
		for hit in group_bom_hits:bom_hit_draw.call(hit.point,hit.forward,_effect_clock()-float(hit.at),paint)
	if silver_draw.is_valid():
		for i in range(ally_slots,units.size()):
			var u:=units[i]
			if u.has("charge_fx") or u.has("jade"): continue
			var wind:=maxf(.01,float(u.actor.preview.length("req046_skill_anticipation")))
			var progress:=clampf(float(u.age)/wind,0.0,1.0) if victory_age < 0.0 and u.hp>0 and u.move=="skill" else -1.0
			silver_draw.call(u.feet,_deer_tip(u),progress,float(u.contact)>=0.0,deer_wakes[i-ally_slots],_effect_clock(),paint)
		for event in silver_hits:
			if not units[int(event.unit)].has("jade"):
				silver_impact.call(event,clampf((_effect_clock()-float(event.at))/.67,0,1),paint)
	for event in heavy_events:
		heavy_draw.call(event.point,event.ground,event.forward,_effect_clock()-float(event.at),paint)
	for gong in gong_events:
		if approved_parry_event.is_empty() or not is_equal_approx(float(gong.at), float(approved_parry_event.at)):
			gong_draw.call(gong.point,gong.forward,_effect_clock()-float(gong.at),paint)
	if uram_res072 != null:
		_draw_uram_spirit()
	if not approved_bash_event.is_empty():
		var bash := approved_bash_event
		RES060Shield.draw_contact_pop(paint, story_ground_art.soft, bash.point, bash.forward, _effect_clock() - float(bash.at))
	if not approved_parry_event.is_empty():
		var event := approved_parry_event
		var age := _effect_clock() - float(event.at)
		var enemy := units[int(event.enemy)]
		approved_parry.set_impact(event.point, event.forward, age)
		approved_parry.draw_flash(paint, story_ground_art.soft, event.point, event.forward, age)
		paint.draw_set_transform(units[1].feet, 0.0, Vector2.ONE * .98)
		story_uram_entrance_front.draw_uram_gong_dust(paint, story_ground_art.soft, Vector2.ZERO, age)
		paint.draw_set_transform(Vector2.ZERO)
		if story_encounter.is_empty() and int(enemy.hp) > 0 and squad_stuns.has(int(event.enemy)):
			var head := aim.bone_point(enemy.actor, "head")
			if enemy.id in ["juvenile", "adult"]:
				var view: HybridCharacter = enemy.actor.preview
				head = _project_actor_point(view, BoarChargeView.head_anchor(view.skeleton, view.camera, enemy.id == "adult", true))
			approved_parry.draw_stars(paint, story_ground_art.soft, head, age)
	if not story_encounter.is_empty():
		for index in squad_stuns:
			var enemy := units[index]
			if int(enemy.hp) <= 0: continue
			var pose:=status_pose(enemy,'stars',elapsed-float(squad_stuns[index]))
			paint.draw_set_transform(Vector2(pose.x,pose.y),0.,Vector2(.26,.52)*pose.z)
			story_uram_stun_art.draw_stars(paint, story_ground_art.soft, Vector2(-4,37), elapsed - float(squad_stuns[index]), CAMPAIGN_URAM_STUN_SECONDS)
			paint.draw_set_transform(Vector2.ZERO)


func _uses_close_basic_pose(u:Dictionary,j:int)->bool:
	if not local_melee_polish or j < ally_slots or j>=units.size() or u.move!="attack" or not bool(u.get("bom_shove",false)):
		return false
	var sk:Skeleton3D=units[j].actor.preview.skeleton
	if not is_instance_valid(sk):return false
	for joint in ["front_upper.R","trunk","head","neck"]:
		if sk.find_bone(joint)<0:return false
	return true

func _combat_shoulder(unit: Dictionary, weight: float) -> Vector2:
	var view: HybridCharacter = unit.actor.preview
	var rig := view.skeleton as Skeleton3D
	var trunk := rig.find_bone("trunk")
	if trunk < 0: return _deer_tip(unit)
	var torso := _project_actor_point(view, rig.to_global(rig.get_bone_global_pose(trunk).origin))
	return _deer_tip(unit).lerp(torso, weight)


func _deer_tip(u:Dictionary)->Vector2:
	var view:HybridCharacter=u.actor.preview
	var sk:Skeleton3D=view.skeleton
	var idx:=sk.find_bone("head")
	if idx<0:return u.feet-Vector2(0,25)
	var point:=sk.to_global(sk.get_bone_global_pose(idx)*Vector3(0,.05,.23))
	return _project_actor_point(view, point)

func _project_actor_point(view: HybridCharacter, point: Vector3) -> Vector2:
	return view.position+(view.display.position+view.camera.unproject_position(point)*view.display.scale)*view.scale*Hunt.ally_display_correction(view.display)




func _ranged_visible_age(u:Dictionary)->float:
	var age:float=u.age
	if campaign_saebom == null or u.move not in ["attack","skill"] or bool(u.get("bom_shove",false)) or bool(u.get("bom_near_skill",false)):
		return age
	var duration:float=u.actor.duration
	var launch:=duration*.61
	var authored:=(3.566667 / MotionTiming.rate("saebom","sling_heavy") if u.move=="skill" else .48 / MotionTiming.rate("saebom","basic_attack"))
	if launch<=.001 or authored<=.001 or authored>=duration-.001:return age
	# Keep combat timing. Reach the already-authored throw pose at the original squad launch tick.
	if age<=launch:return age/launch*authored
	return lerpf(authored,duration,clampf((age-launch)/(duration-launch),0.,1.))

func _ranged_impact_anchor(u:Dictionary,fallback:Vector2)->Vector2:
	var view:HybridCharacter=u.actor.preview
	var sk:Skeleton3D=view.skeleton
	# Replacement actors expose their live projection without a legacy skeleton.
	if not is_instance_valid(sk):
		if view.has_method("campaign_bone_point") or view.has_meta("duel_world"):
			return aim.bone_point(u.actor,"chest")
		return fallback
	var joint:=sk.find_bone("trunk")
	if joint<0:return fallback
	var p:=sk.to_global(sk.get_bone_global_pose(joint).origin)
	return view.position+(view.display.position+view.camera.unproject_position(p)*view.display.scale)*view.scale

func _sync_campaign_saebom(u: Dictionary) -> void:
	if approved_saebom!=null and u.move=="skill":
		campaign_saebom.sync("skill",u.age);return
	var move:String=u.move
	if approved_saebom!=null and move in ["chain","attack"]:
		campaign_saebom.sync(move,u.age/_action_rate(u) if move=="attack" else u.age)
		return
	var recoil_age:float=elapsed-float(u.get("charge_recoil_at",-INF))
	if move!="death" and recoil_age<campaign_saebom.span("heavy"):
		campaign_saebom.sync("heavy",recoil_age)
		return
	if move=="hit" and u.get("approved_heavy",false):move="heavy"
	if move == "chain":
		var age := float(u.age) - SaebomRes071.RALLY_MOTION_START
		campaign_saebom.sync("idle" if age < 0.0 else "chain", maxf(0.0, age))
		return
	if move=="idle" and not u.get("approved_drawn",false):
		var draw_age:float=elapsed-float(u.get("draw_started",elapsed))
		if draw_age<0.:
			campaign_saebom.sync("stop",campaign_saebom.span("stop")+draw_age)
			return
		if draw_age<campaign_saebom.span("draw"):
			campaign_saebom.sync("draw",draw_age)
			return
	campaign_saebom.sync(move,u.age*ArcReview.SPEED if move=="skill" else u.age)

func _campaign_saebom_facing(u: Dictionary) -> float:
	var victim := int(u.victim)
	if victim >= ally_slots and victim < units.size() and (units[victim].feet as Vector2).x < (u.feet as Vector2).x:
		return -1.0
	return 1.0

func _advance_campaign_throw(u: Dictionary, dt: float) -> void:
	if approved_saebom!=null:return
	var target_index: int = u.victim
	if target_index < ally_slots or units[target_index].hp <= 0 or float(u.contact) < 0.0:
		return
	var home:Vector2=u.feet
	var prey:Vector2=units[target_index].feet
	for step in 6:
		var at:float=(ArcReview.START[step] if step<5 else 52.)/ArcReview.ACTION_FPS
		if float(u.age)-dt < at and float(u.age)>=at:
			var foot:Vector2=home if step==0 else ArcReview.endpoint(home,prey,step-1)
			var aim:Vector2=prey if step<5 else home
			warp_departures.append({"at":elapsed-(float(u.age)-at),"feet":foot,"axis":foot.direction_to(aim),"step":step})

func _paint_campaign_saebom() -> void:
	if approved_saebom!=null:
		approved_saebom.draw();return
	var caster := units[2]
	if ended or caster.hp <= 0:
		warp_departures.clear()
		crane_rest_at = -INF
		return
	var now:=_effect_clock()
	var rest_age:float=(now-crane_rest_at)*Tempo.rate("saebom","skill")
	if effect_level == 0 and rest_age>=0. and rest_age<ArcReview.LINGER and caster.hp>0 and caster.move!="skill":
		ArcReview.crane_cast(paint,ArcReview.BODY_END+rest_age*ArcReview.ACTION_FPS,crane_rest_feet,crane_rest_target,neutral_actor_frame)
	if effect_level < 2:
		for gust in warp_departures:
			ArcReview.departure(paint,gust.feet,gust.axis,(now-float(gust.at))*30.,int(gust.step),neutral_actor_frame)
	if caster.hp > 0 and caster.move == "skill":
		var age := float(caster.age)
		if int(caster.victim) >= ally_slots:
			var frame:=age*ArcReview.ACTION_FPS
			var prey:Vector2=units[int(caster.victim)].feet
			if effect_level == 0:
				ArcReview.crane_cast(paint,frame,caster.feet,prey,neutral_actor_frame)
			if effect_level < 2:
				ArcReview.paint_cuts(paint,frame,caster.feet,prey,neutral_actor_frame)
			if hybrid_avatar_height<=0.:
				hybrid_avatar_height=campaign_saebom.point("Head").distance_to(campaign_saebom.point("LeftFoot"))*1.20
			var silhouette_height:float=hybrid_avatar_height
			if not campaign_saebom.uses_v3():ArcReview.avatar(paint,frame,caster.feet,prey,silhouette_height)
	for shot in campaign_bolts:
		var age := _effect_clock() - float(shot.at)
		SaebomRes073.draw_bolt(paint, shot.beat, age, shot.from, shot.to, neutral_actor_frame)
	for shot in campaign_echoes:
		var age := _effect_clock()-float(shot.at)
		if shot.strong:
			if shot.landed:
				SaebomRes073.draw_ground(paint, age, shot.floor, neutral_actor_frame)
				SaebomRes073.burst(paint,age,shot.floor,Vector2(shot.floor)-Vector2(shot.from),neutral_actor_frame)
				var tail_age:=clampf(age/.22,0.,1.)
				SaebomRes073.silk(paint,Vector2(shot.from).lerp(shot.floor,.70*tail_age),shot.floor,1.+tail_age,1.-smoothstep(0.,1.,tail_age),neutral_actor_frame)
				if age<.12:
					var spark:=1.-smoothstep(.0,.12,age)
					for k in 4:
						var ray:=Vector2.from_angle(.35+k*PI*.5)
						paint.draw_line(shot.floor,Vector2(shot.floor)+ray*(8.+9.*(1.-spark))*neutral_actor_frame,Color(1.,.93,.63,spark),1.8*neutral_actor_frame,true)
			continue
		if age<.08:gold_shots.flight(paint,shot.from,shot.to,1.+age*7.5,false)
		if shot.landed:gold_shots.impact(paint,shot.from,shot.to,age,false)

func _draw_han_ground() -> void:
	if effect_level == 2:
		return
	for event in han_ground_events:
		han_ground.draw(han_ground_layer, event.floor, _effect_clock() - float(event.at), float(event.get("scale", 1.0)))

func _draw_uram_shout(fan:Dictionary) -> void:
	var clock := _effect_clock() - float(fan.at)
	var axis: Vector2 = fan.axis
	for wave in 3:
		var age := (clock - float(wave) * .20) * .70
		if age < 0.0 or age >= .96:
			continue
		var spread := 1.0 - pow(1.0 - age / .96, 1.55)
		var opacity := smoothstep(0.0, .055, age) * (1.0 - smoothstep(.48, .96, age))
		var reach := 10.0 + 360.0 * spread
		var width := (4.0 + 120.0 * spread) * 1.5
		var bow := 6.0 + 86.0 * spread
		var curve := PackedVector2Array()
		for index in 55:
			var angle := float(index - 27) / 27.0 * 1.27
			curve.append(fan.from + axis * (reach - bow * (1.0 - cos(angle))) + axis.orthogonal() * sin(angle) * width)
		for segment in range(1, curve.size()):
			var feather := pow(1.0 - absf((float(segment) - 27.5) / 27.0), .64)
			var stroke := 1.3 + 1.9 * spread
			paint.draw_line(curve[segment - 1], curve[segment], Color("#ffe8c1", opacity * feather * .11), stroke * 4.7, true)
			paint.draw_line(curve[segment - 1], curve[segment], Color("#fff2db", opacity * feather * .53), stroke, true)

var hybrid_avatar_height:=0.0

## Visual travel during the retained VS/start gate. No HP, SP, timer or hits advance.
func advance_entry_visual(delta:float)->void:
	if elapsed>0. or ended:return
	opening_age+=delta
	for i in units.size():
		var u:=units[i]
		if u.hp<=0 or bool(u.get("story_dormant",false)):continue
		if _opening_step(i,delta):
			u.age+=delta
			continue
		var target:=_target(i)
		if target<0:continue
		var destination:Vector2=units[target].feet
		if u.feet.distance_to(destination)>_gap(i)+2.:
			if u.move!="walk":_play(u,"walk")
			_approach(i,destination,delta)
			u.age+=delta
		elif u.move!="idle":_play(u,"idle")
	_draw_pose(delta)


func _guest_contacts(id: String, move: String) -> Array:
	if id == "gahui":
		return {"attack":[.60],"skill":[18.*1.3/30.,27.*1.3/30.,59.*1.3/30.],"chain":[1.72]}.get(move,[])
	return {"attack":[.50,.71+1./6.],"skill":[.62,.90,1.18,1.86],"chain":[2.30]}.get(move,[])

# Ownership transfers only on interruption. Uninterrupted attacks stay on the
# regular contact clock, and unlaunched shots are never scheduled.
var combat_ground:TextureRect
var carried_shots:Array[Dictionary]=[]
func _carry_launched(u:Dictionary)->void:
	var pv=u.actor.preview
	var beat:=int(u.guest_hit)
	var rate:=_action_rate(u)
	var at:float=u.age
	var release:float
	if u.id=="bau":
		release=pv.source.approved.RELEASES[beat]
	else:
		var basic=pv.source.basic
		release=basic.PATTERNS[basic.pick][0][0]
		# Both volleys share one damage event. A late cast can still overlap the second visual.
		if at>=release:basic.detach(at)
	if at<release or u.contact<at:return
	carried_shots.append({"owner":u.slot,"target":u.victim,"part":beat,"time":elapsed+(u.contact-at)/rate,"rate":rate,"origin":pv.position})
	if u.id=="bau":pv.source.approved.keep_ball(beat)

func _advance_launched()->void:
	for idx in range(carried_shots.size()-1,-1,-1):
		var shot:=carried_shots[idx]
		var u:=units[shot.owner]
		var pv=u.actor.preview
		var j:int=shot.target
		var valid:bool=j>=ally_slots and j<units.size() and units[j].hp>0 and u.hp>0
		var remaining:float=(shot.time-elapsed)*shot.rate
		if remaining>.000001 and valid:continue
		carried_shots.remove_at(idx)
		if u.id=="bau":pv.source.approved.finish_ball(shot.part,valid)
		elif not valid:pv.source.basic.detached=-1.
		if not valid:continue
		var total:=int(_campaign_ally_stats(shot.owner).attack)
		if float(u.rally)>elapsed:total=roundi(total*1.20)
		var amount:=ChapterEnemyLevels.shared_damage(total,_guest_contacts(u.id,"attack").size(),shot.part)
		if amount>0:_damage(shot.owner,j,amount,"attack")

func _begin_guest(i: int, key: String, target: int) -> void:
	var u := units[i]
	if u.id == "bau":
		var pv=u.actor.preview
		if pv.depth==null:
			pv.depth=preload("res://scripts/retouch170/depth57.gd").new()
			pv.source.approved.add_child(pv.depth)
			pv.depth.setup(pv.source.approved)
			pv.dust=preload("res://scripts/retouch170/impact59.gd").new()
			pv.dust.setup(pv.source.approved,self)
		pv.target=units[target].feet if target>=ally_slots else Vector2.INF
		if key=="chain":pv.source.approved.ultimate_fx.prepare(pv,self)
	_play(u,key)
	u.victim = target
	u.guest_hit = 0
	var contacts := _guest_contacts(u.id,key)
	u.contact = float(contacts[0]) if not contacts.is_empty() else -1.0
	var cooldown_rate:=Tempo.rate("bau","attack") if u.id=="bau" and key=="attack" else _action_rate(u)
	u.next = elapsed + Tempo.period(float(u.actor.duration),FrontlineActions.recurring_attack_period(float(u.actor.duration)),cooldown_rate)
	if key in ["skill","chain"]:
		campaign_cast_slot = i
		campaign_cast_move = key

func _resolve_guest(i: int) -> void:
	var u := units[i]
	var contacts := _guest_contacts(u.id,u.move)
	var beat := int(u.get("guest_hit",0))
	if beat >= contacts.size(): return
	u.guest_hit = beat+1
	u.contact = float(contacts[beat+1]) if beat+1 < contacts.size() else -1.0
	if u.id == "gahui" and u.move == "chain":
		var amount := HeroGrowth.gahui_heal(int(u.max_hp), int(_campaign_ally_stats(i).get("level", 1)))
		for peer in ally_slots:
			var before := int(units[peer].hp)
			if before <= 0 or units[peer].get("story_dormant",false): continue
			units[peer].hp = mini(int(units[peer].max_hp), before + amount)
			damage_numbers.show_heal(peer, before, units[peer].hp, units[peer].feet)
		hits.append({"from":i,"target":i,"type":"heal","result":"support"})
		return
	var stats := _campaign_ally_stats(i)
	var total := int(stats.attack) if u.move == "attack" else int(stats.get("chain",stats.skill)) if u.move == "chain" else int(stats.skill)
	if float(u.rally) > elapsed: total = roundi(total*1.20)
	var damage := ChapterEnemyLevels.shared_damage(total,contacts.size(),beat)
	var target := int(u.victim)
	var targets: Array[int] = []
	if u.id == "bau" and u.move == "chain":
		for enemy in range(ally_slots,units.size()):
			if units[enemy].hp > 0: targets.append(enemy)
	elif target >= ally_slots and target < units.size() and units[target].hp > 0: targets.append(target)
	for enemy in targets:
		if damage > 0: _damage(i,enemy,damage,u.move)

func _end_han_finish():
	if is_instance_valid(han_finish):
		han_finish.hide()
		han_finish = null
		story_han_blade.clear_history()

func _sample_approved_han(u:Dictionary,dt:float):
	var adapter = story_han_view.v3_adapter
	var view:HybridCharacter = u.actor.preview
	var action:String = u.move
	var age:float = u.age
	if action != "chain" or u.hp<=0 or ended: _end_han_finish()
	if not is_instance_valid(adapter) or not adapter.has_method("pose"):return
	adapter.battle=true
	if u.hp<=0:action="death"
	elif story_deer_shove_clock>=0.:
		action="guard"
		age=story_deer_shove_wall_clock-STORY_SHOVE_CONTACT+19./60.
		view.position=u.feet
	elif u.has("han_boss_knockdown") or elapsed-float(u.get(HanStrongHitVisual.START,-INF))<StoryHan.APPROVED_HEAVY_RECOIL.length:
		action="reaction"
	var compact:bool = action=="chain" and u.get("short_solo",false)
	adapter.pose("solo285" if compact else action,dt,han_approach.phase if action in ["walk","run"] else age,u.get("pattern",0))
	if ended or u.hp<=0:return
	var project:Callable=story_han_blade.projection
	var blade:Transform3D=adapter.blade_transform()
	if action=="chain" and is_instance_valid(han_finish):
		var frame:=_solo_source_frame(age) if compact else age*60.
		var air:=0. if compact else maxf(0.,1.-pow((frame-164.5)/22.5,2.))
		var drive:=smoothstep(202.,213.,frame)*(1.-smoothstep(259.,289.,frame))
		var slide:=.18*drive if compact else .16*smoothstep(134.,153.,frame)*(1.-smoothstep(183.,195.,frame))+.18*drive
		view.position=han_finish.home.lerp(han_finish.goal,slide)-Vector2(0,air*37.)
		var idx:=0 if frame<72 else 1 if frame<104 else 2 if frame<135 else 3
		var offset:float=frame-[57,87,118,162][idx]
		var tip:=(blade*StoryHan.APPROVED_BLADE_TIP)
		var ends:=PackedVector3Array([(blade*StoryHan.APPROVED_BLADE_EDGE),tip])
		var stroke:=.157+(offset+6.)*.223/13. if idx<3 else .25 if not compact and frame>=142 and frame<187 else .01
		story_han_blade.sample(age,idx,0.,ends,false,0.,maxf(.001,stroke))
		han_finish.visible=effect_level<2
		han_finish.animate(frame,view.position,project.call(tip))
	elif action=="attack":
		story_han_basic_v6.track_swing(adapter,project,u.get("last_blade_age",age),age,_action_rate(u))
		u.last_blade_age=age
	elif action=="skill" and is_instance_valid(story_han_res070):
		var cast:=story_han_res070
		var a:=age-.86
		var r:=smoothstep(.192,.353,a)
		var drift:=.087*smoothstep(.31,.445,a)
		var recoil:=.027*smoothstep(.02,.16,a)*(1.-smoothstep(.17,.24,a))
		view.position=u.feet.lerp(cast.target,(1.54*r+drift)*(1.-smoothstep(.87,.92,a))-recoil)
		story_han_echo.runner=view.position
		story_han_echo.queue_redraw()
		story_han_basic_v6.flash(age,u.feet,cast.target,project.call((blade*StoryHan.APPROVED_BLADE_TIP)))

const LANE_CENTER:=Vector2(479.,264.)
const FORWARD:=Vector2(.81915204,-.57357644)
const CROSS_AXIS:=Vector2(.57357644,.81915204)
func _horizontal_goals(teams:Array)->Dictionary:
	var gap:=_campaign_standoff()+1.
	var center:=LANE_CENTER
	var goals:=preload("res://scripts/hunt_opening_lanes.gd").plan(center,Vector2.RIGHT,teams[0],teams[1],gap,gap*.57)
	for key in ["allies","enemies"]:
		var points:PackedVector2Array=goals[key]
		var other:PackedVector2Array=goals["enemies" if key=="allies" else "allies"]
		var s:=1. if key=="allies" else -1.
		for k in points.size():
			var dy:=absf(points[k].y-center.y)
			if other.size()==1:
				points[k].x+=s*(_campaign_standoff()+1.-sqrt(pow(_campaign_standoff()+1.,2)-dy*dy))
			elif other.size()!=points.size():
				points[k].x+=s*gap*.019
			points[k]=center+FORWARD*(points[k].x-center.x)+CROSS_AXIS*(points[k].y-center.y)
		if key=="enemies" and points.size()==3 and teams[0].size()==3 and units[1].hp>0 and rear_support!=null and rear_support.enabled():
			var tank:Vector2=goals.allies[1]
			var high:=0
			for q in points.size():
				if points[q].y<points[high].y:high=q
			var upper:=tank+FORWARD.rotated(-.60)*gap
			var group:PackedVector2Array=goals.allies
			group[0]=upper-FORWARD*gap
			goals.allies=group
			points[high]=upper
			var low:=0
			for q in points.size():
				if points[q].y>points[low].y:low=q
			points[low]=tank+FORWARD.rotated(.54)*gap
		goals[key]=points
	return goals
