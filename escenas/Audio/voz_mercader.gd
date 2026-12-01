extends Node

const CHILLIDOS: Array[AudioStream] = [
	preload("res://Audio/SFX/Mercader/chillido_1.wav"),
	preload("res://Audio/SFX/Mercader/chillido_2.wav"),
	preload("res://Audio/SFX/Mercader/chillido_3.wav"),
]

var voz := AudioStreamPlayer.new()
var pausa := Timer.new()
var variacion := RandomNumberGenerator.new()
var pendientes := 0
var ultimo := -1
var ultima_frase_ms := -1000


func _ready() -> void:
	# El diálogo pausa la exploración, pero la voz debe seguir funcionando.
	process_mode = Node.PROCESS_MODE_ALWAYS
	variacion.randomize()
	voz.bus = &"Efectos"
	voz.volume_db = -26.0
	add_child(voz)
	pausa.one_shot = true
	add_child(pausa)
	pausa.timeout.connect(_chillar)


func hablar(texto: String) -> void:
	detener()
	if texto.strip_edges().is_empty() or Time.get_ticks_msec() - ultima_frase_ms < 350:
		return
	ultima_frase_ms = Time.get_ticks_msec()
	# Una frase breve, no un loop que canse mientras se lee o se eligen piezas.
	pendientes = clampi(1 + texto.length() / 55, 1, 3)
	_chillar()


func _chillar() -> void:
	if pendientes <= 0:
		return
	var indice := variacion.randi_range(0, CHILLIDOS.size() - 2)
	if indice >= ultimo and ultimo >= 0:
		indice += 1
	ultimo = indice
	voz.stream = CHILLIDOS[indice]
	voz.pitch_scale = variacion.randf_range(0.92, 1.06)
	voz.play()
	pendientes -= 1
	if pendientes > 0:
		pausa.start(variacion.randf_range(0.55, 0.85))


func detener() -> void:
	pendientes = 0
	pausa.stop()
	voz.stop()


func _exit_tree() -> void:
	detener()
