extends CanvasLayer

@onready var slider_musica: HSlider = $Panel/SliderMusica
@onready var slider_efectos: HSlider = $Panel/SliderEfectos

var pausa_anterior := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona con el juego pausado
	hide()
	slider_musica.value_changed.connect(func(v): _poner_volumen("Musica", v))
	slider_efectos.value_changed.connect(func(v): _poner_volumen("Efectos", v))
	slider_musica.value = 100
	slider_efectos.value = 100
	_poner_volumen("Musica", 1.0)
	_poner_volumen("Efectos", 1.0)



func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):   # Escape
		if visible:
			cerrar()
		else:
			abrir()
		get_viewport().set_input_as_handled()


func _poner_volumen(bus: String, valor: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(valor))
	AudioServer.set_bus_mute(i, valor <= 0.001)   # evita el -inf dB al llegar a 0


func _leer_volumen(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	return db_to_linear(AudioServer.get_bus_volume_db(i))

func abrir() -> void:
	if EstadoPartida.menu_abierto != "":
		return
	EstadoPartida.menu_abierto = "pausa"
	pausa_anterior = get_tree().paused
	show()
	get_tree().paused = true


func cerrar() -> void:
	if EstadoPartida.menu_abierto != "pausa":
		return
	EstadoPartida.menu_abierto = ""
	hide()
	get_tree().paused = pausa_anterior
