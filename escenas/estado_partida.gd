extends Node
signal inventario_cambiado
signal progreso_llave_cambiado

const ESCENA_NIVEL := "res://escenas/Exploración/Pisos/PlantaCero.tscn"
const DERROTAS_PARA_LLAVE := 3
const ENEMIGOS_PARA_LLAVE := [
	"planta_cero_enemigo_1", "planta_cero_enemigo_2",
	"planta_cero_enemigo_3", "planta_cero_enemigo_4",
]

var tiene_llave_pasillo3 := false

var objetos_examinados: Dictionary = {}
var recompensas_cajas: Dictionary = {}
var estados_puertas: Dictionary = {}
var intercambio_npc = preload("res://escenas/NPC/estado_intercambio.gd").new()
const EstiloIntercambio = preload("res://escenas/NPC/estilo_intercambio.gd")
var volver_de_intercambio: bool = false
var tutorial_intercambio_visto := false
var transform_jugador: Transform3D
var volver_de_combate: bool = false
var enemigos_derrotados: Dictionary = {}
var enemigo_actual_id: String = ""
var tipo_enemigo_actual: int = 0
var vida_actual_guardada: int = -1

var menu_abierto: String = ""   # "" = ninguno, "shift", "pausa"

var inventario_inicializado: bool = false

var inventario: Array[ParteInventario] = []

# Los huecos adicionales solo existen mientras contienen una pieza devuelta.
var inventario_temporal: Dictionary = {}
var siguiente_hueco_temporal: int = 0

var equipo: Dictionary = {
	"cabeza": null,
	"torso": null,
	"piernas": null
}

@export var brazos_equipados: Array[ParteInventario] = []
@export var piernas_equipadas: ParteInventario
@export var cabeza_equipada: ParteInventario


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var tema := EstiloIntercambio.crear_tema()
	ResourceSaver.save(tema, "res://tema_global.tres")
	ProjectSettings.set_setting("gui/theme/custom", "")
	ThemeDB.fallback_font = tema.default_font
	ThemeDB.fallback_font_size = tema.default_font_size

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func obtener_vida_maxima() -> int:
	var torso := equipo["torso"] as TorsoInventario
	if torso == null:
		return 50   # vida base si no llevas torso (ajusta el valor)
	return torso.vidaMax

func obtener_capacidad_brazos() -> int:
	var torso := equipo["torso"] as TorsoInventario

	if torso == null:
		return 0

	return clampi(torso.slotsBrazos, 1, TorsoInventario.MAX_BRAZOS)

func inicializar_inventario(items: Array[ParteInventario]) -> void:
	if inventario_inicializado:
		return

	inventario.resize(20)

	for i in mini(items.size(), inventario.size()):
		inventario[i] = items[i]

	inventario_inicializado = true


func fue_examinado(id_objeto: String) -> bool:
	return objetos_examinados.has(id_objeto)


func recoger_parte(id_objeto: String, parte: ParteInventario) -> String:
	if id_objeto.is_empty() or parte == null:
		return "error"
	if fue_examinado(id_objeto):
		return "recogido"

	var items_vacios: Array[ParteInventario] = []
	inicializar_inventario(items_vacios)
	var hueco := inventario.find(null)
	if hueco == -1:
		return "lleno"

	# Un ejemplar independiente por hallazgo, también para sus futuros usos.
	inventario[hueco] = parte.duplicate(true) as ParteInventario
	objetos_examinados[id_objeto] = true
	inventario_cambiado.emit()
	return "ok"


func parte_en(zona: String, indice: int = 0) -> ParteInventario:
	match zona:
		"inventario":
			return inventario[indice] if indice >= 0 and indice < inventario.size() else null
		"temporal":
			return inventario_temporal.get(indice)
		"brazo":
			return brazos_equipados[indice] if indice >= 0 and indice < brazos_equipados.size() else null
		_:
			return equipo.get(zona)


func admite_parte(parte: ParteInventario, posicion: String, indice: int = 0) -> bool:
	if parte == null:
		return false
	match posicion:
		"torso":
			return parte is TorsoInventario and parte.tags.has("torso")
		"cabeza", "piernas":
			return equipo["torso"] != null and parte.tags.has(posicion)
		"brazo":
			return indice >= 0 and indice < obtener_capacidad_brazos() and parte.tags.has("brazo")
	return false


func puede_equipar(origen: String, indice_origen: int, destino: String, indice_destino: int) -> bool:
	if origen == destino and indice_origen == indice_destino:
		return false
	var pieza := parte_en(origen, indice_origen)
	if not admite_parte(pieza, destino, indice_destino):
		return false
	# Entre enganches solo se intercambian brazos compatibles.
	if origen != "inventario" and origen != "temporal":
		return origen == "brazo" and destino == "brazo"
	return true


