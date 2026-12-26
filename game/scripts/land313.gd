extends RefCounted
# Same origins as VillageBounds.ORIGINS. Only load art used by the current settlement.
const ROOT="res://village313/"
var cache={}
var id:int
const frames=[
 {
  "id": "Jeongok",
  "name": "전곡리",
  "regions_xywh": [
   [
    85,
    168,
    458,
    369
   ],
   [
    673,
    114,
    494,
    431
   ],
   [
    40,
    711,
    555,
    512
   ],
   [
    641,
    641,
    575,
    585
   ]
  ],
  "levels": [
   1,
   2,
   3,
   4
  ],
  "anchor": [
   0.5,
   1
  ]
 },
 {
  "id": "Amsa",
  "name": "암사동",
  "regions_xywh": [
   [
    145,
    262,
    223,
    214
   ],
   [
    141,
    248,
    230,
    229
   ],
   [
    139,
    231,
    235,
    249
   ],
   [
    135,
    214,
    242,
    273
   ]
  ],
  "levels": [
   1,
   2,
   3,
   4
  ],
  "anchor": [
   0.5,
   1
  ]
 },
 {
  "id": "Dongsam",
  "name": "동삼동",
  "regions_xywh": [
   [
    81,
    178,
    467,
    364
   ],
   [
    681,
    139,
    500,
    407
   ],
   [
    49,
    719,
    529,
    468
   ],
   [
    641,
    662,
    570,
    530
   ]
  ],
  "levels": [
   1,
   2,
   3,
   4
  ],
  "anchor": [
   0.5,
   1
  ]
 }
]
const data310={
 "hut": [
  [
   78,
   143,
   282,
   254,
   1,
   34152,
   1774,
   887
  ],
  [
   493,
   129,
   343,
   261,
   1,
   53829,
   1774,
   887
  ],
  [
   940,
   87,
   336,
   309,
   1,
   64267,
   1774,
   887
  ],
  [
   1363,
   51,
   382,
   347,
   1,
   86832,
   1774,
   887
  ],
  [
   80,
   567,
   280,
   256,
   1,
   36117,
   1774,
   887
  ],
  [
   483,
   556,
   340,
   276,
   1,
   58128,
   1774,
   887
  ],
  [
   930,
   528,
   346,
   296,
   1,
   67963,
   1774,
   887
  ],
  [
   1360,
   497,
   386,
   330,
   1,
   88454,
   1774,
   887
  ]
 ],
 "farm": [
  [
   38,
   131,
   369,
   223,
   1,
   39500,
   1774,
   887
  ],
  [
   477,
   120,
   375,
   242,
   1,
   45886,
   1774,
   887
  ],
  [
   917,
   92,
   381,
   275,
   1,
   55188,
   1774,
   887
  ],
  [
   1354,
   61,
   392,
   314,
   1,
   71208,
   1774,
   887
  ],
  [
   39,
   576,
   366,
   218,
   2,
   37345,
   1774,
   887
  ],
  [
   475,
   566,
   384,
   237,
   1,
   45553,
   1774,
   887
  ],
  [
   922,
   512,
   368,
   302,
   1,
   59837,
   1774,
   887
  ],
  [
   1359,
   496,
   383,
   323,
   1,
   73925,
   1774,
   887
  ]
 ],
 "hearth": [
  [
   95,
   107,
   265,
   233,
   1,
   32971,
   1774,
   887
  ],
  [
   510,
   91,
   326,
   278,
   1,
   51564,
   1774,
   887
  ],
  [
   939,
   67,
   324,
   315,
   1,
   61600,
   1774,
   887
  ],
  [
   1379,
   22,
   341,
   360,
   0,
   66423,
   1774,
   887
  ],
  [
   97,
   553,
   259,
   216,
   1,
   29628,
   1774,
   887
  ],
  [
   495,
   538,
   348,
   271,
   1,
   50351,
   1774,
   887
  ],
  [
   923,
   520,
   349,
   267,
   1,
   59115,
   1774,
   887
  ],
  [
   1358,
   451,
   378,
   375,
   0,
   71391,
   1774,
   887
  ]
 ],
 "stone_store": [
  [
   63,
   107,
   322,
   268,
   1,
   54935,
   1774,
   887
  ],
  [
   491,
   77,
   355,
   305,
   1,
   69229,
   1774,
   887
  ],
  [
   921,
   72,
   375,
   311,
   1,
   77532,
   1774,
   887
  ],
  [
   1363,
   68,
   381,
   317,
   1,
   80621,
   1774,
   887
  ],
  [
   52,
   535,
   345,
   278,
   1,
   59152,
   1774,
   887
  ],
  [
   481,
   522,
   358,
   293,
   1,
   73020,
   1774,
   887
  ],
  [
   917,
   516,
   366,
   297,
   1,
   69581,
   1774,
   887
  ],
  [
   1352,
   507,
   404,
   321,
   1,
   85411,
   1774,
   887
  ]
 ],
 "wood_store": [
  [
   57,
   134,
   321,
   258,
   1,
   44317,
   1774,
   887
  ],
  [
   492,
   95,
   349,
   300,
   1,
   71899,
   1774,
   887
  ],
  [
   926,
   64,
   369,
   342,
   1,
   84070,
   1774,
   887
  ],
  [
   1365,
   60,
   377,
   351,
   1,
   95385,
   1774,
   887
  ],
  [
   56,
   601,
   305,
   241,
   1,
   37717,
   1774,
   887
  ],
  [
   493,
   552,
   342,
   296,
   1,
   68494,
   1774,
   887
  ],
  [
   922,
   500,
   366,
   360,
   1,
   86674,
   1774,
   887
  ],
  [
   1365,
   484,
   384,
   379,
   1,
   106155,
   1774,
   887
  ]
 ],
 "shrine": [
  [
   62,
   92,
   318,
   299,
   1,
   58448,
   1774,
   887
  ],
  [
   500,
   72,
   327,
   334,
   1,
   69796,
   1774,
   887
  ],
  [
   931,
   67,
   352,
   342,
   1,
   85762,
   1774,
   887
  ],
  [
   1373,
   30,
   361,
   387,
   1,
   99349,
   1774,
   887
  ],
  [
   53,
   527,
   328,
   310,
   1,
   64366,
   1774,
   887
  ],
  [
   490,
   511,
   343,
   331,
   1,
   72914,
   1774,
   887
  ],
  [
   907,
   511,
   395,
   330,
   1,
   91481,
   1774,
   887
  ],
  [
   1358,
   471,
   385,
   388,
   1,
   106798,
   1774,
   887
  ]
 ],
 "training": [
  [
   106,
   61,
   230,
   360,
   1,
   41660,
   1774,
   887
  ],
  [
   539,
   55,
   250,
   365,
   1,
   50122,
   1774,
   887
  ],
  [
   919,
   49,
   350,
   371,
   1,
   70002,
   1774,
   887
  ],
  [
   1350,
   20,
   400,
   409,
   1,
   109400,
   1774,
   887
  ],
  [
   106,
   503,
   230,
   362,
   1,
   41926,
   1774,
   887
  ],
  [
   539,
   498,
   250,
   367,
   2,
   51414,
   1774,
   887
  ],
  [
   919,
   493,
   351,
   371,
   2,
   70219,
   1774,
   887
  ],
  [
   1348,
   470,
   405,
   402,
   2,
   112573,
   1774,
   887
  ]
 ],
 "outpost": [
  [
   87,
   171,
   278,
   179,
   1,
   32042,
   1774,
   887
  ],
  [
   535,
   126,
   268,
   269,
   0,
   41113,
   1774,
   887
  ],
  [
   984,
   45,
   257,
   361,
   1,
   56139,
   1774,
   887
  ],
  [
   1399,
   10,
   285,
   398,
   0,
   69303,
   1774,
   887
  ],
  [
   87,
   621,
   278,
   174,
   1,
   31412,
   1774,
   887
  ],
  [
   536,
   564,
   268,
   272,
   0,
   41078,
   1774,
   887
  ],
  [
   983,
   484,
   259,
   363,
   1,
   56186,
   1774,
   887
  ],
  [
   1381,
   451,
   313,
   403,
   1,
   73946,
   1774,
   887
  ]
 ]
}
func _init(index:int):
 id=index
