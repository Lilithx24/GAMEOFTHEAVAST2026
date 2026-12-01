# Ejecutar con Godot --path . --script tests/vision_cabezas.gd
# Usa el renderizador real para compilar los shaders y guardar capturas en /tmp.
extends SceneTree

const CABEZAS = ["humana", "mosca", "camara", "tiburon", "antilope", "buitre", "murcielago", "pez_abisal", "serpiente_1", "serpiente_2"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(960, 540)
	var estado := root.get_node("EstadoPartida")
	var camara := Camera3D.new()
	camara.fov = 46.0
	root.add_child(camara)
	camara.make_current()
	var fondo := TextureRect.new()
	fondo.texture = load("res://Assets/FondoCombate.png")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(fondo)
	var vision: CanvasLayer = load("res://escenas/Exploración/vision_cabeza.tscn").instantiate()
	root.add_child(vision)
	var interfaz := CanvasLayer.new()
	interfaz.layer = 5
	root.add_child(interfaz)
	var titulo := Label.new()
	titulo.position = Vector2(24, 24)
	titulo.add_theme_font_size_override("font_size", 26)
	interfaz.add_child(titulo)
	DirAccess.make_dir_recursive_absolute("/tmp/theseus-vision-cabezas")
	await process_frame
	for nombre in CABEZAS:
		var cabeza := load("res://Recursos/partes/cabeza_%s.tres" % nombre) as CabezaInventario
		assert(cabeza != null and cabeza.vision_material != null, "Falta visión: " + nombre)
		estado.equipo["cabeza"] = cabeza
		estado.inventario_cambiado.emit()
		assert(vision.get_node("Efecto").material == cabeza.vision_material)
		assert(vision.get_node("Efecto").visible)
		assert(is_equal_approx(camara.fov, 46.0 * cabeza.vision_fov_multiplicador))
		# Otra modificación de inventario no debe pisar un FOV transitorio.
		camara.fov -= 2.0
		estado.inventario_cambiado.emit()
		assert(is_equal_approx(camara.fov, 46.0 * cabeza.vision_fov_multiplicador - 2.0))
		camara.fov += 2.0
		titulo.text = nombre.to_upper() + " — HUD sin filtro"
		await process_frame
		await RenderingServer.frame_post_draw
		var imagen := root.get_texture().get_image()
		assert(not imagen.is_empty())
		assert(imagen.save_png("/tmp/theseus-vision-cabezas/%s.png" % nombre) == OK)
		print("VISION_OK: ", nombre)
	estado.equipo["cabeza"] = null
	estado.inventario_cambiado.emit()
	assert(not vision.get_node("Efecto").visible)
	assert(vision.get_node("CopiaPantalla").copy_mode == BackBufferCopy.COPY_MODE_DISABLED)
	assert(is_equal_approx(camara.fov, 46.0))
	# Desmontar la capa también debe devolver el FOV original.
	estado.equipo["cabeza"] = load("res://Recursos/partes/cabeza_tiburon.tres")
	estado.inventario_cambiado.emit()
	vision.queue_free()
	await process_frame
	assert(is_equal_approx(camara.fov, 46.0))
	estado.equipo["cabeza"] = null
	print("VISION_TESTS_OK")
	quit()
