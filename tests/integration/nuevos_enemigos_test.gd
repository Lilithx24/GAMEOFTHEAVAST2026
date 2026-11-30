extends SceneTree

var fallos := 0

func verificar(valor: bool, mensaje: String) -> void:
	if not valor:
		fallos += 1
		push_error(mensaje)
	else:
		print("OK: ", mensaje)

func _initialize() -> void:
	call_deferred("probar")

func probar() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	var nivel = load("res://escenas/Exploración/Pisos/PlantaCero.tscn").instantiate()
	var nombres := ["EnemigoExploracion3", "EnemigoExploracion4", "BossExploracion"]
	var ids: Array[String] = []
	for i in nombres.size():
		var encuentro = nivel.get_node("PisoCero/" + nombres[i])
		verificar(encuentro.tipo_enemigo == i + 2, nombres[i] + " tiene su tipo propio")
		verificar(not ids.has(encuentro.id_enemigo) and not encuentro.id_enemigo.is_empty(), "Identificador persistente único")
		ids.append(encuentro.id_enemigo)
		verificar(encuentro.position.x >= -15 and encuentro.position.x <= 5 and absf(encuentro.position.z) < 5, "Encuentro colocado dentro de la sala inicial")
		var marioneta = encuentro.get_node("MarionetaViewport").get_child(0)
		var animacion = marioneta.get_node("AnimationPlayer")
		verificar(animacion.has_animation("asalto") and animacion.has_animation("RESET"), "Marioneta con asalto y RESET")
	nivel.free()

	var enemigo = load("res://escenas/assetsCombate/enemigo.tscn").instantiate()
	root.add_child(enemigo)
	var personaje = load("res://escenas/assetsCombate/personaje.tscn").instantiate()
	root.add_child(personaje)
	personaje.vidaMax = 1000
	personaje.vidaActual = 1000
	for tipo in 5:
		enemigo.configurar_apariencia(tipo)
		var visibles := 0
		for marioneta in enemigo._marionetas():
			if marioneta.visible:
				visibles += 1
		verificar(visibles == 1 and enemigo._marionetas()[tipo].visible, "Solo se muestra el enemigo seleccionado: %d" % tipo)
		verificar(enemigo.parte_brazo_aleatoria() != null, "El enemigo dispone de ataque")
		var vida_antes: int = personaje.vidaActual
		await enemigo.turno(personaje)
		verificar(personaje.vidaActual < vida_antes, "El turno de ataque termina y causa daño")
		if tipo >= 2:
			var parte = enemigo.partes[0]
			verificar(parte.sprite_origen != null and parte.mascara != null, "El enemigo nuevo tiene hitbox de su propio sprite")
			parte.sufrirDmg(10)
			enemigo.actualizar_barra()
			verificar(parte.vidaActual == parte.datos.vidaMax - 10 and enemigo.barra_vida.value == parte.vidaActual, "El objetivo recibe daño y actualiza la vida")
			verificar(parte.datos.vital, "El objetivo permite finalizar el combate")
	enemigo.queue_free()
	personaje.queue_free()
	await process_frame
	print("RESULTADO: ", fallos, " fallos")
	quit(1 if fallos else 0)
