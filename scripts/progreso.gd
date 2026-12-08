class_name Progreso
extends RefCounted

# ESTRELLAS GANADAS EN CADA NIVEL. SE GUARDAN EN user://progreso.cfg Y SE VEN EN LA SELECCIÓN DE NIVEL

const RUTA := "user://progreso.cfg"

static var _cfg: ConfigFile

# SE GUARDAN POR EL NOMBRE DEL NIVEL, NO POR SU NÚMERO: ASÍ NO SE PIERDEN NI SE CRUZAN
# CUANDO SE AGREGAN NIVELES O SE CAMBIA EL ORDEN. (LO GUARDADO ANTES POR NÚMERO SE SIGUE LEYENDO)
static func estrellas(pack: String, nivel: int) -> int:
	_cargar()
	var por_nombre := int(_cfg.get_value(pack, _nombre(pack, nivel), -1))
	if por_nombre >= 0:
		return por_nombre
	return int(_cfg.get_value(pack, str(nivel), 0))

static func _nombre(pack: String, nivel: int) -> String:
	var lista := Niveles.lista_de(pack)
	if nivel < 0 or nivel >= lista.size():
		return str(nivel)
	return str((lista[nivel] as Dictionary)["nombre"])

# SOLO SE GUARDA SI ES MEJOR QUE LO QUE YA TENÍA
static func guardar(pack: String, nivel: int, cuantas: int) -> void:
	_cargar()
	if cuantas > estrellas(pack, nivel):
		_cfg.set_value(pack, _nombre(pack, nivel), cuantas)
		_cfg.save(RUTA)

# MEJOR MARCA DEL NIVEL: MENOS MOVIMIENTOS Y MENOS TIEMPO (CADA UNO POR SU LADO).
# DEVUELVE {"volteos": n, "tiempo": s}; VACÍO SI NUNCA SE HA GANADO
static func marca(pack: String, nivel: int) -> Dictionary:
	_cargar()
	return _cfg.get_value(pack + "_marcas", _nombre(pack, nivel), {})

# GUARDA LA MARCA SI MEJORA ALGUNA DE LAS DOS. DEVUELVE true SI HUBO RÉCORD (Y NO ERA LA PRIMERA VEZ)
static func guardar_marca(pack: String, nivel: int, volteos: int, tiempo: float) -> bool:
	var vieja := marca(pack, nivel)
	var nueva := {
		"volteos": mini(volteos, int(vieja.get("volteos", volteos))),
		"tiempo": minf(tiempo, float(vieja.get("tiempo", tiempo))),
	}
	var mejoro: bool = vieja.is_empty() or nueva["volteos"] < int(vieja["volteos"]) or nueva["tiempo"] < float(vieja["tiempo"])
	if mejoro:
		_cfg.set_value(pack + "_marcas", _nombre(pack, nivel), nueva)
		_cfg.save(RUTA)
	return mejoro and not vieja.is_empty()

# NIVELES YA JUGADOS ALGUNA VEZ (PARA LA PRESENTACIÓN DE LA PRIMERA VEZ)
static func visto(pack: String, nivel: int) -> bool:
	_cargar()
	return _cfg.has_section_key(pack + "_vistos", _nombre(pack, nivel))

static func marcar_visto(pack: String, nivel: int) -> void:
	if visto(pack, nivel):
		return
	_cfg.set_value(pack + "_vistos", _nombre(pack, nivel), true)
	_cfg.save(RUTA)

# COSAS QUE EL JUEGO YA LE PRESENTÓ AL JUGADOR (EMPUJADOR, PLATAFORMA, HIELO...): SE PRESENTAN UNA SOLA VEZ
static func aprendido(cosa: String) -> bool:
	_cargar()
	return bool(_cfg.get_value("aprendido", cosa, false))

static func aprender(cosa: String) -> void:
	if aprendido(cosa):
		return
	_cfg.set_value("aprendido", cosa, true)
	_cfg.save(RUTA)

