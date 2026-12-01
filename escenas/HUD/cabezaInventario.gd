class_name CabezaInventario
extends ParteInventario

@export var evasion: int
@export var modDmg: int
@export var modDmgTemp: float = 1.0
@export var stamina: int

## Efecto de pantalla en exploración. Vacío mantiene la visión normal.
@export var vision_material: ShaderMaterial

## Amplía el campo visible real antes de aplicar la lente del shader.
@export_range(0.75, 2.0, 0.05) var vision_fov_multiplicador: float = 1.0
