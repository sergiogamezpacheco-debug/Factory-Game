class_name Trades
extends RefCounted
## Las siete fábricas nuevas: qué minijuego abre cada puesto y cómo se explica. Lo dibujado está en scripts/game/work.

## Fábrica → [Producción, Acabado]: [clave, nombre, cómo se juega, dibujo].
const GAMES: Dictionary = {
	"limpieza": [["mix", "Mezcla", "Mantén cada grifo hasta que la cuba tenga el color de la muestra.", "p_detergente"], ["stamp", "Troquel", "Toca cuando la pastilla pase por la marca para grabarla.", "p_jabon"]],
	"papeleria": [["print", "Imprenta", "Arrastra cada tinta hasta que sus marcas coincidan.", "p_libro"], ["cut", "Guillotina", "Baja el dedo por la línea para cortar la pila a medida.", "p_folios"]],
	"textil": [["sew", "Costura", "Mueve la tela para que la aguja siga la línea.", "p_camiseta"], ["nest", "Patrones", "Coloca las piezas en la tela sin dejar huecos.", "p_vaquero"]],
	"quimica": [["reactor", "Reactor", "Abre las dos válvulas lo justo: calor y presión, en verde.", "p_resina"], ["blow", "Soplado", "Infla el envase y suelta cuando llene el molde.", "p_botella"]],
	"metalurgia": [["pour", "Colada", "Inclina el cazo y llena cada molde hasta la marca.", "p_chapa"], ["forge", "Forja", "Golpea a ritmo con el metal naranja; si se enfría, al horno.", "p_engranaje"]],
	"electronica": [["wire", "Circuito", "Une cada pareja de color sin cruzar los cables.", "p_placa"], ["solder", "Soldadura", "Mantén en cada punto y suelta con el anillo en verde.", "p_chip"]],
	"tecnologia": [["layer", "Montaje", "Elige la pieza que toca y suéltala justo encima.", "p_movil"], ["board", "Placa de piezas", "Lleva cada pieza a su hueco transparente y gírala si hace falta.", "p_dron"]],
}


static func has(type: String) -> bool:
	return GAMES.has(type)


## `stage`: 0 Producción, 1 Acabado.
static func game(type: String, stage: int) -> Array:
	return GAMES[type][stage]


static func script_for(key: String) -> Script:
	var p: String = "res://scripts/game/work/%s_screen.gd" % key
	return load(p) if ResourceLoader.exists(p) else null


# ---------------------------------------------------------------- cadenas entre fábricas
## Fábricas y planta que ya tienes y abaratan la mercancía de este tipo.
static func helpers(c: Company, type: String) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in (Catalog.data()["chain"]["links"] as Dictionary).get(type, []):
		if (not Recycle.plant_building(c).is_empty()) if str(id) == "reciclaje" else c.factories().any(func(b: Dictionary) -> bool: return str(b["kind"]) == str(id)):
			out.append(str(id))
	return out


static func discount(c: Company, type: String) -> float:
	var d: Dictionary = Catalog.data()["chain"]
	return minf(float(d["max"]), float(d["off"]) * helpers(c, type).size())
