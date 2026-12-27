extends Control
const Trim=preload("res://scripts/popup_trim.gd")
## Screen-local parchment replacement. The host owns all actions and dismissal.
const V = preload("res://scripts/village_ui.gd")
const FIRST = "res://tutorial_art/first-light.png"
const VILLAGE = "res://era_art/pre.png"
const STUDY = "res://assets/ui/haedong-study/study-background.png"
const RIVER = "res://assets/ui/forest-selection-preview/Ch03-Bangudae.webp"
const HOME = ["122726","284941","c79b61","ffdc93","dfece3"]
const WILD = ["101e33","234460","83abc5","abdef9","dce9f9"]
const BOOK = ["2a1d1b","573a2c","c79558","f7cf86","f5e6cf"]
const CONTEXT = {
 "diagnostic":["설정  ·  진단 기록",VILLAGE,HOME],
 "restart":["해동록  ·  다시 시작",FIRST,HOME],
 "leave":["해동록  ·  여정 마치기",VILLAGE,HOME],
 "exit":["마을  ·  여정 마치기",VILLAGE,HOME],
 "new":["마을  ·  새 여정",VILLAGE,HOME],
 "save":["마을  ·  진행 상황","res://assets/ui/forest-selection-preview/forest.webp",HOME],
 "six_unlock":["지역 지도  ·  제6장","res://assets/ui/forest-selection-preview/Ch06.png",HOME],
 "river_union":["지역 지도  ·  강나루",RIVER,HOME],
 "neighbor":["지역 지도  ·  강나루","res://assets/ui/forest-selection-preview/Ch05.png",HOME],
 "gate":["마을  ·  신당 건설",RIVER,HOME],
 "cinema":["해동록  ·  이야기",RIVER,WILD],
 "intro":["첫 사냥  ·  이야기","res://assets/ui/forest-selection-preview/forest.webp",WILD],
 "film":["사냥터  ·  장 이야기",RIVER,WILD],
 "museum":["도감  ·  소장품 정보",STUDY,BOOK],
 "record":["서재  ·  장 기록",STUDY,BOOK],
 "notes":["해동록  ·  새 소식",FIRST,HOME],
 "patch":["해동록",VILLAGE,HOME]
}
var bg:Color
var rim:Color
var accent:Color
var ink:Color
var high:Color
var kind:String
var line_at:=100.
var close_button:Button
var panorama:TextureRect

static func font(weight:int)->FontVariation:
 var f:=FontVariation.new()
 f.base_font=FigmaArt.NOTO
 f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):float(weight)}
 return f

func caption(parent:Control,txt:String,rect:Rect2,pt:int,clr:Color,weight:=700)->Label:
 var l:=Label.new()
 l.text=txt
 l.add_theme_font_override("font",font(weight))
 l.add_theme_font_size_override("font_size",pt)
 l.add_theme_color_override("font_color",clr)
 l.add_theme_color_override("font_shadow_color",Color("090e1480"))
 l.add_theme_constant_override("shadow_offset_y",1)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.position=rect.position
 l.size=rect.size
 parent.add_child(l)
 return l

