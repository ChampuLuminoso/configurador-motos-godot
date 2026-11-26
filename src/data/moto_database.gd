# res://src/data/moto_database.gd
# Catálogo de motos disponibles (mismo patrón que RimDatabase).
class_name MotoDatabase
extends Resource

@export var motos: Array[MotoData] = []

func find_by_id(moto_id: String) -> MotoData:
	for moto: MotoData in motos:
		if moto.id == moto_id:
			return moto
	return null
