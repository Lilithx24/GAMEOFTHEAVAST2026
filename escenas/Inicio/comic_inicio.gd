extends Control

@export_file("*.tscn") var escena_partida := "res://escenas/Exploración/Pisos/PlantaCero.tscn"
@export var paginas: Array[Texture2D] = []

@onready var imagen: TextureRect = $Pagina
@onready var siguiente: Button = $Siguiente
@onready var indicador: Label = $Pie/Indicador
@onready var aviso: Label = $Pie/Aviso
@onready var sonido_pagina: AudioStreamPlayer = $PasarPagina

var transicion_pagina := false
var pagina_actual := 0
var partida_cargada: PackedScene
var entrada_solicitada := false
var cambiando_escena := false
var carga_iniciada := false
var carga_fallida := false


func _ready() -> void:
	siguiente.pressed.connect(_avanzar)
	sonido_pagina.finished.connect(_intentar_entrar)
	_mostrar_pagina()
	# La partida no es una dependencia de esta escena: se carga en segundo plano.
	_iniciar_carga.call_deferred()


func _iniciar_carga() -> void:
	carga_fallida = false
	var error := ResourceLoader.load_threaded_request(escena_partida, "PackedScene")
	if error != OK:
		_error_carga()
		return
	carga_iniciada = true


func _process(_delta: float) -> void:
	if not carga_iniciada or carga_fallida or partida_cargada != null:
		return
	match ResourceLoader.load_threaded_get_status(escena_partida):
		ResourceLoader.THREAD_LOAD_LOADED:
			# Solo se recoge una vez terminado: nunca bloquear los clics del cómic.
			partida_cargada = ResourceLoader.load_threaded_get(escena_partida) as PackedScene
			if partida_cargada == null:
				_error_carga()
			else:
				_intentar_entrar()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_error_carga()


func _mostrar_pagina() -> void:
	if paginas.is_empty():
		aviso.text = "Comic pages are missing."
		siguiente.disabled = true
		return
	imagen.texture = paginas[pagina_actual]
	indicador.text = "%d / %d" % [pagina_actual + 1, paginas.size()]
	aviso.text = "Click to begin" if pagina_actual == paginas.size() - 1 else "Click to continue"


func _avanzar() -> void:
	if transicion_pagina or cambiando_escena or entrada_solicitada or paginas.is_empty():
		return
	sonido_pagina.play()
	if pagina_actual < paginas.size() - 1:
		transicion_pagina = true
		siguiente.disabled = true
		await FundidoNegro.oscurecer()
		pagina_actual += 1
		_mostrar_pagina()
		await FundidoNegro.aclarar()
		transicion_pagina = false
		siguiente.disabled = false
		return
	entrada_solicitada = true
	siguiente.disabled = true
	aviso.text = "Loading…"
	if carga_fallida:
		_iniciar_carga()
	_intentar_entrar()


func _intentar_entrar() -> void:
	if not entrada_solicitada or partida_cargada == null or cambiando_escena or sonido_pagina.playing:
		return
	cambiando_escena = true
	var error := await FundidoNegro.cambiar_escena(partida_cargada)
	if error != OK:
		cambiando_escena = false
		_error_carga()


func _error_carga() -> void:
	carga_fallida = true
	entrada_solicitada = false
	siguiente.disabled = false
	aviso.text = "Could not load the game. Click to retry." if pagina_actual == paginas.size() - 1 else "Click to continue"
	push_error("No se pudo cargar la partida: " + escena_partida)