func art(key:String)->Texture2D:
 if not cache.has(key):
  cache[key]=load(ROOT+key+".png")
 return cache[key]

# Match visible area of harvest trees to Amsa. Order follows ORIGINS, then shared.
const HARVEST_TREE_SCALE := [1.054, 1.0, 1.098, 1.0]
const HARVEST_TREE_ZOOM := 1.10
func resources(w):
 var trees=art("trees")
 var halfsize=trees.get_width()*.5
 for key in w.art_nodes:
  var icon=w.art_nodes[key].get_child(0)
  if icon.has_meta("origin313"):continue
  icon.set_meta("origin313",id)
  if "wood" not in key:
   icon.self_modulate=[Color(.76,.77,.81),Color.WHITE,Color(.92,.92,.97)][id]
   continue
  var span=icon.texture.get_width()*icon.scale.x
  var tree_id=3 if (key=="wood_1" or key=="edge_wood_2" or key=="wood_edge_3") else id
  var region=AtlasTexture.new()
  region.atlas=trees
  region.region=Rect2(halfsize*(tree_id%2)+3,halfsize*floor(tree_id/2.)+3,halfsize-6,halfsize*.904)
  region.filter_clip=true
  icon.texture=region
  icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  icon.scale=Vector2.ONE*span/region.get_width()*HARVEST_TREE_SCALE[tree_id]*HARVEST_TREE_ZOOM
  icon.flip_h=key.ends_with("2") or key.ends_with("5")
  icon.position.y=-region.get_height()*.48*icon.scale.y

