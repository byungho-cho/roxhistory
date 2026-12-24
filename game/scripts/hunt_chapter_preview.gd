extends Control
const Luxe=preload("res://scripts/hunt_jewels.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var selected:=1
var progress_slot:=0
var stones: Array[Rect2]=[]
var wins:Dictionary={}
func _choose(slot:int)->void:
	var app=get_parent().app
	var n:=chapter*10+slot
	if n>Catalog.ALL_KEYS.size() or not app.hunt_stage_is_unlocked(Catalog.route_id(n)):
		_locked(slot)
		return
	notice_time=0.
	selected=slot
	app.hunt_stage=Catalog.route_id(n)
	app.hunt_prey_id=app._hunt_lead_species(app.hunt_stage)
	app.warm_hunt_resources(app.hunt_stage)
	_refresh_info()
	queue_redraw()

func _refresh_info()->void:
	panel.present(chapter*10+selected)
var replay := DemoButton.new()
var notice := ""
const NOTICE_SECONDS := 1.95
const Film := preload("res://scripts/forest_film.gd")

func _setup_replay() -> void:
	replay.name = "ChapterStoryReplay"
	replay.text = "이야기 다시보기"
	replay.accessibility_name = "이 장의 이야기 다시보기"
	replay.set_meta("prompt_still",true)
	replay.focus_mode=Control.FOCUS_NONE
	replay.add_theme_font_override("font", FONT)
	replay.add_theme_font_size_override("font_size", 20)
	replay.add_theme_color_override("font_color", Color("fff2cb"))
	replay.add_theme_color_override("font_hover_color", Color("fff5d5"))
	replay.add_theme_color_override("font_pressed_color", Color("ffe196"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(23)
		box.set_border_width_all(2 if state=="focus" else 1)
		box.border_color = Color("cfaf79") if state=="normal" else Color("ffe09b")
		box.bg_color = Color("0b1d30f7") if state=="normal" else Color("183552fa") if state=="hover" else Color("08121dfc")
		box.content_margin_left = 52
		box.content_margin_right = 19
		box.shadow_size = 5 if state!="pressed" else 1
		box.shadow_offset = Vector2(0,2)
		box.shadow_color = Color("040c1680")
		replay.add_theme_stylebox_override(state,box)
	replay.size = Vector2(222,46)
	replay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	replay.draw.connect(func():
		var center := Vector2(28,23)
		var gold := Color("ffda91")
		replay.draw_circle(center,13.,Color("203a48"),true,-1,true)
		replay.draw_arc(center,11.,0.,TAU,36,gold,1.4,true)
		replay.draw_line(Vector2(47,13),Vector2(47,33),Color("c9a87994"),1.,true)
		replay.draw_line(Vector2(25,3),Vector2(197,3),Color("fff5cf30"),1.,true)
		replay.draw_colored_polygon(PackedVector2Array([center+Vector2(-3,-6),center+Vector2(6,0),center+Vector2(-3,6)]),gold)
	)
	replay.pressed.connect(_play_entry)
	add_child(replay)

func _offer_intro(index: int) -> void:
	if index>5 or not is_inside_tree() or chapter != index or not _can_view_intro():return
	var app=get_parent().app
	if not Film.offered(app.model.state, chapter+1) and not wins.get(Catalog.ALL_KEYS[chapter*10],false):
		_play_entry()
	elif index<=3:app.dawn158.select(index+1)

func _locked(_slot:int) -> void:
	return

signal dismissed
signal rules_requested

const DIR := "res://assets/ui/forest-selection-preview/"
const UI := "res://assets/ui/d0097/"
# Index 0 belongs to the playable meadow. The act list bounds navigation.
const CHAPTERS = preload("res://scripts/dawn158.gd").TITLES
const BACKGROUNDS := ["", "forest.webp", "Ch03-Bangudae.webp", "Ch04-RockyMountain.webp","Ch05.png","Ch06.png"]
var chapter := 1
var forest_unlocked := false
# The selection screen supplies access. Previewing a chapter never unlocks it.
var lakeside_unlocked := false
var mountain_unlocked := false

func _can_view_intro() -> bool:
	if chapter==5:return get_parent().app.hunt_stage_is_unlocked(151)
	if chapter==4:return get_parent().app.hunt_stage_is_unlocked(141)
	return (chapter == 1 and forest_unlocked) or (chapter == 2 and lakeside_unlocked) or (chapter == 3 and mountain_unlocked)

var whale := TextureRect.new()
var landscape := TextureRect.new()
var wind := ShaderMaterial.new()
var boss: Control
const BOSS_LAND := 63./30.
var wildlife:=preload("res://scripts/chapter_selection_audio.gd").new()
var coat:=TextureRect.new()
var wolf_cell:=AtlasTexture.new()
const WOLF_OFFSETS := {
	0: 2.88,
	1: 2.745,
	2: 2.61,
	3: 2.475,
	4: 2.34,
	5: 2.205,
	6: 2.07,
	7: 1.935,
	8: 1.8,
	9: 1.665,
	10: 1.53,
	11: 1.395,
	12: 1.26,
	13: 1.125,
	14: 0.99,
	15: 0.855,
	16: 0.72,
	17: 0.585,
	18: 0.45,
	19: 0.315,
	20: 0.18,
	21: 0.1445,
	22: 0.0671,
	23: -0.0086,
	24: -0.0403,
	25: -0.045,
	26: -0.044,
	27: -0.0411,
	28: -0.0368,
	29: -0.0315,
	30: -0.0256,
	31: -0.0194,
	32: -0.0135,
	33: -0.0082,
	34: -0.0039,
	35: -0.001,
	36: 0.0,
	37: 0.0,
	38: 0.0,
	39: 0.0,
	40: 0.0,
	41: 0.0
}
const WOLF_EYES := {
	17: [[158.0669, 137.1114], [150.5777, 135.6547]],
	18: [[157.6002, 124.3968], [150.0991, 122.9911]],
	19: [[157.1451, 113.4905], [149.6329, 112.1364]],
	20: [[156.7018, 104.3919], [149.1788, 103.0899]],
	21: [[156.1398, 97.5567], [148.6065, 96.3075]],
	22: [[155.3634, 93.3685], [147.8207, 92.1733]],
	23: [[154.4298, 91.7203], [146.8791, 90.58]],
	24: [[153.3986, 92.5024], [145.842, 91.4181]],
	25: [[152.3274, 95.6022], [144.7673, 94.5748]],
	26: [[151.2993, 100.7495], [143.738, 99.7791]],
	27: [[150.559, 107.5119], [143.0059, 106.5858]],
	28: [[150.3079, 115.6039], [142.7806, 114.6469]],
	29: [[150.4341, 124.8889], [142.9426, 123.8921]],
	30: [[150.8703, 135.2836], [143.4223, 134.2402]],
	31: [[151.5445, 146.7412], [144.1454, 145.6474]],
	32: [[152.3837, 159.2543], [145.0366, 158.1086]],
	33: [[153.319, 172.8539], [146.0245, 171.6568]],
	34: [[154.2885, 187.6064], [147.045, 186.3607]],
	35: [[155.2395, 203.6102], [148.0428, 202.3205]],
	36: [[156.1278, 220.9895], [148.9715, 219.6621]],
	37: [[156.8732, 240.1222], [149.7483, 238.7662]],
	38: [[156.9794, 247.0876], [149.8716, 245.6876]],
	39: [[156.7344, 263.344], [149.6225, 261.8828]],
	40: [[156.8861, 277.7706], [149.7585, 276.257]],
	41: [[157.7446, 283.2075], [150.6061, 281.6656]],
	42: [[157.618, 283.7356], [150.4782, 282.1905]],
	43: [[157.5251, 283.2442], [150.3851, 281.6986]],
	44: [[157.487, 282.2841], [150.3475, 280.7397]],
	45: [[157.5567, 280.6787], [150.4188, 279.1382]],
	46: [[157.6729, 278.5115], [150.5375, 276.9771]],
	47: [[157.8075, 275.8574], [150.6753, 274.3311]],
	48: [[157.9625, 272.7772], [150.8339, 271.2608]],
	49: [[158.1384, 269.357], [151.0137, 267.8519]],
	50: [[158.3313, 265.7087], [151.2107, 264.2162]],
	51: [[158.5314, 261.971], [151.4147, 260.4917]],
	52: [[158.7204, 258.3091], [151.6073, 256.8431]],
	53: [[158.8726, 254.9104], [151.7627, 253.4569]],
	54: [[159.0137, 251.6683], [151.9065, 250.2267]],
	55: [[159.1616, 248.543], [152.0568, 247.1129]],
	56: [[159.3019, 245.6731], [152.1992, 244.2535]],
	57: [[159.4159, 243.2123], [152.3147, 241.8012]],
	58: [[159.4815, 241.3288], [152.3812, 239.9235]],
	59: [[159.5019, 240.1086], [152.402, 238.7058]],
	60: [[159.5023, 239.7155], [152.4025, 238.3127]],
	61: [[159.5024, 240.2221], [152.4025, 238.8193]],
	62: [[159.5024, 240.9421], [152.4025, 239.5393]],
	63: [[159.5024, 241.4292], [152.4025, 240.0264]],
	64: [[159.5024, 241.4233], [152.4025, 240.0204]],
	65: [[159.5024, 241.162], [152.4025, 239.7592]],
	66: [[159.5024, 240.75], [152.4025, 239.3472]],
	67: [[159.5024, 240.2719], [152.4025, 238.8691]],
	68: [[159.5024, 239.821], [152.4025, 238.4182]],
	69: [[159.5024, 239.4988], [152.4025, 238.096]],
	70: [[159.5024, 239.4073], [152.4025, 238.0045]],
	71: [[159.5024, 239.4073], [152.4025, 238.0045]],
	72: [[159.5099, 239.3284], [152.4099, 237.9245]],
	73: [[159.5221, 239.2286], [152.4218, 237.8234]],
	74: [[159.5384, 239.1101], [152.4379, 237.7034]],
	75: [[159.5105, 238.9398], [152.4296, 237.5293]],
	76: [[159.4041, 238.6948], [152.3773, 237.2764]],
	77: [[159.2399, 238.3914], [152.2935, 236.9634]],
	78: [[159.0385, 238.0466], [152.191, 236.6087]],
	79: [[158.8203, 237.6771], [152.0817, 236.2309]],
	80: [[158.6028, 237.3144], [151.9746, 235.862]],
	81: [[158.4016, 236.9946], [151.8759, 235.5383]],
	82: [[158.2331, 236.743], [151.7926, 235.2849]],
	83: [[158.1129, 236.5847], [151.7308, 235.1265]],
	84: [[158.0556, 236.5493], [151.6953, 235.0922]],
	85: [[158.027, 236.6243], [151.6669, 235.1689]],
	86: [[157.9842, 236.7695], [151.6243, 235.3158]],
	87: [[157.9459, 236.9834], [151.5786, 235.5317]],
	88: [[157.9271, 237.2694], [151.5384, 235.8201]],
	89: [[157.926, 237.6171], [151.5037, 236.1706]],
	90: [[157.9409, 238.0159], [151.475, 236.5727]],
	91: [[157.9703, 238.4553], [151.4526, 237.016]],
	92: [[158.0123, 238.9248], [151.4367, 237.49]],
	93: [[158.0651, 239.4137], [151.4274, 237.9842]],
	94: [[158.1269, 239.9115], [151.4247, 238.4879]],
	95: [[158.1956, 240.4075], [151.4284, 238.9905]],
	96: [[158.2688, 240.8914], [151.438, 239.4814]],
	97: [[158.3429, 241.3534], [151.4516, 239.9507]],
	98: [[158.4275, 241.7947], [151.4771, 240.3995]],
	99: [[158.5521, 242.2177], [151.5358, 240.8314]],
	100: [[158.7539, 242.6178], [151.6477, 241.245]],
	101: [[159.0466, 242.9869], [151.8188, 241.6342]],
	102: [[159.4163, 243.3147], [152.0429, 241.9881]],
	103: [[159.8494, 243.5907], [152.3138, 242.2954]],
	104: [[160.35, 243.8178], [152.636, 242.5594]],
	105: [[160.9258, 244.0004], [153.0167, 242.7854]],
	106: [[161.5668, 244.1311], [153.4524, 242.9658]],
	107: [[162.2642, 244.1999], [153.9401, 243.0898]],
	108: [[163.0078, 244.2062], [154.475, 243.1561]],
	109: [[163.7845, 244.1562], [155.0489, 243.1698]],
	110: [[164.5807, 244.0562], [155.6526, 243.1365]],
	111: [[165.3836, 243.9091], [156.2767, 243.0576]],
	112: [[166.1801, 243.7169], [156.9105, 242.9337]],
	113: [[166.9549, 243.4858], [157.5406, 242.7695]],
	114: [[167.6923, 243.222], [158.1524, 242.5695]],
	115: [[168.3766, 242.9323], [158.7304, 242.3388]],
	116: [[168.9919, 242.6235], [159.2586, 242.0822]],
	117: [[169.5224, 242.3026], [159.7204, 241.8051]],
	118: [[169.9519, 241.9765], [160.0993, 241.5124]],
	119: [[170.2648, 241.6519], [160.3786, 241.2094]],
	120: [[170.4627, 241.3423], [160.5589, 240.9098]],
	121: [[170.5749, 241.0617], [160.6657, 240.6308]],
	122: [[170.5885, 240.9839], [160.6793, 240.5519]],
	123: [[170.608, 240.8855], [160.6986, 240.4522]],
	124: [[170.632, 240.7684], [160.7225, 240.3337]],
	125: [[170.6591, 240.6346], [160.7496, 240.1986]],
	126: [[170.6879, 240.4862], [160.7782, 240.0491]],
	127: [[170.7167, 240.3251], [160.807, 239.8873]],
	128: [[170.7441, 240.1533], [160.8343, 239.7153]],
	129: [[170.7683, 239.9728], [160.8586, 239.5352]],
	130: [[170.7873, 239.7995], [160.8777, 239.3629]],
	131: [[170.7992, 239.6544], [160.8897, 239.219]],
	132: [[170.802, 239.5469], [160.8925, 239.1128]],
	133: [[170.7938, 239.4863], [160.8844, 239.0535]],
	134: [[170.7718, 239.4864], [160.8626, 239.0551]],
	135: [[170.734, 239.5605], [160.8249, 239.1308]],
	136: [[170.6707, 239.7001], [160.7626, 239.2708]],
	137: [[170.5592, 239.8866], [160.6552, 239.454]],
	138: [[170.3693, 240.1136], [160.4776, 239.6708]],
	139: [[170.0898, 240.3749], [160.2219, 239.913]],
	140: [[169.7302, 240.6633], [159.8974, 240.1746]],
	141: [[169.3, 240.9717], [159.5138, 240.4493]],
	142: [[168.8085, 241.2928], [159.081, 240.7308]],
	143: [[168.2653, 241.6193], [158.6087, 241.0128]],
	144: [[167.6796, 241.944], [158.1068, 241.2891]],
	145: [[167.0611, 242.2596], [157.5849, 241.5533]],
	146: [[166.419, 242.5591], [157.0522, 241.7993]],
	147: [[165.7613, 242.8363], [156.5164, 242.022]],
	148: [[165.0952, 243.0876], [155.9841, 242.2185]],
	149: [[164.4288, 243.3092], [155.4623, 242.3858]],
	150: [[163.7698, 243.4978], [154.9574, 242.5214]],
	151: [[163.1257, 243.65], [154.4752, 242.6224]],
	152: [[162.5037, 243.7627], [154.0207, 242.6864]],
	153: [[161.9107, 243.8328], [153.5985, 242.7106]],
	154: [[161.3531, 243.8573], [153.2123, 242.6925]],
	155: [[160.8374, 243.8336], [152.8655, 242.6296]],
	156: [[160.3693, 243.7587], [152.5608, 242.5195]],
	157: [[159.956, 243.6278], [152.302, 242.3569]],
	158: [[159.6031, 243.4445], [152.0912, 242.1456]],
	159: [[159.3143, 243.2193], [151.9286, 241.8961]],
	160: [[159.0934, 242.9626], [151.8144, 241.6191]],
	161: [[158.9458, 242.6808], [151.7508, 241.321]],
	162: [[158.8771, 242.3791], [151.74, 241.0073]],
	163: [[158.8815, 242.0606], [151.7755, 240.6811]],
	164: [[158.9384, 241.7259], [151.8414, 240.342]],
	165: [[159.0173, 241.3791], [151.9199, 239.9924]],
	166: [[159.0997, 241.0257], [152.0019, 239.6361]],
	167: [[159.184, 240.673], [152.0857, 239.2805]],
	168: [[159.2683, 240.3278], [152.1696, 238.9325]],
	169: [[159.3507, 239.9973], [152.2516, 238.5992]],
	170: [[159.4295, 239.6881], [152.33, 238.2876]],
	171: [[159.5024, 239.4073], [152.4025, 238.0045]],
	172: [[159.5796, 240.1938], [152.4415, 238.8026]],
	173: [[159.665, 240.9117], [152.4849, 239.5417]],
	174: [[159.7497, 241.5575], [152.5311, 240.2035]],
	175: [[159.8271, 242.1372], [152.5795, 240.782]],
	176: [[159.8922, 242.6919], [152.6293, 241.3115]],
	177: [[159.9451, 243.2499], [152.6827, 241.8199]],
	178: [[159.9965, 243.7917], [152.747, 242.2981]],
	179: [[160.0518, 244.2739], [152.8211, 242.719]],
	180: [[160.1031, 244.6858], [152.8938, 243.0814]],
	181: [[160.0413, 245.2739], [152.8627, 243.6527]],
	182: [[159.9438, 245.8524], [152.7925, 244.2372]],
	183: [[159.8727, 246.2356], [152.7395, 244.6368]],
	184: [[159.8193, 246.4184], [152.6972, 244.8432]],
	185: [[159.7766, 246.399], [152.6608, 244.8516]],
	186: [[159.7403, 246.1826], [152.6276, 244.6638]],
	187: [[159.711, 245.8158], [152.5998, 244.3237]],
	188: [[159.6992, 245.3534], [152.5896, 243.8842]],
	189: [[159.707, 244.7922], [152.5995, 243.3423]],
	190: [[159.7287, 244.1161], [152.6236, 242.6818]],
	191: [[159.767, 243.3417], [152.664, 241.9192]],
	192: [[159.8331, 242.4387], [152.7316, 241.0252]],
	193: [[159.933, 241.3826], [152.8329, 239.9787]],
	194: [[160.0659, 240.2005], [152.9675, 238.8093]],
	195: [[160.237, 238.9215], [153.1404, 237.5458]],
	196: [[160.4506, 237.5763], [153.3558, 236.2188]],
	197: [[160.7121, 236.1558], [153.6187, 234.8187]],
	198: [[161.0258, 234.6468], [153.9335, 233.3324]],
	199: [[161.392, 233.0768], [154.3, 231.7868]],
	200: [[161.8082, 231.474], [154.7159, 230.2099]],
	201: [[162.2693, 229.8674], [155.1757, 228.6301]],
	202: [[162.7701, 228.2777], [155.6743, 227.0679]],
	203: [[163.3169, 226.6898], [156.2179, 225.5078]],
	204: [[163.9153, 225.0925], [156.8121, 223.9392]],
	205: [[164.5567, 223.5219], [157.4483, 222.3976]],
	206: [[165.2306, 222.0131], [158.1158, 220.9175]],
	207: [[165.9253, 220.5865], [158.8033, 219.5192]],
	208: [[166.628, 219.2603], [159.4979, 218.2203]],
	209: [[167.3249, 218.0499], [160.1862, 217.036]],
	210: [[168.002, 216.9683], [160.8541, 215.979]],
	211: [[168.6453, 216.0255], [161.4882, 215.059]],
	212: [[169.2414, 215.2292], [162.0751, 214.2835]],
	213: [[169.7777, 214.5848], [162.6025, 213.6579]],
	214: [[170.243, 214.0963], [163.0595, 213.1858]],
	215: [[170.6273, 213.7662], [163.4362, 212.8699]],
	216: [[170.9222, 213.5967], [163.7245, 212.7123]],
	217: [[171.1691, 213.5974], [163.9662, 212.7224]],
	218: [[171.3997, 213.7646], [164.193, 212.8965]],
	219: [[171.6038, 214.0481], [164.395, 213.1847]],
	220: [[171.7726, 214.3967], [164.5633, 213.5352]],
	221: [[171.8871, 214.7915], [164.6788, 213.9295]],
	222: [[171.9635, 215.1952], [164.7569, 214.3314]],
	223: [[172.0205, 215.5688], [164.8153, 214.7034]],
	224: [[172.0415, 215.8949], [164.8375, 215.028]],
	225: [[172.0095, 216.1566], [164.8062, 215.2884]],
	226: [[171.948, 216.3698], [164.745, 215.5006]],
	227: [[171.8923, 216.5623], [164.6895, 215.6922]],
	228: [[171.8432, 216.7337], [164.6404, 215.863]],
	229: [[171.8014, 216.8844], [164.5984, 216.0135]],
	230: [[171.7671, 217.0151], [164.5639, 216.1441]],
	231: [[171.7405, 217.127], [164.5367, 216.2563]],
	232: [[171.7212, 217.2219], [164.5167, 216.3516]],
	233: [[171.7085, 217.3015], [164.5033, 216.4318]],
	234: [[171.7018, 217.3682], [164.4956, 216.4995]],
	235: [[171.7001, 217.4248], [164.4929, 216.5571]],
	236: [[171.7021, 217.474], [164.4939, 216.6073]],
	237: [[171.7066, 217.5187], [164.4972, 216.6532]],
	238: [[171.712, 217.562], [164.5015, 216.6978]],
	239: [[171.7168, 217.6069], [164.5052, 216.744]],
	240: [[171.7196, 217.6565], [164.5069, 216.7949]],
	241: [[171.7187, 217.7315], [164.505, 216.8711]],
	242: [[171.7127, 217.849], [164.498, 216.9897]],
	243: [[171.7003, 218.0066], [164.4848, 217.1482]],
	244: [[171.6806, 218.2014], [164.4644, 217.3438]],
	245: [[171.6527, 218.4304], [164.436, 217.5734]],
	246: [[171.616, 218.6902], [164.3988, 217.8337]],
	247: [[171.5702, 218.9772], [164.3528, 218.1208]],
	248: [[171.5153, 219.2872], [164.2979, 218.4308]],
	249: [[171.4517, 219.6158], [164.2344, 218.7591]],
	250: [[171.3799, 219.959], [164.163, 219.1018]],
	251: [[171.301, 220.3118], [164.0845, 219.4538]],
	252: [[171.2222, 220.7024], [164.0063, 219.8434]],
	253: [[171.139, 221.1575], [163.9239, 220.2974]],
	254: [[171.0417, 221.6726], [163.8274, 220.8112]],
	255: [[170.9302, 222.3155], [163.717, 221.4526]],
	256: [[170.8122, 222.9233], [163.6, 222.0588]],
	257: [[170.6869, 223.4395], [163.4758, 222.5734]],
	258: [[170.5285, 223.9506], [163.3185, 223.0827]],
	259: [[170.3129, 224.4871], [163.1047, 223.6165]],
	260: [[170.018, 224.9354], [162.8126, 224.0602]],
	261: [[169.6451, 225.3034], [162.4436, 224.422]],
	262: [[169.1941, 225.6351], [161.9974, 224.7458]],
	263: [[168.7299, 225.6783], [161.5387, 224.7797]],
	264: [[168.2439, 225.5263], [161.0588, 224.6169]],
	265: [[167.7292, 225.2748], [160.5505, 224.3534]],
	266: [[167.1979, 225.0474], [160.026, 224.1126]],
	267: [[166.6545, 225.0115], [159.4896, 224.0621]],
	268: [[166.1067, 225.2611], [158.9488, 224.296]],
	269: [[165.562, 225.7987], [158.411, 224.8168]],
	270: [[165.0265, 226.6352], [157.8825, 225.6355]],
	271: [[164.5067, 227.7966], [157.3693, 226.7783]],
	272: [[164.0062, 229.195], [156.8752, 228.1573]],
	273: [[163.5184, 230.6502], [156.3935, 229.5925]],
	274: [[163.0464, 232.1283], [155.9272, 231.05]],
	275: [[162.5934, 233.5953], [155.4794, 232.496]],
	276: [[162.1616, 235.0165], [155.0524, 233.8958]],
	277: [[161.7535, 236.3567], [154.6485, 235.2145]],
	278: [[161.3707, 237.5802], [154.2694, 236.4163]],
	279: [[161.0152, 238.6746], [153.917, 237.4891]],
	280: [[160.6893, 239.7144], [153.5936, 238.5077]],
	281: [[160.3928, 240.7176], [153.299, 239.4898]],
	282: [[160.1249, 241.6945], [153.0325, 240.4461]],
	283: [[159.8772, 242.668], [152.7855, 241.3996]],
	284: [[159.6494, 243.6128], [152.5581, 242.3252]],
	285: [[159.4522, 244.4665], [152.3606, 243.1607]],
	286: [[159.2968, 245.1734], [152.2034, 243.8517]],
	287: [[159.1941, 245.6761], [152.0951, 244.342]],
	288: [[159.1421, 245.9659], [152.0326, 244.623]],
	289: [[159.1391, 246.0356], [152.0137, 244.6874]],
	290: [[159.1793, 245.8968], [152.0322, 244.5465]],
	291: [[159.2582, 245.5602], [152.0831, 244.2107]],
	292: [[159.3771, 245.0127], [152.168, 243.6661]],
	293: [[159.5426, 244.2793], [152.2934, 242.937]],
	294: [[159.7602, 243.3914], [152.4655, 242.0537]],
	295: [[160.0323, 242.3613], [152.687, 241.0276]],
	296: [[160.3505, 241.244], [152.95, 239.9117]],
	297: [[160.7163, 240.0906], [153.2567, 238.7557]],
	298: [[161.1386, 238.9122], [153.6173, 237.5693]],
	299: [[161.6134, 237.7188], [154.0285, 236.3618]],
	300: [[162.1049, 236.5981], [154.456, 235.2203]],
	301: [[162.6207, 235.53], [154.9083, 234.1247]],
	302: [[163.1598, 234.4838], [155.3856, 233.0441]],
	303: [[163.6803, 233.4451], [155.8458, 231.9673]],
	304: [[164.1568, 232.4668], [156.2641, 230.9498]],
	305: [[164.5717, 231.5997], [156.6227, 230.0444]],
	306: [[164.9124, 230.8818], [156.909, 229.2913]],
	307: [[165.1726, 230.3379], [157.1171, 228.7169]],
	308: [[165.3542, 229.9769], [157.2492, 228.3312]],
	309: [[165.4586, 229.8132], [157.3074, 228.1499]],
	310: [[165.4603, 229.9328], [157.2665, 228.266]],
	311: [[165.2008, 230.3297], [157.0173, 228.6909]],
	312: [[164.6764, 230.9984], [156.5663, 229.414]],
	313: [[164.1028, 231.8045], [156.0811, 230.2719]],
	314: [[163.4605, 232.7708], [155.5398, 231.287]],
	315: [[162.7735, 233.8704], [154.9648, 232.4279]],
	316: [[162.0787, 235.0586], [154.3905, 233.6462]],
	317: [[161.4167, 236.2605], [153.8524, 234.8649]],
	318: [[160.8103, 237.4288], [153.3687, 236.0375]],
	319: [[160.2673, 238.5511], [152.9449, 237.1537]],
	320: [[159.7946, 239.6156], [152.5852, 238.2043]],
	321: [[159.3983, 240.6116], [152.2935, 239.1811]],
	322: [[159.4115, 240.4566], [152.3068, 239.0269]],
	323: [[159.4301, 240.2744], [152.3255, 238.8453]],
	324: [[159.4533, 240.0684], [152.3488, 238.6399]],
	325: [[159.4802, 239.842], [152.3758, 238.4142]],
	326: [[159.51, 239.5989], [152.4058, 238.1721]],
	327: [[159.5417, 239.3423], [152.4377, 237.9169]],
	328: [[159.5743, 239.0759], [152.4707, 237.6524]],
	329: [[159.6068, 238.803], [152.5038, 237.3821]],
	330: [[159.6365, 238.5412], [152.534, 237.1233]],
	331: [[159.6599, 238.3126], [152.5579, 236.8978]],
	332: [[159.6748, 238.1282], [152.5733, 236.7164]],
	333: [[159.6789, 237.9987], [152.578, 236.59]],
	334: [[159.6694, 237.9395], [152.569, 236.5336]],
	335: [[159.6437, 237.9652], [152.5437, 236.562]],
	336: [[159.6028, 238.0732], [152.5032, 236.6726]],
	337: [[159.5494, 238.2504], [152.4502, 236.8522]],
	338: [[159.4971, 238.4926], [152.3936, 237.0971]],
	339: [[159.4587, 238.7865], [152.3424, 237.3951]],
	340: [[159.4349, 239.1164], [152.2981, 237.7304]],
	341: [[159.4255, 239.4749], [152.2615, 238.0954]],
	342: [[159.43, 239.8544], [152.233, 238.4824]],
	343: [[159.448, 240.2472], [152.2134, 238.8836]],
	344: [[159.479, 240.6456], [152.2029, 239.2911]],
	345: [[159.5227, 241.042], [152.2023, 239.6971]],
	346: [[159.5781, 241.4288], [152.2115, 240.0938]],
	347: [[159.6435, 241.799], [152.2297, 240.4741]],
	348: [[159.7161, 242.148], [152.2549, 240.8334]],
	349: [[159.7941, 242.4714], [152.2863, 241.1669]],
	350: [[159.8756, 242.7644], [152.3228, 241.4697]],
	351: [[159.9586, 243.0225], [152.3631, 241.737]],
	352: [[160.0409, 243.2411], [152.406, 241.9642]],
	353: [[160.1205, 243.4156], [152.4501, 242.1464]],
	354: [[160.1953, 243.5413], [152.4942, 242.2789]],
	355: [[160.2631, 243.6138], [152.5368, 242.3568]],
	356: [[160.3219, 243.6285], [152.5766, 242.3755]],
	357: [[160.3709, 243.5783], [152.6136, 242.3276]],
	358: [[160.4083, 243.4652], [152.6468, 242.2146]],
	359: [[160.4433, 243.2987], [152.6817, 242.047]],
	360: [[160.4869, 243.0888], [152.7251, 241.8354]],
	361: [[160.5394, 242.84], [152.7773, 241.5846]],
	362: [[160.6009, 242.5558], [152.8386, 241.2982]],
	363: [[160.6703, 242.2438], [152.9076, 240.9836]],
	364: [[160.7461, 241.9108], [152.9831, 240.6479]],
	365: [[160.827, 241.5643], [153.0636, 240.2985]],
	366: [[160.9112, 241.2113], [153.1475, 239.9426]],
	367: [[160.9973, 240.8588], [153.2332, 239.5872]],
	368: [[161.0833, 240.5139], [153.3188, 239.2395]],
	369: [[161.1675, 240.1836], [153.4026, 238.9065]],
	370: [[161.2408, 239.874], [153.4779, 238.5939]],
	371: [[161.2949, 239.5914], [153.5385, 238.3077]],
	372: [[161.2711, 239.5096], [153.5256, 238.2226]],
	373: [[161.2409, 239.4058], [153.5101, 238.1146]],
	374: [[161.2047, 239.2824], [153.4921, 237.9862]],
	375: [[161.1629, 239.1414], [153.4716, 237.8395]],
	376: [[161.1155, 238.985], [153.4485, 237.6772]],
	377: [[161.0627, 238.8153], [153.4226, 237.5016]],
	378: [[161.0046, 238.6345], [153.3939, 237.315]],
	379: [[160.9414, 238.4447], [153.3619, 237.1197]],
	380: [[160.8712, 238.2619], [153.3247, 236.9317]],
	381: [[160.7918, 238.107], [153.2796, 236.7717]],
	382: [[160.7022, 237.9897], [153.2251, 236.6491]],
	383: [[160.6014, 237.9192], [153.1601, 236.5736]],
	384: [[160.4878, 237.9095], [153.0825, 236.559]],
	385: [[160.3602, 237.974], [152.9907, 236.6188]],
	386: [[160.2208, 238.1088], [152.8865, 236.7491]],
	387: [[160.0737, 238.2995], [152.7737, 236.9356]],
	388: [[159.9218, 238.539], [152.6548, 237.1713]],
	389: [[159.768, 238.8203], [152.5323, 237.4491]],
	390: [[159.6153, 239.1362], [152.4088, 237.7619]],
	391: [[159.4667, 239.4794], [152.2867, 238.1026]],
	392: [[159.3249, 239.8429], [152.1686, 238.4641]],
	393: [[159.1928, 240.2193], [152.0568, 238.839]],
	394: [[159.073, 240.6015], [151.9536, 239.2204]],
	395: [[158.9684, 240.9821], [151.8613, 239.6007]],
	396: [[158.8812, 241.3537], [151.782, 239.9729]],
	397: [[158.8131, 241.7101], [151.7166, 240.3305]],
	398: [[158.7573, 242.046], [151.6611, 240.668]],
	399: [[158.708, 242.3566], [151.612, 240.98]],
	400: [[158.6655, 242.6373], [151.5696, 241.2621]],
	401: [[158.63, 242.8838], [151.5344, 241.5097]],
	402: [[158.6021, 243.0916], [151.5065, 241.7187]],
	403: [[158.5818, 243.2565], [151.4863, 241.8844]],
	404: [[158.5694, 243.3739], [151.474, 242.0026]],
	405: [[158.5653, 243.4396], [151.47, 242.0687]],
	406: [[158.5696, 243.4492], [151.4743, 242.0785]],
	407: [[158.584, 243.3957], [151.4887, 242.025]],
	408: [[158.6089, 243.2814], [151.5136, 241.91]],
	409: [[158.6432, 243.1149], [151.5477, 241.7422]],
	410: [[158.6857, 242.9048], [151.59, 241.5305]],
	411: [[158.7368, 242.6558], [151.6408, 241.2795]],
	412: [[158.7967, 242.3714], [151.7005, 240.9928]],
	413: [[158.8644, 242.0591], [151.7678, 240.678]],
	414: [[158.9384, 241.7259], [151.8414, 240.342]],
	415: [[159.0173, 241.3791], [151.9199, 239.9924]],
	416: [[159.0997, 241.0257], [152.0019, 239.6361]],
	417: [[159.184, 240.673], [152.0857, 239.2805]],
	418: [[159.2683, 240.3278], [152.1696, 238.9325]],
	419: [[159.3507, 239.9973], [152.2516, 238.5992]],
	420: [[159.4295, 239.6881], [152.33, 238.2876]]
}
var wolf: Array[Texture2D] = []
const INFO := preload(DIR+"information.webp")
const FONT := preload("res://assets/fonts/DoHyeon-Regular.ttf")
# Center of each airborne sprite relative to the hill, sampled from the Blender camera.
const STONES := ["next_01","locked_02","locked_03","locked_04","boss_mid_05","locked_06","locked_07","locked_08","locked_09","boss_final_10"]
const LAND := 71.0/30.0
var notice_time := 0.0
var elapsed := 0.0
var frame := -1
var rocks: Array[AtlasTexture] = []
const Meadow := preload("res://scripts/hunt_stage_selection.gd")
var shadow := GradientTexture2D.new()
var panel := preload("res://scripts/meadow_info.gd").new()
var reveal := ShaderMaterial.new()
var info_hidden := false
var opacity := 1.0
var padlock: AtlasTexture
var sparrow: AtlasTexture

func _ink(texture: Texture2D) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(texture.get_image().get_used_rect())
	return atlas

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	for stone in STONES:
		rocks.append(_ink(load(UI+"stages/"+stone+".png")))
	padlock = _ink(preload(UI+"selector/lock_silver.png"))
	sparrow = _ink(preload(UI+"selector/sparrow_source_rgba.png"))

	landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	landscape.show_behind_parent = true
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.shader = preload(DIR+"ambient.gdshader")
	landscape.material = wind
	add_child(landscape)
	add_child(wildlife)
	coat.show_behind_parent=true
	coat.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	coat.mouse_filter=Control.MOUSE_FILTER_IGNORE
	coat.material=ShaderMaterial.new()
	coat.material.shader=preload(DIR+"coat.gdshader")
	coat.material.set_shader_parameter("animal",2)
	coat.material.set_shader_parameter("rows",8.)
	coat.texture=wolf_cell
	wolf_cell.filter_clip=true
	add_child(coat)
	# Keep the painted rock fixed. Only the transparent carving bends.
	var carving := preload(DIR+"whale.png")
	wind.set_shader_parameter("carving",carving)
	whale.texture = carving
	whale.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	whale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tail := ShaderMaterial.new()
	tail.shader = preload(DIR+"tail.gdshader")
	whale.material = tail
	landscape.add_child(whale)
	whale.anchor_left = 560./2000.
	whale.anchor_top = 200./720.
	whale.anchor_right = 820./2000.
	whale.anchor_bottom = 300./720.
	shadow.gradient = Gradient.new()
	shadow.gradient.colors = PackedColorArray([Color(.1,.06,.02,.48),Color(.12,.07,.02,0)])
	shadow.width = 192
	shadow.height = 32
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2(.5,.5)
	shadow.fill_to = Vector2(1,.5)
	add_child(panel)
	panel.enable_reveal()
	_setup_replay()
	resized.connect(_layout_panel)
	_show_chapter(maxi(1,floori((get_parent().app.chapter_one_story_number(get_parent().app.hunt_stage)-1)/10.)))

func _layout_panel() -> void:
	if landscape.texture:
		# Keep the artwork covering the full viewport when HUD scaling is width-limited.
		var original:=landscape.texture.get_size()
		var cover:=maxf(size.x/original.x,size.y/original.y)
		landscape.size=original*(cover if chapter>=4 else maxf(cover,_scale()))
		landscape.position = (size-landscape.size)*.5
	var unit := _scale()
	replay.scale=Vector2.ONE*unit
	replay.position=size*.5-Vector2(replay.size.x*.5,252.)*unit
	var extent:=panel.size*.79
	panel.scale=Vector2.ONE*unit*.79
	var shift:=minf(88.,maxf(0.,size.x*.5/maxf(unit,.001)-extent.x*.5-24.))
	if chapter==5:shift=0.
	panel.position = size*.5-Vector2(extent.x*.5+shift,360-_panel_bottom()+extent.y)*unit

func _panel_bottom() -> float:
	return 534.-float(Meadow.STONE_WIDTHS[4])*_stone_unit()*rocks[4].get_height()/rocks[4].get_width()-11.-50.

func _stone_unit() -> float:
	return minf(720./Meadow.DESIGN.y,(size.x/_scale()-92.)/Meadow.DESIGN.x) if _scale()>0 else .7

func _eye(edge:float) -> Rect2:
	return Rect2(edge-212,26,69,60)

func _show_chapter(index: int) -> void:
	if index == 0:
		dismissed.emit()
		return
	if index < 0 or index >= CHAPTERS.size(): return
	if index>=BACKGROUNDS.size() or not ResourceLoader.exists(DIR+BACKGROUNDS[index]):return
	chapter = index
	coat.hide()
	wolf_cell.atlas=null
	if index>=4:wildlife.stop()
	else:wildlife.configure(index+1)
	landscape.material=null if index>=4 else wind
	whale.visible = chapter == 3
	notice_time = 0.0
	landscape.texture = load(DIR+BACKGROUNDS[index])
	wind.set_shader_parameter("chapter",index)
	wolf.clear()
	if boss:
		remove_child(boss)
		boss.queue_free()
		boss=null
	if index == 1:
		for n in 4: wolf.append(load(DIR+"wolf%d.webp"%n))
	elif index<4:
		boss=preload("res://scripts/chapter_boss_arrival.gd").new()
		boss.configure(index==3)
		add_child(boss)
		boss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elapsed = 0.0
	frame = -1
	info_hidden = false
	opacity = 1.
	panel.visible = true
	wins=get_parent().app.chapter_one_story_completions()
	progress_slot=0
	for j in 10:
		var n:=chapter*10+j+1
		if n<=Catalog.ALL_KEYS.size() and get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(n)) and not wins.get(Catalog.ALL_KEYS[n-1],false):
			progress_slot=j+1
			break
	var current:int=get_parent().app.chapter_one_story_number(get_parent().app.hunt_stage)
	selected=1
	if current>chapter*10 and current<=chapter*10+10:selected=current-chapter*10
	else:
		while selected<mini(10,Catalog.ALL_KEYS.size()-chapter*10) and wins.get(Catalog.ALL_KEYS[chapter*10+selected-1],false):selected+=1
	replay.visible=chapter<=5 and _can_view_intro()
	if _can_view_intro():get_parent().app.warm_hunt_resources(Catalog.route_id(chapter*10+selected))
	_refresh_info()
	panel.set_reveal(opacity)
	_layout_panel()
	set_process(true)
	queue_redraw()
	_offer_intro.call_deferred(index)

func _process(delta: float) -> void:
	var active:bool=get_parent().app.application_active
	wildlife.pause(not active)
	if not active:return
	if notice_time > 0:
		notice_time = maxf(0.0,notice_time-delta)
		queue_redraw()
	elapsed += delta
	if chapter<4:wildlife.advance(elapsed)
	panel.modulate.a=1.
	if chapter != 1:
		var tick := floori(elapsed*30.)
		if frame != tick and boss:
			boss.clock=tick
			boss.queue_redraw()
		if frame != tick:
			frame = tick
			queue_redraw()
		return
	var target := 0. if info_hidden else 1.
	if opacity != target:
		opacity = move_toward(opacity,target,delta/Meadow.INFO_FADE_SECONDS)
		queue_redraw()
		panel.visible = opacity>0.
		panel.set_reveal(opacity)
	var next := int(elapsed*30.0)-17 if elapsed < LAND else 54+floori((elapsed-LAND)*15.0+0.000001)%150
	if next != frame:
		frame = next
		queue_redraw()

func _scale() -> float:
	return minf(size.y/720.0,size.x/954.0)

func _gui_input(event: InputEvent) -> void:
	var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not mouse and not event is InputEventScreenTouch: return
	accept_event()
	if not event.pressed or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if is_instance_valid(get_parent().app.era_view) or has_node("ForestFilm") or get_parent().app.modal or get_parent().app.hunt_preparing:return
	wildlife.activity()
	var point: Vector2 = (event.position-size*.5)/_scale()+Vector2(0,360)
	var edge := minf(950,size.x*.5/_scale())
	if Rect2(-214,589,189,69).has_point(point) and (not _can_view_intro() or not get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected))):return
	if Rect2(-4,589,219,69).has_point(point) and not _can_view_intro():return
	for j in stones.size():
		if stones[j].has_point(point) and not get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+j+1)):return
	if boss and elapsed < BOSS_LAND:
		elapsed=BOSS_LAND
		wildlife.skip(elapsed)
		boss.clock=63
		boss.queue_redraw()
		if point.y>=105 and (point.y<=400 or point.y>658):return
	if chapter<4 and not boss and elapsed < LAND:
		elapsed = LAND
		wildlife.skip(elapsed)
		frame = 54
		queue_redraw()
		if point.y>=105 and (point.y<=400 or point.y>658):return
	if _eye(edge).has_point(point):
		info_hidden = not info_hidden
		panel.visible=not info_hidden
		queue_redraw()
	elif point.y < 105:
		if point.x < -edge+105:
			dismissed.emit()
		elif absf(point.x+160)<36:
			_show_chapter(chapter-1)
		elif point.x > edge-142:
			rules_requested.emit()
		elif absf(point.x-160)<36:
			_show_chapter(chapter+1)
	elif _can_view_intro() and Rect2(-4,589,219,69).has_point(point):
		if not get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+selected)):return
		_choose(selected)
		if chapter==5:
			_prepare_six.call_deferred()
		else:get_parent().app.prepare_selected_hunt()
	elif _can_view_intro() and Rect2(-214,589,189,69).has_point(point) and get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected)):
		_choose(selected)
		get_parent().app.open_hunt_power_settings()
	elif point.y>400 and point.y<556:
		for j in stones.size():
			if stones[j].has_point(point):
				_choose(j+1)
				return

