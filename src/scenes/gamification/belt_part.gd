# res://src/scenes/gamification/belt_part.gd
# Un repuesto que se desliza por la cinta transportadora, de izquierda a
# derecha, hasta que el jugador le hace clic para "tomarlo" (held = true,
# coupon_game.gd lo toma desde ahí y lo mueve con el mouse) o hasta que
# llega al final de la cinta sin ser tomado (left_belt).
#
# A diferencia del repuesto "que caía" del diseño anterior, esto ya no
# usa física (RigidBody2D): es un Area2D que solo se mueve en línea
# recta y detecta clics con su propia señal input_event.
class_name BeltPart
extends Area2D

signal picked_up(part: BeltPart)
signal left_belt(part: BeltPart)

var part_data: PartData
var held: bool = false:
	set(value):
		held = value
		_refresh_effects()

# Laboratorio 12 — mouse_over se actualiza con las señales nativas de
# Area2D (mouse_entered/mouse_exited, disponibles porque input_pickable
# ya está activo) y controla si se muestra el contorno de interacción.
var mouse_over: bool = false

@export var speed: float = 140.0
@export var despawn_x: float = 1220.0

@onready var sprite: Sprite2D = $Sprite
@onready var outline_sprite: Sprite2D = $OutlineSprite

# Guarda el ShaderMaterial del "tembleque" definido en la escena, igual
# que el patrón de pizza.gd con heat_material: se retira del sprite
# mientras no se usa y se reasigna solo mientras held == true.
var wobble_material: ShaderMaterial

func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

	wobble_material = sprite.material
	sprite.material = null

	if part_data != null:
		_aplicar_part_data()
	_refresh_effects()

func _process(delta: float) -> void:
	if held:
		return
	position.x += speed * delta
	if position.x >= despawn_x:
		left_belt.emit(self)
		queue_free()

func set_part(data: PartData) -> void:
	part_data = data
	if is_node_ready():
		_aplicar_part_data()

func _aplicar_part_data() -> void:
	if part_data and part_data.texture:
		if sprite:
			sprite.texture = part_data.texture
		if outline_sprite:
			outline_sprite.texture = part_data.texture

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if held:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked_up.emit(self)

func _on_mouse_entered() -> void:
	mouse_over = true
	_refresh_effects()

func _on_mouse_exited() -> void:
	mouse_over = false
	_refresh_effects()

# Laboratorio 12 — dos efectos visuales independientes, igual que en
# Pizza Rush: el contorno aparece cuando el repuesto es interactuable
# (todavía en la cinta, sin tomar) y el mouse está encima; el tembleque
# se activa únicamente mientras el repuesto está siendo cargado
# (held == true), representando que el jugador lo tiene en la mano.
func _refresh_effects() -> void:
	if not is_node_ready():
		return
	outline_sprite.visible = mouse_over and not held
	if wobble_material:
		sprite.material = wobble_material if held else null
