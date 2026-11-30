extends CanvasLayer

@export var duracion: float = 0.25
@onready var negro: ColorRect = $Negro
var en_curso := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	negro.color.a = 0.0
	hide()

func oscurecer() -> void:
	en_curso = true
	show()
	var tween := create_tween()
	tween.tween_property(negro, "color:a", 1.0, duracion).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func aclarar() -> void:
	var tween := create_tween()
	tween.tween_property(negro, "color:a", 0.0, duracion).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	hide()
	en_curso = false

func cambiar_escena(escena: PackedScene) -> Error:
	var pausa_anterior := get_tree().paused
	get_tree().paused = true
	await oscurecer()
	var error := get_tree().change_scene_to_packed(escena)
	if error == OK:
		await get_tree().scene_changed
		# Mantener el negro durante el primer fotograma del nuevo escenario.
		await get_tree().process_frame
	await aclarar()
	get_tree().paused = pausa_anterior
	return error
