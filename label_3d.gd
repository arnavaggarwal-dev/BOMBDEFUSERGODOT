extends Label3D
class_name TimerLabel

@export var max_time: float = 60.0
var time_left: float
var running := false

signal finished

func _ready() -> void:
	time_left = max_time
	text = str(int(max_time))

func start(seconds: float) -> void:
	max_time = seconds
	time_left = seconds
	running = true

func add_time(bonus: float) -> void:
	time_left = min(time_left + bonus, max_time)

func subtract_time(penalty: float) -> void:
	time_left = max(time_left - penalty, 0.0)

func _process(delta: float) -> void:
	if not running:
		return
	time_left = max(time_left - delta, 0.0)
	text = "%02d" % int(ceil(time_left))
	if time_left <= 0.0:
		running = false
		emit_signal("finished")
