# res://src/scenes/configurator/configurator_panel.gd
# ---------------------------------------------------------------------------
# Actualizado con mecánicas de interacción básicas (mismo patrón aplicado
# en el proyecto del curso): entrada por teclado que reutiliza los
# mismos callbacks de siempre, y una zona de interacción que resalta
# qué opción está bajo el mouse. Nada del flujo reactivo con EventBus /
# GlobalManager cambia.
# ---------------------------------------------------------------------------
extends Control

# Cada moto del catálogo (MotoData) trae una foto por color, así que ya
# no se pinta una imagen base con un tinte: al elegir un color se cambia
# la foto. Estos son solo los colores de los círculos de los botones.
const COLOR_SWATCHES: Dictionary = {
	"Negro": Color("1a1a1a"),
	"Rojo": Color("d62828"),
	"Azul": Color("1d4ed8"),
}

@onready var btn_color_negro: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridColores/BtnColorNegro
@onready var btn_color_rojo: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridColores/BtnColorRojo
@onready var btn_color_azul: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridColores/BtnColorAzul

@onready var btn_parabrisas: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridAccesorios/BtnParabrisas
@onready var btn_alforjas: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridAccesorios/BtnAlforjas
@onready var btn_escape: Button = $HBoxMain/SidebarScroll/PanelSidebar/GridAccesorios/BtnEscape

# Laboratorio 9 — lista de rines generada automáticamente desde
# GlobalManager.rims (catálogo de Resource), ningún botón escrito a mano.
@onready var grid_rines: Container = $HBoxMain/SidebarScroll/PanelSidebar/GridRines
@onready var wheel_composition: WheelComposition = $HBoxMain/PanelVista/WheelComposition

@onready var vista_moto: TextureRect = $HBoxMain/PanelVista/VistaMoto
@onready var lbl_placeholder: Label = $HBoxMain/PanelVista/VistaMoto/LblPlaceholder
@onready var btn_voltear: Button = $HBoxMain/PanelVista/BtnVoltear
@onready var selector_moto: HBoxContainer = $HBoxMain/PanelVista/SelectorMoto
@onready var btn_moto_anterior: Button = $HBoxMain/PanelVista/SelectorMoto/BtnMotoAnterior
@onready var btn_moto_siguiente: Button = $HBoxMain/PanelVista/SelectorMoto/BtnMotoSiguiente
@onready var lbl_moto_nombre: Label = $HBoxMain/PanelVista/SelectorMoto/LblMotoNombre
@onready var lbl_color_actual: Label = $HBoxMain/SidebarScroll/PanelSidebar/LblColorActual
@onready var lbl_teclas: Label = $LblTeclas
@onready var lbl_total: Label = $BarraInferior/LblTotal
@onready var lbl_zona_activa: Label = $LblZonaActiva

