class_name CabezaInventario
extends ParteInventario

@export var evasion: int
@export var modDmg: int
@export var modDmgTemp: float = 1.0
@export var stamina: int

## Efecto de pantalla en exploración. Vacío mantiene la visión normal.
@export var vision_material: ShaderMaterial
