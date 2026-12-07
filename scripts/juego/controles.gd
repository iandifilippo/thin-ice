class_name Controles
extends RefCounted

# TECLADO Y MANDO. CONVIERTE CADA EVENTO EN SU TECLA Y HACE EL MOVIMIENTO FLUIDO (COMO EN EDGE):
# LA FLECHA PULSADA MIENTRAS EL BLOQUE RUEDA SE GUARDA Y SALE APENAS TERMINA, Y SI SE DEJA PRESIONADA SIGUE RODANDO

# EL MANDO HACE LO MISMO QUE EL TECLADO: CRUCETA O PALANCA MUEVEN, A = ESPACIO, X = REINICIAR, START = PAUSA
const BOTONES := {
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_A: KEY_SPACE, JOY_BUTTON_X: KEY_R, JOY_BUTTON_START: KEY_ESCAPE,
}
const TECLAS_DIR := {KEY_D: Vector2i(1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_A: Vector2i(-1, 0), KEY_LEFT: Vector2i(-1, 0),
	KEY_W: Vector2i(0, -1), KEY_UP: Vector2i(0, -1), KEY_S: Vector2i(0, 1), KEY_DOWN: Vector2i(0, 1)}
const BOTONES_DIR := {JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0), JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0),
	JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1)}
const REPETIR := 0.28   # SEGUNDOS CON LA FLECHA PRESIONADA ANTES DE QUE EL BLOQUE SIGA RODANDO SOLO
const VENTANA := 0.15   # LA FLECHA GUARDADA SOLO VALE SI EL BLOQUE TERMINA DE RODAR ANTES DE ESTO: PULSACIONES VIEJAS NO SE COLAN

var j: Juego
var pendiente := Vector2i.ZERO   # LA FLECHA QUE SE PULSÓ MIENTRAS RODABA
var _vence := 0.0                # CUÁNTO LE QUEDA A ESA FLECHA ANTES DE OLVIDARSE
var sostenido := 0.0             # CUÁNTO LLEVA PRESIONADA UNA FLECHA
# DESPUÉS DE ALGO QUE PASA SOLO (CRECER, ENCOGERSE, RESBALAR, PORTAL) LA FLECHA QUE SIGUE APRETADA NO REPITE:
# HAY QUE SOLTARLA. ASÍ EL BLOQUE NUNCA SALE DISPARADO AL TERMINAR UNA ANIMACIÓN
var hasta_soltar := false
var _palanca := Vector2.ZERO      # DÓNDE ESTÁ LA PALANCA IZQUIERDA
var _palanca_dir := Vector2i.ZERO # LA DIRECCIÓN QUE YA SE CONTÓ (PARA NO REPETIR MIENTRAS SIGUE INCLINADA)

func _init(juego: Juego) -> void:
	j = juego

func limpiar() -> void:
	pendiente = Vector2i.ZERO
	_vence = 0.0
	sostenido = 0.0
	hasta_soltar = false

# UNA FLECHA PULSADA MIENTRAS RUEDA: SE GUARDA SOLO UNA (LA ÚLTIMA) Y POR POCO TIEMPO.
# ADEMÁS LA REPETICIÓN POR MANTENER EMPIEZA A CONTAR DESDE ESTA PULSACIÓN
func guardar(dir: Vector2i, larga := false) -> void:
	pendiente = dir
	_vence = Plataformas.PERIODO + 0.1 if larga else VENTANA
	sostenido = 0.0
	hasta_soltar = false   # UNA PULSACIÓN NUEVA ES UNA ORDEN NUEVA: SI LA MANTIENE, REPITE

# AL EMPEZAR O REAPARECER: LA FLECHA QUE YA VENÍA APRETADA (DE ANTES DE CAER) NO MUEVE AL CUBO NUEVO.
# HAY QUE SOLTARLA O PULSAR OTRA
func empezar() -> void:
	limpiar()
	hasta_soltar = direccion_sostenida() != Vector2i.ZERO

func refrescar() -> void:
	if pendiente != Vector2i.ZERO:
		_vence = VENTANA

# DEVUELVE LA TECLA QUE EQUIVALE A ESTE EVENTO, O KEY_NONE
func tecla_de(event: InputEvent) -> Key:
	var tecla := event as InputEventKey
	if tecla != null:
		return tecla.keycode if tecla.pressed and not tecla.echo else KEY_NONE
	var boton := event as InputEventJoypadButton
	if boton != null:
		if not boton.pressed or not BOTONES.has(boton.button_index):
			return KEY_NONE
		var equivale: Key = BOTONES[boton.button_index]
		return equivale
	var eje := event as InputEventJoypadMotion
	if eje != null and (eje.axis == JOY_AXIS_LEFT_X or eje.axis == JOY_AXIS_LEFT_Y):
		return _tecla_palanca(eje)
	return KEY_NONE

func _tecla_palanca(eje: InputEventJoypadMotion) -> Key:
	if eje.axis == JOY_AXIS_LEFT_X:
		_palanca.x = eje.axis_value
	else:
		_palanca.y = eje.axis_value
	var dir := Vector2i.ZERO
	if _palanca.length() > 0.6:
		dir = Vector2i(signi(roundi(_palanca.x)), 0) if absf(_palanca.x) > absf(_palanca.y) else Vector2i(0, signi(roundi(_palanca.y)))
	elif _palanca.length() > 0.3:
		return KEY_NONE   # NI INCLINADA NI SUELTA: NO CAMBIA NADA
	if dir == _palanca_dir:
		return KEY_NONE
	_palanca_dir = dir
	if dir.x > 0:
		return KEY_RIGHT
	if dir.x < 0:
		return KEY_LEFT
	if dir.y < 0:
		return KEY_UP
	if dir.y > 0:
		return KEY_DOWN
	return KEY_NONE

# LA FLECHA QUE ESTÁ PRESIONADA AHORA MISMO (TECLADO O CRUCETA)
func direccion_sostenida() -> Vector2i:
	for tecla in TECLAS_DIR:
		if Input.is_key_pressed(tecla):
			return TECLAS_DIR[tecla]
	for boton in BOTONES_DIR:
		if Input.is_joy_button_pressed(0, boton):
			return BOTONES_DIR[boton]
	return Vector2i.ZERO

# CADA FRAME: SUELTA LA FLECHA GUARDADA O REPITE LA QUE SIGUE PRESIONADA
func cada_frame(delta: float) -> void:
	if j.estado != "jugando" or j.get_tree().paused:
		limpiar()
		return
	if j.bloque.apareciendo:
		return   # LA FLECHA GUARDADA EN LA CAÍDA DE ENTRADA ESPERA A QUE TOQUE EL SUELO
	var dir := direccion_sostenida()
	if dir == Vector2i.ZERO:
		hasta_soltar = false
	sostenido = sostenido + delta if dir != Vector2i.ZERO and not hasta_soltar else 0.0
	_vence -= delta
	if _vence <= 0.0:
		pendiente = Vector2i.ZERO
	if j.en_movimiento():
		return
	if pendiente != Vector2i.ZERO:
		var d := pendiente
		pendiente = Vector2i.ZERO
		j.mover(d)
	elif dir != Vector2i.ZERO and sostenido > REPETIR:
		j.mover(dir)
