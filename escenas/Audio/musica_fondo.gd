extends Node

const OVERWORLD := "res://Audio/Denial Overworld.wav"
const COMBATE := "res://Audio/Denial Combat.wav"
const ESCENAS_OVERWORLD := [
	"res://escenas/Inicio/ComicInicio.tscn",
	"res://escenas/Exploración/Pisos/PlantaCero.tscn",
	"res://escenas/NPC/Intercambio.tscn",
]

var reproductor := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reproductor.name = "Musica"
	reproductor.bus = &"Musica"
	reproductor.volume_db = -8.0
	add_child(reproductor)
	get_tree().scene_changed.connect(_actualizar_escena)
	_actualizar_escena.call_deferred()

func _actualizar_escena() -> void:
	var escena := get_tree().current_scene
	if escena == null:
		return
	var pista := ""
	if escena.scene_file_path in ESCENAS_OVERWORLD:
		pista = OVERWORLD
	elif escena.scene_file_path == "res://escenas/Combate.tscn":
		pista = COMBATE
	if pista.is_empty():
		reproductor.stop()
		return
	# El cómic, la exploración y la tienda comparten la misma reproducción.
	if reproductor.stream != null and reproductor.stream.resource_path == pista and reproductor.playing:
		return
	reproductor.stream = load(pista) as AudioStream
	reproductor.volume_db = -8.0
	reproductor.play()
