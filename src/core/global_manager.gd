# res://src/core/global_manager.gd
# Aquí guardas y calculas todo lo relacionado a la configuración de la
# moto. No tocas ningún botón ni Label desde este archivo: solo escuchas
# lo que te avisan por el EventBus y devuelves el resultado por ahí mismo.
extends Node

var precios_accesorios: Dictionary = {
	"Parabrisas": 150000,
	"Alforjas": 300000,
	"Escape Deportivo": 450000,
}

# Catálogo de motos (mismo patrón que los rines): la pantalla recorre
# moto_database.motos, así que agregar una moto es agregar un recurso.
var moto_database: MotoDatabase = preload("res://src/data/moto_database.tres")
var moto_actual_id: String = ""

var color_actual: String = "Sin seleccionar"
var accesorios_activos: Array[String] = []
var precio_total: int = 0

# Cupones (Laboratorio 5). Ejemplo: {"value": 50000, "minimum_purchase": 300000}
var coupons: Array[Dictionary] = []

# Laboratorio 7 — ruta del archivo de persistencia.
const SAVE_PATH: String = "user://save_data.json"

# --- Laboratorio 9 — catálogo de rines mediante Resource ---
# GlobalManager no almacena los rines disponibles: solo da acceso al
# catálogo que vive en rim_database.tres. Igual que con los ingredientes
# de la guía, agregar un rin nuevo es crear un recurso y sumarlo ahí,
# sin tocar este script ni la interfaz.
var rim_database: RimDatabase = preload("res://src/data/rim_database.tres")

var rims: Array[RimData]:
	get:
		return rim_database.rims

# Rin elegido para cada rueda, de forma independiente.
var moto_rines: Dictionary = {"front": "", "rear": ""}
var moto_rines_total: int = 0

func _ready() -> void:
	EventBus.color_selected.connect(_on_color_selected)
	EventBus.accessory_toggled.connect(_on_accessory_toggled)
	EventBus.coupon_obtained.connect(_on_coupon_obtained)
	EventBus.rim_selected.connect(_on_rim_selected)
	EventBus.moto_selected.connect(_on_moto_selected)
	load_estado()
	_asegurar_moto_valida()

# --- Catálogo de motos ---

func get_moto_actual() -> MotoData:
	return moto_database.find_by_id(moto_actual_id)

func _on_moto_selected(moto_id: String) -> void:
	if moto_database.find_by_id(moto_id) == null:
		push_warning("GlobalManager: moto desconocida -> %s" % moto_id)
		return
	moto_actual_id = moto_id
	EventBus.moto_changed.emit(moto_actual_id)
	save_estado()

# Si no hay moto elegida (primera vez) o la guardada ya no existe en el
# catálogo, se usa la primera del catálogo.
func _asegurar_moto_valida() -> void:
	if moto_database.find_by_id(moto_actual_id) != null:
		return
	if moto_database.motos.is_empty():
		return
	moto_actual_id = moto_database.motos[0].id

func _on_color_selected(color_name: String) -> void:
	color_actual = color_name
	EventBus.color_changed.emit(color_actual)
	save_estado()

func _on_accessory_toggled(accessory_id: String, active: bool) -> void:
	if not precios_accesorios.has(accessory_id):
		push_warning("GlobalManager: accesorio desconocido -> %s" % accessory_id)
		return

	if active:
		if not accesorios_activos.has(accessory_id):
			accesorios_activos.append(accessory_id)
	else:
		accesorios_activos.erase(accessory_id)

	_recalcular_total()
	save_estado()

func _recalcular_total() -> void:
	var total: int = 0
	for accessory_id: String in accesorios_activos:
		if precios_accesorios.has(accessory_id):
			total += precios_accesorios[accessory_id]

	precio_total = total
	EventBus.total_changed.emit(precio_total)

# --- Laboratorio 9 — selección de rines ---

func _on_rim_selected(rim_id: String, wheel: String) -> void:
	if not moto_rines.has(wheel):
		push_warning("GlobalManager: rueda desconocida -> %s" % wheel)
		return

	moto_rines[wheel] = rim_id
	_recalcular_rines_total()
	save_estado()

