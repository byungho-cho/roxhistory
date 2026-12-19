extends Node2D
func setup(wood):
 for side in [-1,1]:
  for seg in [0,1]:
   var b=Sprite2D.new()
   b.texture=wood
   b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   b.visibility_layer=2
   b.centered=false
   var fore=seg==1
   var length=76. if fore else 120.
   if not fore:b.z_index=-2
   var corner=Vector2.ZERO+Vector2(side*228.,0)
   var ends=corner+Vector2(-side*length,length*.5*(1 if fore else -1))
   var left=corner if corner.x<ends.x else ends
   var right=corner if corner.x>ends.x else ends
   b.position=corner if fore else ends
   b.transform=Transform2D(Vector2(length/962.,(right.y-left.y+320.*.097)/962.),Vector2(0,.097),right if right.y<left.y else left)
   if left.y>right.y:
    b.transform.origin=left
    b.offset=Vector2(-410,-760)
   else:
    b.transform.x=Vector2(-length/962.,(left.y-right.y+320.*.097)/962.)
    b.transform.origin=right
    b.offset=Vector2(-410,-760)
   b.self_modulate=Color(.91,.86,.77)
   add_child(b)
