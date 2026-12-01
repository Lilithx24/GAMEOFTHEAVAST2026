class_name ParteEnemigo
extends TextureRect

const COLOR_HOVER := Color(1.3, 1.3, 1.3)

@export var datos: DatosParte   # los datos ahora vienen de un recurso
var vidaActual: int
var sprite_origen: Sprite2D
var mascara: BitMap

signal parteDestruida(datos: DatosParte)
signal recibio_dano
signal carta_soltada(skill: Skill, parte: ParteEnemigo)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if sprite_origen == null or sprite_origen.texture == null:
		return
	self_modulate.a = 0.0                    # invisible: solo recibe el ratón
	texture = sprite_origen.texture
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	var tam := sprite_origen.texture.get_size() * sprite_origen.global_scale.abs()
	size = tam
	global_position = sprite_origen.global_position
	if sprite_origen.centered:
		global_position -= tam * 0.5
	mascara = BitMap.new()
	mascara.create_from_image_alpha(sprite_origen.texture.get_image(), 0.1)
	mouse_entered.connect(func(): sprite_origen.modulate = COLOR_HOVER)
	mouse_exited.connect(func(): sprite_origen.modulate = Color.WHITE)

# La hitbox es la silueta opaca, no el rectángulo
func _has_point(punto: Vector2) -> bool:
	if mascara == null or size.x <= 0.0 or size.y <= 0.0:
		return false
	var tam := Vector2(mascara.get_size())
	var px := Vector2i(punto / size * tam)
	if px.x < 0 or px.y < 0 or px.x >= int(tam.x) or px.y >= int(tam.y):
		return false
	return mascara.get_bitv(px)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

func sufrirDmg(damage: int):
	var reduccion: float = datos.proteccion / 100.0          
	var danoFinal: float = damage * (1.0 - reduccion)  
	if clampi(int(vidaActual - danoFinal), 0, datos.vidaMax) < vidaActual:
		recibio_dano.emit()
	var nuevaVida = setVidaActual(vidaActual - danoFinal)
	print("vida restante: ", nuevaVida)

func setVidaActual(vida: int) -> int:
	vidaActual = clampi(vida, 0, datos.vidaMax) #Esta mierda es pa que no baje de 0
	if vidaActual == 0:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if sprite_origen != null:
			sprite_origen.modulate = Color(0.3, 0.3, 0.3, 0.6)
		parteDestruida.emit(datos)
	return vidaActual

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Skill

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	carta_soltada.emit(data, self)
