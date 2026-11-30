@tool
extends Control

## Fila de etiquetas en la franja inferior, con espacio para seis brazos.
@export_range(0.0, 40.0) var separacion: float = 16.0
@export_range(0.0, 20.0) var elevar_al_apuntar: float = 8.0

var enfocada: Control

func _ready() -> void:
	child_order_changed.connect(ordenar)
	resized.connect(ordenar)
	ordenar()

func _base(indice: int, cantidad: int, carta: Control) -> Dictionary:
	var huecos := maxi(6, cantidad)
	var ancho_hueco := maxf(1.0, (size.x - separacion * (huecos - 1)) / huecos)
	var escala := minf(ancho_hueco / carta.size.x, size.y / carta.size.y)
	return {
		"posicion": Vector2(indice * (carta.size.x * escala + separacion), 0.0),
		"escala": escala,
	}

func ordenar() -> void:
	if not is_instance_valid(enfocada) or enfocada.get_parent() != self:
		enfocada = null
	var cartas := get_children().filter(func(nodo: Node): return nodo is Skill)
	for i in cartas.size():
		var carta := cartas[i] as Control
		if carta == null:
			continue
		carta.size = carta.custom_minimum_size
		carta.pivot_offset = Vector2.ZERO
		var base := _base(i, cartas.size(), carta)
		carta.position = base.posicion
		carta.scale = Vector2.ONE * base.escala
		carta.rotation = 0.0
		carta.z_index = i
		if carta == enfocada:
			carta.position.y -= elevar_al_apuntar
			carta.z_index = cartas.size() + 1
		if not Engine.is_editor_hint():
			carta.mouse_filter = Control.MOUSE_FILTER_STOP if carta == enfocada else Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not event is InputEventMouseMotion or get_viewport().gui_is_dragging():
		return
	var candidata: Control
	var cartas := get_children().filter(func(nodo: Node): return nodo is Skill)
	var raton: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	for i in range(cartas.size() - 1, -1, -1):
		var carta := cartas[i] as Control
		if carta == null:
			continue
		var base := _base(i, cartas.size(), carta)
		if Rect2(base.posicion, carta.size * base.escala).has_point(raton):
			candidata = carta
			break
	if candidata == null and is_instance_valid(enfocada) and enfocada.get_parent() == self:
		if Rect2(enfocada.position, enfocada.size * enfocada.scale).has_point(raton):
			candidata = enfocada
	if candidata != enfocada:
		enfocada = candidata
		ordenar()
