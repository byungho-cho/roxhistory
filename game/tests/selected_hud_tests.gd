extends SceneTree
var app:Node
var failed:Array[String]=[]
var checks:=0
func _initialize()->void:
 root.unfocusable=true
 call_deferred("run")
func frames(n:int=4)->void:
 for i in n:await physics_frame;await process_frame
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failed.append(label);push_error(label)
func snap(name:String)->void:
 if DisplayServer.get_name()=="headless":return
 await frames();await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://selected-hud-"+name+".png")
func tap(control:DemoButton)->void:
 var down:=InputEventScreenTouch.new();down.index=8;down.pressed=true;down.position=control.size*.5;control._gui_input(down)
 var up:=InputEventScreenTouch.new();up.index=8;up.pressed=false;up.position=control.size*.5;control._gui_input(up)
func run()->void:
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.hunt_background_suppressed=true;await frames()
 app.model.start_new({},true);await app.enter_game();app.close_modal();await frames()
 for size in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1280,966)]:
  root.size=size;await frames(12)
  await snap(str(size.x)+"-"+str(size.y))
  var buttons:Array=app.action_row.get_children().filter(func(item):return item.get_meta("permanent_action",false))
  check(buttons.size()==6 and is_instance_valid(app.menu_toggle),"Six village actions and collapse switch")
  var names:=[]
  var used:Array[Rect2]=[]
  for button in buttons:
   var rect:Rect2=button.get_global_rect()
   names.append(button.text)
   check(Rect2(0,0,app.w+1,app.h+1).encloses(rect),"Action in viewport "+button.text)
   check(rect.size.x>=44 and rect.size.y>=44,"Minimum tap area "+button.text)
   for other in used:check(not rect.intersects(other),"Separate hit areas "+button.text)
   used.append(rect)
  check(names==["도감","사냥","채집","영웅","가방","건설"],"Approved action order")
  tap(app.menu_toggle);await frames(36)
  check(not app.build_button.is_visible_in_tree(),"Collapsed actions")
  tap(app.menu_toggle);await frames(36)
  check(app.build_button.is_visible_in_tree(),"Expanded actions")
 tap(app.action_row.get_node("InventoryButton"));await frames()
 check(app.modal,"Inventory opens")
 app.close_modal()
 print(JSON.stringify({"checks":checks,"failed":failed}))
 app.queue_free();await frames();quit(0 if failed.is_empty() else 1)
