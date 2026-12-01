class_name Combate
extends Node2D

const ESCENA_SKILL := preload("res://escenas/assetsCombate/skill.tscn")
const ESCENA_PERSONAJE := preload("res://escenas/assetsCombate/personaje.tscn")
const ESCENA_PARTE_PERSONAJE := preload("res://escenas/assetsCombate/assetsPersonaje/partePersonaje.tscn")
const ESCENA_MUERTE := preload("res://escenas/PantallaMuerte/PantallaMuerte.tscn")
const ESCENA_PLANTA_CERO := preload("res://escenas/Exploración/Pisos/PlantaCero.tscn")
const ESCENA_VICTORIA := preload("res://escenas/PantallaVictoria/PantallaVictoria.tscn")

var parteEnemigaSeleccionada: ParteEnemigo
@onready var enemigo_actual: Enemigo = $Enemigo
var personaje: Personaje
var combate_terminado: bool = false
var turno_enemigo := false
var resolviendo_carta := false
var partes_usadas: Dictionary = {}
var skillSolicitada: bool = false
var sonidos = preload("res://escenas/Audio/sonidos_combate.gd").new()
@onready var barra_vida: ProgressBar = $PanelJugador/CanvasLayer/Interfaz/ProgressBarJ
@onready var contenedor = $PanelJugador/CapaCartas/ManoCartas
@onready var aviso_turno: Control = $PanelJugador/CanvasLayer/AvisoTurno
@onready var aviso_esquiva: Control = $PanelJugador/CanvasLayer/AvisoEsquiva
@onready var vida_texto: Label = $PanelJugador/CanvasLayer/Interfaz/VidaTexto
@onready var contador_stamina: Control = $PanelJugador/CanvasLayer/Interfaz/ContadorStamina
@onready var label_armadura: Label = $PanelJugador/CanvasLayer/Interfaz/Armadura
@onready var label_evasion: Label = $PanelJugador/CanvasLayer/Interfaz/Evasion
@onready var label_dano: Label = $"PanelJugador/CanvasLayer/Interfaz/Daño extra"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sonidos.name = "SonidosCombate"
	add_child(sonidos)
	contenedor = $PanelJugador/CapaCartas/ManoCartas
	enemigo_actual.configurar_apariencia(EstadoPartida.tipo_enemigo_actual)
	for parte in enemigo_actual.partes:
		parte.carta_soltada.connect(_on_carta_soltada)
		parte.recibio_dano.connect(sonidos.reproducir.bind(&"golpe_enemigo"))
	personaje = crearPersonaje(EstadoPartida.obtener_vida_maxima(), [])
	personaje.esquivo.connect(_mostrar_esquiva)
	personaje.esquivo.connect(sonidos.reproducir.bind(&"esquiva_jugador"))
	personaje.recibio_dano.connect(sonidos.reproducir.bind(&"golpe_jugador"))
	personaje.estado_aplicado.connect(_mostrar_esquiva)
	personaje.vida_cambiada.connect(actualizar_barraJ)
	$PanelJugador/CanvasLayer/AvisoEsquiva.hide()
	aplicarEstadísticas()
	EstadoPartida.inventario_cambiado.connect(_solicitar_skills)
	reconstruirSkills()
	personaje.staminaActual = personaje.stamina
	updateSkills()
	personaje.murio.connect(_on_personaje_murio)
	actualizar_barraJ()


func _solicitar_skills() -> void:
	skillSolicitada = true
	_retirar_cartas_huerfanas()
	aplicarEstadísticas()
	
	
func aplicarEstadísticas() -> void:
	var cabeza: ParteInventario = EstadoPartida.equipo["cabeza"]
	var piernas: ParteInventario = EstadoPartida.equipo["piernas"]
	var torso: ParteInventario = EstadoPartida.equipo["torso"]

	###### aplicar los bufos a las estadísticas de los items ######
	personaje.stamina = personaje.staminaBase + stat(cabeza, "stamina") + stat(piernas, "stamina")
	personaje.evasion =  stat(cabeza, "evasion") + stat(piernas, "evasion") + stat(torso, "evasion") + personaje.evasionTemp
	personaje.proteccion = stat(cabeza, "proteccion") + stat(piernas, "proteccion") + stat(torso, "proteccion") + personaje.proteccionTemp
	personaje.modDmg = stat(cabeza, "modDmg") + stat(piernas, "modDmg")
	actualizarTextoStats()

