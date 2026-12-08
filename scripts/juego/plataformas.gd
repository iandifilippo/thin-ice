class_name Plataformas
extends RefCounted

# PLATAFORMAS QUE VAN Y VIENEN (EDGE). CADA UNA RECORRE SU RUTA (CELDAS DE AGUA) HASTA EL FINAL Y VUELVE,
# UNA CASILLA POR PASO, TODAS AL MISMO RITMO. SI EL CUBO ESTÁ ENCIMA, SE LO LLEVAN.
# SE MUEVEN COMO UNA RUEDA: VELOCIDAD PAREJA, SIN FRENAR NI DESCANSAR EN CADA CASILLA. LOS CUBOS OSCUROS
# RUEDAN AL MISMO TIEMPO (NO DESPUÉS). SOLO SE DETIENEN SI EL CUBO RUEDA CERCA DE ELLAS (ASÍ NADIE LE CAMBIA
# EL PISO A MEDIO VOLTEO); LEJOS, SIGUEN ANDANDO MIENTRAS JUEGAS

const PERIODO := 0.6    # SEGUNDOS ENTRE UN PASO Y EL SIGUIENTE
const VIAJE := PERIODO  # EL VIAJE DURA TODO EL PASO: UN PASO EMPALMA CON EL SIGUIENTE SIN PARAR
const DESCANSO := 0.35 # CON EL CUBO ENCIMA, AL LLEGAR SE QUEDA UN MOMENTO: DA TIEMPO DE BAJARSE

var j: Juego
var lista: Array = []          # {"casilla": Casilla, "ruta": [Vector2i]}
var tic := 0                   # CUÁNTAS VECES SE HAN MOVIDO
var en_camino := false         # HAY UN VIAJE EN CURSO
var _reloj := 0.0
var _transito: Array[Vector2i] = []   # DE DONDE SALEN Y A DONDE LLEGAN EN ESTE VIAJE
var llevando := false                 # EL CUBO VA ENCIMA (O COLGADO): LA FLECHA SE GUARDA HASTA QUE LLEGUE

func _init(juego: Juego) -> void:
	j = juego

# EN QUÉ CASILLA DE SU RUTA ESTÁ UNA PLATAFORMA EN EL PASO t: VA HASTA EL FINAL Y VUELVE
static func indice_ruta(n: int, t: int) -> int:
	if n <= 1:
		return 0
	var k := t % (2 * (n - 1))
	return k if k < n else 2 * (n - 1) - k

func crear(datos: Dictionary) -> void:
	# EL VIAJE DEL NIVEL ANTERIOR (SI SE CAYÓ A MEDIO PASO) SE CORTA: SI NO, METÍA SUS PLATAFORMAS YA BORRADAS
	# EN EL TABLERO NUEVO Y EL JUEGO SE CAÍA ("previously freed instance")
	if _tw and _tw.is_valid():
		_tw.kill()
	lista.clear()
	tic = 0
	_reloj = 0.0
	en_camino = false
	_transito.clear()
	_viajes.clear()
	_montada = null
	llevando = false
	for m in datos.get("moviles", []):
		var ruta: Array = m["ruta"]
		var placa := preload("res://escenas/casilla.tscn").instantiate() as Casilla
		var c0: Vector2i = ruta[0]
		placa.position = Vector3(c0.x + 0.5, -0.15, c0.y + 0.5)
		j.tablero.add_child(placa)
		placa.configurar("N")
		placa.elevar(int(m.get("altura", 0)))
		placa.hacer_movil()
		placa.entrar((c0.x + c0.y) * Armado.OLA)
		j.casillas[c0] = placa
		lista.append({"casilla": placa, "ruta": ruta})

# LAS PRUEBAS AUTOMÁTICAS LAS MUEVEN A MANO (Juego.avanzar_plataformas)
func cada_frame(delta: float) -> void:
	if (lista.is_empty() and not j.des.hay_oscuros()) or j.plataformas_manual:
		return
	_reloj += delta
	var espera := PERIODO - 0.02 + (DESCANSO if _cubo_encima() else 0.0)
	if _reloj >= espera and not en_camino and (not j.bloque.moviendo or _lejos()):
		_reloj = 0.0
		avanzar()

