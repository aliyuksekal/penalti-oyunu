extends Node
## Sadece test: tanıtım sırasında ekrana dokunup geçince hata olmamalı
func _ready() -> void:
	var main: Node = load("res://Main.tscn").instantiate()
	add_child(main)
	for t in [0.25, 0.6, 1.0]:
		await get_tree().create_timer(t).timeout
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(640, 360)
		Input.parse_input_event(e)
		var r := InputEventMouseButton.new()
		r.button_index = MOUSE_BUTTON_LEFT
		r.pressed = false
		r.position = Vector2(640, 360)
		Input.parse_input_event(r)
	await get_tree().create_timer(4.0).timeout
	print("INTRO_TAP_BITTI")
	get_tree().quit()