func actualizarTextoStats() -> void:
	label_armadura.text = "%d" % [personaje.proteccion]
	label_evasion.text = "%d" % [personaje.evasion]
	label_dano.text = "%d" % [personaje.modDmg]


# Solo cuando cambia el equipo (y al empezar el combate)
func reconstruirSkills() -> void:
	for hijo in contenedor.get_children():
		contenedor.remove_child(hijo)
		hijo.queue_free()

	for parte in EstadoPartida.brazos_equipados:
		var brazo := parte as BrazoInventario   # null si el hueco está vacío o no es un brazo
		if brazo == null:
			continue
		var carta := crearSkill(brazo.nombreSkill, brazo.dmgSkill, brazo.staSkill, brazo, brazo.efectos)
		if partes_usadas.has(brazo):
			carta.marcarUsada()



	updateSkills()
	
	
###### Funciones de instanciamiento ######

func crearPersonaje(vida: int,partes: Array[PartePersonaje]) -> Personaje:
	var personaje: Personaje = ESCENA_PERSONAJE.instantiate()
	add_child(personaje)
	personaje.vidaMax = vida
	if EstadoPartida.vida_actual_guardada < 0:
		personaje.vidaActual = vida          # primer combate: vida completa
	else:
		personaje.vidaActual = mini(EstadoPartida.vida_actual_guardada, vida)
	EstadoPartida.vida_actual_guardada = personaje.vidaActual
	personaje.actualizar_barra()
	personaje.partes = partes
	var cabeza: ParteInventario = EstadoPartida.equipo["cabeza"]
	if cabeza != null:
		personaje.modDmgTemp = stat(cabeza, "modDmgTemp")
	else :
		personaje.modDmgTemp = 1.0
	return personaje


func crearSkill(nombre: String, dmg: int, sta: int, origen: BrazoInventario = null, efectos: Array[String] = []) -> Skill:
	var skill: Skill = ESCENA_SKILL.instantiate()
	skill.parte_origen = origen
	skill.nombreSkill= nombre
	skill.dmgSkill = dmg
	skill.staSkill = sta
	skill.efectos = efectos
	contenedor.add_child(skill)
	return skill

###### Fin funciones instanciamiento ######

func _on_carta_soltada(skill: Skill, parte: ParteEnemigo) -> void:
	if combate_terminado or turno_enemigo or resolviendo_carta or not skill.disponible or skill.usada:
		return
	if skill.get_parent() != contenedor or skill.staSkill > personaje.staminaActual:
		return
	if skill.parte_origen and not EstadoPartida.brazos_equipados.has(skill.parte_origen):
		return
	if skill.parte_origen:
		partes_usadas[skill.parte_origen] = true
	parteEnemigaSeleccionada = parte
	resolviendo_carta = true
	aviso_turno.hide()
	skill.marcarUsada()
	if skill.dmgSkill != 0:
		await _onSkillElegida(skill.dmgSkill + personaje.modDmg, skill.staSkill, skill.efectos)
	else:
		await _onSkillElegida(skill.dmgSkill, skill.staSkill, skill.efectos)
	resolviendo_carta = false
	if not combate_terminado and is_instance_valid(skill) and skill.parte_origen and skill.parte_origen.renueva_carta_al_usar:
		_reemplazar_carta_usada(skill)
	if not combate_terminado:
		updateSkills()


func _reemplazar_carta_usada(skill: Skill) -> void:
	if skill.get_parent() != contenedor or not EstadoPartida.brazos_equipados.has(skill.parte_origen):
		return
	var posicion := skill.get_index()
	partes_usadas.erase(skill.parte_origen)
	contenedor.remove_child(skill)
	var nueva := crearSkill(skill.nombreSkill, skill.dmgSkill, skill.staSkill, skill.parte_origen, skill.efectos)
	contenedor.move_child(nueva, posicion)
	nueva.updateDisponibilidad(personaje.staminaActual)
	skill.queue_free()
	updateSkills()