func _cubo_encima() -> bool:
	var k: Casilla = j.casillas.get(Vector2i(j.bloque.bx, j.bloque.bz))
	if k == null:
		return false
	for m in lista:
		if m["casilla"] == k:
			return true
	return false

# ¿PUEDEN AVANZAR MIENTRAS EL CUBO RUEDA? SOLO SI NADA DE LO QUE SE MUEVE ESTÁ CERCA (2 CASILLAS) Y NINGÚN
# CUBO OSCURO VA A PISAR UN INTERRUPTOR (ESE CAMBIA PUENTES EN CUALQUIER PARTE)
func _lejos() -> bool:
	var b := j.bloque
	if j.des.colgado or j.partido or b.largo != 1:
		return false
	var c := Vector2i(b.bx, b.bz)
	var cerca := func(p: Vector2i) -> bool: return absi(p.x - c.x) <= 2 and absi(p.y - c.y) <= 2
	for m in lista:
		for r: Vector2i in m["ruta"]:
			if cerca.call(r):
				return false
	for p in j.des.destinos():
		if cerca.call(p):
			return false
		if j.casillas.has(p) and j.casillas[p].tipo == "O":
			return false
	return true

# TODAS AVANZAN UNA CASILLA. SI EL CUBO ESTÁ ENCIMA (O COLGADO DE UNA), SE LO LLEVAN. LOS CUBOS OSCUROS RUEDAN A LA PAR.
# LA CASILLA LÓGICA DE CADA PLATAFORMA CAMBIA A MITAD DEL VIAJE (CUANDO YA ESTÁ MÁS CERCA DE LA OTRA): ASÍ, SI LA VES
# DEBAJO DE LA CASILLA, PUEDES SUBIRTE AUNQUE ESTÉ ANDANDO (EL CUBO SE MONTA Y SIGUE CON ELLA)
func avanzar() -> void:
	if j.estado != "jugando" or (lista.is_empty() and not j.des.hay_oscuros()):
		return
	tic += 1
	var bloque := j.bloque
	var encima := Vector2i(bloque.bx, bloque.bz)
	var colgado_a := NADA
	var lleva: Casilla = null
	en_camino = true
	_viajes.clear()
	_transito.append_array(j.des.destinos())
	var tw := j.create_tween().set_parallel()
	_tw = tw
	var hay := false
	var cambios: Array = []
	var llegan := {}
	var se_van := {}
	for i in lista.size():
		var m: Dictionary = lista[i]
		var ruta: Array = m["ruta"]
		var antes: Vector2i = ruta[indice_ruta(ruta.size(), tic - 1)]
		var ahora: Vector2i = ruta[indice_ruta(ruta.size(), tic)]
		if antes == ahora:
			continue
		hay = true
		var placa: Casilla = m["casilla"]
		_transito.append(antes)
		_transito.append(ahora)
		_viajes[placa] = ahora
		cambios.append([antes, ahora, placa])
		llegan[ahora] = true
		se_van[antes] = true
		# VELOCIDAD PAREJA (LINEAL): EMPALMA CON EL PASO SIGUIENTE COMO SI NUNCA PARARA
		var destino := Vector3(ahora.x + 0.5, placa.position.y, ahora.y + 0.5)
		tw.tween_property(placa, "position", destino, VIAJE)
		if j.des.lleva(i):
			# COLGADO DE ESTA PLATAFORMA: VA CON ELLA
			colgado_a = encima + (ahora - antes)
			j.ocupado = true
			llevando = true
			tw.tween_property(bloque, "position", bloque.position + Vector3(ahora.x - antes.x, 0, ahora.y - antes.y), VIAJE)
		elif not j.des.colgado and not j.partido and bloque.largo == 1 and antes == encima and not bloque.moviendo:
			lleva = placa
	if hay:
		tw.tween_callback(_cambiar.bind(cambios)).set_delay(VIAJE * 0.5)
	# LOS CUBOS OSCUROS DECIDEN CON LAS PLATAFORMAS YA EN SU CASILLA NUEVA Y EL CUBO DONDE LO DEJAN (COMO EL BUSCADOR)
	var yo := encima
	if lleva != null:
		yo = _viajes[lleva]
	elif colgado_a != NADA:
		yo = colgado_a
	j.des.paso_oscuro(yo, llegan, se_van)
	if lleva != null:
		j.ocupado = true
		_montar(lleva, encima)
	if hay:
		await tw.finished
	else:
		tw.kill()
	# LLEGÓ: EL CUBO MONTADO QUEDA EN LA CASILLA NUEVA
	if _montada != null:
		var fin: Vector2i = _viajes[_montada]
		_montada = null
		bloque.colocar(fin.x, fin.y, "S")
		if lleva != null:
			j.ocupado = false
	if colgado_a != NADA:
		j.des.al_llevarlo(colgado_a)
		j.ocupado = false
	llevando = false
	_viajes.clear()
	# ESPERA A QUE LOS CUBOS OSCUROS TERMINEN SU VUELTA (DURA LO MISMO)
	while j.des.rodando():
		await j.get_tree().process_frame
	j.des.revisar_piso()
	en_camino = false
	_transito.clear()

