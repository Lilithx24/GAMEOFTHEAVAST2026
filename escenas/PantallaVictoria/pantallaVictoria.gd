extends CanvasLayer

signal reiniciarNivel

const RETRATO_FINAL := preload("res://escenas/PantallaVictoria/retrato_final.gd")

var retrato: ImageTexture

@onready var boton: Button = $BotonPhotobooth


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona con el juego pausado
	# Congelar la composición al ganar, antes de cualquier reinicio o cambio de equipo.
	retrato = ImageTexture.create_from_image(RETRATO_FINAL.crear(EstadoPartida.equipo, EstadoPartida.brazos_equipados))
	$Photobooth/Margen/Panel/Margen/Contenido/Retrato.texture = retrato
	boton.pressed.connect(_abrir_photobooth)
	$Photobooth/Margen/Panel/Margen/Contenido/Acciones/Volver.pressed.connect(_volver)
	$Photobooth/Margen/Panel/Margen/Contenido/Acciones/Reiniciar.pressed.connect(_on_reiniciar)
	get_viewport().size_changed.connect(_ajustar_texto)
	_ajustar_texto()
	boton.grab_focus()


func _ajustar_texto() -> void:
	boton.add_theme_font_size_override("font_size", maxi(12, int(get_viewport().get_visible_rect().size.y * 0.05)))


func _on_reiniciar() -> void:
	$Photobooth/Margen/Panel/Margen/Contenido/Acciones/Reiniciar.disabled = true
	reiniciarNivel.emit()


func _abrir_photobooth() -> void:
	$ColorRect.hide()
	boton.hide()
	$Photobooth.show()
	$Photobooth/Margen/Panel/Margen/Contenido/Acciones/Volver.grab_focus()


func _volver() -> void:
	$Photobooth.hide()
	$ColorRect.show()
	boton.show()
	boton.grab_focus()
