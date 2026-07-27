extends Node3D

## Adjust these node paths to match your actual scene tree.
@onready var timer_label: TimerLabel = $Bomb/TimerRing/RingFill/Label3D
@onready var socket: PlugSocket = $Socket
@onready var keypad: KeypadMinigame = $KeypadViewport/KeypadUI
@onready var cover: GlassCover = $KeypadScreen/CoverHinge
@onready var switch_game: SwitchSequenceGame = $SwitchGame/SwitchGame
@onready var camera: LerpCamera = $Camera3D
@onready var switch_marker: Node3D = $SwitchMarker
@onready var switch_look: Node3D = $SwitchLook

## Adjust these paths to match wherever your scenes actually live.
const GAME_OVER_SCENE_PATH := "res://game_over.tscn"
const WIN_SCENE_PATH := "res://win.tscn"
const FADE_DURATION := 0.6
const MUSIC_PATH := "res://menmus.mp3"

var _music_player: AudioStreamPlayer


func _ready() -> void:
	timer_label.start(5.0)
	timer_label.max_time = 30
	socket.solved.connect(_on_plug_solved)
	keypad.solved.connect(_on_keypad_solved)
	keypad.failed.connect(_on_minigame_failed)
	switch_game.solved.connect(_on_switch_solved)
	switch_game.failed.connect(_on_minigame_failed)
	timer_label.finished.connect(_on_time_up)

	_start_music()


func _start_music() -> void:
	_music_player = AudioStreamPlayer.new()
	var stream := load(MUSIC_PATH)
	if stream == null:
		push_warning("Main: couldn't load music at " + MUSIC_PATH)
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	_music_player.stream = stream
	add_child(_music_player)
	_music_player.play()


func _on_plug_solved(bonus_seconds: float) -> void:
	timer_label.add_time(bonus_seconds)
	cover.open()
	# wait for the cover to finish swinging open before the keypad
	# becomes interactive
	await get_tree().create_timer(cover.open_duration).timeout
	keypad.start(0)


func _on_keypad_solved(bonus_seconds: float) -> void:
	timer_label.add_time(bonus_seconds)
	camera.target_position = switch_marker.global_position
	camera.target_look_at = switch_look.global_position
	_flip_timer_text()
	switch_game.start(0)


## A soft, floaty 180-degree flip on the Y axis — just the timer TEXT
## turns itself over after the keypad is solved, not the whole ring.
func _flip_timer_text() -> void:
	var target_y: float = timer_label.rotation_degrees.y + 180.0
	var tween := create_tween()
	tween.tween_property(timer_label, "rotation_degrees:y", target_y, 1.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_switch_solved(bonus_seconds: float) -> void:
	timer_label.add_time(bonus_seconds)
	# last minigame in the chain — winning the whole bomb defuse
	_fade_to_scene(WIN_SCENE_PATH)


## Any minigame failing (keypad or switches) ends the run immediately.
func _on_minigame_failed(_penalty_seconds: float) -> void:
	_fade_to_scene(GAME_OVER_SCENE_PATH)


func _on_time_up() -> void:
	_fade_to_scene(GAME_OVER_SCENE_PATH)


## Fades the screen to black (and the music with it), then switches to
## the target scene.
func _fade_to_scene(scene_path: String) -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 100  # draw on top of everything
	add_child(canvas)

	var fade_rect := ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade_rect)

	var tween := create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, FADE_DURATION).set_trans(Tween.TRANS_SINE)
	if _music_player:
		tween.parallel().tween_property(_music_player, "volume_db", -40.0, FADE_DURATION)
	await tween.finished

	get_tree().change_scene_to_file(scene_path)
