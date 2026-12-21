class_name WagonScreen
extends LoadingScreen
## Terminal · Carga de vagones: el mismo reparto de peso del camión, en un vagón de tren.


func section() -> String:
	return "Vagones"


func objective() -> String:
	return "Carga el vagón: cada caja en la zona de su estación y el peso repartido"


func results() -> Dictionary:
	var s: int = load.stars() if load.done() else 1
	var lines: Array[String] = ["Cajas cargadas: %d de 12 · fallos: %d" % [12 - load.queue.size(), load.mistakes]]
	if from_rail:
		lines.append_array(Railway.finish_game(company, "vagones", s, "Carga repartida: llegará sin daños")["lines"])
	return {"stars": s, "lines": lines}


func can_retry() -> bool:
	return not from_rail
