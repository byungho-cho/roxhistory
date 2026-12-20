extends SceneTree
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
const Auto = preload("res://scripts/hunt_automation.gd")
var app
var failures := 0
var checks := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
 checks += 1; failures += int(not ok)
 print("D0089_AUTO ","PASS " if ok else "FAIL ",message)
func seed_state(cleared: int):
 var state: Dictionary = app.model.state.duplicate(true)
 state.grain = 100
 state.hunt_cleared = 0
 state[Catalog.CLEARS_KEY] = {}
 state[Auto.SAVE_KEY] = {}
 for i in cleared: state[Catalog.CLEARS_KEY][Catalog.STAGE_KEYS[i]] = true
 app.model.state = state
func run():
 if not OS.get_user_data_dir().replace("\\","/").contains("D0089-QA"):
  quit(90); return
 app = load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.model.start_new({},true)
 app.application_active = true
 app.screen = "hunt_select"
 seed_state(7)
 app.hunt_stage = Catalog.route_id(8)
 var select = load("res://scripts/hunt_stage_selection.gd").new()
 select.app = app
 select.size = Vector2(1280,720)
 app.ui.add_child(select)
 await process_frame
 select.update_prepare_button()
 check(select.auto_hunt_button.disabled,"direct first challenge disables auto settings")
 app.open_hunt_power_settings()
 check(not is_instance_valid(app.hunt_power_ui) or not app.hunt_power_ui.configuring,"direct first challenge cannot open settings")
 check(is_equal_approx(select.prepare_button.position.x,830.5) and is_equal_approx(select.auto_hunt_button.position.x,555.5),"footer order and coordinates")
 check(is_equal_approx(select.prepare_button.position.x-select.auto_hunt_button.position.x-select.auto_hunt_button.size.x,28.0),"footer gap 28px")
 check(select.auto_hunt_button.get_node("FooterPlate").texture.resource_path.ends_with("auto_disabled.png"),"disabled artwork before first victory")
 seed_state(8)
 select.update_prepare_button()
 check(not select.auto_hunt_button.disabled and select.auto_hunt_button.get_node("FooterPlate").texture.resource_path.ends_with("auto-plate.png"),"enabled artwork on replay")
 seed_state(7)
 app.hunt_auto.begin(Auto.Mode.ADVANCE,3)
 print("ISSUE8 ",app._hunt_auto_entry_issue(Catalog.route_id(8))," COMPLETED ",app.chapter_one_story_completions())
 check(app._hunt_auto_entry_issue(Catalog.route_id(8)).is_empty(),"cleared 1-7 proceeds to unlocked uncleared 1-8")
 var battle = load("res://scripts/deer_hunt_screen.gd").new()
 app.hunt = battle
 app.screen = "hunt"
 app.hunt_auto.pending_stage = app.hunt_stage
 var next: Dictionary = app.model.state.duplicate(true)
 check(app.stage_hunt_auto_debit(next,battle),"automatic entry accepts actual debit")
 check(next.grain == 90 and Auto.remaining_today(next,"ch1-08") == 9,"debit grain 10 and destination count once")
 app.model.state = next
 app.finish_hunt_auto_debit(true)
 check(app.hunt_auto.remaining == 2 and not app.stage_hunt_auto_debit(next,battle),"successful entry cannot debit twice")
 seed_state(4)
 app.hunt_auto.begin(Auto.Mode.ADVANCE,3)
 var before: Dictionary = app.model.state.duplicate(true)
 check(not app._hunt_auto_entry_issue(Catalog.route_id(5)).is_empty(),"uncleared boss blocked before admission")
 check(app.model.state == before,"blocked boss costs zero")
 app.model.state["hunt_ch1_attempts"] = {"ch1-05":5}
 check(not app._hunt_auto_entry_issue(Catalog.route_id(5)).is_empty(),"failed boss attempts do not grant auto admission")
 seed_state(5)
 check(app._hunt_auto_entry_issue(Catalog.route_id(5)).is_empty(),"cleared boss follows existing admission")
 app.model.state.grain = 9
 check(not app._hunt_auto_entry_issue(Catalog.route_id(5)).is_empty(),"insufficient grain blocked")
 seed_state(7)
 app.model.state[Auto.SAVE_KEY] = {"day":Auto.day_key(),"entries":{"ch1-08":10}}
 check(not app._hunt_auto_entry_issue(Catalog.route_id(8)).is_empty(),"destination daily quota blocked")
 seed_state(1)
 check(not app._hunt_auto_entry_issue(Catalog.route_id(8)).is_empty(),"locked destination blocked")
 app.hunt_auto.mode = Auto.Mode.REPEAT
 check(app._hunt_auto_entry_issue(Catalog.route_id(1)).is_empty(),"repeat cleared stage unchanged")
 app.hunt = null
 battle.free()
 app.hunt_preloader.finish_pending()
 app.queue_free()
 for i in 20:await process_frame
 print("D0089_AUTO CHECKS ",checks," FAILURES ",failures)
 quit(1 if failures else 0)