func _ready() -> void:
	# Solo avisas la intención, no decides qué pasa después.
	btn_color_negro.pressed.connect(_on_color_button_pressed.bind("Negro"))
	btn_color_rojo.pressed.connect(_on_color_button_pressed.bind("Rojo"))
	btn_color_azul.pressed.connect(_on_color_button_pressed.bind("Azul"))

	btn_parabrisas.toggled.connect(_on_accessory_button_toggled.bind("Parabrisas"))
	btn_alforjas.toggled.connect(_on_accessory_button_toggled.bind("Alforjas"))
	btn_escape.toggled.connect(_on_accessory_button_toggled.bind("Escape Deportivo"))

	btn_voltear.pressed.connect(_on_btn_voltear_pressed)

	# Selector de moto: las flechas solo aparecen si el catálogo tiene
	# más de una moto.
	btn_moto_anterior.pressed.connect(_cambiar_moto.bind(-1))
	btn_moto_siguiente.pressed.connect(_cambiar_moto.bind(1))
	var hay_varias_motos: bool = GlobalManager.moto_database.motos.size() > 1
	btn_moto_anterior.visible = hay_varias_motos
	btn_moto_siguiente.visible = hay_varias_motos
	if hay_varias_motos:
		lbl_teclas.text = "1-3 color · 4-6 accesorios · flechas moto"

	# Laboratorio 9 — un botón por cada rin del catálogo, generado
	# automáticamente. Agregar un rin nuevo a rim_database.tres no
	# requiere tocar esta pantalla.
	for rim: RimData in GlobalManager.rims:
		var boton_rin: Button = Button.new()
		boton_rin.text = "%s (%s)" % [rim.display_name, _formatear_precio(rim.price)]
		boton_rin.pressed.connect(_on_rim_button_pressed.bind(rim))
		grid_rines.add_child(boton_rin)

	EventBus.rim_total_changed.connect(_on_rim_total_changed)

	# --- Zona de interacción: resalta qué opción está bajo el mouse ---
	for boton_zona: Dictionary in [
		{"nodo": btn_color_negro, "nombre": "Color Negro"},
		{"nodo": btn_color_rojo, "nombre": "Color Rojo"},
		{"nodo": btn_color_azul, "nombre": "Color Azul"},
		{"nodo": btn_parabrisas, "nombre": "Parabrisas"},
		{"nodo": btn_alforjas, "nombre": "Alforjas"},
		{"nodo": btn_escape, "nombre": "Escape Deportivo"},
	]:
		var boton: Button = boton_zona["nodo"]
		boton.mouse_entered.connect(_on_zona_mouse_entered.bind(boton_zona["nombre"]))
		boton.mouse_exited.connect(_on_zona_mouse_exited)

	# Escuchas lo que GlobalManager decide, sin llamarlo directamente.
	EventBus.color_changed.connect(_on_color_changed)
	EventBus.moto_changed.connect(_on_moto_changed)
	EventBus.total_changed.connect(_on_total_changed)

	_restaurar_estado_actual()
	_reproducir_fade_in()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	# El teclado reutiliza los mismos callbacks que los botones: nada de
	# lógica de selección duplicada.
	match event.keycode:
		KEY_1:
			_on_color_button_pressed("Negro")
		KEY_2:
			_on_color_button_pressed("Rojo")
		KEY_3:
			_on_color_button_pressed("Azul")
		KEY_4:
			_alternar_accesorio_por_teclado(btn_parabrisas, "Parabrisas")
		KEY_5:
			_alternar_accesorio_por_teclado(btn_alforjas, "Alforjas")
		KEY_6:
			_alternar_accesorio_por_teclado(btn_escape, "Escape Deportivo")
		KEY_7:
			_on_btn_voltear_pressed()
		KEY_LEFT:
			_cambiar_moto(-1)
		KEY_RIGHT:
			_cambiar_moto(1)

func _alternar_accesorio_por_teclado(boton: Button, nombre_accesorio: String) -> void:
	boton.button_pressed = not boton.button_pressed
	_on_accessory_button_toggled(boton.button_pressed, nombre_accesorio)

func _reproducir_fade_in() -> void:
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.25)

func _restaurar_estado_actual() -> void:
	# Si vuelves a esta pantalla, recuperas lo que ya tenías elegido.
	_mostrar_imagen_color(GlobalManager.color_actual)

	if GlobalManager.accesorios_activos.has("Parabrisas"):
		btn_parabrisas.button_pressed = true
	if GlobalManager.accesorios_activos.has("Alforjas"):
		btn_alforjas.button_pressed = true
	if GlobalManager.accesorios_activos.has("Escape Deportivo"):
		btn_escape.button_pressed = true

	# Laboratorio 9 — si ya habías elegido rines, se vuelven a mostrar.
	for wheel: String in ["front", "rear"]:
		var rim_id: String = GlobalManager.moto_rines.get(wheel, "")
		if rim_id.is_empty():
			continue
		for rim: RimData in GlobalManager.rims:
			if rim.id == rim_id:
				wheel_composition.aplicar_rim_guardado(rim, wheel)
				break

	_actualizar_total_combinado()

func _on_color_button_pressed(nombre_color: String) -> void:
	EventBus.color_selected.emit(nombre_color)

func _on_accessory_button_toggled(activado: bool, nombre_accesorio: String) -> void:
	EventBus.accessory_toggled.emit(nombre_accesorio, activado)

func _on_color_changed(nombre_color: String) -> void:
	_mostrar_imagen_color(nombre_color)

func _on_moto_changed(_moto_id: String) -> void:
	_mostrar_imagen_color(GlobalManager.color_actual)

## Pasa a la moto anterior (-1) o siguiente (+1) del catálogo, dando la
## vuelta al llegar al final. Solo avisa: GlobalManager confirma con
## moto_changed y esta pantalla se actualiza en _on_moto_changed.
func _cambiar_moto(paso: int) -> void:
	var motos: Array[MotoData] = GlobalManager.moto_database.motos
	if motos.size() < 2:
		return
	var indice: int = 0
	for i: int in range(motos.size()):
		if motos[i].id == GlobalManager.moto_actual_id:
			indice = i
			break
	var nuevo: int = posmod(indice + paso, motos.size())
	EventBus.moto_selected.emit(motos[nuevo].id)