# BORRA TODO EL PROGRESO (ESTRELLAS Y MARCAS)
static func borrar_todo() -> void:
	_cfg = ConfigFile.new()
	_cfg.set_value("general", "reinicio", REINICIO)
	_cfg.save(RUTA)

static func total(pack: String, cantidad: int) -> int:
	var suma := 0
	for i in cantidad:
		suma += estrellas(pack, i)
	return suma

# SUBIR ESTE NÚMERO BORRA EL PROGRESO GUARDADO UNA VEZ (AL ABRIR LA VERSIÓN NUEVA). 1 = REINICIO DEL 8 DE DICIEMBRE
const REINICIO := 1

static func _cargar() -> void:
	if _cfg != null:
		return
	_cfg = ConfigFile.new()
	_cfg.load(RUTA)
	if int(_cfg.get_value("general", "reinicio", 0)) < REINICIO:
		_cfg = ConfigFile.new()
		_cfg.set_value("general", "reinicio", REINICIO)
		_cfg.save(RUTA)
	_migrar()

# LO GUARDADO CON LOS NOMBRES VIEJOS DE LOS NIVELES PASA A LOS NOMBRES NUEVOS (nombres_viejos.gd).
# SI EL NOMBRE NUEVO YA TIENE ALGO, SE QUEDA LO MEJOR DE LOS DOS
static func _migrar() -> void:
	var cambio := false
	# 1. PAQUETES QUE CAMBIARON DE NOMBRE: SE MUEVE LA SECCIÓN ENTERA
	for viejo in NombresViejos.PAQUETES_VIEJOS:
		var nuevo: String = NombresViejos.PAQUETES_VIEJOS[viejo]
		for sufijo in ["", "_marcas"]:
			if _cfg.has_section(viejo + sufijo):
				for clave in _cfg.get_section_keys(viejo + sufijo):
					if not _cfg.has_section_key(nuevo + sufijo, clave):
						_cfg.set_value(nuevo + sufijo, clave, _cfg.get_value(viejo + sufijo, clave))
				_cfg.erase_section(viejo + sufijo)
				cambio = true
	# 2. NIVELES QUE CAMBIARON DE NOMBRE
	for pack in NombresViejos.TABLA:
		var tabla: Dictionary = NombresViejos.TABLA[pack]
		for viejo in tabla:
			var nuevo: String = tabla[viejo]
			if _cfg.has_section_key(pack, viejo):
				var antes := int(_cfg.get_value(pack, viejo))
				_cfg.set_value(pack, nuevo, maxi(antes, int(_cfg.get_value(pack, nuevo, 0))))
				_cfg.erase_section_key(pack, viejo)
				cambio = true
			var marcas: String = str(pack) + "_marcas"
			if _cfg.has_section_key(marcas, viejo):
				if not _cfg.has_section_key(marcas, nuevo):
					_cfg.set_value(marcas, nuevo, _cfg.get_value(marcas, viejo))
				_cfg.erase_section_key(marcas, viejo)
				cambio = true
	# 3. LOS NIVELES DE RETO QUE SE FUERON A OTRO PAQUETE
	for nombre in NombresViejos.MOVIDOS:
		var destino: String = NombresViejos.MOVIDOS[nombre]
		if _cfg.has_section_key("reto", nombre):
			_cfg.set_value(destino, nombre, maxi(int(_cfg.get_value("reto", nombre)), int(_cfg.get_value(destino, nombre, 0))))
			_cfg.erase_section_key("reto", nombre)
			cambio = true
		if _cfg.has_section_key("reto_marcas", nombre):
			if not _cfg.has_section_key(destino + "_marcas", nombre):
				_cfg.set_value(destino + "_marcas", nombre, _cfg.get_value("reto_marcas", nombre))
			_cfg.erase_section_key("reto_marcas", nombre)
			cambio = true
	if cambio:
		_cfg.save(RUTA)