const NADA := Vector2i(-999, -999)
var _viajes := {}            # Casilla -> A DÓNDE VA EN ESTE PASO (SOLO LAS QUE SE MUEVEN)
var _montada: Casilla = null # LA PLATAFORMA QUE LLEVA AL CUBO AHORA MISMO
var _tw: Tween               # EL VIAJE EN CURSO

func _cambiar(cambios: Array) -> void:
	for c in cambios:
		if not is_instance_valid(c[2]):
			return
	for c in cambios:
		if j.casillas.get(c[0]) == c[2]:
			j.casillas.erase(c[0])
	for c in cambios:
		j.casillas[c[1]] = c[2]

# ALGUNA PLATAFORMA VA HACIA ESA CASILLA EN ESTE PASO
func llega_a(c: Vector2i) -> bool:
	return _viajes.values().has(c)

# LA PLATAFORMA QUE ESTÁ DEBAJO DE ESA CASILLA Y ANDANDO (O null)
func en_marcha(c: Vector2i) -> Casilla:
	var k: Casilla = j.casillas.get(c)
	return k if k != null and _viajes.has(k) else null

# EL CUBO VA SOBRE LA PLATAFORMA: LA SIGUE CUADRO A CUADRO. SI SE SUBIÓ CON ELLA ANDANDO, SE ACOMODA AL CENTRO
# EN UN INSTANTE (SIN SALTO). AL LLEGAR, avanzar() LO DEJA EN SU CASILLA
func _montar(placa: Casilla, celda: Vector2i) -> void:
	_montada = placa
	llevando = true
	var b := j.bloque
	var centro := Vector3(celda.x + 0.5, placa.position.y, celda.y + 0.5)
	var desfase := b.position - placa.position
	var deseado := b.position - centro
	var t := 0.0
	while _montada == placa and is_instance_valid(placa) and j.estado == "jugando":
		t += j.get_process_delta_time()
		b.position = placa.position + desfase.lerp(deseado, clampf(t / 0.15, 0.0, 1.0))
		await j.get_tree().process_frame

# EL CUBO SE SUBIÓ A UNA PLATAFORMA QUE ANDA: VA CON ELLA HASTA QUE LLEGUE. DEVUELVE SU CASILLA FINAL
func montar(placa: Casilla, celda: Vector2i) -> Vector2i:
	if not _viajes.has(placa):
		return celda
	var fin: Vector2i = _viajes[placa]
	_montar(placa, celda)
	while _montada == placa:
		await j.get_tree().process_frame
	return fin

func en_transito(celdas: Array[Vector2i]) -> bool:
	for c in celdas:
		if _transito.has(c):
			return true
	return false

# LA CELDA ES PARTE DEL RECORRIDO DE ALGUNA PLATAFORMA
func en_ruta(c: Vector2i) -> bool:
	for m in lista:
		if (m["ruta"] as Array).has(c):
			return true
	return false

# LO QUE LA CÁMARA TIENE QUE MOSTRAR: TODA LA RUTA, A LA ALTURA DE LA PLACA
func puntos() -> PackedVector3Array:
	var p := PackedVector3Array()
	for m in lista:
		for r: Vector2i in m["ruta"]:
			p.append(Vector3(r.x + 0.5, float(m["casilla"].altura) + 1.0, r.y + 0.5))
	return p
