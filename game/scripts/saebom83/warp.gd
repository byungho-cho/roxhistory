extends "res://scripts/combat_retouch_00125/general_base.gd"
# The clip owns all joint motion. Move only its battlefield projection.
func update():
 var t=pose_time(float(battle.elapsed)-started)
 var view=battle.units[2].actor.preview
 var axis=home.direction_to(prey)
 var far=prey+axis*85.
 current_ground=home+axis*34.*smoothstep(.15,.70,t)
 if t>=1.:current_ground=(home+axis*34.).lerp(far,clampf((t-1.)/.10,0.,1.))
 if t>=1.30:current_ground=far.lerp(home,clampf((t-1.30)/.10,0.,1.))
 view.position=current_ground
 view.z_index=int(current_ground.y)
 view.display.visible=true
func pose_time(t:float)->float:
 if t<.90:return t/.90*.97
 if t<1.60:return lerpf(.97,1.,(t-.90)/.70)
 if t<1.70:return lerpf(1.,1.10,(t-1.60)/.10)
 if t<2.20:return lerpf(1.10,1.30,(t-1.70)/.50)
 if t<2.30:return lerpf(1.30,1.40,(t-2.20)/.10)
 if t<2.85:return lerpf(1.40,1.80,(t-2.30)/.55)
 return 1.80+(t-2.85)*.3

func contact_shadow(layer:Node2D):
 if battle==null:return
 var ground=current_ground
 layer.draw_texture_rect(soft_tex,Rect2(ground-Vector2(24.,6.),Vector2(48.,12.)),false,Color(.10,.07,.035,.20))
