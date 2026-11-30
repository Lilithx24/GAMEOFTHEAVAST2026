extends SceneTree

var fallos := 0

func verificar(condicion: bool, mensaje: String) -> void:
	if condicion:
		print("OK: ", mensaje)
	else:
		fallos += 1
		push_error(mensaje)

func _initialize() -> void:
	call_deferred("probar")

func clic() -> void:
	var punto := Vector2(576, 300)
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = punto
	root.push_input(movimiento)
	for pulsado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.position = punto
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pulsado
		root.push_input(evento)
	await process_frame

func probar() -> void:
	root.size = Vector2i(1152, 648)
	create_timer(30.0).timeout.connect(func(): quit(1))
	verificar(ProjectSettings.get_setting("application/run/main_scene") == "res://escenas/Inicio/ComicInicio.tscn", "El proyecto arranca por el cómic")
	change_scene_to_file("res://escenas/Inicio/ComicInicio.tscn")
	await scene_changed
	await process_frame
	var comic = current_scene
	var musica = root.get_node("MusicaFondo").reproductor
	var fundido = root.get_node("FundidoNegro")
	verificar(musica.playing and musica.stream.resource_path == "res://Audio/Denial Overworld.wav", "La música comienza durante el cómic")
	verificar(comic.pagina_actual == 0 and comic.paginas.size() == 5, "Arranca en la primera de cinco páginas")
	verificar(comic.imagen.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Se conserva la proporción de las páginas")
	verificar(comic.sonido_pagina.bus == &"Efectos" and comic.sonido_pagina.stream.resource_path == "res://Audio/SFX/OpneBox1.mp3", "El sonido reutiliza examinar y respeta el volumen de efectos")
	for pagina in range(1, 5):
		await clic()
		verificar(comic.transicion_pagina and comic.siguiente.disabled, "El fundido bloquea clics duplicados")
		comic._avanzar()
		while comic.pagina_actual < pagina:
			await process_frame
		verificar(fundido.negro.color.a > 0.95, "La página cambia cubierta por negro")
		while comic.transicion_pagina:
			await process_frame
		verificar(not fundido.visible, "La nueva página termina de aparecer")
		verificar(comic.pagina_actual == pagina and comic.imagen.texture == comic.paginas[pagina], "El clic avanza exactamente una página: %d" % (pagina + 1))

		verificar(current_scene == comic, "Todavía no se entra al nivel")
	while comic.partida_cargada == null and not comic.carga_fallida:
		await process_frame
	verificar(not comic.carga_fallida and comic.partida_cargada != null, "PlantaCero se carga en segundo plano")
	await process_frame
	verificar(current_scene == comic and not comic.entrada_solicitada, "La carga terminada no se salta la última página")
	await clic()
	verificar(comic.entrada_solicitada and comic.siguiente.disabled, "El clic final pide entrar y bloquea clics duplicados")
	verificar(current_scene == comic and comic.sonido_pagina.playing, "Se deja terminar el sonido final")
	await scene_changed
	verificar(fundido.negro.color.a > 0.95 and paused, "PlantaCero entra bajo el negro y con el control bloqueado")
	while fundido.en_curso:
		await process_frame
	verificar(current_scene.scene_file_path == "res://escenas/Exploración/Pisos/PlantaCero.tscn", "El cómic lleva a PlantaCero")
	current_scene.get_node("PisoCero/Jugador").set_physics_process(false)
	verificar(not paused and root.get_node("EstadoPartida").menu_abierto.is_empty(), "El jugador entra sin bloqueo ni pausa")
	var posicion_musica: float = musica.get_playback_position()
	change_scene_to_file("res://escenas/NPC/Intercambio.tscn")
	await scene_changed
	await process_frame
	verificar(musica.playing and musica.stream.resource_path == "res://Audio/Denial Overworld.wav", "La música continúa dentro de la tienda")
	verificar(musica.get_playback_position() >= posicion_musica, "Abrir la tienda no reinicia la pista")
	posicion_musica = musica.get_playback_position()
	change_scene_to_file("res://escenas/Exploración/Pisos/PlantaCero.tscn")
	await scene_changed
	current_scene.get_node("PisoCero/Jugador").set_physics_process(false)
	verificar(musica.playing and musica.get_playback_position() >= posicion_musica, "Salir de la tienda mantiene la misma reproducción")
	print("RESULTADO: ", fallos, " fallos")
	quit(1 if fallos else 0)
