class_name CamaraJuego
extends Camera3D

# CÁMARA FIJA, COMO EN BLOXORZ: NO GIRA NI HACE ZOOM.
# TODOS LOS NIVELES SE VEN DEL MISMO TAMAÑO: SE ENCUADRA UN TABLERO DE REFERENCIA
# DE 13 x 8 CASILLAS. SI UN NIVEL ES MÁS GRANDE, SE ALEJA LO JUSTO PARA QUE QUEPA.
# LO ÚNICO QUE SE MUEVE ES LA SACUDIDA DE LOS GOLPES.

const ANCHO_REF := 13.0
const ALTO_REF := 8.0
const MARGEN := 0.5                          # CASILLAS DE AIRE ALREDEDOR DEL TABLERO
const DIRECCION := Vector3(0.0, 0.7, 0.6)  # DESDE DÓNDE MIRA (ARRIBA Y AL FRENTE)

var centro := Vector3.ZERO
var _distancia_fija := 10.0
var _ancho := ANCHO_REF
var _alto := ALTO_REF
var _fuerza := 0.0
var _base := Vector3.ZERO     # DÓNDE QUEDA LA CÁMARA SIN ASOMARSE
var _mira := Vector3.ZERO     # CUÁNTO SE ASOMA HACIA UNA CAÍDA (0 = NADA)
var _mira_puesta := Vector3.ZERO
var _acerca := 0.0            # CUÁNTO SE ACERCA A LO QUE MIRA (0 = NADA, 1 = ENCIMA)
var _acerca_puesta := 0.0
var _asomo: Tween
var _objetivo: Node3D         # CUMBRES: LA CÁMARA SIGUE A ESTE NODO (EL CUBO)
# DESDE ARRIBA, DE FRENTE Y UN POCO DE LADO: SE VEN LAS CARAS DE LAS COLUMNAS PERO W SIGUE SIENDO "ARRIBA"
# EN LA PANTALLA, A "IZQUIERDA", S "ABAJO" Y D "DERECHA" (EN DIAGONAL PURA LAS TECLAS CONFUNDÍAN)
const DIRECCION_EDGE := Vector3(0.38, 1.05, 0.95)

# CON UN NODO, LA CÁMARA LO SIGUE DE CERCA Y EN DIAGONAL. CON null VUELVE A SER FIJA
# caja: TODO EL NIVEL. SI CABE EN PANTALLA SE MUESTRA ENTERO Y QUIETO; SI NO, LA CÁMARA SIGUE AL CUBO
var _fijo := false
# puntos: LAS ESQUINAS DE ARRIBA Y DE ABAJO DE CADA CASILLA DEL NIVEL. SE ENCUADRA JUSTO LO QUE HAY
# (SIN DEJAR AIRE ARRIBA) Y, SI EL NIVEL ES ENORME, LA CÁMARA SIGUE AL CUBO
var _puntos := PackedVector3Array()
func seguir(nodo: Node3D, puntos := PackedVector3Array()) -> void:
	_objetivo = nodo
	# COMO EN EDGE: VISTA ISOMÉTRICA (ORTOGRÁFICA). LAS TORRES DE ADELANTE NO SE AGRANDAN
	projection = Camera3D.PROJECTION_ORTHOGONAL if nodo else Camera3D.PROJECTION_PERSPECTIVE
	if nodo == null:
		return
	_puntos = puntos
	_encuadrar()

var _size_base := 12.0
func _encuadrar() -> void:
	_fijo = false
	size = 12.0
	centro = _punto_de(_objetivo)
	if not _puntos.is_empty():
		var b := Basis.looking_at(-DIRECCION_EDGE.normalized(), Vector3.UP)
		var tam := get_viewport().get_visible_rect().size
		var aspecto := tam.x / maxf(tam.y, 1.0)
		var x0 := INF
		var x1 := -INF
		var y0 := INF
		var y1 := -INF
		for p in _puntos:
			x0 = minf(x0, p.dot(b.x))
			x1 = maxf(x1, p.dot(b.x))
			y0 = minf(y0, p.dot(b.y))
			y1 = maxf(y1, p.dot(b.y))
		# MARGEN: ARRIBA VA EL NOMBRE Y LOS MOVIMIENTOS, ABAJO LOS AVISOS
		var necesita := maxf((y1 - y0) * 1.32, (x1 - x0) * 1.12 / aspecto)
		if necesita <= 16.0:
			_fijo = true
			# NUNCA DEMASIADO CERCA: UN NIVEL CHICO SE VE ENTERO Y CON AIRE ALREDEDOR
			size = maxf(necesita * 1.08, 9.5)
			var mitad := b.x * ((x0 + x1) / 2.0) + b.y * ((y0 + y1) / 2.0 - (y1 - y0) * 0.02)
			# EL CENTRO SE PONE SOBRE EL PLANO QUE PASA POR EL ORIGEN, A LO LARGO DE LA MIRADA
			centro = mitad
	_size_base = size
	_ubicar()

