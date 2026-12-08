class_name Opciones
extends RefCounted

# OPCIONES QUE EL JUGADOR CAMBIA EN AJUSTES. SE GUARDAN EN user://ajustes.cfg
# (EL MISMO ARCHIVO DEL VOLUMEN, EL IDIOMA Y LA PANTALLA).
# LAS DE SÍ O NO: sacudida, camara_lenta, nieve, presentacion (LAS PAUSAS QUE ENSEÑAN, juego/presentacion.gd). LA CALIDAD TIENE TRES VALORES: auto, alta, baja

const RUTA := "user://ajustes.cfg"
const POR_DEFECTO := {"sacudida": true, "camara_lenta": true, "nieve": true, "presentacion": true}
const CALIDADES := ["auto", "alta", "baja"]

static var _valores := {}
static var _calidad := ""

static func activa(nombre: String) -> bool:
	_cargar()
	return bool(_valores.get(nombre, POR_DEFECTO.get(nombre, true)))

static func alternar(nombre: String) -> void:
	_valores[nombre] = not activa(nombre)
	_guardar(nombre, _valores[nombre])

static func _guardar(nombre: String, valor: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(RUTA)   # SE LEE ANTES PARA NO BORRAR LO DEMÁS
	cfg.set_value("opciones", nombre, valor)
	cfg.save(RUTA)

static func _cargar() -> void:
	if not _valores.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.load(RUTA)
	for nombre in POR_DEFECTO:
		_valores[nombre] = bool(cfg.get_value("opciones", nombre, POR_DEFECTO[nombre]))
	_calidad = str(cfg.get_value("opciones", "calidad", "auto"))
	if not CALIDADES.has(_calidad):
		_calidad = "auto"

# ---------- CALIDAD GRÁFICA ----------

static func calidad() -> String:
	_cargar()
	return _calidad

# CADA CLIC PASA A LA SIGUIENTE: auto -> alta -> baja -> auto
static func siguiente_calidad() -> void:
	_cargar()
	_calidad = CALIDADES[(CALIDADES.find(_calidad) + 1) % CALIDADES.size()]
	_guardar("calidad", _calidad)

# A CUÁNTA RESOLUCIÓN SE DIBUJA EL 3D. EN «auto» NUNCA MÁS DE ~1920 DE ANCHO: EN UNA PANTALLA
# RETINA (3400 PIXELES) EL JUEGO SE DIBUJABA CUATRO VECES MÁS GRANDE DE LO NECESARIO Y SE TRABABA.
# LA INTERFAZ (2D) SIEMPRE VA A LA RESOLUCIÓN COMPLETA: SE VE NÍTIDA IGUAL
static func escala_3d(ancho_ventana: float) -> float:
	match calidad():
		"alta":
			return 1.0
		"baja":
			return clampf(1280.0 / maxf(ancho_ventana, 1.0), 0.4, 1.0)
	return clampf(1920.0 / maxf(ancho_ventana, 1.0), 0.5, 1.0)

# SE LLAMA AL ABRIR EL MENÚ Y EL JUEGO, Y CADA VEZ QUE CAMBIA EL TAMAÑO DE LA VENTANA
static func aplicar(vista: Viewport) -> void:
	vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vista.scaling_3d_scale = escala_3d(vista.get_visible_rect().size.x)

# EN «baja» SE APAGAN LAS SOMBRAS Y EL BRILLO
static func sombras() -> bool:
	return calidad() != "baja"
