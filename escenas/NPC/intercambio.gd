extends Node2D

# Mensajes variables editables en el nodo raíz de Intercambio.
@export_multiline var mensaje_espera: String = ""
@export_multiline var mensaje_sin_ofertas: String = ""
@export_multiline var mensaje_sin_piezas: String = ""
@export_multiline var mensaje_resumen: String = ""
@export_multiline var mensaje_no_disponible: String = ""
@export_multiline var mensaje_trato_hecho: String = ""
@export_multiline var mensaje_despedida: String = ""
@export_multiline var mensaje_error_salida: String = ""

var opcion := -1
var seleccion := -1
var fuentes: Array[Dictionary] = []
var botones: Array[Button] = []
var ocupado := false
var terminado := false
var cargando_nivel := false
var voz = preload("res://escenas/Audio/voz_mercader.gd").new()

@onready var lista: ItemList = %Inventario
@onready var aceptar: Button = %Aceptar
@onready var salir: Button = %Salir
@onready var resumen: Label = %Resumen
@onready var estado_texto: Label = %Estado
@onready var contador_llave: Label = %ContadorLlave
@onready var boton_llave: Button = %ObtenerLlave

func _ready() -> void:
	voz.name = "VozMercader"
	add_child(voz)
	boton_llave.pressed.connect(_recoger_llave)
	EstadoPartida.progreso_llave_cambiado.connect(_actualizar_llave)
	_actualizar_llave()
	# Precargamos el nivel en segundo plano mientras el jugador mira el menú
	ResourceLoader.load_threaded_request(EstadoPartida.ESCENA_NIVEL)
	
	botones.assign([%Torso, %Brazo, %Cabeza, %Piernas])
	var ofertas = EstadoPartida.intercambio_npc.preparar(EstadoPartida)
	for i in botones.size():
		var boton := botones[i]
		boton.visible = i < ofertas.size()
		if i >= ofertas.size():
			continue
		var pieza: ParteInventario = ofertas[i]
		boton.tooltip_text = pieza.nombre + "\n" + pieza.descripcion_habilidad
		boton.get_node("Contenido/Imagen").texture = pieza.textura
		boton.get_node("Contenido/Nombre").text = pieza.nombre
		boton.pressed.connect(_seleccionar_oferta.bind(i))
	_cargar_piezas()
	lista.item_selected.connect(_seleccionar_pieza)
	aceptar.pressed.connect(_aceptar)
	salir.pressed.connect(_salir)
	if ofertas.is_empty():
		estado_texto.text = mensaje_espera if not EstadoPartida.intercambio_npc.disponible(EstadoPartida) else mensaje_sin_ofertas
	if fuentes.is_empty():
		resumen.text = mensaje_sin_piezas
	voz.hablar(estado_texto.text)

func _actualizar_llave() -> void:
	contador_llave.text = "%d/3 enemies defeated" % EstadoPartida.enemigos_derrotados_para_llave()
	boton_llave.disabled = not EstadoPartida.puede_recoger_llave()
	boton_llave.text = "Key obtained" if EstadoPartida.tiene_llave_pasillo3 else "Get key"


func _recoger_llave() -> void:
	if EstadoPartida.recoger_llave():
		voz.hablar("Here's your key.")


func _cargar_piezas() -> void:
	for i in EstadoPartida.inventario.size():
		_agregar_pieza("inventario", i, EstadoPartida.inventario[i])
	for i in EstadoPartida.inventario_temporal:
		_agregar_pieza("temporal", i, EstadoPartida.inventario_temporal[i])

func _agregar_pieza(zona: String, indice: int, pieza: ParteInventario) -> void:
	if pieza == null:
		return
	fuentes.append({"zona": zona, "indice": indice, "pieza": pieza})
	lista.add_item(pieza.nombre, pieza.textura)

func _seleccionar_oferta(indice: int) -> void:
	if ocupado or terminado:
		return
	opcion = indice
	for i in botones.size():
		botones[i].set_pressed_no_signal(i == opcion)
	_actualizar_resumen()

func _seleccionar_pieza(indice: int) -> void:
	seleccion = indice
	_actualizar_resumen()

func _actualizar_resumen() -> void:
	aceptar.disabled = terminado or ocupado or opcion < 0 or seleccion < 0
	if not aceptar.disabled:
		resumen.text = mensaje_resumen.format({"entregada": fuentes[seleccion].pieza.nombre, "recibida": EstadoPartida.intercambio_npc.ofertas[opcion].nombre})

func _aceptar() -> void:
	if ocupado or terminado or seleccion < 0 or opcion < 0:
		return
	var fuente := fuentes[seleccion]
	var recibida: ParteInventario = EstadoPartida.intercambio_npc.ofertas[opcion]
	if not EstadoPartida.intercambio_npc.entregar(EstadoPartida, fuente.zona, fuente.indice, fuente.pieza, opcion):
		resumen.text = mensaje_no_disponible
		voz.hablar(resumen.text)
		aceptar.disabled = true
		return
	ocupado = true
	terminado = true
	aceptar.disabled = true
	salir.disabled = true
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for boton in botones:
		boton.disabled = true
	resumen.text = mensaje_trato_hecho.format({"recibida": recibida.nombre})
	estado_texto.text = mensaje_despedida
	voz.hablar(resumen.text + " " + estado_texto.text)
	await $NPC1.aceptar()
	ocupado = false
	salir.disabled = false
	salir.grab_focus()

func _salir() -> void:
	if ocupado:
		return
	voz.detener()
	
	if has_meta("nivel_guardado"):
		var nivel: Node = get_meta("nivel_guardado")
		var npc: Node = get_meta("npc_origen")
		
		# Volvemos a meter el nivel ya cargado en memoria (0 ms)
		if is_instance_valid(nivel):
			get_tree().root.add_child(nivel)
			get_tree().current_scene = nivel
		
		if is_instance_valid(npc):
			npc.entrando = false
		
		queue_free()
		return
	
	var error := get_tree().change_scene_to_file(EstadoPartida.ESCENA_NIVEL)
	if error != OK:
		resumen.text = mensaje_error_salida

func _error_al_salir() -> void:
	resumen.text = mensaje_error_salida
	cargando_nivel = false
	salir.disabled = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_salir()