func _onSkillElegida(dmg: int, sta: int, efectos: Array[String]) -> void:
	if combate_terminado:
		return
	personaje.staminaActual -= sta
	personaje.actualizar_barra()
	actualizar_barraJ()
	var probImpacto: int = (100 - parteEnemigaSeleccionada.datos.evasion)
	var tiradaAtaque: int = randi() % 100
	if tiradaAtaque < probImpacto || "atrapado" in parteEnemigaSeleccionada.datos.estados:
		if "sanacion" not in efectos:
			parteEnemigaSeleccionada.sufrirDmg((dmg*personaje.modDmgTemp)*(1 - 0.25 * personaje.debilEstado))
			enemigo_actual.actualizar_barra()
		if "multihit2" in efectos:
			await get_tree().create_timer(0.1).timeout
			parteEnemigaSeleccionada.sufrirDmg((dmg*personaje.modDmgTemp)*(1 - 0.25 * personaje.debilEstado))
			enemigo_actual.actualizar_barra()
		if "multihit3" in efectos:
			await get_tree().create_timer(0.1).timeout
			parteEnemigaSeleccionada.sufrirDmg((dmg*personaje.modDmgTemp)*(1 - 0.25 * personaje.debilEstado))
			enemigo_actual.actualizar_barra()
			await get_tree().create_timer(0.1).timeout
			parteEnemigaSeleccionada.sufrirDmg((dmg*personaje.modDmgTemp)*(1 - 0.25 * personaje.debilEstado))
			enemigo_actual.actualizar_barra()
		if "debil" in efectos:
			enemigo_actual.debilContador = enemigo_actual.debilContador + 1
		if "stun" in efectos:
			enemigo_actual.stun = enemigo_actual.stun + 1
		if "atrapar" in efectos:
			if not parteEnemigaSeleccionada.datos.estados.has("atrapado"):
				parteEnemigaSeleccionada.datos.estados.append("atrapado")
	elif "sanacion" not in efectos and (dmg > 0 or "debil" in efectos or "stun" in efectos or "atrapar" in efectos):
		_mostrar_esquiva("Enemy Dodged")
		sonidos.reproducir(&"esquiva_enemigo")
	if "sanacion" in efectos:
		personaje.setVidaActual(personaje.vidaActual + dmg)
		personaje.actualizar_barra()
		actualizar_barraJ()
	if "proteccion1" in efectos:
		personaje.proteccionTemp = 10
		aplicarEstadísticas()
	if "evasion1" in efectos:
		personaje.evasionTemp = 10
		aplicarEstadísticas()
	personaje.modDmgTemp = 1.0
	if parteEnemigaSeleccionada.vidaActual == 0 \
			and parteEnemigaSeleccionada.datos.vital:
		ganarCombate()
		return
	updateSkills()

func actualizar_barraJ() -> void:
	barra_vida.max_value = personaje.vidaMax
	barra_vida.value = personaje.vidaActual
	vida_texto.text = "%d / %d" % [personaje.vidaActual, personaje.vidaMax]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interactuar"):
		terminarTurno()

