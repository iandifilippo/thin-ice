class_name Caidas
extends RefCounted

# GOLPES Y CAÍDAS: EL BLOQUE QUE LLEGA AL SUELO, EL QUE PIERDE EL PISO (CÓMO SE VUELCA O CAE DERECHO),
# LA SALPICADURA, LAS ONDAS, EL AVISO DE DERROTA Y EL INSTANTE DE CÁMARA LENTA

var j: Juego
var trabado := false   # EL BLOQUE QUEDÓ TRABADO EN UN HUECO (NO CAYÓ AL AGUA)
var _lenta: Tween

func _init(juego: Juego) -> void:
	j = juego

# EL BLOQUE CAE AL EMPEZAR: GOLPE, POLVO Y TEMBLOR. APENAS TOCA EL SUELO YA SE PUEDE MOVER (Y ARRANCA EL RELOJ);
# NADA DE LO PRESIONADO EN EL AIRE QUEDA GUARDADO
func al_aparecer() -> void:
	j.entrando = 0.0
	j.controles.limpiar()
	j.camara.sacudir(0.06)
	j.sonidos.tocar("golpe", 0.8)
	_polvo()

# CUMBRES: BAJÓ A UN PISO MÁS BAJO. MIENTRAS MÁS ALTO CAYÓ, MÁS FUERTE EL GOLPE
func al_aterrizar(caida: float) -> void:
	j.camara.sacudir(0.015 + 0.012 * caida)
	j.sonidos.tocar("golpe", 1.0 - 0.06 * minf(caida, 3.0))
	_polvo()

func _polvo() -> void:
	var b := j.bloque
	Efectos.polvo(j.tablero, Vector3(b.bx + 0.5, b.altura + 0.02, b.bz + 0.5))

# SALPICADURA CUANDO EL BLOQUE ENTRA AL AGUA
func al_tocar_agua(donde: Vector3) -> void:
	if j.estado != "caido":
		return
	Efectos.salpicadura(j.tablero, donde)   # DENTRO DEL TABLERO: AL REINICIAR SE BORRA
	j.sonidos.tocar("salpicadura", randf_range(0.95, 1.05))
	j.camara.sacudir(0.04)
	# LA CÁMARA SE ASOMA UN POCO HACIA DONDE CAYÓ, Y DOS ONDAS MÁS MIENTRAS EL HIELO SALE A FLOTE
	j.camara.asomarse(donde)
	for espera in [0.45, 1.0]:
		j.get_tree().create_timer(espera).timeout.connect(_onda_tardia.bind(donde, j.intento))

# SOLO SI SIGUE EN LA MISMA CAÍDA (NO SI YA REINICIÓ)
func _onda_tardia(donde: Vector3, intento: int) -> void:
	if j.estado == "caido" and intento == j.intento and is_instance_valid(j.tablero):
		Efectos.onda(j.tablero, donde)

# SE TRABÓ EN UN HUECO MÁS ANGOSTO QUE ÉL: GOLPE SECO Y LA CÁMARA SE ACERCA A VERLO
func al_atascarse() -> void:
	trabado = true
	j.sonidos.tocar("golpe", 0.7)
	j.camara.sacudir(0.05)
	j.camara.asomarse(j.bloque.position, 0.8)

# EL AVISO SALE DESPUÉS DE LA CAÍDA, ASÍ NO TAPA LA ANIMACIÓN (EN CUMBRES NO HAY AVISO: VUELVE A EMPEZAR SOLO)
func al_hundirse() -> void:
	if j.estado == "caido" and not j.modo_edge():
		j.hud.aviso(Idioma.t("atascado" if trabado else "te_caiste"))
		j.hud.derrota()

# SI MEDIO BLOQUE SIGUE SOBRE EL HIELO, SE VUELCA SOBRE ESE BORDE. SI NO, CAE DERECHO
func hacer_caer(nuevas: Array[Vector2i], dir: Vector2i) -> void:
	var hacia := Vector3(dir.x, 0, dir.y)
	# BUSCA UN BORDE: UNA CASILLA FIRME PEGADA A UNA QUE NO LO ES (SOLO SI EL RESTO DEL LADO DEL HUECO ESTÁ VACÍO)
	var apoyo := Vector2i.ZERO
	var hueco := Vector2i.ZERO
	var hay_borde := false
	var firmes := 0
	for c in nuevas:
		if j.firme(c):
			firmes += 1
	if nuevas.size() >= 2 and firmes > 0 and firmes < nuevas.size():
		var cambios := 0
		for i in range(1, nuevas.size()):
			if j.firme(nuevas[i]) != j.firme(nuevas[i - 1]):
				cambios += 1
				apoyo = nuevas[i - 1] if j.firme(nuevas[i - 1]) else nuevas[i]
				hueco = nuevas[i] if j.firme(nuevas[i - 1]) else nuevas[i - 1]
		hay_borde = cambios == 1   # FIRME DE UN LADO Y VACÍO DEL OTRO (NO UN HUECO EN EL MEDIO)
	if hay_borde:
		var lado := Vector3(hueco.x - apoyo.x, 0, hueco.y - apoyo.y)
		# EL BORDE ENTRE LA CASILLA FIRME Y EL HUECO, A LA ALTURA DEL HIELO
		var pivote := Vector3(apoyo.x + 0.5, float(j.casillas[apoyo].altura), apoyo.y + 0.5) + lado * 0.5
		# SI VENÍA RODANDO HACIA EL HUECO, SIGUE CON ESE IMPULSO
		var empuje := 0.5 if lado == hacia else 0.15
		# SI LA MAYOR PARTE DEL BLOQUE QUEDÓ SOBRE EL HIELO, NECESITA MÁS IMPULSO PARA TERMINAR DE VOLCARSE
		if firmes * 2 > nuevas.size():
			empuje = 1.2
		j.bloque.volcar(pivote, lado, empuje)
		# MEDIO BLOQUE GOLPEA EL BORDE ANTES DE IRSE AL AGUA
		j.sonidos.tocar("golpe", 0.8)
		j.camara.sacudir(0.02)
	elif _hielo_enfrente(nuevas, dir):
		# CAE EN UN HUECO CON HIELO DEL OTRO LADO: SE VA DERECHO ABAJO, SIN GIRAR NI CHOCAR CON ESE HIELO
		j.bloque.caer_recto(hacia, 0.0)
	else:
		j.bloque.caer_recto(hacia)

# SI JUSTO DESPUÉS DE LAS CASILLAS DONDE CAE (EN LA DIRECCIÓN DEL MOVIMIENTO) HAY HIELO FIRME
func _hielo_enfrente(nuevas: Array[Vector2i], dir: Vector2i) -> bool:
	for c in nuevas:
		var siguiente := c + dir
		if not nuevas.has(siguiente) and j.firme(siguiente):
			return true
	return false

# JUSTO CUANDO PIERDE EL PISO TODO VA UN POCO MÁS LENTO Y VUELVE SUAVE A LA VELOCIDAD NORMAL.
# ES UN FRENO LEVE Y CORTO: LA CAÍDA SIGUE VIÉNDOSE CONTINUA, SIN TIRONES
func camara_lenta() -> void:
	tiempo_normal()
	if not Opciones.activa("camara_lenta"):
		return
	Engine.time_scale = 0.6
	_lenta = j.create_tween()
	_lenta.set_ignore_time_scale(true)
	_lenta.tween_method(_poner_tiempo, 0.6, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _poner_tiempo(v: float) -> void:
	Engine.time_scale = v

func tiempo_normal() -> void:
	if _lenta and _lenta.is_valid():
		_lenta.kill()
	Engine.time_scale = 1.0
