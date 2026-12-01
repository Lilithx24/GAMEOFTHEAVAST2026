class_name Enemigo
extends Node2D
@onready var barra_vida: ProgressBar = $ProgressBar
var partes: Array[ParteEnemigo]
@export_enum("Enemigo 1", "Enemigo 2", "Enemigo 3", "Enemigo 4", "Boss") var tipo_enemigo: int = 0
@export_group("Fichas de enemigos")
@export var ficha_enemigo_1: FichaEnemigo
@export var ficha_enemigo_2: FichaEnemigo
@export var ficha_enemigo_3: FichaEnemigo
@export var ficha_enemigo_4: FichaEnemigo
@export var ficha_boss: FichaEnemigo
@export_group("Estados de combate")
@export var stun: int = 0
@export var debilContador: int = 0
@export var debilEstado: int = 0

const PARTE_ENEMIGO := preload("res://escenas/assetsCombate/assetsEnemigo/parteEnemigo.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	configurar_apariencia(tipo_enemigo)


func configurar_apariencia(tipo: int) -> void:
	for p in partes:
		if is_instance_valid(p):
			remove_child(p)
			p.queue_free()
	partes.clear()
	
	tipo_enemigo = clampi(tipo, 0, 4)
	var marionetas := _marionetas()
	for i in marionetas.size():
		marionetas[i].visible = i == tipo_enemigo
	var fichas: Array[FichaEnemigo] = [ficha_enemigo_1, ficha_enemigo_2, ficha_enemigo_3, ficha_enemigo_4, ficha_boss]
	var ficha := fichas[tipo_enemigo]
	if ficha != null:
#		$Objetivo.vidaMax = ficha.vida_maxima
#		$Objetivo.vidaActual = ficha.vida_maxima
		for parte in ficha.partes:
			partes.append(crearPartes(parte))
	actualizar_barra()
	
##### Instanciar las partes #####
func crearPartes(DataParte: DatosParte) -> ParteEnemigo:
	var parte: ParteEnemigo = PARTE_ENEMIGO.instantiate()
	parte.datos = DataParte.duplicate()      # copia propia: vida y estados independientes
	parte.datos.estados = []
	parte.vidaActual = parte.datos.vidaMax
	var marioneta: Node2D = _marionetas()[tipo_enemigo]
	parte.sprite_origen = marioneta.get_node_or_null(DataParte.ruta_sprite) as Sprite2D
	parte.parteDestruida.connect(parteDestruida)
	add_child(parte)
	return parte

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func actualizar_barra() -> void:
	var vida_max_total := 0
	var vida_actual_total := 0
	for parte in partes:
		vida_max_total += parte.datos.vidaMax
		vida_actual_total += parte.vidaActual
	barra_vida.max_value = vida_max_total
	barra_vida.value = vida_actual_total

func turno(objetivo: Personaje) -> void:
	#checkea si el enemigo está débil y actualiza los valores
	if debilContador > 0:
		debilEstado = 1
		debilContador -= 1
	else:
		debilEstado = 0
	if stun == 0:
		var brazo_elegido := parte_brazo_aleatoria()
		if brazo_elegido == null:
			return
		var marioneta: Node2D = _marionetas()[tipo_enemigo]
		var animacion: AnimationPlayer = marioneta.get_node("AnimationPlayer")
		# Todos los enemigos comparten las animaciones asalto y RESET.
		animacion.play("asalto", -1, 2.0)
		await get_tree().create_timer(0.12).timeout
		await ataque(objetivo, brazo_elegido.datos.dmg, brazo_elegido.datos.efectos)
		if animacion.is_playing():
			await animacion.animation_finished
		animacion.play("RESET")
		animacion.advance(0)
		animacion.stop()
	else:
		stun = stun - 1 
		
###### funciones auxiliares a turno ######
func _marionetas() -> Array[Node2D]:
	return [$Objetivo/Enemigo1, $Objetivo/Enemigo2, $Objetivo/Enemigo3, $Objetivo/Enemigo4, $Objetivo/Boss]


func parte_brazo_aleatoria() -> ParteEnemigo:
	var brazos: Array[ParteEnemigo] = []
	for parte in partes:
		if parte.datos.tags.has("brazo"):
			brazos.append(parte)
	if brazos.is_empty():
		return null
	return brazos.pick_random()


func ataque(objetivo: Personaje, dmg: int, efectos: Array[String]) -> void:
	print("Ataque enemigo con efectos: ", efectos)
	var probImpacto: int = (100 - objetivo.evasion)
	var tiradaAtaque: int = randi() % 100
	if tiradaAtaque < probImpacto || objetivo.estados.has("atrapado"):
		if "sanacion" in efectos:
			for parte in partes:
				parte.setVidaActual(parte.vidaActual + dmg)
			actualizar_barra()
		else:
			objetivo.sufrirDmg(dmg*(1 - 0.25 * debilEstado))
		if "multihit2" in efectos:
			await get_tree().create_timer(0.1).timeout
			if objetivo.vidaActual <= 0:
				return
			objetivo.sufrirDmg(dmg*(1 - 0.25 * debilEstado))
		if "multihit3" in efectos:
			await get_tree().create_timer(0.1).timeout
			if objetivo.vidaActual <= 0:
				return
			objetivo.sufrirDmg(dmg*(1 - 0.25 * debilEstado))
			await get_tree().create_timer(0.1).timeout
			if objetivo.vidaActual <= 0:
				return
			objetivo.sufrirDmg(dmg*(1 - 0.25 * debilEstado))
		if "debil" in efectos:
			objetivo.debilContador = objetivo.debilContador + 1
			objetivo.notificar_estado("The enemy weakened you!")
		if "stun" in efectos:
			objetivo.stun = objetivo.stun + 1
			objetivo.notificar_estado("The enemy stunned you!")
		if "atrapar" in efectos:
			if not objetivo.estados.has("atrapado"):
				objetivo.estados.append("atrapado")
			objetivo.notificar_estado("The enemy trapped you!")
	else:
		objetivo._esquivo()


func parteDestruida(datos: DatosParte) -> void:
	if "piernas" in datos.tags:
		for parte in partes:
			parte.datos.evasion = maxi(parte.datos.evasion - 70, 0)
	# Quitar la parte destruida del array
	for i in range(partes.size() - 1, -1, -1):
		if partes[i].datos == datos:
			partes.remove_at(i)
			break
	actualizar_barra()
	