func _recalcular_rines_total() -> void:
	var total: int = 0
	for rim_id: String in moto_rines.values():
		if rim_id.is_empty():
			continue
		for rim: RimData in rims:
			if rim.id == rim_id:
				total += rim.price
				break

	moto_rines_total = total
	EventBus.rim_total_changed.emit(moto_rines_total)

# --- Cupones (Laboratorio 5) ---

func _on_coupon_obtained(coupon: Dictionary) -> void:
	coupons.append(coupon)
	print("GlobalManager: cupón recibido -> ", coupon)
	save_estado()

func get_best_coupon(subtotal: int) -> Dictionary:
	var best_coupon: Dictionary = {}
	for coupon: Dictionary in coupons:
		if subtotal >= coupon["minimum_purchase"]:
			if best_coupon.is_empty():
				best_coupon = coupon
			elif coupon["value"] > best_coupon["value"]:
				best_coupon = coupon
	return best_coupon

func remove_coupon(coupon: Dictionary) -> void:
	if coupon in coupons:
		coupons.erase(coupon)
		save_estado()

# --- Persistencia (Laboratorio 7, ampliada en el Laboratorio 15) ---
#
# La Guía 15 pide guardar el estado del juego "en ciertos puntos
# específicos" (no necesariamente cada frame). Como este proyecto no
# tiene un personaje controlado por teclado sino un configurador manejado
# con el mouse, esos "puntos específicos" son cada vez que el jugador
# cambia algo relevante: elige color, activa/desactiva un accesorio,
# elige un rin, o gana/usa un cupón. save_estado() se llama desde cada
# uno de esos manejadores en vez de desde un _physics_process con teclas.
#
# Antes (Laboratorio 7) solo se guardaban los cupones. Ahora el mismo
# archivo guarda también el resto de la configuración (color, accesorios
# y rines), para que al reabrir el juego el jugador recupere la moto tal
# como la dejó, no solo sus cupones.

func save_estado() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GlobalManager: no se pudo guardar en %s (error %s)" % [
			SAVE_PATH, FileAccess.get_open_error()
		])
		return

	var data: Dictionary = {
		"coupons": coupons,
		"configuracion": {
			"moto_actual_id": moto_actual_id,
			"color_actual": color_actual,
			"accesorios_activos": accesorios_activos,
			"moto_rines": moto_rines,
		},
	}
	file.store_string(JSON.stringify(data))
	file.close()

func load_estado() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("GlobalManager: no se pudo leer %s (error %s)" % [
			SAVE_PATH, FileAccess.get_open_error()
		])
		return

	var content: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("GlobalManager: save_data.json con formato inesperado, se ignora.")
		return

	if parsed.has("coupons"):
		coupons.clear()
		for raw_coupon: Variant in parsed["coupons"]:
			if typeof(raw_coupon) == TYPE_DICTIONARY:
				coupons.append(raw_coupon as Dictionary)

	if parsed.has("configuracion") and typeof(parsed["configuracion"]) == TYPE_DICTIONARY:
		var config: Dictionary = parsed["configuracion"]

		if config.has("moto_actual_id") and typeof(config["moto_actual_id"]) == TYPE_STRING:
			moto_actual_id = config["moto_actual_id"]

		if config.has("color_actual") and typeof(config["color_actual"]) == TYPE_STRING:
			color_actual = config["color_actual"]

		if config.has("accesorios_activos") and typeof(config["accesorios_activos"]) == TYPE_ARRAY:
			accesorios_activos.clear()
			for raw_accessory: Variant in config["accesorios_activos"]:
				if typeof(raw_accessory) == TYPE_STRING:
					accesorios_activos.append(raw_accessory)

		if config.has("moto_rines") and typeof(config["moto_rines"]) == TYPE_DICTIONARY:
			var raw_rines: Dictionary = config["moto_rines"]
			for wheel: String in moto_rines.keys():
				if raw_rines.has(wheel) and typeof(raw_rines[wheel]) == TYPE_STRING:
					moto_rines[wheel] = raw_rines[wheel]

		# El total de accesorios y rines no se guarda: se recalcula a
		# partir de los datos restaurados, igual que cuando el jugador
		# los cambia en vivo, para no arrastrar un precio_total guardado
		# que quede desactualizado si cambian los precios del catálogo.
		_recalcular_total()
		_recalcular_rines_total()
