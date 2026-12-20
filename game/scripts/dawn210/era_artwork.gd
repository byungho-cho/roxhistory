extends RefCounted
const art={
 "hut_a":[222,206,390,220],"hut_b":[203,206,390,220],"granary":[181,244,342,181],
 "farm":[220,191,422,234],"training":[217,199,418,230],"hearth":[202,178,370,193],"shrine":[191,219,350,188],
 "wood_store":[360,515,661,230],"stone_store":[370,503,688,228],"outpost":[363,530,563,207],
 "simple_hut":[224,295,371,191],"simple_farm":[225,290,380,217],"simple_training":[221,291,383,210],"simple_hearth":[217,296,373,179],
 "simple_wood_store":[224,295,376,208],"simple_stone_store":[222,295,378,206],"simple_outpost":[220,295,375,198]}
static func skin(hq,kind,level,variant=0):
 if hq<5 or level<1:return "legacy"
 if kind=="chief":return "hall"
 if kind=="shrine":return "shrine"
 if level<4:return "simple_"+kind
 if kind=="hut":return "hut_a" if variant%2==0 else "hut_b"
 return kind
static func overlap(a,b):
 var d=(a.at-b.at).abs()
 return d.x+2*d.y<32*(a.span+b.span)
static func get_tex(n):
 return load("res://scripts/dawn210/art/"+n+".png")
static func apply(sprite,at,key,tex):
 var a=art[key]
 sprite.texture=tex[key]
 sprite.centered=false
 sprite.offset=-Vector2(a[0],a[1])
 sprite.scale=Vector2.ONE*float(a[3])/a[2]
 if sprite.is_inside_tree():sprite.global_position=at
 else:sprite.position=at
 sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
