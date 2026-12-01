extends Node3D

@export var titulo_tutorial: String = "Subject 13: \"Scavenger\""
@export_multiline var paginas_tutorial: Array[String] = [
	"Ahoy, pal! You made a really good mess back there, eh? You better be getting outta' here soon!",
	"But it is dangerous to go alone, arm yourself by pressing [SHIFT] anytime during your escape (yes, even mid-fight, you cheeky bastard).",
	"C'mon boy, give em' foes a good shmack! I left some rubbish around to aid in your travel, check the [RED BOXES]. Better safe than sorry!",
	"Oh also, check for others like ye and I (not as civilized of course!). But alas, you're different, smart! Target their limbs and make'em squirm in broken tails and wings. Capisci?"
]

var entrando := false
var pausa_anterior := false
var menu: Node
var voz = preload("res://escenas/Audio/voz_mercader.gd").new()
@onready var titulo_dialogo: Label = $Dialogo/TituloDialogo
# Variables para controlar el tutorial
var en_tutorial := false
var pagina_actual := 0

func _ready() -> void:
	voz.name = "VozMercader"
	add_child(voz)
	$Dialogo.visibility_changed.connect(_al_cambiar_visibilidad_dialogo)
	$Dialogo.unresizable = true
	$Dialogo.theme = preload("res://escenas/NPC/estilo_intercambio.gd").crear_tema()
	$Dialogo.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Dialogo.get_label().custom_minimum_size = Vector2(480, 80)
	$Dialogo.borderless = true
	$Dialogo.dialog_close_on_escape = false

	var etiqueta_texto: Label = $Dialogo.get_label()
	var contenedor_padre: Node = etiqueta_texto.get_parent()
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	contenedor_padre.add_child(columna)

	titulo_dialogo.reparent(columna)
	etiqueta_texto.reparent(columna)
	var icono_vacio := ImageTexture.new()
	$Dialogo.add_theme_icon_override("close", icono_vacio)
	$Dialogo.add_theme_icon_override("close_pressed", icono_vacio)
	$Dialogo.canceled.connect(func():
		if en_tutorial:
			$Dialogo.popup_centered(Vector2i(620, 200))
	)
	# Interceptamos el clic en el botón principal antes de que cierre el popup
	$Dialogo.get_ok_button().pressed.connect(_al_pulsar_boton_principal)

func punto_interaccion() -> Vector3:
	return $Cuerpo.global_position

func puede_interactuar_con(cuerpo: Node3D) -> bool:
	return cuerpo == $Cuerpo and not entrando and not $Dialogo.visible

func interactuar() -> void:
	if entrando or $Dialogo.visible:
		return
	
	# 1. ¿Es la primera vez y hay tutorial?
	if not EstadoPartida.intercambio_npc.tutorial_visto and not paginas_tutorial.is_empty():
		en_tutorial = true
		pagina_actual = 0
		$Dialogo.title = titulo_tutorial
		_actualizar_pagina_tutorial()
		_pausar_y_abrir_dialogo()
		return
	
	# La llave y su contador siguen disponibles aunque ya se haya hecho el trade.
	entrando = true
	_entrar.call_deferred()

func _pausar_y_abrir_dialogo() -> void:
	
	pausa_anterior = get_tree().paused
	get_tree().paused = true
	menu = get_tree().current_scene.get_node_or_null("MenuShift")
	if menu != null:
		menu.set_process_input(false)
	$Dialogo.popup_centered(Vector2i(620, 200))
	titulo_dialogo.text = titulo_tutorial
	voz.hablar($Dialogo.dialog_text)

func _actualizar_pagina_tutorial() -> void:
	$Dialogo.dialog_text = paginas_tutorial[pagina_actual]
	if pagina_actual < paginas_tutorial.size() - 1:
		$Dialogo.ok_button_text = "Next"
	else:
		$Dialogo.ok_button_text = "Capito"

func _al_pulsar_boton_principal() -> void:
	if not en_tutorial:
		return
		
	pagina_actual += 1
	if pagina_actual < paginas_tutorial.size():
		_actualizar_pagina_tutorial()
		$Dialogo.popup_centered(Vector2i(620, 200))
		voz.hablar($Dialogo.dialog_text)
	else:
		# Tutorial terminado
		en_tutorial = false
		EstadoPartida.intercambio_npc.tutorial_visto = true
		_cerrar_dialogo()
		
		entrando = true
		_entrar.call_deferred()

func _entrar() -> void:
	voz.detener()
	var escena_intercambio := load("res://escenas/NPC/Intercambio.tscn") as PackedScene
	if escena_intercambio == null:
		entrando = false
		push_error("No se pudo cargar Intercambio.tscn")
		return
	
	# Guardamos el árbol en una variable antes de desconectar el nodo actual
	var tree := get_tree()
	var nivel_actual := tree.current_scene
	var instancia := escena_intercambio.instantiate()
	
	# Guardamos la referencia al nivel en memoria
	instancia.set_meta("nivel_guardado", nivel_actual)
	instancia.set_meta("npc_origen", self)
	
	# Sacamos el nivel del árbol SIN destruirlo
	tree.root.remove_child(nivel_actual)
	
	# Metemos Intercambio como escena única activa usando la referencia guardada
	tree.root.add_child(instancia)
	tree.current_scene = instancia

func _cerrar_dialogo() -> void:
	if en_tutorial:
		return
	voz.detener()
	get_tree().paused = pausa_anterior
	if is_instance_valid(menu):
		menu.set_process_input(true)


func _al_cambiar_visibilidad_dialogo() -> void:
	if not $Dialogo.visible:
		voz.detener()
