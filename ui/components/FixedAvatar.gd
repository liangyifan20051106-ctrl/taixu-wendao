extends Control
## Cohesive, approved full-body art. Four fixed appearances, each with matching
## idle, greeting and closed-eye frame. No independent facial composites.
const IDLE := preload("res://assets/character/avatar_idle.png")
const GREET := preload("res://assets/character/avatar_greet.png")
const BLINK := preload("res://assets/character/avatar_blink.png")
const SPECIAL := preload("res://assets/character/avatar_special.png")
const SWAY := preload("res://ui/components/AvatarSway.gdshader")
const RIG_SIZE := Vector2(640,1030)
const BOX_IDLE := [Vector4i(51,12,389,932),Vector4i(25,12,375,932),Vector4i(35,39,379,933),Vector4i(34,18,342,931)]
const BOX_GREET := [Vector4i(65,11,389,931),Vector4i(26,12,385,931),Vector4i(34,37,375,933),Vector4i(34,18,335,931)]
const BOX_SPECIAL := [Vector4i(52,8,387,931),Vector4i(25,11,377,932),Vector4i(24,38,382,933),Vector4i(34,15,347,930)]
const BOX_BLINK := [Vector4i(51,11,390,931),Vector4i(23,11,375,932),Vector4i(32,37,379,933),Vector4i(34,17,342,930)]
var _rig: Control
var _sprite: TextureRect
var _appearance:=0
var _greeting:=false
var _special:=false
var _idle_clock:=0.0
var _closed:=false
var _elapsed:=0.0
var _action_left:=0.0
var _transition:Tween
var _ready_to_draw:=false
func _ready()->void:
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	_rig=Control.new()
	_rig.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_rig)
	_rig.size=RIG_SIZE
	_sprite=TextureRect.new()
	_sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode=TextureRect.STRETCH_SCALE
	_sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_rig.add_child(_sprite)
	var m:=ShaderMaterial.new()
	m.shader=SWAY
	m.set_shader_parameter("amplitude",1.2)
	_sprite.material=m
	resized.connect(_fit)
	_ready_to_draw=true
	_fit()
	_update_frame()
func _fit()->void:
	if _rig==null:return
	var scale_value:=minf(size.x/RIG_SIZE.x,size.y/RIG_SIZE.y)
	_rig.scale=Vector2.ONE*scale_value
	_rig.position=(size-RIG_SIZE*scale_value)/2.0
static func _region(tex:Texture2D,idx:int,box:Vector4i)->AtlasTexture:
	var a:=AtlasTexture.new()
	a.atlas=tex
	var x0:=floori(float(idx*tex.get_width())/4.0)
	a.region=Rect2(x0+box.x,box.y,box.z-box.x,box.w-box.y)
	a.filter_clip=true
	return a
static func thumbnail(idx:int)->AtlasTexture:
	return _region(IDLE,idx,BOX_IDLE[idx])
func set_appearance(idx:int)->void:
	if idx<0 or idx>=4:return
	var changed:=idx!=_appearance
	_appearance=idx
	if changed:
		_greeting=false
		_special=false
		_action_left=0.0
		_idle_clock=0.0
	if not _ready_to_draw:return
	_update_frame()
	if changed:
		if _transition and _transition.is_valid():_transition.kill()
		_rig.modulate.a=0.75
		_transition=create_tween()
		_transition.tween_property(_rig,"modulate:a",1.0,0.22)
func play_greeting()->void:
	if not _ready_to_draw:return
	_greeting=true
	_special=false
	_closed=false
	_action_left=2.2
	_update_frame()
func play_special()->void:
	if not _ready_to_draw:return
	_greeting=false
	_special=true
	_closed=false
	_action_left=3.0
	_idle_clock=0.0
	_update_frame()
func _end_greeting()->void:
	_greeting=false
	_special=false
	_idle_clock=0.0
	_closed=false
	_action_left=0.0
	_update_frame()
func _update_frame()->void:
	var tex:AtlasTexture
	if _special:
		tex=_region(SPECIAL,_appearance,BOX_SPECIAL[_appearance])
	elif _greeting:
		tex=_region(GREET,_appearance,BOX_GREET[_appearance])
	elif _closed:
		tex=_region(BLINK,_appearance,BOX_BLINK[_appearance])
	else:
		tex=thumbnail(_appearance)
	_sprite.texture=tex
	var h:=920.0 if _appearance!=2 else 895.0
	var w:=h*float(tex.get_width())/float(tex.get_height())
	_sprite.position=Vector2((RIG_SIZE.x-w)/2.0,980.0-h)
	_sprite.size=Vector2(w,h)
	_sprite.pivot_offset=Vector2(w/2.0,h)
func _process(delta:float)->void:
	if not is_visible_in_tree() or not _ready_to_draw:return
	_elapsed+=delta
	if _action_left>0:
		_action_left-=delta
		if _action_left<=0:_end_greeting()
	if not _greeting and not _special:
		_idle_clock+=delta
		if _idle_clock >= float([14.0,17.0,20.0,12.0][_appearance]):
			play_special()
			return
		var closed_now:=fmod(_elapsed,5.6)>5.42
		if closed_now!=_closed:
			_closed=closed_now
			_update_frame()
	_sprite.scale.y=1.0+sin(_elapsed*float([1.55,1.8,1.4,2.0][_appearance]))*float([0.0035,0.0045,0.003,0.004][_appearance])
