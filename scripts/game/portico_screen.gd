class_name PorticoScreen
extends CraneScreen
## Terminal · Grúa pórtico: como la grúa del puerto, pero sobre los vagones del tren.


func section() -> String:
	return "Descarga"


func containers() -> Array[Dictionary]:
	return Railway.containers(company) if from_rail else ([] as Array[Dictionary])


func from_real() -> bool:
	return from_rail


func move_real(item: Dictionary) -> void:
	Railway.move_container(company, item)


func finish_real(count: int, s: int) -> Array:
	return Railway.finish_game(company, "portico", s, "Contenedores movidos: %d" % count)["lines"]


func can_retry() -> bool:
	return not from_rail or Railway.work_block(company, "portico") == ""


func _transport() -> void:
	# Cuatro vías con vagones plataforma donde en el puerto estaría el barco
	Build.slab(self, Vector3(40, 0.5, 16), Vector3(0, -0.35, QUAY_X - 8.0), Color("c9b99b"))
	for z: float in CraneJob.SHIP:
		for s: float in [-0.3, 0.3]:
			Build.slab(self, Vector3(40, 0.1, 0.08), Vector3(0, 0.15, z + s), Color("6b748c"))
		for i: int in 5:
			Build.slab(self, Vector3(3.4, 0.7, 0.8), Vector3(-8.0 + i * 4.0, 0.3, z), Color("4b5468"))
