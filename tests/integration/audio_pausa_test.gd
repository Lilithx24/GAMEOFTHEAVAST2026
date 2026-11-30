extends SceneTree

var fallos := 0

func verificar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos += 1
		push_error(mensaje)
	else:
		print("OK: ", mensaje)

func _initialize() -> void:
	call_deferred("probar")

func cambiar(escena: String) -> void:
	change_scene_to_file(escena)
	await scene_changed
	if current_scene.has_node("PisoCero/Jugador"):
		current_scene.get_node("PisoCero/Jugador").set_physics_process(false)
	await process_frame

func comprobar_sonidos(nodo: Node) -> void:
	if nodo is AudioStreamPlayer or nodo is AudioStreamPlayer3D:
		verificar(nodo.bus in [&"Musica", &"Efectos"], "Bus asignado: " + str(nodo.get_path()))
	for hijo in nodo.get_children():
		comprobar_sonidos(hijo)

func pulsar_slider(slider: HSlider, derecha: bool) -> void:
	var rect := slider.get_global_rect()
	var punto := Vector2(rect.end.x - 1.0 if derecha else rect.position.x + 1.0, rect.get_center().y)
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = punto
	root.push_input(movimiento)
	for pulsado in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.pressed = pulsado
		evento.position = punto
		root.push_input(evento)
	await process_frame

func probar() -> void:
	root.size = Vector2i(1152, 648)
	create_timer(20.0).timeout.connect(func(): quit(1))
	var musica := AudioServer.get_bus_index("Musica")
	var efectos := AudioServer.get_bus_index("Efectos")
	verificar(musica >= 0 and efectos >= 0, "El proyecto carga los buses de música y efectos")
	if musica < 0 or efectos < 0:
		quit(1)
		return
	await cambiar("res://escenas/Exploración/Pisos/PlantaCero.tscn")
	var ost = root.get_node("MusicaFondo").reproductor
	verificar(ost.stream is AudioStreamWAV and ost.stream.resource_path == "res://Audio/Denial Overworld.wav", "Overworld utiliza el WAV")
	verificar(ost.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and ost.playing, "Overworld reproduce en bucle")
	comprobar_sonidos(current_scene)
	comprobar_sonidos(root.get_node("TransicionCombate"))
	var menu = current_scene.get_node("MenuPausa")
	verificar(menu.find_children("*", "HSlider", true, false).size() == 2, "Solo existen los dos sliders conectados, sin paneles duplicados")
	verificar(is_equal_approx(menu.slider_musica.value, 0.8) and is_equal_approx(menu.slider_efectos.value, 0.8), "Ambos sliders arrancan al 80 por ciento")
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	menu._unhandled_input(escape)
	verificar(paused and menu.visible, "Escape abre la pausa")
	await process_frame
	await pulsar_slider(menu.slider_musica, true)
	verificar(is_equal_approx(menu.slider_musica.value, 1.0) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(musica)), 1.0), "Clic en el extremo derecho sube la música al 100 por ciento")
	await pulsar_slider(menu.slider_musica, false)
	verificar(is_zero_approx(menu.slider_musica.value) and AudioServer.is_bus_mute(musica), "Clic en el extremo izquierdo silencia la música")
	await pulsar_slider(menu.slider_efectos, false)
	verificar(is_zero_approx(menu.slider_efectos.value) and AudioServer.is_bus_mute(efectos), "El slider visible de efectos también responde al ratón")
	menu.slider_efectos.value = 0.8
	menu.slider_musica.value = 0.25
	verificar(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(musica)), 0.25), "Slider de música ajusta su bus")
	verificar(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(efectos)), 0.8), "Música no modifica efectos")
	menu.slider_efectos.value = 0.0
	verificar(AudioServer.is_bus_mute(efectos) and not AudioServer.is_bus_mute(musica), "Cero silencia solo los efectos")
	verificar(is_finite(AudioServer.get_bus_volume_db(efectos)), "El silencio no genera infinito")
	verificar(ost.playing and not ost.stream_paused, "La música sigue durante la pausa para ajustar su volumen")
	menu._unhandled_input(escape)
	verificar(not paused and not menu.visible, "Escape cierra la pausa")

	await cambiar("res://escenas/Combate.tscn")
	ost = root.get_node("MusicaFondo").reproductor
	verificar(ost.stream.resource_path == "res://Audio/Denial Combat.wav" and ost.playing, "Combate reproduce su música")
	verificar(ost.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and ost.bus == &"Musica", "Combate usa bucle y bus de música")
	menu = current_scene.get_node("MenuPausa")
	menu._unhandled_input(escape)
	verificar(menu.visible and paused, "Pausa disponible en combate")
	verificar(is_equal_approx(menu.slider_musica.value, 0.25) and is_zero_approx(menu.slider_efectos.value), "Cambiar de escena conserva ambos volúmenes")
	menu.slider_efectos.value = 0.6
	verificar(not AudioServer.is_bus_mute(efectos) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(efectos)), 0.6), "Subir efectos los vuelve a activar")
	menu.slider_musica.value = 0.0
	verificar(AudioServer.is_bus_mute(musica), "La música también se puede silenciar")
	menu.cerrar()
	await cambiar("res://escenas/Exploración/Pisos/PlantaCero.tscn")
	menu = current_scene.get_node("MenuPausa")
	verificar(is_zero_approx(menu.slider_musica.value) and is_equal_approx(menu.slider_efectos.value, 0.6), "Volver al overworld mantiene los ajustes")
	print("RESULTADO: ", fallos, " fallos")
	quit(1 if fallos else 0)
