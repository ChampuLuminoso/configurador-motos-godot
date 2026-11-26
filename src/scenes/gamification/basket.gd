# res://src/scenes/gamification/basket.gd
# Canasta clickeable del taller. zone_id identifica la categoría que
# acepta ("motor" / "transmision" / "descarte") y se configura desde el
# Inspector en cada instancia de basket.tscn dentro de coupon_game.tscn,
# para no acoplar este script al enum interno de coupon_game.gd.
#
# La zona clickeable es grande (ocupa un tercio del ancho de la pantalla,
# pegada abajo) para que sea fácil soltar la pieza ahí — no hay que
# apuntarle justo al ícono de la caja.
#
# Rediseño visual: el título, el subtítulo y el color de acento de cada
# canasta se configuran también desde el Inspector (title_text,
# subtitle_text, accent_color). La etiqueta va sobre una tarjeta oscura
# para que se lea bien sobre el piso claro del taller, y la canasta
# destella en verde/rojo cuando se clasifica un repuesto (flash()).
class_name RepairBasket
extends Area2D

signal basket_clicked(zone_id: String)

@export var zone_id: String = "motor"
@export var title_text: String = "Motor"
@export var subtitle_text: String = ""
@export var accent_color: Color = Color(0.95, 0.5, 0.15, 1.0)

@onready var sprite: Sprite2D = $Sprite
@onready var etiqueta: PanelContainer = $Etiqueta
@onready var titulo: Label = $Etiqueta/VBox/Titulo
@onready var subtitulo: Label = $Etiqueta/VBox/Subtitulo

func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_aplicar_estilo()

func _aplicar_estilo() -> void:
	titulo.text = title_text
	titulo.add_theme_color_override("font_color", accent_color)
	subtitulo.text = subtitle_text
	subtitulo.visible = not subtitle_text.is_empty()

	# Copia el estilo de tarjeta del tema y le pinta el borde con el color
	# de acento de esta canasta, sin tocar el estilo compartido.
	var base_style: StyleBox = etiqueta.get_theme_stylebox("panel")
	var estilo: StyleBoxFlat = base_style.duplicate() as StyleBoxFlat
	if estilo == null:
		return
	estilo.border_color = accent_color
	estilo.border_width_left = 2
	estilo.border_width_top = 2
	estilo.border_width_right = 2
	estilo.border_width_bottom = 4
	etiqueta.add_theme_stylebox_override("panel", estilo)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		basket_clicked.emit(zone_id)

func _on_mouse_entered() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.18, 1.18, 1.18, 1.0), 0.1)

func _on_mouse_exited() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.1)

# Destello de retroalimentación: verde si el repuesto estaba bien
# clasificado, rojo si no. Se llama desde coupon_game.gd.
func flash(acierto: bool) -> void:
	modulate = Color(0.55, 1.0, 0.6, 1.0) if acierto else Color(1.0, 0.45, 0.45, 1.0)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 0.5)
