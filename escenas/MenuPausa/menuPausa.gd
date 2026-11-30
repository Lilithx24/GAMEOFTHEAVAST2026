extends CanvasLayer

@onready var slider_musica: HSlider = $Panel/SliderMusica
@onready var slider_efectos: HSlider = $Panel/SliderEfectos

var pausa_anterior := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona con el juego pausado
	hide()
	slider_musica.min_value = 0.0
	slider_musica.max_value = 1.0
	slider_musica.step = 0.01
	slider_efectos.min_value = 0.0
	slider_efectos.max_value = 1.0
	slider_efectos.step = 0.01
	_actualizar_sliders()
	slider_musica.value_changed.connect(func(v): _poner_volumen("Musica", v))
	slider_efectos.value_changed.connect(func(v): _poner_volumen("Efectos", v))



func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):   # Escape
		if visible:
			cerrar()
		else:
			abrir()
		get_viewport().set_input_as_handled()


func _poner_volumen(bus: String, valor: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(i, valor <= 0.001)


func _leer_volumen(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	if i < 0 or AudioServer.is_bus_mute(i):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(i)), 0.0, 1.0)


func _actualizar_sliders() -> void:
	slider_musica.set_value_no_signal(_leer_volumen("Musica"))
	slider_efectos.set_value_no_signal(_leer_volumen("Efectos"))


func abrir() -> void:
	if EstadoPartida.menu_abierto != "" or TransicionCombate.en_curso:
		return
	EstadoPartida.menu_abierto = "pausa"
	pausa_anterior = get_tree().paused
	_actualizar_sliders()
	show()
	get_tree().paused = true


func cerrar() -> void:
	if EstadoPartida.menu_abierto != "pausa":
		return
	EstadoPartida.menu_abierto = ""
	hide()
	get_tree().paused = pausa_anterior


func _exit_tree() -> void:
	if EstadoPartida.menu_abierto == "pausa" and visible:
		EstadoPartida.menu_abierto = ""
		get_tree().paused = pausa_anterior
