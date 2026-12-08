class_name Tienda
extends RefCounted

# LA TIENDA: SE COMPRA CON CRISTALES (❄). CADA ESTRELLA GANADA Y CADA PRISMA (ORBE) RECOGIDO EN UN NIVEL GANADO DA UN CRISTAL.
# HAY TRES CLASES DE COSAS: METALES DEL BLOQUE (pieles.gd), ESTELAS QUE DEJA AL RODAR Y CIELOS (EL COLOR DE LA AURORA).
# LO COMPRADO Y LO PUESTO SE GUARDA EN user://ajustes.cfg, SECCIÓN "tienda".
# "DESBLOQUEAR TODO" ES PARA PRESENTACIONES Y PRUEBAS: ABRE TODOS LOS PAQUETES Y DA TODO GRATIS MIENTRAS ESTÉ PRENDIDO

const RUTA := "user://ajustes.cfg"

# CADA CLASE: SU LISTA DE COSAS {id (CLAVE DE idioma.gd), precio}. LA PRIMERA DE CADA UNA ES GRATIS
const ESTELAS := [
	{"id": "estela_nada", "precio": 0},
	{"id": "estela_nieve", "precio": 40, "color": Color(0.9, 0.96, 1.0)},
	{"id": "estela_chispas", "precio": 90, "color": Color(1.0, 0.75, 0.35)},
	{"id": "estela_morada", "precio": 140, "color": Color(0.75, 0.5, 1.0)},
	{"id": "estela_arcoiris", "precio": 220, "color": Color(1, 1, 1)},
]
const CIELOS := [
	{"id": "cielo_normal", "precio": 0},
	{"id": "cielo_esmeralda", "precio": 60, "a": Color(0.3, 1.0, 0.6), "b": Color(0.1, 0.5, 0.9)},
	{"id": "cielo_atardecer", "precio": 110, "a": Color(1.0, 0.55, 0.3), "b": Color(0.85, 0.2, 0.55)},
	{"id": "cielo_medianoche", "precio": 160, "a": Color(0.45, 0.5, 1.0), "b": Color(0.2, 0.1, 0.5)},
	{"id": "cielo_rosado", "precio": 200, "a": Color(1.0, 0.5, 0.85), "b": Color(0.5, 0.3, 1.0)},
]
const PRECIO_METAL := [0, 30, 80, 150, 260, 260]

static var _cfg: ConfigFile

static func _cargar() -> void:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(RUTA)

static func _guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.load(RUTA)   # SE LEE ANTES PARA NO BORRAR LO DEMÁS
	for clave in _cfg.get_section_keys("tienda") if _cfg.has_section("tienda") else []:
		cfg.set_value("tienda", clave, _cfg.get_value("tienda", clave))
	cfg.save(RUTA)

static func lista(clase: String) -> Array:
	match clase:
		"estela":
			return ESTELAS
		"cielo":
			return CIELOS
	var metales := []
	for i in Pieles.LISTA.size():
		metales.append({"id": Pieles.LISTA[i]["id"], "precio": PRECIO_METAL[i]})
	return metales

# ---------- DESBLOQUEAR TODO (PRUEBAS) ----------

static func todo_libre() -> bool:
	_cargar()
	return bool(_cfg.get_value("tienda", "todo_libre", false))

static func alternar_todo_libre() -> void:
	_cargar()
	_cfg.set_value("tienda", "todo_libre", not todo_libre())
	_guardar()

# ---------- CRISTALES ----------

static func cristales() -> int:
	_cargar()
	return Pieles.estrellas() + Progreso.orbes_total() - int(_cfg.get_value("tienda", "gastados", 0))

static func tiene(clase: String, i: int) -> bool:
	if i == 0 or todo_libre():
		return true
	_cargar()
	return bool(_cfg.get_value("tienda", "%s_%d" % [clase, i], false))

# DEVUELVE true SI SE PUDO COMPRAR
static func comprar(clase: String, i: int) -> bool:
	if tiene(clase, i):
		return true
	var precio := int(lista(clase)[i]["precio"])
	if cristales() < precio:
		return false
	_cfg.set_value("tienda", "%s_%d" % [clase, i], true)
	_cfg.set_value("tienda", "gastados", int(_cfg.get_value("tienda", "gastados", 0)) + precio)
	_guardar()
	return true

# LO QUE ESTÁ PUESTO DE CADA CLASE (EL METAL LO LLEVA pieles.gd)
static func puesta(clase: String) -> int:
	if clase == "metal":
		return Pieles.elegida()
	_cargar()
	var i := int(_cfg.get_value("tienda", clase + "_puesta", 0))
	return i if i < lista(clase).size() and tiene(clase, i) else 0

static func poner(clase: String, i: int) -> void:
	if not tiene(clase, i):
		return
	if clase == "metal":
		Pieles.elegir(i)
		return
	_cargar()
	_cfg.set_value("tienda", clase + "_puesta", i)
	_guardar()

# EL CIELO PUESTO: [COLOR AURORA, COLOR SEGUNDO] O [] PARA EL DEL MODO
static func colores_cielo() -> Array:
	var c: Dictionary = CIELOS[puesta("cielo")]
	return [c["a"], c["b"]] if c.has("a") else []

# EL BORRADO DEL PROGRESO TAMBIÉN DEVUELVE LA TIENDA A CERO (MENOS "DESBLOQUEAR TODO")
static func borrar() -> void:
	_cargar()
	var libre := todo_libre()
	var cfg := ConfigFile.new()
	cfg.load(RUTA)
	if cfg.has_section("tienda"):
		cfg.erase_section("tienda")
	cfg.set_value("tienda", "todo_libre", libre)
	cfg.save(RUTA)
	_cfg = null
