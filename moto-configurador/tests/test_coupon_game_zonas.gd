# res://tests/test_coupon_game_zonas.gd
# Laboratorio 14 — Pruebas unitarias parametrizadas.
#
# La Guía 14 pide instalar el addon GUT y probar una función con un
# conjunto de datos "válidos" y otro "no válidos", usando
# params=use_parameters(...). Este proyecto ya tenía GdUnit4 instalado y
# configurado desde el Laboratorio 10, así que en vez de agregar un
# segundo framework de pruebas se adapta el mismo ejercicio a la sintaxis
# de datos parametrizados propia de GdUnit4 (el parámetro especial
# "test_parameters", con un valor por defecto en forma de lista de
# listas: una fila por caso de prueba).
#
# En vez del ejemplo genérico de números primos de la guía, se prueba
# una función real y ya existente del proyecto: _zona_correcta(), en
# coupon_game.gd, que decide a qué canasta debe ir cada repuesto del
# minijuego "Taller de Repuestos". Es un buen candidato para datos
# parametrizados porque su resultado depende solo de dos campos de
# PartData (category y subsystem), sin tocar nodos de la escena.
#
# Misma estrategia de antes para evitar dependencias: CouponGame extends
# Node2D, así que se puede instanciar con .new() sin agregarlo al árbol
# de escenas. Sus @onready (canastas, timer, labels) nunca se resuelven,
# pero _zona_correcta() no los usa, así que no hace falta.
class_name TestCouponGameZonas
extends GdUnitTestSuite

const CouponGameScript = preload("res://src/scenes/gamification/coupon_game.gd")

# Valores de CouponGame.Zone, copiados aquí como enteros literales
# porque los valores por defecto de los parámetros de una prueba deben
# ser expresiones constantes, y CouponGameScript no es una clase global
# (coupon_game.gd no declara class_name). El orden real está documentado
# en coupon_game.gd: enum Zone { MOTOR, TRANSMISION, DESCARTE }.
const ZONE_MOTOR: int = 0
const ZONE_TRANSMISION: int = 1
const ZONE_DESCARTE: int = 2

var game: CouponGameScript

func before_test() -> void:
	game = CouponGameScript.new()

func after_test() -> void:
	game.free()

# Conjunto 1 — repuestos buenos (category == GOOD): la zona correcta
# depende de su subsistema (Motor o Transmisión).
@warning_ignore("unused_parameter")
func test_zona_correcta_repuestos_buenos(
	subsystem: PartData.Subsystem,
	zona_esperada: int,
	test_parameters := [
		[PartData.Subsystem.MOTOR, ZONE_MOTOR],
		[PartData.Subsystem.TRANSMISION, ZONE_TRANSMISION],
	]
) -> void:
	var part := PartData.new()
	part.category = PartData.Category.GOOD
	part.subsystem = subsystem

	var zona: int = game._zona_correcta(part)
	assert_int(zona).is_equal(zona_esperada)

# Conjunto 2 — repuestos dañados o chatarra: sin importar qué
# subsistema tengan guardado (es solo informativo en estos casos),
# siempre deben ir a Descarte.
@warning_ignore("unused_parameter")
func test_zona_correcta_repuestos_no_validos(
	category: PartData.Category,
	subsystem: PartData.Subsystem,
	test_parameters := [
		[PartData.Category.DAMAGED, PartData.Subsystem.MOTOR],
		[PartData.Category.DAMAGED, PartData.Subsystem.TRANSMISION],
		[PartData.Category.JUNK, PartData.Subsystem.NINGUNO],
	]
) -> void:
	var part := PartData.new()
	part.category = category
	part.subsystem = subsystem

	var zona: int = game._zona_correcta(part)
	assert_int(zona).is_equal(ZONE_DESCARTE)