## Muestra la foto de la moto actual en el color elegido. Si todavía no
## se ha elegido color (o esa moto no lo tiene), muestra "Negro", o el
## primero que tenga.
func _mostrar_imagen_color(nombre_color: String) -> void:
	var moto: MotoData = GlobalManager.get_moto_actual()
	if moto == null:
		return

	var color_mostrado: String = nombre_color
	if not moto.has_color(color_mostrado):
		var colores: Array[String] = moto.get_colors()
		color_mostrado = "Negro" if moto.has_color("Negro") else (colores[0] if not colores.is_empty() else "")

	var textura: Texture2D = moto.get_texture_for(color_mostrado)
	if textura != vista_moto.texture:
		vista_moto.texture = textura
		vista_moto.modulate = Color(1, 1, 1, 0.0)
		var tween: Tween = create_tween()
		tween.tween_property(vista_moto, "modulate", Color.WHITE, 0.15)

	lbl_moto_nombre.text = moto.display_name
	if GlobalManager.color_actual == "Sin seleccionar":
		lbl_color_actual.text = "Color: sin seleccionar"
	else:
		lbl_color_actual.text = "Color: %s" % GlobalManager.color_actual
	_actualizar_botones_color(moto)

## Los botones de color son círculos del color que representan. El
## elegido se marca con un borde naranja más grueso, y se ocultan los
## colores que la moto actual no tenga.
func _actualizar_botones_color(moto: MotoData) -> void:
	for par: Dictionary in [
		{"nombre": "Negro", "boton": btn_color_negro},
		{"nombre": "Rojo", "boton": btn_color_rojo},
		{"nombre": "Azul", "boton": btn_color_azul},
	]:
		var nombre: String = par["nombre"]
		var boton: Button = par["boton"]
		boton.visible = moto.has_color(nombre)
		_estilizar_boton_color(boton, COLOR_SWATCHES[nombre], GlobalManager.color_actual == nombre)

func _estilizar_boton_color(boton: Button, color: Color, seleccionado: bool) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = color
	normal.set_corner_radius_all(24)
	normal.set_border_width_all(4 if seleccionado else 2)
	normal.border_color = Color(1.0, 0.6, 0.2) if seleccionado else Color(1, 1, 1, 0.35)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.border_color = Color(1.0, 0.75, 0.4)
	hover.set_border_width_all(4)

	for nombre_estilo: String in ["normal", "pressed", "focus", "disabled"]:
		boton.add_theme_stylebox_override(nombre_estilo, normal)
	boton.add_theme_stylebox_override("hover", hover)

## "Espejo" horizontal: no es un giro 3D real, pero deja ver la moto
## mirando hacia el otro lado con una sola imagen.
func _on_btn_voltear_pressed() -> void:
	vista_moto.flip_h = not vista_moto.flip_h

func _on_total_changed(_nuevo_total: int) -> void:
	_actualizar_total_combinado()

func _on_rim_total_changed(_nuevo_total: int) -> void:
	_actualizar_total_combinado()

## Laboratorio 9 — el botón de un rin no sabe a qué rueda se aplica;
## eso lo decide WheelComposition según cuál esté activa en ese momento.
func _on_rim_button_pressed(rim: RimData) -> void:
	wheel_composition._on_rim_selected(rim)

## El total mostrado ahora suma accesorios + rines, en vez de ser cada
## uno un número aparte.
func _actualizar_total_combinado() -> void:
	lbl_total.text = "Total: $%d" % (GlobalManager.precio_total + GlobalManager.moto_rines_total)

## Formatea un entero con puntos de miles, estilo "$180.000", igual que
## el texto escrito a mano en los botones de accesorios.
func _formatear_precio(valor: int) -> String:
	var texto: String = str(valor)
	var resultado: String = ""
	var contador: int = 0
	for i in range(texto.length() - 1, -1, -1):
		resultado = texto[i] + resultado
		contador += 1
		if contador % 3 == 0 and i != 0:
			resultado = "." + resultado
	return "$" + resultado

func _on_zona_mouse_entered(nombre_zona: String) -> void:
	lbl_zona_activa.text = "Zona activa: %s" % nombre_zona

func _on_zona_mouse_exited() -> void:
	lbl_zona_activa.text = "Zona activa: ninguna"
