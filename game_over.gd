extends Node3D

## Plays the dissolve shader effect on the game-over actor as soon as the
## scene loads. Tweens the material's `dissolve_amount` uniform 0 -> 1.

@export var dissolve_duration: float = 1.6
@export var dissolve_delay: float = 1.4  # seconds to wait before dissolve starts
@onready var actor: Node3D = $actor

@export var death_text: String = "U DIED"
@export var death_text_delay: float = 1.61
@export var death_text_font_size: int = 220
@export var rainbow_speed: float = 1.0  # hue cycles per second
@export var death_text_font_path: String = "res://assets/fonts/ComicNeue-Regular.ttf"

const MUSIC_PATH := "res://died.mp3"

var _death_label: Label
var _rainbow_active := false


func _ready() -> void:
	var mat := _find_dissolve_material(actor)
	if mat == null:
		push_warning("GameOver: no dissolve ShaderMaterial found on actor")
	else:
		# start solid, then dissolve away
		mat.set_shader_parameter("dissolve_amount", 0.0)
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_interval(dissolve_delay)  # hold solid, then dissolve
		tween.tween_method(
			func(v: float) -> void: mat.set_shader_parameter("dissolve_amount", v),
			0.0, 1.0, dissolve_duration
		)

	_setup_death_label()
	_start_music()


func _start_music() -> void:
	var player := AudioStreamPlayer.new()
	var stream := load(MUSIC_PATH)
	if stream == null:
		push_warning("GameOver: couldn't load music at " + MUSIC_PATH)
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	player.stream = stream
	add_child(player)
	player.play()


## Finds the first MeshInstance3D under `root` whose active material is a
## ShaderMaterial (the dissolve material set via material_override).
func _find_dissolve_material(root: Node) -> ShaderMaterial:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var m := mesh.get_active_material(0)
		if m is ShaderMaterial:
			return m
	return null


## Builds a fullscreen "U DIED" label in Comic Sans (via SystemFont — no
## font file needed, pulls it straight from the OS), hidden until
## death_text_delay seconds in, then cycles through rainbow colors.
func _setup_death_label() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	_death_label = Label.new()
	_death_label.text = death_text
	_death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.add_theme_font_size_override("font_size", death_text_font_size)

	var comic_font := load(death_text_font_path)
	if comic_font is Font:
		_death_label.add_theme_font_override("font", comic_font)
	else:
		push_warning("GameOver: couldn't load font at " + death_text_font_path + " — falling back to default")

	_death_label.visible = false
	canvas.add_child(_death_label)

	await get_tree().create_timer(death_text_delay).timeout
	_death_label.visible = true
	_rainbow_active = true


func _process(_delta: float) -> void:
	if not _rainbow_active or not _death_label:
		return
	var hue: float = fmod(Time.get_ticks_msec() / 1000.0 * rainbow_speed, 1.0)
	_death_label.modulate = Color.from_hsv(hue, 1.0, 1.0)
