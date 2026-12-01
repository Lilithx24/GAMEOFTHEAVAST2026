extends RefCounted

const TAMANO := Vector2i(900, 1000)


static func crear(equipo: Dictionary, brazos: Array[ParteInventario]) -> Image:
	var foto := Image.create(TAMANO.x, TAMANO.y, false, Image.FORMAT_RGBA8)
	foto.fill(Color.TRANSPARENT)
	# Recortar el margen transparente permite combinar sprites de tamaños distintos.
	var torso := _recorte(equipo.get("torso"))
	var tam_torso := _encajar(torso, Vector2i(300, 360))
	var centro := TAMANO.x / 2
	var arriba := 300
	# El recorte humano incluye un brazo en la propia ilustración: el abdomen
	# termina antes que la imagen. Anclar al cuerpo evita dejar las piernas flotando.
	var parte_torso := equipo.get("torso") as ParteInventario
	var torso_humano := parte_torso != null and parte_torso.textura != null and parte_torso.textura.resource_path.ends_with("ENEMIGO1/torsohumano.png")
	var ancho_cuerpo := roundi(tam_torso.x * 0.65) if torso_humano else tam_torso.x
	var alto_cuerpo := roundi(tam_torso.y * 0.68) if torso_humano else tam_torso.y
	var izquierda := centro - ancho_cuerpo / 2
	var abajo := arriba + alto_cuerpo
	var piernas := _recorte(equipo.get("piernas"))
	var tam_piernas := _encajar(piernas, Vector2i(370, 320))
	_pegar(foto, piernas, tam_piernas, Vector2i(centro - tam_piernas.x / 2, abajo - 35))
	# Cada hueco conserva su lado y su altura, incluidos los huecos vacíos.
	# Hasta tres pares: los torsos de seis brazos muestran los seis equipados.
	for i in mini(brazos.size(), TorsoInventario.MAX_BRAZOS):
		var brazo := _recorte(brazos[i])
		var tam_brazo := _encajar(brazo, Vector2i(245, 240))
		var lado_izquierdo := i % 2 == 0
		if brazo != null and lado_izquierdo:
			brazo.flip_x()
		var x := izquierda - tam_brazo.x + 45 if lado_izquierdo else izquierda + ancho_cuerpo - 45
		var y := arriba + 25 + (i / 2) * 90
		_pegar(foto, brazo, tam_brazo, Vector2i(x, y))
	_pegar(foto, torso, tam_torso, Vector2i(izquierda, arriba))
	var cabeza := _recorte(equipo.get("cabeza"))
	var tam_cabeza := _encajar(cabeza, Vector2i(240, 240))
	_pegar(foto, cabeza, tam_cabeza, Vector2i(centro - tam_cabeza.x / 2, arriba - tam_cabeza.y + 35))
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
