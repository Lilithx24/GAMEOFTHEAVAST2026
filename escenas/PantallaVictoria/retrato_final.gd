extends RefCounted

const TAMANO := Vector2i(900, 1000)

# Ajustes finos por nombre de archivo de torso (offset_hombros, offset_cadera, escala_ancho)
const AJUSTES_TORSO := {
	"torsohumano.png": { "ancho": 0.65, "alto": 0.68, "hombro_y": 35, "cadera_y": -30 },
	"default":         { "ancho": 0.85, "alto": 0.90, "hombro_y": 30, "cadera_y": -35 },
}


static func crear(equipo: Dictionary, brazos: Array[ParteInventario]) -> Image:
	var foto := Image.create(TAMANO.x, TAMANO.y, false, Image.FORMAT_RGBA8)
	foto.fill(Color.TRANSPARENT)

	var parte_torso := equipo.get("torso") as ParteInventario
	var torso := _recorte(parte_torso)
	var tam_torso := _encajar(torso, Vector2i(280, 320))

	var ruta_torso := parte_torso.textura.resource_path if (parte_torso != null and parte_torso.textura != null) else ""
	var ajuste: Dictionary = AJUSTES_TORSO["default"]
	for clave: String in AJUSTES_TORSO.keys():
		if clave != "default" and ruta_torso.to_lower().contains(clave.replace(".png", "").replace("_", "")):
			ajuste = AJUSTES_TORSO[clave]
			break

	var centro := TAMANO.x / 2
	var arriba := 260 # Subimos un poco el conjunto para que las piernas no toquen el borde inferior

	var ancho_cuerpo := roundi(tam_torso.x * float(ajuste["ancho"]))
	var alto_cuerpo := roundi(tam_torso.y * float(ajuste["alto"]))
	var izquierda_cuerpo := centro - ancho_cuerpo / 2
	var abajo_cuerpo := arriba + alto_cuerpo

	# 1. Piernas (detrás del torso)
	var piernas := _recorte(equipo.get("piernas"))
	var tam_piernas := _encajar(piernas, Vector2i(340, 340))
	_pegar(foto, piernas, tam_piernas, Vector2i(centro - tam_piernas.x / 2, abajo_cuerpo + int(ajuste["cadera_y"])))

	# 2. Brazos (detrás del torso, anclados a los hombros)
	for i in mini(brazos.size(), TorsoInventario.MAX_BRAZOS):
		var brazo := _recorte(brazos[i])
		if brazo == null:
			continue
		var tam_brazo := _encajar(brazo, Vector2i(230, 230))
		var lado_izquierdo := i % 2 == 0
		if lado_izquierdo:
			brazo.flip_x()
		# Solapamiento de 55px hacia dentro del hombro para evitar brazos flotando
		var x := izquierda_cuerpo - tam_brazo.x + 55 if lado_izquierdo else izquierda_cuerpo + ancho_cuerpo - 55
		var y := arriba + int(ajuste["hombro_y"]) + (i / 2) * 75
		_pegar(foto, brazo, tam_brazo, Vector2i(x, y))

	# 3. Torso (centrado respecto a su caja real)
	_pegar(foto, torso, tam_torso, Vector2i(centro - tam_torso.x / 2, arriba))

	# 4. Cabeza (encima del cuello con solapamiento de 40px)
	var cabeza := _recorte(equipo.get("cabeza"))
	var tam_cabeza := _encajar(cabeza, Vector2i(220, 220))
	_pegar(foto, cabeza, tam_cabeza, Vector2i(centro - tam_cabeza.x / 2, arriba - tam_cabeza.y + 40))

	return foto
	
static func _recorte(parte: ParteInventario) -> Image:
	if parte == null or parte.textura == null:
		return null
	var imagen := parte.textura.get_image()
	if imagen == null or imagen.is_empty():
		return null
	if imagen.is_compressed():
		if imagen.decompress() != OK:
			return null
	imagen.convert(Image.FORMAT_RGBA8)
	var region := imagen.get_used_rect()
	return imagen.get_region(region) if region.has_area() else null


static func _encajar(imagen: Image, limite: Vector2i) -> Vector2i:
	if imagen == null:
		return limite
	var escala := minf(float(limite.x) / imagen.get_width(), float(limite.y) / imagen.get_height())
	return Vector2i(maxi(1, roundi(imagen.get_width() * escala)), maxi(1, roundi(imagen.get_height() * escala)))


static func _pegar(foto: Image, pieza: Image, tamano: Vector2i, posicion: Vector2i) -> void:
	if pieza == null:
		return
	pieza.resize(tamano.x, tamano.y, Image.INTERPOLATE_LANCZOS)
	foto.blend_rect(pieza, Rect2i(Vector2i.ZERO, tamano), posicion)