func _ready() -> void:
	# SI CAMBIA EL TAMAÑO DE LA VENTANA SE VUELVE A ENCUADRAR
	get_viewport().size_changed.connect(func() -> void:
		if _objetivo:
			_encuadrar()
		_ubicar())

# APUNTA AL CENTRO DEL TABLERO
func enfocar(c: Vector3, ancho: float, alto: float) -> void:
	centro = c
	_ancho = maxf(ancho, ANCHO_REF)
	_alto = maxf(alto, ALTO_REF)
	_ubicar()

func _punto_de(nodo: Node3D) -> Vector3:
	var p := nodo.global_position
	var y := float(nodo.get("altura")) if nodo.get("altura") != null else p.y
	return Vector3(p.x, y * 0.6, p.z)

func _ubicar() -> void:
	var atras := (DIRECCION_EDGE if _objetivo else DIRECCION).normalized()
	position = centro + atras
	look_at(centro)
	_distancia_fija = 60.0 if _objetivo else _distancia()
	position = centro + atras * _distancia_fija
	_base = position
	# AL ENCUADRAR UN NIVEL NUEVO DEJA DE ASOMARSE
	if _asomo and _asomo.is_valid():
		_asomo.kill()
	_mira = Vector3.ZERO
	_mira_puesta = Vector3.ZERO
	_acerca = 0.0
	_acerca_puesta = 0.0

# ZOOM SUAVE HACIA UN PUNTO (DONDE CAYÓ EL BLOQUE, DONDE SE TRABÓ O LA META AL GANAR):
# LA CÁMARA GIRA A MIRARLO Y SE LE ACERCA. fuerza = 1 ES EL ZOOM DE LA MUERTE; MENOS ES MÁS DISCRETO
# real = true: VA A SU VELOCIDAD AUNQUE EL JUEGO ESTÉ EN CÁMARA LENTA (LAS PAUSAS DE LA PRESENTACIÓN)
# centrar: CUÁNTO GIRA HACIA EL PUNTO (1 = LO DEJA AL CENTRO DE LA PANTALLA)
func asomarse(punto: Vector3, fuerza := 1.0, real := false, centrar := 0.6, dura := 1.4) -> void:
	var destino := (punto - centro) * centrar * minf(fuerza, 1.0)
	if _asomo and _asomo.is_valid():
		_asomo.kill()
	_asomo = create_tween().set_parallel()
	_asomo.set_ignore_time_scale(real)
	_asomo.tween_property(self, "_mira", destino, dura).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_asomo.tween_property(self, "_acerca", 0.42 * fuerza, dura).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# LA DISTANCIA MÁS CORTA A LA QUE CABEN LAS CUATRO ESQUINAS (Y EL BLOQUE PARADO)
func _distancia() -> float:
	var tam := get_viewport().get_visible_rect().size
	var ty := tan(deg_to_rad(fov) / 2.0)
	var tx := ty * tam.x / maxf(tam.y, 1.0)
	var b := basis
	var d := 0.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for alto in [0.0, 2.0]:
				var p := Vector3(sx * (_ancho / 2.0 + MARGEN), alto, sz * (_alto / 2.0 + MARGEN))
				var q := Vector3(p.dot(b.x), p.dot(b.y), p.dot(b.z))
				d = maxf(d, maxf(absf(q.x) / tx, absf(q.y) / ty) + q.z)
	return d

func sacudir(fuerza: float) -> void:
	if not Opciones.activa("sacudida"):
		return
	_fuerza = maxf(_fuerza, fuerza)

func _process(delta: float) -> void:
	if _objetivo and is_instance_valid(_objetivo) and _objetivo.visible:
		# SE DESLIZA SUAVE HACIA EL CUBO (SI CAE AL AGUA, SE QUEDA MIRANDO DONDE ESTABA)
		var hacia := _punto_de(_objetivo)
		if not _fijo and _objetivo.global_position.y > Caida.AGUA + 1.0:
			centro = centro.lerp(hacia, 1.0 - exp(-4.0 * delta))
		var atras := DIRECCION_EDGE.normalized()
		_base = centro + atras * _distancia_fija
		# VISTA ORTOGRÁFICA: SE DESLIZA HACIA LO QUE MIRA SIN CAMBIAR EL ÁNGULO, Y ACERCARSE ES ACHICAR LO QUE ABARCA
		var obj := centro + _mira
		position = obj + atras * _distancia_fija
		look_at(obj)
		size = _size_base * lerpf(1.0, 0.45, clampf(_acerca, 0.0, 1.0))
	elif _mira != _mira_puesta or _acerca != _acerca_puesta:
		_mira_puesta = _mira
		_acerca_puesta = _acerca
		var objetivo := centro + _mira
		position = _base.lerp(objetivo, _acerca)
		look_at(objetivo)
	if _fuerza <= 0.001:
		h_offset = 0.0
		v_offset = 0.0
		return
	h_offset = randf_range(-_fuerza, _fuerza)
	v_offset = randf_range(-_fuerza, _fuerza)
	_fuerza = move_toward(_fuerza, 0.0, delta * 0.4)
