extends Node2D

# Use the authored weapon bone for charge light, resolved contact for the wave.
var skeleton:Skeleton3D
var bone:int
var layer:=ColorRect.new()
var screen:=BackBufferCopy.new()
var glow:=ShaderMaterial.new()
var started:=-INF
var burst:=-INF
var blocked:=false
var target:=Vector2.ZERO
var casting:=false
var path:=PackedVector2Array()
var fade:=0.
var aura:ColorRect
var veil:ShaderMaterial
func charge_halo(actor,amount:float,age:float)->void:
	if amount<=.001:
		if is_instance_valid(aura):aura.hide()
		return
	if not is_instance_valid(aura):
		aura=ColorRect.new()
		aura.name="ChargedStrike"
		aura.mouse_filter=Control.MOUSE_FILTER_IGNORE
		veil=ShaderMaterial.new()
		veil.shader=preload("charged_halo.gdshader")
		aura.material=veil
		aura.size=Vector2(133,136)
		add_child(aura)
		aura.z_as_relative=false
	aura.z_index=actor.z_index-1
	aura.position=actor.position-Vector2(66.5,118.)
	veil.set_shader_parameter("gain",amount)
	veil.set_shader_parameter("phase",age)
	aura.show()


func attach(scene:Node)->void:
	skeleton=scene.find_children("*","Skeleton3D",true,false)[0]
	bone=skeleton.find_bone("Mace")
	z_index=580
	screen.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(screen)
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glow.shader=preload("chief_wave.gdshader")
	layer.material=glow
	add_child(layer)
	hide()

func sync(b,actor,clock:float,move:String,age:float,contact:float,fx:bool,hit:float,point:Vector2,recoil:float,delayed:bool=false)->void:
	if is_instance_valid(aura):aura.hide()
	glow.set_shader_parameter("gather",0.)
	if not fx or b==null or bone<0:
		casting=false
		burst=-INF
		hide()
		return
	var skill:=move=="skill"
	if skill and not casting:
		started=clock-age
		burst=-INF
		path.clear()
	casting=skill
	if not skill and clock-burst>1. and clock-recoil>.10:
		hide()
		return
	var where:Transform3D=skeleton.global_transform*skeleton.get_bone_global_pose(bone)
	var head:Vector2=b._project_actor_point(actor,where*Vector3(0,.674,0))
	if recoil>=started and is_finite(recoil) and recoil>burst and clock-recoil<.1:
		burst=recoil
		blocked=true
		target=head
	elif skill and hit>=started and hit>burst and clock-hit<.1:
		burst=hit
		blocked=false
		target=point
	var frames:=(clock-burst)*60.
	var delta:=age-contact
	var wind:=skill and delta<0. and not is_finite(burst)
	if not wind and frames>60.:
		hide()
		return
	show()
	if delayed and wind and b!=null:
		var remain:=contact-age
		var gate:float=b.URAM_GUARD_EARLIEST
		var gain:=smoothstep(.015,.24,age)*smoothstep(gate,gate+.16,remain)
		charge_halo(actor,gain*(.8+.2*smoothstep(.15,1.3,age)),age)
		glow.set_shader_parameter("gather",gain)
		glow.set_shader_parameter("span_seed",age)
	var trans:=get_global_transform_with_canvas()
	var dims:=get_viewport_rect().size
	layer.position=trans.affine_inverse()*Vector2.ZERO
	layer.size=dims/trans.get_scale()
	var field:=dims*(720./dims.y)
	glow.set_shader_parameter("field",field)
	glow.set_shader_parameter("age",-1. if wind else frames)
	glow.set_shader_parameter("block",1. if blocked else 0.)
	glow.set_shader_parameter("charge",smoothstep(.12,.76,age/maxf(contact,.001)) if wind else 0.)
	glow.set_shader_parameter("head",(trans*head)*720./dims.y)
	glow.set_shader_parameter("origin",(trans*(head if wind else target))*720./dims.y)
	if wind and delta>-.25 and (path.is_empty() or path[-1].distance_to(head)>1.):
		path.append(head)
		if path.size()>16:path.remove_at(0)
	fade=1. if wind else 1.-smoothstep(0.,13.,frames)
	queue_redraw()

func _draw()->void:
	if fade<=0.:return
	for i in range(1,path.size()):
		var k:=float(i)/path.size()
		draw_line(path[i-1],path[i],Color(1.,.22,.01,.46*k*fade),23.*k,true)
		draw_line(path[i-1],path[i],Color(1.,.81,.35,k*fade),6.*k,true)
