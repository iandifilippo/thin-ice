class_name Pieles
extends RefCounted

# METALES DEL BLOQUE. SE VAN DESBLOQUEANDO CON LAS ESTRELLAS GANADAS EN TODO EL JUEGO.
# LA PIEL ELEGIDA SE GUARDA EN user://ajustes.cfg

const RUTA := "user://ajustes.cfg"

# CADA METAL: SU NOMBRE (CLAVE DE idioma.gd), LAS ESTRELLAS QUE PIDE, EL TONO DE LAS ARISTAS Y EL DEL CUERPO
const LISTA := [
	{"id": "piel_acero", "estrellas": 0, "claro": Color(0.85, 0.87, 0.9), "oscuro": Color(0.5, 0.52, 0.56)},
	{"id": "piel_cobre", "estrellas": 45, "claro": Color(1.0, 0.72, 0.52), "oscuro": Color(0.55, 0.26, 0.15)},
	{"id": "piel_titanio", "estrellas": 150, "claro": Color(0.72, 0.78, 1.0), "oscuro": Color(0.2, 0.22, 0.42)},
	{"id": "piel_oro", "estrellas": 330, "claro": Color(1.0, 0.9, 0.58), "oscuro": Color(0.66, 0.46, 0.12)},
	{"id": "piel_cromo", "estrellas": 1000, "claro": Color(0.97, 0.98, 1.0), "oscuro": Color(0.72, 0.74, 0.78)},
	{"id": "piel_hierro", "estrellas": 1000, "claro": Color(0.48, 0.48, 0.5), "oscuro": Color(0.08, 0.08, 0.09)},
]

static var _elegida := -1

static func elegida() -> int:
	if _elegida < 0:
		var cfg := ConfigFile.new()
		cfg.load(RUTA)
		_elegida = clampi(int(cfg.get_value("opciones", "piel", 0)), 0, LISTA.size() - 1)
		if not libre(_elegida):
			_elegida = 0   # POR SI SE BORRÓ EL PROGRESO
	return _elegida

static func elegir(i: int) -> void:
	if not libre(i):
		return
	_elegida = i
	var cfg := ConfigFile.new()
	cfg.load(RUTA)   # SE LEE ANTES PARA NO BORRAR LO DEMÁS
	cfg.set_value("opciones", "piel", i)
	cfg.save(RUTA)

static func libre(i: int) -> bool:
	return estrellas() >= int(LISTA[i]["estrellas"])

# TODAS LAS ESTRELLAS GANADAS EN LOS MODOS DEL JUEGO
static func estrellas() -> int:
	var suma := 0
	for pack in Niveles.paquetes():
		suma += Progreso.total(pack, Niveles.lista_de(pack).size())
	return suma

# PINTA EL BLOQUE CON EL METAL ELEGIDO
static func aplicar(material: ShaderMaterial) -> void:
	aplicar_indice(material, elegida())

# PINTA CON UN METAL CUALQUIERA (PARA VERLO EN AJUSTES ANTES DE TENERLO)
static func aplicar_indice(material: ShaderMaterial, i: int) -> void:
	if material == null:
		return
	var piel: Dictionary = LISTA[clampi(i, 0, LISTA.size() - 1)]
	material.set_shader_parameter("color_claro", piel["claro"])
	material.set_shader_parameter("color_oscuro", piel["oscuro"])
