extends Slot

@onready var etiqueta_nombre: Label = $Contenido/Textos/Nombre
@onready var etiqueta_habilidad: Label = $Contenido/Textos/DescripcionHabilidad
@onready var etiqueta_stamina: Label = $Contenido/Stamina
@onready var etiqueta_usos: Label = $Contenido/Usos


func poner_item(nuevo: ParteInventario) -> void:
	super.poner_item(nuevo)
	etiqueta_nombre.text = nuevo.nombre if nuevo != null else ""
	etiqueta_habilidad.text = nuevo.descripcion_habilidad if nuevo != null else ""
	
	if nuevo is BrazoInventario:
		var brazo := nuevo as BrazoInventario
		etiqueta_stamina.text = "%d STA" % brazo.staSkill
		etiqueta_stamina.show()
		etiqueta_usos.text = "%d/%d" % [brazo.usos_actuales(), brazo.usosTotales]
		etiqueta_usos.show()
	else:
		etiqueta_stamina.text = ""
		etiqueta_stamina.hide()
		etiqueta_usos.text = ""
		etiqueta_usos.hide()