func decorate(id:String,extent:Vector2,heading:String,callback:Callable=Callable(),title_id:="ModalClose")->void:
 name="StoryPanel"
 kind=id
 var info:Array=CONTEXT[id]
 var scheme:Array=info[2]
 bg=Color(scheme[0])
 high=Color(scheme[1])
 rim=Color(scheme[2])
 accent=Color(scheme[3])
 ink=Color(scheme[4])
 mouse_filter=Control.MOUSE_FILTER_STOP
 size=extent
 var file:String=info[1]
 if id=="film":
  var environments:={"숲길":"forest.webp","반구대":"Ch03-Bangudae.webp","바위산":"Ch04-RockyMountain.webp","강 건너":"Ch05.png"}
  for entry in environments:
   if heading.begins_with(entry):
    file="res://assets/ui/forest-selection-preview/"+environments[entry]
    info=["사냥터  ·  "+heading.trim_suffix(" 시청을 종료할까요?")]
    heading="이야기 시청을 종료할까요?"
    break
 panorama=TextureRect.new()
 panorama.texture=load(file)
 panorama.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 panorama.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 panorama.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 panorama.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var mat:=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type canvas_item;
 varying vec2 loc;
 uniform vec2 area;
 uniform float intensity = 0.88;
 uniform int motif=0;
 uniform bool restful=false;
 void vertex(){loc=VERTEX.xy/area;}
 void fragment(){
  vec4 a=texture(TEXTURE,UV);
  float t=smoothstep(0.14,0.86,loc.x)*(1.-smoothstep(.37,1.,loc.y));
  vec2 d=vec2(1.-loc.x,loc.y)*area;
  float inside=1.-smoothstep(9.,10.,length(max(vec2(0.),10.-d)));
  vec3 rgb=a.rgb;
  if (!restful) {
   float k=TIME;
   vec2 uv=loc;
   if (motif==2) {
    vec2 p=(uv-vec2(.974,.37))*vec2(3.0,1.);
    float flame=.70+.14*sin(k*5.1)+.09*sin(k*8.)+.06*sin(k*13.4);
    rgb+=vec3(1.,.54,.18)*flame*.64*exp(-dot(p,p)*9.);
   } else if (motif==1) {
    float h=uv.y-.53+.075*sin(uv.x*6.+k*.8)+.038*sin(uv.x*16.-k*.7);
    float fog=exp(-h*h*68.)*(.5+.32*sin(uv.x*11.-k*1.3)+.15*sin(uv.x*22.-k*1.1));
    rgb=mix(rgb,vec3(.77,.9,.99),.29*fog);
    rgb+=vec3(.07,.14,.22)*exp(-pow(abs(h-.08*cos(k+uv.x*8.)),2.)*160.);
   } else {
    float q=uv.x+.27*uv.y+.075*sin(k*1.1);
    float beam=exp(-pow(abs(q-.77),2.)*126.)+.52*exp(-pow(abs(q-.94),2.)*800.);
    rgb+=vec3(.29,.22,.093)*beam*(.5+.25*sin(k*1.8)+.22*cos(k*2.6))*(1.-uv.y*.96);
   }
   for (int i=0;i<6;i++) {
    float j=float(i);
    float life=fract(k*(.19+.019*j)+j*.618);
    vec2 p=vec2(.45+.50*fract(j*.43+.34)+.025*sin(k+j*6.),.82-life*.8);
    vec2 off=(p-uv)*area;
    float dust=sin(life*3.14159)*(.58*exp(-dot(off,off)*.55)+.1*exp(-dot(off,off)*.055));
    rgb+=(motif==1?vec3(.62,.89,1.):vec3(1.,.76,.37))*dust;
   }
  }
  COLOR*=vec4(rgb,a.a*t*inside*intensity);
 }
