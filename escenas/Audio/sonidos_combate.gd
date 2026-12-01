extends Node

const SONIDOS := {
	&"golpe_enemigo": preload("res://Audio/SFX/Combate/golpe_enemigo.wav"),
	&"golpe_jugador": preload("res://Audio/SFX/Combate/golpe_jugador.wav"),
	&"esquiva_enemigo": preload("res://Audio/SFX/Combate/esquiva_enemigo.wav"),
	&"esquiva_jugador": preload("res://Audio/SFX/Combate/esquiva_jugador.wav"),
}

var voces: Array[AudioStreamPlayer] = []
var siguiente := 0
var variacion := RandomNumberGenerator.new()


func _ready() -> void:
	# Dejar terminar el golpe final aunque victoria o muerte pausen el combate.
	process_mode = Node.PROCESS_MODE_ALWAYS
	variacion.randomize()
	for i in 4:
		var voz := AudioStreamPlayer.new()
		voz.bus = &"Efectos"
		add_child(voz)
		voces.append(voz)


func reproducir(evento: StringName) -> void:
	var voz := voces[siguiente]
	siguiente = (siguiente + 1) % voces.size()
	voz.stream = SONIDOS[evento]
	voz.volume_db = -10.0 if evento == &"golpe_enemigo" or evento == &"golpe_jugador" else -13.0
	# RNG propio: el sonido no altera las tiradas de impacto del juego.
	voz.pitch_scale = variacion.randf_range(0.95, 1.05)
	voz.play()
