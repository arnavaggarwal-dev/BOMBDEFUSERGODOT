extends Node3D

@onready var actor: Node3D = $actor  # adjust path if needed
@export var spin_speed_degrees: float = 720.0  # degrees per second

@export var win_text: String = "U WIN"
@export var win_text_font_size: int = 220
@export var win_text_font_path: String = "res://assets/fonts/ComicNeue-Regular.ttf"
@export var rainbow_speed: float = 1.0        # hue cycles per second
@export var pulse_speed: float = 4.0          # "subwoofer" beats per second
@export var pulse_scale_amount: float = 0.35  # how much bigger/smaller it gets
@export var wobble_rotation_degrees: float = 6.0  # slight rotation sway

const MUSIC_PATH := "res://win.mp3"

var _win_label: Label
var _time := 0.0


func _ready() -> void:
	_setup_win_label()
	_start_music()


func _start_music() -> void:
	var player := AudioStreamPlayer.new()
	var stream := load(MUSIC_PATH)
	if stream == null:
		push_warning("WinScene: couldn't load music at " + MUSIC_PATH)
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	player.stream = stream
	add_child(player)
	player.play()


func _setup_win_label() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	_win_label = Label.new()
	_win_label.text = win_text
	_win_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_win_label.add_theme_font_size_override("font_size", win_text_font_size)
	_win_label.pivot_offset = _win_label.size / 2.0

	var font := load(win_text_font_path)
	if font is Font:
		_win_label.add_theme_font_override("font", font)
	else:
		push_warning("WinScene: couldn't load font at " + win_text_font_path + " — falling back to default")

	canvas.add_child(_win_label)
	# pivot needs the label's actual final size, which isn't known until
	# after it's in the tree and laid out
	await get_tree().process_frame
	_win_label.pivot_offset = _win_label.size / 2.0


func _process(delta: float) -> void:
	actor.rotate_y(deg_to_rad(spin_speed_degrees) * delta)

	if not _win_label:
		return
	_time += delta

	# rainbow color cycle
	var hue: float = fmod(_time * rainbow_speed, 1.0)
	_win_label.modulate = Color.from_hsv(hue, 1.0, 1.0)

	# "subwoofer" pulse — grows/shrinks rhythmically like it's thumping
	# to a beat
	var pulse: float = sin(_time * pulse_speed * TAU) * 0.5 + 0.5  # 0..1
	var scale_factor: float = 1.0 + pulse * pulse_scale_amount
	_win_label.scale = Vector2.ONE * scale_factor

	# slight rotation sway, offset from the pulse so it doesn't feel
	# perfectly synced/robotic
	var wobble: float = sin(_time * pulse_speed * TAU * 0.5) * wobble_rotation_degrees
	_win_label.rotation_degrees = wobble
