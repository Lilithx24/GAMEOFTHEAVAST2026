class_name Personaje
extends Node

signal murio
signal esquivo
signal vida_cambiada
signal recibio_dano
signal estado_aplicado(mensaje: String)

###### stats ######
var vidaMax: int = 50
var staminaBase: int = 2
var stamina: int = 2
var evasion: int = 0
var proteccion: float = 0.0
var modDmg: int = 0
var evasionTemp: int = 0
var proteccionTemp: float = 0.0
var modDmgTemp: float = 1.0

var vidaActual: int
var partes: Array[PartePersonaje]
var estados: Array[String] = []
var stun: int = 0
var debilContador: int = 0
var debilEstado: int = 0
@onready var barra_vida: ProgressBar = $ProgressBarJ
var staminaActual: int

func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func actualizar_barra() -> void:
	barra_vida.max_value = vidaMax
	barra_vida.value = vidaActual


func sufrirDmg(damage: int):
	var reduccion: float = proteccion / 100.0          
	var danoFinal: float = damage * (1.0 - reduccion)  
	if clampi(int(vidaActual - danoFinal), 0, vidaMax) < vidaActual:
		recibio_dano.emit()
	setVidaActual(vidaActual - danoFinal)
		
	if vidaActual <= 0:
		murio.emit()
		

func _esquivo() -> void:
	esquivo.emit()

func setVidaActual(vida: int) -> int:
	vidaActual = clampi(vida, 0, vidaMax) #Esta mierda es pa que no baje de 0 (Código reciclado)
	EstadoPartida.vida_actual_guardada = vidaActual
	vida_cambiada.emit()
	return vidaActual
	
func notificar_estado(mensaje: String) -> void:
	estado_aplicado.emit(mensaje)
	
	