func _status() -> String:
	if chapter==5:return get_parent().app.chapter_six_lock()
	if notice_time>0.:return notice
	return "" if _can_view_intro() else "%d-10 승리 후 열려요."%chapter

func _text(value: String, x: float, y: float, px: int, color: Color, border := 2) -> void:
	var at := Vector2(x-FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
	if border:
		draw_string(FONT,at+Vector2(0,2),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(.08,.05,.02,.9*color.a))
		draw_string_outline(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,border,Color(.12,.075,.04,color.a))
	draw_string(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _forest_air() -> void:
	# Keep drifting pollen behind the HUD. Only the forest needs continuous redraws.
	for n in 42:
		var x := fposmod(n*223.27,1560.)-780.+10.*sin(elapsed*.54+n)
		var y := fposmod(37.1*n-elapsed*7.2,360.)
		var alpha := .56*pow(sin(elapsed*.75+n),4)*sin(PI*y/360.)
		draw_circle(Vector2(x,y+110),1.1,Color(1,.96,.68,alpha),true,-1,true)
	for n in 5:
		var u := fposmod(elapsed-n*2.6,13.)/6.2
		if u>=1.: continue
		var pos := Vector2([-310,188,-584,322,-229][n]+42*sin(10*u+n)+30*u,94+352*u+7*sin(21*u))
		var v := Vector2.from_angle(n+4*u+sin(17*u))*5.7
		var side := v.orthogonal()*.4*cos(20*u)
		if side.length()<.2: continue
		draw_colored_polygon(PackedVector2Array([pos-v,pos-side,pos+v,pos+side]),Color(.88,.8,.27,.78*sin(PI*u)))

func _hillside() -> void:
	# Sun glints stay inside the water, in background coordinates.
	var lake := chapter == 2
	var center := Vector2(-127,412) if lake else Vector2(-148,468)
	for i in (30 if lake else 12):
		var phase := fposmod(elapsed*(.35+.04*(i%5))+i*.618,1.)
		var pos := center+Vector2(sin(47.*i)*(106. if lake else 33.),cos(23.*i)*(29. if lake else 12.)+phase*4.)
		var half_width := Vector2(1.+(i%8)*sin(PI*phase),0)
		var light := Color("dcfffa") if lake else Color("ffdf93")
		light.a = .7*pow(sin(PI*phase),3)
		draw_line(pos-half_width,pos+half_width,light,1.5,true)
	for i in 32:
		var t := fposmod(elapsed*.12+i*.618,1.)
		var pos := Vector2(fposmod(i*237.,1400.)-700.+54.*t,476.-t*206.+sin(i*2.+t*7.)*12.)
		draw_circle(pos,1.4,Color(1,.91,.54,.65*sin(PI*t)),true,-1,true)
	# A small flock at different depths, away from the chapter title.
	for i in 4:
		var x := fposmod(elapsed*36.+222.,2260.)-680.-i*26.
		var pos := Vector2(x,138.+14.*sin(x*.012)+[0,10,-5,19][i])
		var wing := Vector2(6.,-2.+3.*sin(elapsed*6.+i))
		var ink := Color(.11,.16,.19,.58)
		draw_line(pos,pos+wing,ink,1.65,true)
		draw_line(pos,pos+Vector2(-wing.x,wing.y),ink,1.65,true)

func _shade(at:Vector2,extent:Vector2) -> void:
	draw_texture_rect(shadow,Rect2(at-extent*.5,extent),false)

func _draw() -> void:
	var factor := _scale()
	if factor <= 0 or landscape.texture == null: return
	draw_set_transform(size*.5-Vector2(0,360)*factor,0,Vector2.ONE*factor)
	var edge := minf(950,size.x*.5/factor)
	if chapter==4:
		var x5:=minf(edge-100.,landscape.size.x*.273/factor)
		draw_set_transform(size*.5+Vector2(x5,86)*factor,0,Vector2(factor,factor*.22))
		draw_circle(Vector2.ZERO,74,Color(.15,.07,.03,.32))
		draw_set_transform(size*.5-Vector2(0,360)*factor,0,Vector2.ONE*factor)
		draw_texture_rect(preload("res://assets/ui/river5/Chief.png"),Rect2(x5-143,170,286,286),false)
		var crest:=Vector2(x5,150.)
		var nameplate:=StyleBoxFlat.new()
		nameplate.bg_color=Color("112732e6")
		nameplate.border_color=Color("c9a268")
		nameplate.set_border_width_all(1)
		nameplate.set_corner_radius_all(16)
		draw_style_box(nameplate,Rect2(crest-Vector2(79,17),Vector2(158,34)))
		_text("5-10   ·   부족장",crest.x,crest.y,17,Color("ffe3a6"),0)
	elif chapter == 1: _forest_air()
	elif chapter<4: _hillside()
	if chapter == 1 and frame >= 0:
		var impact := (elapsed-1.2)/.52
		if impact>0. and impact<1.:
			for i in 11:
				var dust := Vector2(342.+(i-5)*(7.+impact*13.),406.-impact*(7.+(i%4)*5.))
				draw_circle(dust,(3.+i%3)*(1.+impact),Color(.96,.84,.54,.34*sin(PI*impact)),true,-1,true)
		var t:=frame+17 if frame<54 else 71+2*(frame-54)
		var k:=float(frame) if frame<24 else (24.+18.*pow((frame-24.)/30.,1.38) if frame<54 else 42.)
		var dy:=lerpf(WOLF_OFFSETS.get(int(k),0.),WOLF_OFFSETS.get(int(k)+1,0.),k-int(k))
		var pos:=Vector2(352.+dy*120.*1.152*.686+maxf(0.,17.-k)*maxf(0.,17.-k)*(minf(edge,780.)-438.)/289.,250.-dy*120.*1.152*.126)
		wolf_cell.atlas=wolf[frame/56]
		wolf_cell.region=Rect2(frame%7*360,frame%56/7*300,360,300)
		coat.show()
		var dims:=Vector2(442,442.*400./480.)
		coat.size=dims*factor
		coat.position=size*.5+(pos-Vector2(0,360)-dims*.5)*factor
		var moon:=smoothstep(185.,205.,t)*(1.-smoothstep(238.,262.,t))
		coat.material.set_shader_parameter("moon",moon)
		var ground:=smoothstep(8.,23.,k)
		draw_texture_rect(shadow,Rect2(257+maxf(0.,20.-k)*9,389,205,37),false,Color(1,1,1,ground))
		draw_texture_rect(shadow,Rect2(289,395,153,22),false,Color(1,1,1,ground*.79))
		for pad in [Vector3(-71,410,21),Vector3(-34,417,20),Vector3(11,394,24),Vector3(54,401,23)]:
			draw_texture_rect(shadow,Rect2(352+pad.x-17,pad.y-4,34,10),false,Color(1,1,1,smoothstep(pad.z-4,pad.z,k)))
		for i in 13:
			var a=fposmod((t-185.)/72.+i*.371,1.)
			draw_circle(Vector2(352+sin(i*17.)*89+11*sin(a*4+i),399-155*a),1.45,Color(.8,.96,1.,moon*.75*pow(sin(PI*a),2)),true,-1,true)
		var blink:=0.
		for n in [82,146,185,304,379]:blink=maxf(blink,smoothstep(n-2,n,t)*(1.-smoothstep(n+1,n+4,t)))
		for eye in WOLF_EYES.get(t,[]):
			var ep=pos-dims*.5+Vector2(eye[0],eye[1])*442./480.
			draw_circle(ep,1.35,Color(1,.78,.28,.8*moon),true,-1,true)
			draw_line(ep-Vector2(2,0),ep+Vector2(2,0),Color(.19,.14,.12,blink),2.,true)
	var cream := Color("fff0d7")
	draw_texture_rect(preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(-edge+26,30,55,55),false)
	draw_texture_rect(preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(edge-134,37,108,38),false)
	_text("규칙",edge-80,56,18,cream)
	_shade(Vector2(0,56),Vector2(515,109))
	for direction in [-1,1]:
		if direction<0 or (chapter+1<mini(CHAPTERS.size(),BACKGROUNDS.size()) and ResourceLoader.exists(DIR+BACKGROUNDS[chapter+1])):
			var pos:=Vector2(direction*160,53)
			draw_circle(pos,17,Color("0c1a30cc"),true,-1,true)
			draw_arc(pos,17,0.,TAU,48,Color("bcd5f0ca"),1.15,true)
			draw_polyline(PackedVector2Array([pos+Vector2(-3*direction,-7),pos+Vector2(4*direction,0),pos+Vector2(-3*direction,7)]),Color("f1f6ff"),2.2,true)
	_text("제%d장 %s"%[chapter+1,CHAPTERS[chapter]],0,48,21 if chapter<=3 else 24,cream)
	if chapter<=3:_text(preload("res://scripts/dawn158.gd").PLACES[chapter],0,74,16,cream)

	draw_line(Vector2(-206,87),Vector2(206,87),Color("dbc679"),1)
	stones.clear()
	if chapter >= 1:
		draw_texture_rect(Meadow.EYE_CLOSED if info_hidden else Meadow.EYE_OPEN,_eye(edge).grow_individual(-9,-12,-9,-12),false)
	var unit := _stone_unit()
	var x := -(.5*float(Meadow.STONE_WIDTHS.reduce(func(a,b):return a+b))+4.5*Meadow.STONE_GAP)*unit
	var tint := cream.lerp(Color("ffda88"),smoothstep(0.,.25,notice_time))
	tint.a = smoothstep(0.,.22,notice_time) if notice_time>0. else opacity
	var line := _panel_bottom()+21.
	var message:=_status()
	if not message.is_empty() and tint.a>0.:
		var half:=FONT.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5+18.
		var ink:=Color("0a1930")
		ink.a=.91*tint.a
		draw_colored_polygon(PackedVector2Array([Vector2(-half-8,line),Vector2(-half,line-16),Vector2(half,line-16),Vector2(half+8,line),Vector2(half,line+16),Vector2(-half,line+16)]),ink)
		_text(message,0,line,19,tint,0)
	if chapter==5:x=-.5*Meadow.STONE_WIDTHS[0]*unit
	for j in mini(10,Catalog.ALL_KEYS.size()-chapter*10):
		var boss := j==4 or j==9
		var width:float = Meadow.STONE_WIDTHS[j]*unit
		var height := (112. if j==9 else 79. if j==4 else 75.)*unit
		var rect := Rect2(x,534.-height,width,height)
		stones.append(rect.grow(4.))
		var cx := rect.get_center().x
		x += width+Meadow.STONE_GAP*unit
		_shade(Vector2(cx,534),Vector2(width*1.32,width*.22))
		var available:bool=get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+j+1))
		var chosen:bool=j+1==selected and _can_view_intro() and available
		draw_texture_rect(Luxe.rock(j+1,chosen,available),rect,false)
		if j+1==progress_slot and not chosen and available and _can_view_intro():
			draw_texture_rect(Luxe.rock(j+1,false,true,true),rect,false,Color(1,1,1,Luxe.pulse(elapsed,get_parent().static_motion)))
		Luxe.legend(self,rect,j+1,available)
		if chosen:
			draw_texture_rect(sparrow,Rect2(cx-20,rect.position.y-18,35,25),false)
		elif not available:
			draw_texture_rect(Luxe.lock_icon(),Rect2(cx-11,rect.position.y-14,22,22),false)
		preload("res://scripts/stage_marks.gd").paint(self,Vector2(cx,534),get_parent().app.model.state,chapter*10+j+1)
	var centers=[]
	for tile in stones:centers.append(Vector2(tile.get_center().x,534))
	if centers.size()==10:preload("res://scripts/stage_marks.gd").scope(self,centers,get_parent().app.model.state,chapter+1)
	_shade(Vector2(-120,655),Vector2(213,26))
	_shade(Vector2(104,655),Vector2(245,26))
	var auto_ok:bool=_can_view_intro() and get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected))
	Luxe.button(self,Rect2(-214,589,189,69),false,auto_ok)
	Luxe.button(self,Rect2(-4,589,219,69),true,_can_view_intro(),get_parent().app.hunt_retry_visible(Catalog.route_id(chapter*10+selected)))

func _play_entry()->void:
	var app = get_parent().app
	if chapter>5 or not _can_view_intro() or app.modal or app.hunt_preparing or has_node("ForestFilm"):return
	replay.release_focus()
	wildlife.activity()
	if chapter<=3:
		await app.show_clips(["title"+str(chapter+1)])
		if not is_inside_tree():return
	var film = Film.new()
	film.name = "ForestFilm"
	film.app = app
	film.chapter_number = chapter + 1
	add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _prepare_six()->void:
	if not is_inside_tree() or chapter!=5:return
	var owner_app=get_parent().app
	if owner_app.screen=="hunt_select" and owner_app.hunt_stage==151 and owner_app.application_active:
		owner_app.prepare_selected_hunt()