func paint(w):
 var trees=art("trees")
 var halfsize=trees.get_width()*.5
 for node in w.get_children():
  if "Cloud" in node.name or node.name in ["NorthernMountains","OuterFogDecorations"]:node.hide()
 var fog=w.boundary_fog.material
 fog.shader=preload("res://village313/fog.gdshader")
 var grove=Node2D.new()
 grove.z_index=-9
 w.add_child(grove)
 var rng=RandomNumberGenerator.new()
 rng.seed=39
 for anchor in [Vector2(-887,215),Vector2(-859,408),Vector2(-879,920),Vector2(-823,1544),Vector2(3290,831),Vector2(3309,984),Vector2(3242,1500),Vector2(-520,1860),Vector2(77,1933),Vector2(224,1926),Vector2(1966,1923),Vector2(2707,1864),Vector2(2912,1835)]:
  var row=[]
  for k in 6:
   var at=anchor+Vector2(rng.randf_range(-204,204),rng.randf_range(-102,90))
   if VillageBounds.WORLD_RECT.grow(47).has_point(at):continue
   row.append(at)
  row.sort_custom(func(u,v):return u.y<v.y)
  for at in row:
   var plant=Sprite2D.new()
   var j=id if rng.randf()<.5 else (1 if id==2 else 3)
   var tile=AtlasTexture.new()
   tile.atlas=trees
   tile.region=Rect2(halfsize*(j%2)+3,halfsize*floor(j/2.)+3,halfsize-6,halfsize*.904)
   tile.filter_clip=true
   plant.texture=tile
   plant.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   plant.flip_h=rng.randf()<.5
   plant.scale=Vector2.ONE*rng.randf_range(145,235)/tile.get_width()
   plant.position=at-Vector2(0,tile.get_height()*.465*plant.scale.y)
   var shade=Polygon2D.new()
   shade.color=Color(.13,.08,.025,.21)
   for point in 24:shade.polygon=shade.polygon+PackedVector2Array([at+Vector2(64.,24.)*Vector2.from_angle(float(point)*TAU/24.)])
   grove.add_child(shade)
   grove.add_child(plant)
 var cover=Sprite2D.new()
 cover.texture=art(["Jeongok-ground","Amsa-river","Dongsam-ground"][id])
 cover.scale=Vector2(5240,3240)/cover.texture.get_size()
 cover.position=Vector2(1200,675)
 cover.z_index=-18
 cover.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var landmat=ShaderMaterial.new()
 landmat.shader=preload("res://village313/land.gdshader")
 landmat.set_shader_parameter("wash",[Vector3(1.,.47,.14),Vector3(.7,.83,.38),Vector3(1.,.95,.74)][id])
 landmat.set_shader_parameter("coast",[.0,.47,1.][id])
 cover.material=landmat
 w.add_child(cover)
 if VillageBounds.water_scale<0:return
 var deco=Sprite2D.new()
 deco.texture=art("waterside")
 deco.name="OriginShore"
 deco.region_enabled=true
 var half=deco.texture.get_width()/2.0
 deco.region_rect=Rect2(Vector2(half*(id%2),half*floor(id/2.)),Vector2.ONE*half)
 deco.region_filter_clip_enabled=true
 deco.position=Vector2(185,159)
 deco.scale=Vector2(350,315)*VillageBounds.water_scale/half
 deco.z_index=-16
 deco.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 w.add_child(deco)

