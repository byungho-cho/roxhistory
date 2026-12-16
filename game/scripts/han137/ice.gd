extends Node2D
var frame=0.
var flakes=[]
var glow
func _ready():
 var mat=CanvasItemMaterial.new();mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;material=mat
 var g=Gradient.new();g.offsets=PackedFloat32Array([0.,.3,.62,1.]);g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.55),Color(1,1,1,.14),Color(1,1,1,0)])
 glow=GradientTexture2D.new();glow.gradient=g;glow.fill=GradientTexture2D.FILL_RADIAL;glow.fill_from=Vector2(.5,.5);glow.fill_to=Vector2(1.,.5)
 var rng=RandomNumberGenerator.new();rng.seed=174
 for i in 39:
  var u=(i+rng.randf_range(.13,.87))/42.
  var birth=66.+8.*(.5-sin(asin(1.-2.*u)/3.))+rng.randf_range(.4,4.)
  var s=1. if rng.randf()<.42 else -1.
  flakes.append([u,birth,rng.randf_range(14.,26.),rng.randf_range(18.,94.),rng.randf_range(35.,134.)*s,rng.randf_range(4.5,8.) if i%3==1 else rng.randf_range(1.1,2.9),rng.randf_range(-3.,3.)])
var particles=preload("res://scripts/combat_particle_batch.gd").new()
func _draw():
 if frame<67 or frame>106:return
 for f in flakes:
  var t=(frame-f[1])/f[2]
  if t<=0. or t>=1.:continue
  var fly=t*(1.7-.7*t)
  var at=Vector2(660.*f[0]+f[3]*fly,f[4]*fly+31.*t*t)
  var a=smoothstep(0.,.12,t)*(1.-smoothstep(.29,1.,t))
  var h=f[5]*(1.-.35*t)
  var v=Vector2.from_angle(f[6]+t*3.6)*h
  var n=v.orthogonal()*(.28+.14*sin(t*9.+f[6]))
  particles.halo(at,Vector2.ONE*(h*2.9+4.),Color(.04,.42,1.,a*.84))
  particles.shard(at-v,at+n,at+v,Color(.63,.96,1.,a))
  particles.shard(at-v,at-n,at+v,Color(.08,.51,1.,a))
  if f[5]>5.:
   var k=a*pow(maxf(0.,cos(f[6]+t*9.)),6.)
   particles.halo(at,Vector2(18,1.9),Color(.64,.96,1.,k))
   particles.halo(at,Vector2(1.7,12),Color(.52,.91,1.,k))
 particles.flush(self,glow)
