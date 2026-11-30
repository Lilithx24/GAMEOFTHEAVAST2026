class_name ZonaDrop
extends Control

signal carta_soltada(skill: Skill, parte: ParteEnemigo)

func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	return data is Skill and _parte_bajo_raton() != null

func _drop_data(_pos: Vector2, data: Variant) -> void:
	var parte := _parte_bajo_raton()
	if parte:
		print("drop en: ", parte.name)
		carta_soltada.emit(data, parte)

func _todas_las_partes(nodo: Node, lista: Array[ParteEnemigo]) -> void:
	for hijo in nodo.get_children():
		if hijo is ParteEnemigo:
			lista.append(hijo)
		_todas_las_partes(hijo, lista)

func _parte_bajo_raton() -> ParteEnemigo:
	var lista: Array[ParteEnemigo] = []
	_todas_las_partes(get_parent(), lista)
	lista.reverse()   # el último del árbol se dibuja encima
	for parte in lista:
		if parte.datos == null:
			continue
		var sprite := parte.obtener_sprite()
		if sprite and sprite.is_visible_in_tree() \
				and sprite.is_pixel_opaque(sprite.get_local_mouse_position()):
			return parte
	return null