func buildings(w):
 if id==1:return
 var m=w.model
 var level=mini(4,m.visual_chief_level())
 if level>0 and level<=4:
  var s=w.get_node("ExistingHut").sprite
  local_art(s,"chief",level)
 for key in OwnedBuildingUpgrades.keys(m):
  var obj=m.lookup_building(key)
  var kind="hut" if obj.collection=="homes" else obj.kind
  var tier=int(obj.data.get("level",1))
  if kind not in data310 or tier<1 or tier>4:continue
  var spr=w.building_sprite(key)
  if spr:local_art(spr,kind,tier)
func reset_ground(s,factor):
 var shadow=s.get_node_or_null("GroundContact98")
 if shadow:
  shadow.position=Vector2(-256,-104)/factor
  shadow.scale=Vector2.ONE*2./factor
# Keep one atlas crop per settlement, building and tier. Amsa is the original set.
var cuts:Dictionary={}
func region_texture(kind:String,tier:int)->Texture2D:
 kind=BuildingRules.canonical(kind)
 if id==1 or tier<1 or tier>4 or (kind!="chief" and not data310.has(kind)):
  return BuildingVisuals.texture(kind,tier)
 var key=kind+str(tier)
 if cuts.has(key):return cuts[key]
 var chief=kind=="chief"
 var rc=frames[id].regions_xywh[tier-1] if chief else data310[kind][tier-1+(4 if id==2 else 0)]
 var atlas=AtlasTexture.new()
 atlas.atlas=art(frames[id].id+"-chief" if chief else kind)
 atlas.region=Rect2(rc[0],rc[1],rc[2],rc[3])
 atlas.filter_clip=true
 cuts[key]=atlas
 return atlas

func region_rect(kind:String,tier:int,width:float)->Rect2:
 var rect=BuildingVisuals.display_rect(kind,tier,width)
 var tex=region_texture(kind,tier)
 if id==1 or not tex or not rect.has_area():return rect
 var size=tex.get_size()*(rect.size.x/tex.get_width())
 var left=rect.position.x if kind=="chief" else VillageLayout.offset_for(kind).x-size.x*.5
 return Rect2(Vector2(left,rect.end.y-size.y),size)

func local_art(node:Sprite2D,kind:String,tier:int,width:float=0.)->void:
 if id==1 or tier<1 or tier>4:return
 kind=BuildingRules.canonical(kind)
 if kind!="chief" and not data310.has(kind):return
 if width<=0.:width=340. if kind=="chief" else 230.
 var tex=region_texture(kind,tier)
 var rect=region_rect(kind,tier,width)
 var factor=rect.size.x/tex.get_width()
 if node.has_node("OxCrest"):node.get_node("OxCrest").hide()
 node.texture=tex
 node.centered=false
 node.offset=(rect.position-VillageLayout.offset_for(kind))/factor
 node.scale=Vector2.ONE*factor
 node.material=null
 node.set_meta("building_visual_level",tier)
 node.set_meta("origin313",id)
 reset_ground(node,factor)
