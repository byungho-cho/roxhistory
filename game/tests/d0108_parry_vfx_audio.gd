extends "res://tests/d0109_parry_rules.gd"
const LabAudio=preload("res://scripts/d0108_parry_lab_audio.gd")
func rendered():
 await process_frame
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func attach_audio(b):
 var audio=LabAudio.new();b.add_child(audio);b.story_contact_audio.connect(audio.cue);audio.update(true,false);return audio
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 for speed in [1.,2.]:
  var p=str(speed)+"X "
  var b=make();var audio=attach_audio(b);var cues=[]
  b.story_contact_audio.connect(func(id,priority):cues.append({"id":id,"at":b.elapsed}))
  check(b.uram_res072.lab_contact_counter_v1 and b.uram_combat_effects.lab_suppress_guard_ground_sound,p+"new VFX and guard-ground suppression opt in only in lab")
  arm(b,.4);b._request("chain",1);advance(b,.44,speed);await rendered()
  check(audio.lab_audio_events.size()==1 and audio.lab_audio_events[0].kind=="contact",p+"confirmed contact plays new contact WAV once")
  check(audio.contact_voice.stream==LabAudio.CONTACT and audio.contact_voice.volume_db==-6. and audio.contact_voice.bus==&"Combat",p+"approved contact file and minus six dB on combat bus")
  check(not b.uram_res072.flare.visible and not b.uram_res072.pressure.visible and b.counter_records.is_empty(),p+"contact has no early aura pressure damage or stun")
  check(cues.filter(func(e):return e.id=="campaign_uram_ground").is_empty(),p+"no pre-contact ground thump")
  advance(b,.34,speed);await rendered()
  check(audio.lab_audio_events.size()==2 and audio.lab_audio_events[1].kind=="counter",p+"counter emits new orange WAV once")
  check(absf(audio.lab_audio_events[1].at-audio.lab_audio_events[0].at-.3)<=b.STEP+.0001,p+"audio split retains original game-time 0.3 seconds independent of ultimate tempo")
  check(audio.counter_voice.stream==LabAudio.COUNTER and audio.counter_voice.volume_db==-6.,p+"approved counter file and minus six dB")
  check(b.uram_res072.flare.visible and b.uram_res072.pressure.visible,p+"aura and orange pressure begin with counter")
  check(b.counter_records.size()==1 and b.counter_records[0].damage==137 and b.counter_records[0].stun==5.,p+"existing ten percent damage and five second stun unchanged")
  check(audio.pool.filter(func(v):return v.playing and v.stream in [audio.streams.campaign_uram_parry,audio.streams.campaign_uram_counter]).is_empty(),p+"old parry and counter recordings do not overlap new success sounds")
  audio.cue("campaign_uram_parry",3);b.percentage_counter=true;audio.cue("campaign_uram_counter",3);b.percentage_counter=false
  check(audio.lab_audio_events.size()==2,p+"duplicate success notifications cannot replay either sound")
  audio.update(false,false)
  check(not audio.contact_voice.playing and not audio.counter_voice.playing,p+"mute stops both new sounds")
  await done(b)
  b=make();audio=attach_audio(b);cues=[]
  b.story_contact_audio.connect(func(id,priority):cues.append({"id":id,"at":b.elapsed}))
  b._request("chain",1);advance(b,1.5,speed);await rendered()
  check(audio.lab_audio_events.is_empty() and cues.any(func(e):return e.id=="campaign_uram_counter") and cues.any(func(e):return e.id=="campaign_uram_ground"),p+"ordinary ultimate retains original counter and ground sounds")
  check(b.counter_records.size()==1 and b.counter_records[0].damage==68 and b.counter_records[0].stun==3.,p+"ordinary five percent and three second stun unchanged")
  await done(b)
  for input in [false,true]:
   b=make();audio=attach_audio(b);cues=[]
   b.story_contact_audio.connect(func(id,priority):cues.append({"id":id,"at":b.elapsed}))
   arm(b,.2)
   if input:b.units[3].age=b.units[3].contact-.7;b._request("chain",1)
   advance(b,1.1,speed);await rendered()
   check(audio.lab_audio_events.is_empty() and cues.filter(func(e):return e.id=="campaign_uram_parry").is_empty(),p+"no success sounds for failed or missing input "+str(input))
   check(cues.filter(func(e):return e.id=="campaign_uram_ground").is_empty(),p+"failed or missing parry has no preparation ground sound "+str(input))
   await done(b)
  b=make();audio=attach_audio(b);audio.update(false,false);arm(b,.4);b._request("chain",1);advance(b,.8,speed)
  check(audio.lab_audio_events.is_empty(),p+"muted success never plays new WAVs")
  await done(b)
 var production=make(false)
 check(not production.uram_res072.lab_contact_counter_v1 and not production.uram_combat_effects.lab_suppress_guard_ground_sound,"production defaults retain original VFX and sounds")
 await done(production)
 print("D0108_VFX RESULT ",checks," checks ",failures," failures");quit(int(failures>0))