func equipar_parte(origen: String, indice_origen: int, destino: String, indice_destino: int = 0) -> bool:
	if not puede_equipar(origen, indice_origen, destino, indice_destino):
		return false
	var pieza := parte_en(origen, indice_origen)
	var anterior := parte_en(destino, indice_destino)
	_quitar_de(origen, indice_origen)
	_poner_equipo(destino, indice_destino, pieza)
	if origen == "brazo":
		_poner_equipo(origen, indice_origen, anterior)
	elif anterior != null:
		_guardar_pieza_devuelta(anterior)
	_ajustar_a_torso()
	inventario_cambiado.emit()
	return true


func desequipar_parte(posicion: String, indice: int = 0) -> bool:
	if posicion not in ["cabeza", "torso", "piernas", "brazo"]:
		return false
	var pieza := parte_en(posicion, indice)
	if pieza == null:
		return false
	_quitar_de(posicion, indice)
	_guardar_pieza_devuelta(pieza)
	_ajustar_a_torso()
	inventario_cambiado.emit()
	return true


func _quitar_de(zona: String, indice: int) -> void:
	match zona:
		"inventario":
			inventario[indice] = null
		"temporal":
			inventario_temporal.erase(indice)
		_:
			_poner_equipo(zona, indice, null)


func _poner_equipo(posicion: String, indice: int, pieza: ParteInventario) -> void:
	if posicion == "brazo":
		if brazos_equipados.size() < TorsoInventario.MAX_BRAZOS:
			brazos_equipados.resize(TorsoInventario.MAX_BRAZOS)
		brazos_equipados[indice] = pieza
	else:
		equipo[posicion] = pieza


func _guardar_pieza_devuelta(pieza: ParteInventario) -> void:
	var hueco := inventario.find(null)
	if hueco >= 0:
		inventario[hueco] = pieza
	else:
		inventario_temporal[siguiente_hueco_temporal] = pieza
		siguiente_hueco_temporal += 1


func _ajustar_a_torso() -> void:
	if equipo["torso"] == null:
		for posicion in ["cabeza", "piernas"]:
			var pieza: ParteInventario = equipo[posicion]
			if pieza != null:
				equipo[posicion] = null
				_guardar_pieza_devuelta(pieza)
	var capacidad := obtener_capacidad_brazos()
	for i in range(capacidad, brazos_equipados.size()):
		if brazos_equipados[i] != null:
			_guardar_pieza_devuelta(brazos_equipados[i])
			brazos_equipados[i] = null


func registrar_enemigo_derrotado(id_enemigo: String) -> void:
	if id_enemigo.is_empty() or enemigos_derrotados.get(id_enemigo, false):
		return
	enemigos_derrotados[id_enemigo] = true
	progreso_llave_cambiado.emit()


func enemigos_derrotados_para_llave() -> int:
	var cantidad := 0
	for id_enemigo in ENEMIGOS_PARA_LLAVE:
		if enemigos_derrotados.get(id_enemigo, false):
			cantidad += 1
	return cantidad


func puede_recoger_llave() -> bool:
	return not tiene_llave_pasillo3 and enemigos_derrotados_para_llave() >= DERROTAS_PARA_LLAVE


func recoger_llave() -> bool:
	if not puede_recoger_llave():
		return false
	# Objeto de progreso: no ocupa huecos ni se puede entregar al mercader.
	tiene_llave_pasillo3 = true
	progreso_llave_cambiado.emit()
	return true


func reiniciarDemo() -> void:
	reiniciarNivel("res://escenas/Inicio/ComicInicio.tscn")


func reiniciarNivel(escena_destino: String = ESCENA_NIVEL) -> void:
	inventario.clear()
	inventario_inicializado = false
	inventario_temporal.clear()
	siguiente_hueco_temporal = 0
	tutorial_intercambio_visto = false
	menu_abierto = ""
	equipo = {"cabeza": null, "torso": null, "piernas": null}
	brazos_equipados.clear()
	objetos_examinados.clear()
	recompensas_cajas.clear()
	estados_puertas.clear()
	intercambio_npc.reiniciar()
	volver_de_intercambio = false
	enemigos_derrotados.clear()
	tiene_llave_pasillo3 = false
	progreso_llave_cambiado.emit()
	enemigo_actual_id = ""
	tipo_enemigo_actual = 0
	volver_de_combate = false
	transform_jugador = Transform3D()   # posición inicial
	vida_actual_guardada = -1
	get_tree().paused = false
	get_tree().change_scene_to_file(escena_destino)
	inventario_cambiado.emit()
