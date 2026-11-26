# res://tests/test_moto_data.gd
# Pruebas del catálogo de motos (MotoData / MotoDatabase). Usa texturas
# de relleno (PlaceholderTexture2D) para no depender de las fotos reales.
class_name TestMotoData
extends GdUnitTestSuite

var moto_a: MotoData
var moto_b: MotoData
var db: MotoDatabase
var tex_negro: PlaceholderTexture2D
var tex_rojo: PlaceholderTexture2D

func before_test() -> void:
	tex_negro = PlaceholderTexture2D.new()
	tex_rojo = PlaceholderTexture2D.new()

	moto_a = MotoData.new()
	moto_a.id = "moto_a"
	moto_a.display_name = "Moto A"
	moto_a.textures_by_color = {"Negro": tex_negro, "Rojo": tex_rojo}

	moto_b = MotoData.new()
	moto_b.id = "moto_b"
	moto_b.display_name = "Moto B"
	moto_b.textures_by_color = {"Rojo": tex_rojo}

	db = MotoDatabase.new()
	db.motos = [moto_a, moto_b]

func test_find_by_id_devuelve_la_moto_correcta() -> void:
	assert_object(db.find_by_id("moto_b")).is_same(moto_b)

func test_find_by_id_desconocido_devuelve_null() -> void:
	assert_object(db.find_by_id("no_existe")).is_null()

func test_has_color() -> void:
	assert_bool(moto_a.has_color("Negro")).is_true()
	assert_bool(moto_b.has_color("Negro")).is_false()

func test_get_texture_for_color_existente() -> void:
	assert_object(moto_a.get_texture_for("Rojo")).is_same(tex_rojo)

func test_get_texture_for_color_inexistente_usa_el_primero_disponible() -> void:
	assert_object(moto_b.get_texture_for("Azul")).is_same(tex_rojo)

func test_get_colors_lista_los_colores_de_la_moto() -> void:
	assert_int(moto_a.get_colors().size()).is_equal(2)