func terminarTurno() -> void:
	if combate_terminado or turno_enemigo or resolviendo_carta:
		return
	turno_enemigo = true
	aviso_turno.hide()
	############# Esto checkea los brazos que se han quedado sin usos para eliminarlos
	for i in EstadoPartida.brazos_equipados.size():
		var brazo := EstadoPartida.brazos_equipados[i] as BrazoInventario
		if brazo != null and brazo.usos_actuales() <= 0:
			EstadoPartida.brazos_equipados[i] = null
	_retirar_cartas_huerfanas()
	####################################
	if combate_terminado:
		return
	await enemigo_actual.turno(personaje)
	turno_enemigo = false
	if combate_terminado:
		return
	partes_usadas.clear()
	personaje.actualizar_barra()
	actualizar_barraJ()
	for hijo in contenedor.get_children():
		if hijo is Skill:
			hijo.recuperar()
	if skillSolicitada == true:
		reconstruirSkills()
		skillSolicitada = false

	personaje.staminaActual = personaje.stamina - personaje.stun #recargamos la estamina quitandole estamina al personaje por cada contador de stun
	personaje.stun = 0 #reseteamos el contador de stuns del personaje
	personaje.proteccionTemp = 0.0
	personaje.evasionTemp = 0
	var cabeza: ParteInventario = EstadoPartida.equipo["cabeza"]
	if cabeza != null:
		personaje.modDmgTemp = stat(cabeza, "modDmgTemp")
	else :
		personaje.modDmgTemp = 1.0
	if personaje.debilContador > 0: #actualizamos los turnos de débil
		personaje.debilEstado = 1
		personaje.debilContador = personaje.debilContador - 1
	else:
		personaje.debilEstado = 0
	
	updateSkills()


func updateSkills() -> void:
	var hay_jugada := false
	contador_stamina.actualizar(personaje.staminaActual)
	for hijo in contenedor.get_children():
		if hijo is Skill:
			hijo.updateDisponibilidad(personaje.staminaActual)
			if hijo.disponible and not hijo.usada:
				hay_jugada = true
	aviso_turno.visible = not combate_terminado and not turno_enemigo and not resolviendo_carta and not hay_jugada and not aviso_esquiva.visible

func stat(pieza: ParteInventario, nombre: String):
	if pieza == null:
		return 0
	var valor = pieza.get(nombre)
	return valor if valor != null else 0
	
func _retirar_cartas_huerfanas() -> void:
	for hijo in contenedor.get_children():
		var carta := hijo as Skill
		if carta == null or carta.parte_origen == null:
			continue
		if not EstadoPartida.brazos_equipados.has(carta.parte_origen):
			contenedor.remove_child(carta)
			carta.queue_free()

func ganarCombate() -> void:
	if combate_terminado:
		return
	aviso_turno.hide()
	aviso_esquiva.hide()
	combate_terminado = true
	
	# El tipo del encuentro identifica al boss, independientemente de su nombre.
	var es_boss: bool = enemigo_actual.tipo_enemigo == 4
	
	if not EstadoPartida.enemigo_actual_id.is_empty():
		EstadoPartida.registrar_enemigo_derrotado(EstadoPartida.enemigo_actual_id)
	EstadoPartida.enemigo_actual_id = ""
	
	if es_boss:
		contenedor.hide()
		EstadoPartida.menu_abierto = "victoria"
		var pantalla := ESCENA_VICTORIA.instantiate()
		add_child(pantalla)
		pantalla.reiniciarNivel.connect(EstadoPartida.reiniciarDemo)
		get_tree().paused = true
		return
		
	EstadoPartida.volver_de_combate = true
	FundidoNegro.cambiar_escena(ESCENA_PLANTA_CERO)

func _on_personaje_murio() -> void:
	if combate_terminado:
		return
	aviso_turno.hide()
	aviso_esquiva.hide()
	combate_terminado = true   # bloquea cartas y fin de turno
	contenedor.hide()
	
	# Detener el resto del audio sin cortar el impacto que acaba de causar la muerte.
	for reproductor in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if reproductor.playing and not sonidos.is_ancestor_of(reproductor):
			reproductor.stop()
			
	var pantalla := ESCENA_MUERTE.instantiate()
	add_child(pantalla)
	pantalla.reiniciarNivel.connect(EstadoPartida.reiniciarNivel)
	get_tree().paused = true

func _on_button_pressed() -> void:
	pass # Replace with function body.

func _mostrar_esquiva(texto: String = "Dodged") -> void:
	if combate_terminado:
		return
	aviso_turno.hide()
	aviso_esquiva.get_node("Texto").text = texto
	aviso_esquiva.show()
	aviso_esquiva.get_node("Temporizador").start()

func _ocultar_esquiva() -> void:
	aviso_esquiva.hide()
	updateSkills()
