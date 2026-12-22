extends RefCounted
## Both planes share one BC3 texture. Keep only the current pair, even when a
## player skips from the first second to the end or a window loses focus.
const GENTLE := "res://assets/art/fx/qi_gentle_v29.qifx"
const TIDE := "res://assets/art/fx/qi_tide_v27.qifx"
const FPS := 30
const GENTLE_COUNT := 60
const TIDE_COUNT := 132
const PALM := Vector2(522.5, 406.8)
const SMALL := Rect2i(200, 224, 640, 352)
const FULL := Rect2i(0, 0, 1024, 640)

var back := Sprite2D.new()
var front := Sprite2D.new()
var index := -1
var _stream: FileAccess
var _texture: ImageTexture
var _offsets := PackedInt32Array()
var _size: Vector2i

func attach(host: Control) -> void:
	back.name = "BreakthroughBack"
	front.name = "BreakthroughFront"
	back.show_behind_parent = true
	for sprite in [back, front]:
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.scale = Vector2(1.25, 1.25)
		sprite.hide()
		host.add_child(sprite)

func clear() -> void:
	index = -1
	_stream = null
	_texture = null
	_offsets.clear()
	if is_instance_valid(back):
		for sprite in [back, front]:
			sprite.hide()
			sprite.texture = null

func open(tide: bool) -> bool:
	clear()
	var path := TIDE if tide else GENTLE
	var count := TIDE_COUNT if tide else GENTLE_COUNT
	var rect := FULL if tide else SMALL
	_size = rect.size
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii() != "QIF1" or file.get_32() != count:
		push_warning("Missing or incompatible animation: " + path)
		return false
	for i in count + 1:
		var offset := file.get_32()
		if offset > file.get_length() or (i == 0 and offset != 8 + 4*(count+1)):
			return false
		if i > 0 and (offset <= _offsets[-1] or offset - _offsets[-1] > _size.x*_size.y*3):
			return false
		_offsets.append(offset)
	_stream = file
	back.region_rect = Rect2(Vector2.ZERO, Vector2(_size))
	front.region_rect = Rect2(Vector2(0, _size.y), Vector2(_size))
	back.offset = Vector2(rect.position) - PALM
	front.offset = back.offset
	return true

func sample(seconds: float, palm: Vector2, opacity: float) -> bool:
	if not _stream:
		return false
	var frame := clampi(floori(seconds * FPS + .0001), 0, _offsets.size()-2)
	if frame != index:
		var length := _offsets[frame+1] - _offsets[frame]
		_stream.seek(_offsets[frame])
		var bytes := _stream.get_buffer(length)
		# BC3 uses 16 bytes per 4x4 block. All dimensions are multiples of four.
		var expected := _size.x * _size.y * 2
		var pixels := bytes.decompress(expected, FileAccess.COMPRESSION_ZSTD)
		if pixels.size() != expected:
			push_warning("Cannot decode breakthrough frame %d" % frame)
			return false
		var image := Image.create_from_data(_size.x, _size.y*2, false, Image.FORMAT_DXT5, pixels)
		if not _texture:
			_texture = ImageTexture.create_from_image(image)
			front.texture = _texture
			back.texture = _texture
		else:
			_texture.update(image)
		index = frame
	for sprite in [back, front]:
		sprite.position = palm
		sprite.self_modulate.a = opacity
		sprite.show()
	return true
