extends CanvasLayer

@onready var copia: BackBufferCopy = $CopiaPantalla
@onready var efecto: ColorRect = $Efecto

var _camara: Camera3D
var _fov_original: float
var _multiplicador_actual: float = -1.0


func _ready() -> void:
	if not EstadoPartida.inventario_cambiado.is_connected(_actualizar_vision):
		EstadoPartida.inventario_cambiado.connect(_actualizar_vision)
	_actualizar_vision()
	# La cámara activa puede terminar de registrarse después de este CanvasLayer.
	_actualizar_vision.call_deferred()


func _actualizar_vision() -> void:
	var cabeza := EstadoPartida.equipo.get("cabeza") as CabezaInventario
	var material_vision: ShaderMaterial = cabeza.vision_material if cabeza != null else null
	efecto.material = material_vision
	efecto.visible = material_vision != null
	# Copiar después del acabado retro y antes de la interfaz.
	copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT if material_vision != null else BackBufferCopy.COPY_MODE_DISABLED
	_actualizar_fov(cabeza.vision_fov_multiplicador if cabeza != null else 1.0)


func _actualizar_fov(multiplicador: float) -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport()
	if vp == null:
		return
	var camara := vp.get_camera_3d()
	if camara == null:
		return
	if camara != _camara:
		_restaurar_fov()
		_camara = camara
		_fov_original = camara.fov
		_multiplicador_actual = -1.0
	if not is_equal_approx(multiplicador, _multiplicador_actual):
		_camara.fov = clampf(_fov_original * multiplicador, 1.0, 110.0)
		_multiplicador_actual = multiplicador
	


func _restaurar_fov() -> void:
	if is_instance_valid(_camara):
		_camara.fov = _fov_original


func _exit_tree() -> void:
	_restaurar_fov()