"""
 mat.set_shader_parameter("restful",reduced(self))
 mat.set_shader_parameter("motif",2 if id in ["record","museum"] else 1 if id in ["intro","film","cinema"] else 0)
 panorama.material=mat
 add_child(panorama)
 if id in ["museum","record"]:
  panorama.flip_h=true
  var volume:=TextureRect.new()
  volume.texture=load("res://assets/ui/haedong-study/cover-dogam.png" if id=="museum" else "res://assets/ui/haedong-study/cover-sillok-lectern.png")
  volume.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  volume.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  volume.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  volume.size=Vector2(134,105)
  volume.position=Vector2(extent.x-160,10)
  volume.pivot_offset=volume.size*.5
  volume.rotation=-.06
  volume.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(volume)
 if id!="patch":
  caption(self,info[0],Rect2(53,18,320,26),15,accent)
  var l:=caption(self,heading,Rect2(31,39,extent.x-64,48),29,Color("fff4d9"),850)
  while l.get_minimum_size().x>extent.x*.79 and l.get_theme_font_size("font_size")>21:
   l.add_theme_font_size_override("font_size",l.get_theme_font_size("font_size")-1)
  if id=="film":mat.set_shader_parameter("intensity",.8)
 else:
  line_at=0.
  mat.set_shader_parameter("intensity",.42)
 if id not in ["exit","leave"]:
  Trim.rim(self,"midnight" if id in ["cinema","intro","film"] else "story")
 if callback.is_valid():
  close_button=HudButtons.create_modal_close(self,callback,title_id,1.,54.)
  Trim.cross(close_button,25.)
 resized.connect(reflow)
 reflow()

func reflow()->void:
 if panorama:
  panorama.size=Vector2(round(size.x*.55),124.)
  panorama.position=Vector2(size.x-panorama.size.x-6,6)
  panorama.material.set_shader_parameter("area",panorama.size)
 if close_button:close_button.position=Vector2(size.x-35,-19)
 queue_redraw()

func jewel(p:Vector2,r:float,c:Color)->void:
 draw_colored_polygon(PackedVector2Array([p+Vector2(-r,0),p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r)]),c)

func _draw()->void:
 if kind.is_empty() or kind in ["exit","leave"]:return
 var bounds:=Rect2(Vector2.ZERO,size)
 var base:=V.plate(bg,rim,16,14)
 base.set_border_width_all(2)
 draw_style_box(base,bounds)
 draw_style_box(V.plate(Color.TRANSPARENT,Color(accent,.38),11),bounds.grow(-5))
 for i in 102:
  draw_rect(Rect2(8,10+i,size.x-16,1),Color(high,.68*pow(1.-i/102.,1.6)))
 if line_at>0:
  jewel(Vector2(38,31),7,rim)
  jewel(Vector2(38,31),4,bg)
  jewel(Vector2(38,31),2.5,accent)
  draw_line(Vector2(32,line_at),Vector2(size.x-32,line_at),Color(rim,.46),1.,true)
  draw_line(Vector2(32,line_at),Vector2(110,line_at),accent,1.5,true)
  jewel(Vector2(112,line_at),3.,accent)
 for x in [19.,size.x-19.]:
  jewel(Vector2(x,size.y-19),3.,rim)

func style_action(b:Button,alternate:bool,warning:=false)->void:
 var alt:="blue" if kind in ["cinema","intro","film"] else "ink" if kind in ["record","museum"] else "teal"
 Trim.face(b,"red" if warning else alt if alternate else "gold")
 feedback(b,not alternate)
 b.add_theme_font_size_override("font_size",18)
 b.add_theme_font_override("font",font(800))

func open(app,id:String,heading:String,message:String,actions:Array,dismiss:Callable,local_layer:Control=null)->ScrollContainer:
 if id=="leave":
  heading="여정을 마칠까요?"
  message="해동록을 종료합니다."
 var detail:=""
 match id:
  "intro":
   detail=message.get_slice("\n",0).replace("첫 완주 보상은 ","첫 완주 보상   ·   ").trim_suffix("예요.")
   message=message.get_slice("\n",1).replace("이번에는 받지","이번에는 보상을 받지")
  "save":
   message=message.replace("저장 공간을 확인해 주세요.\n저장 공간","\n저장 공간")
  "museum":
   detail=message.get_slice("\n",1)
   message=message.get_slice("\n",0)
  "new":
   heading="새 여정을 시작할까요?"
   message="소리 설정은 그대로 유지됩니다."
   detail="기존 진행 상황을 덮어씁니다."
  "neighbor":
   if heading!="이웃 마을 합류":
    heading="이웃 마을과 합류할까요?"
    message="합류하면 강나루까지 길이 열립니다."
  "gate":message="신당을 완공하면 반구대 돌문이 열립니다."
 var extended:=not detail.is_empty() or message.contains("\n") or id in ["save","six_unlock","diagnostic","neighbor","river_union"]
 var width:=560.
 var height:=294. if extended else 250.
 var container:Control=local_layer if local_layer else app.overlay
 container.set_meta("prompt_card",true)
 container.add_child(self)
 decorate(id,Vector2(width,height),heading,dismiss)
 if id in ["exit","leave"]:
  panorama.hide()
  var shell=Trim.layer(self,Rect2(Vector2.ZERO,size),"frame","leave")
  move_child(shell,0)
  var mark=Trim.layer(self,Rect2(29,22,18,18),"mark")
  mark.draw.connect(func():mark.gem(Vector2(9,9),5.))
 var shade:=container.get_node("ModalBackdrop") as ColorRect
 shade.color=Color("040a12aa")
 var reader:=ScrollContainer.new()
 reader.name="ModalBody"
 reader.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 reader.position=Vector2(32,111)
 reader.size=Vector2(width-64,91 if extended else 47)
 add_child(reader)
 var column:=VBoxContainer.new()
 column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 column.size_flags_vertical=Control.SIZE_EXPAND_FILL
 column.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_theme_constant_override("separation",6)
 reader.add_child(column)
 var text:=caption(column,message,Rect2(),18,ink,550)
 text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if detail!="":
  var detail_label:=caption(column,detail,Rect2(),19,Color("ffb092") if id=="new" else Color("ffdc92") if id=="intro" else accent,750)
  detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  if id in ["new","intro"]:column.move_child(detail_label,0)
 set_process_input(id in ["cinema","intro","record","film"])
 var bar:=HBoxContainer.new()
 bar.name="ModalActions"
 bar.position=Vector2(32,height-81)
 bar.size=Vector2(width-64,52)
 bar.alignment=BoxContainer.ALIGNMENT_CENTER
 bar.add_theme_constant_override("separation",14)
 add_child(bar)
 for i in actions.size():
  var a:Dictionary=actions[i]
  var label_text:String=a.text
  if i==1:
   label_text={"record":"건너뛰기","film":"시청 종료","neighbor":"합류하기","exit":"게임 종료"}.get(id,label_text)
  var b:Button=app.button(bar,label_text,commit_action.bind(app,a.action,i==1 and id not in ["exit","leave"],container),false,"","")
  b.name="Action%d"%i
  b.disabled=a.get("disabled",false)
  b.custom_minimum_size=Vector2(241,52)
  if id in ["exit","leave"]:Trim.paint_button(b,"red" if i==1 else "teal",19)
  elif id in ["cinema","film","intro"] and message.contains("보상") and actions.size()==2:
   style_action(b,label_text!="계속 보기")
  else:style_action(b,i==0 and actions.size()>1,id in ["new","leave"] and i==1)
 container.resized.connect(fit.bind(container,app))
 fit(container,app)
 introduce(self)
 return reader

func fit(container:Control,app)->void:
 var width:=size.x
 var height:=size.y
 var bounds:Vector2=container.size
 var inset:Vector2=app.safe
 var k:=maxf(.1,minf(1.,minf((bounds.x-inset.x*2.-52.)/width,(bounds.y-inset.y*2.-52.)/height)))
 pivot_offset=size*.5
 position=((bounds-size)*.5).round()
 scale=Vector2.ONE*k

static func reduced(node:Node)->bool:
 var audio=node.get_tree().get_first_node_in_group(&"popup_mixer")
 var host=audio.get_parent() if audio else null
 if host and host.has_method("reduced_ui_motion"):return host.reduced_ui_motion()
 return "--reduce-motion" in OS.get_cmdline_user_args()

static func introduce(panel:Control)->void:
 if reduced(panel):return
 var target:=panel.scale
 var goal:=panel.position
 var opening:=panel.create_tween().set_parallel()
 panel.set_meta("popup_opening",opening)
 opening.tween_property(panel,"position",goal,.29).from(goal+Vector2(0,14)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
 opening.tween_property(panel,"scale",target*1.006,.19).from(target*.948).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 opening.tween_property(panel,"scale",target,.14).from(target*1.006).set_delay(.19).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

static func feedback(b:Button,strong:bool)->void:
 var shine:=ColorRect.new()
 shine.name="EdgeLight"
 shine.mouse_filter=Control.MOUSE_FILTER_IGNORE
 b.add_child(shine)
 shine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var m:=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="""shader_type canvas_item;
 uniform float strength=0.;
 uniform float phase=0.;
 uniform vec2 extent;
 uniform vec3 hue;
 void fragment(){
  vec2 d=(.5-abs(UV-.5))*extent;
  float dist=length(max(vec2(0.),vec2(9.)-d));
  float cover=1.-smoothstep(7.5,9.,dist);
  float edge=smoothstep(5.5,8.,dist);
  float sweep=exp(-pow(abs(UV.x+.09*UV.y-phase),2.)*82.);
  float a=.08+edge*.60+.21*sweep;
  COLOR=vec4(hue,a*strength*cover*COLOR.a);
 }"""
 shine.material=m
 m.set_shader_parameter("hue",Vector3(1.,.88,.52) if strong else Vector3(.85,.91,.92))
 m.set_shader_parameter("extent",b.size)
 shine.resized.connect(func():m.set_shader_parameter("extent",shine.size))
 shine.hide()
 var still:=reduced(b)
 if still:b.set_meta("prompt_still",true)
 var press:=func():
  if b.disabled:return
  if shine.has_meta("flash"):
   var prev:Tween=shine.get_meta("flash")
   if prev.is_valid():prev.kill()
  m.set_shader_parameter("extent",b.size)
  m.set_shader_parameter("strength",.12)
  m.set_shader_parameter("phase",-.12)
  shine.show()
  var f:=shine.create_tween().set_parallel()
  shine.set_meta("flash",f)
  f.tween_property(m,"shader_parameter/strength",1.,.055).from(.12)
  if not still:f.tween_property(m,"shader_parameter/phase",1.2,.25).from(-.12)
  f.tween_property(m,"shader_parameter/strength",0.,.17).from(1.).set_delay(.12)
  f.chain().tween_callback(shine.hide)
 b.button_down.connect(press)
 if b is DemoButton:b.prompt_contact.connect(press)

# Film controls may also read raw pointer releases. Capture a dialog button
# before the underlying player, using the visible button's canvas coordinates.
var film_button:Button
var film_pointer:=-3

func _input(event:InputEvent)->void:
 if not is_visible_in_tree() or not has_node("ModalActions"):return
 var mouse:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
 if not mouse and not event is InputEventScreenTouch:return
 var id:int=-1 if mouse else event.index
 if event.pressed and not event.canceled:
  if film_button and film_pointer!=id:
   get_viewport().set_input_as_handled()
   return
  for button in [close_button]+$ModalActions.get_children():
   if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:continue
   var point:Vector2=button.get_global_transform_with_canvas().affine_inverse()*event.position
   if not Rect2(Vector2.ZERO,button.size).has_point(point):continue
   get_viewport().set_input_as_handled()
   film_button=button
   film_pointer=id
   button.set_pressed_no_signal(true)
   button.prompt_contact.emit()
   return
 elif film_button and film_pointer==id:
  get_viewport().set_input_as_handled()
  var button:=film_button
  release_film_button()
  var point:Vector2=button.get_global_transform_with_canvas().affine_inverse()*event.position
  if not event.canceled and not button.disabled and Rect2(Vector2.ZERO,button.size).grow(4.).has_point(point):
   button.pressed.emit()

func release_film_button():
 if is_instance_valid(film_button):film_button.set_pressed_no_signal(false)
 film_button=null
 film_pointer=-3

func _notification(what:int):
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_VISIBILITY_CHANGED,NOTIFICATION_APPLICATION_PAUSED]:
  release_film_button()

func commit_action(host,action:Callable,confirm:bool,layer:Control)->void:
 if confirm:
  layer.set_meta("prompt_answered",true)
  host.audio.cue("prompt_yes")
 action.call()
