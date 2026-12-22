extends RefCounted
# Short mono PCM cues shared across heroes, played through the SFX bus.
static var bank={}
static func warm():
 if bank.size()>0:return
 for n in 3:
  var rate=24000
  var length=[.82,1.65,.38][n]
  var pcm=PackedByteArray()
  var count=int(rate*length)
  pcm.resize(count*2)
  var rng=RandomNumberGenerator.new()
  rng.seed=813
  var filtered=0.
  for i in count:
   var t=float(i)/rate
   var x=0.
   filtered=filtered*.79+rng.randf_range(-.21,.21)
   match n:
    0:
     var v=TAU*392.*t
     x=(sin(v)*.44+sin(2.007*v)*.26+sin(3.01*v)*.16+sin(4.18*v)*.08)*exp(-6*t)+filtered*.46*exp(-11*t)
    1:
     x=sin(TAU*(61.*t+5.1*(1.-exp(-34.*t))))*.67*exp(-6*t)+filtered*.5*exp(-6*t)
     for f in [196.,293.66,392.,493.88,587.33,789.]:
      x+=sin(TAU*f*t)*.114*exp(-2.96*t)*smoothstep(.002,.064,t)
    2:x=(sin(TAU*1174.66*t)+.55*sin(TAU*1760*t))*.39*exp(-16*t)
   x*=smoothstep(0.,.004,t)*(1.-smoothstep(length-.06,length,t))
   pcm.encode_s16(i*2,roundi(clampf(x,-.99,.99)*32767.))
  var cue=AudioStreamWAV.new()
  cue.mix_rate=rate
  cue.format=AudioStreamWAV.FORMAT_16_BITS
  cue.data=pcm
  bank[n]=cue
