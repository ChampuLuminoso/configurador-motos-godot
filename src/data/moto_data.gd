# res://src/data/moto_data.gd
# Describe una moto del catálogo: cómo se llama y qué foto le corresponde
# a cada color disponible. Igual que RimData, es un Resource: agregar una
# moto nueva es crear un .tres y sumarlo a moto_database.tres, sin tocar
# el código de la pantalla.
class_name MotoData
extends Resource

@export var id: String
@export var display_name: String
@export var brand: String

# Nombre del color (el mismo que usa GlobalManager.color_actual, por
# ejemplo "Negro", "Rojo", "Azul") -> foto de la moto en ese color.
@export var textures_by_color: Dictionary = {}

func get_colors() -> Array[String]:
	var colors: Array[String] = []
	for color_name: Variant in textures_by_color.keys():
		colors.append(str(color_name))
	return colors

func has_color(color_name: String) -> bool:
	return textures_by_color.has(color_name)

# Devuelve la foto del color pedido. Si esta moto no tiene ese color,
# devuelve la del primer color disponible para no dejar la vista vacía.
func get_texture_for(color_name: String) -> Texture2D:
	if textures_by_color.has(color_name):
		return textures_by_color[color_name] as Texture2D
	for first_color: Variant in textures_by_color.keys():
		return textures_by_color[first_color] as Texture2D
	return null
