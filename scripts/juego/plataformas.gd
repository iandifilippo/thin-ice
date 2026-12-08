class_name Plataformas
extends RefCounted

# PLATAFORMAS QUE VAN Y VIENEN (EDGE). CADA UNA RECORRE SU RUTA (CELDAS DE AGUA) HASTA EL FINAL Y VUELVE,
# UNA CASILLA POR PASO, TODAS AL MISMO RITMO. SI EL CUBO ESTÁ ENCIMA, SE LO LLEVAN.
# SE MUEVEN COMO UNA RUEDA: VELOCIDAD PAREJA, SIN FRENAR NI DESCANSAR EN CADA CASILLA. LOS CUBOS OSCUROS
# RUEDAN AL MISMO TIEMPO (NO DESPUÉS). VERSIÓN 3 (PRD 6.9): NUNCA SE DETIENEN POR EL JUGADOR. SI LLEGAS TARDE A
# UNA PLATAFORMA QUE SE VA, CAES; SI LLEGA MIENTRAS RUEDAS HACIA ELLA, TE SUBES

const PERIODO := 0.6    # SEGUNDOS ENTRE UN PASO Y EL SIGUIENTE
const VIAJE := PERIODO  # EL VIAJE DURA TODO EL PASO: UN PASO EMPALMA CON EL SIGUIENTE SIN PARAR
const VIAJE_EXTREMO := 0.42   # LLEGANDO A UN EXTREMO DE SU RUTA FRENA SUAVE Y DESCANSA EL RESTO DEL PASO: DA TIEMPO
							  # DE BAJARSE (EL RITMO DEL RELOJ NO CAMBIA, ASÍ EL BUSCADOR SIGUE SIENDO EXACTO)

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
	_ocupe = false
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
	# UN SOLO RELOJ QUE NUNCA PARA: NI POR SUBIRSE, NI POR RODAR CERCA
	_reloj += delta
	if _reloj >= PERIODO and not en_camino:
		_reloj = fmod(_reloj, PERIODO)
		avanzar()

# TODAS AVANZAN UNA CASILLA. SI EL CUBO ESTÁ ENCIMA, SE LO LLEVAN. LOS CUBOS OSCUROS RUEDAN A LA PAR.
# LA CASILLA LÓGICA DE CADA PLATAFORMA CAMBIA A MITAD DEL VIAJE (CUANDO YA ESTÁ MÁS CERCA DE LA OTRA): ASÍ, SI LA VES
# DEBAJO DE LA CASILLA, PUEDES SUBIRTE AUNQUE ESTÉ ANDANDO (EL CUBO SE MONTA Y SIGUE CON ELLA)
func avanzar() -> void:
	if j.estado != "jugando" or (lista.is_empty() and not j.des.hay_oscuros()):
		return
	tic += 1
	var bloque := j.bloque
	var encima := Vector2i(bloque.bx, bloque.bz)
	var lleva: Casilla = null
	en_camino = true
	_viajes.clear()
	_transito.append_array(j.des.destinos())
	var tw := j.create_tween().set_parallel()
	_tw = tw
	var hay := false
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
		llegan[ahora] = true
		se_van[antes] = true
		# EN EL MEDIO, VELOCIDAD PAREJA (LINEAL): EMPALMA CON EL PASO SIGUIENTE COMO SI NUNCA PARARA.
		# SALIENDO DE UN EXTREMO ARRANCA SUAVE; LLEGANDO A UNO FRENA SUAVE Y DESCANSA
		var n := ruta.size()
		var sale := indice_ruta(n, tic - 1) in [0, n - 1]
		var llega := indice_ruta(n, tic) in [0, n - 1]
		var dura := VIAJE_EXTREMO if llega else VIAJE
		var destino := Vector3(ahora.x + 0.5, placa.position.y, ahora.y + 0.5)
		var paso := tw.tween_property(placa, "position", destino, dura)
		if sale and llega:
			paso.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		elif llega:
			paso.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		elif sale:
			paso.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(_cambiar.bind([[antes, ahora, placa]])).set_delay(dura * 0.5)
		tw.tween_callback(_llego.bind(placa)).set_delay(dura)
		if not j.partido and bloque.largo == 1 and antes == encima and not bloque.moviendo:
			lleva = placa
	# LOS CUBOS OSCUROS DECIDEN CON LAS PLATAFORMAS YA EN SU CASILLA NUEVA Y EL CUBO DONDE LO DEJAN (COMO EL BUSCADOR)
	var yo := encima
	if bloque.moviendo and j.movimiento.destino != NADA:
		yo = j.movimiento.destino   # VA RODANDO HACIA AHÍ: ESA CASILLA YA ES SUYA
	if lleva != null:
		yo = _viajes[lleva]
	j.des.paso_oscuro(yo, llegan, se_van)
	if lleva != null:
		j.ocupado = true
		_ocupe = true
		_montar(lleva, encima)
	if hay:
		await tw.finished
	else:
		tw.kill()
	if _montada != null:
		_llego(_montada)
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

var _ocupe := false   # ESTE PASO MARCÓ AL JUEGO COMO OCUPADO (LLEVA AL CUBO)

# UNA PLATAFORMA LLEGÓ: SI LLEVABA AL CUBO, LO DEJA EN SU CASILLA NUEVA Y YA SE PUEDE MOVER
func _llego(placa: Casilla) -> void:
	if _montada != placa or not _viajes.has(placa):
		return
	var fin: Vector2i = _viajes[placa]
	_montada = null
	llevando = false
	j.bloque.colocar(fin.x, fin.y, "S")
	if _ocupe:
		_ocupe = false
		j.ocupado = false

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

# LA PLATAFORMA QUE VIENE LLEGANDO A ESA CASILLA EN ESTE PASO (O null)
func llegando(c: Vector2i) -> Casilla:
	for k in _viajes:
		if _viajes[k] == c and is_instance_valid(k):
			return k
	return null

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

# CAYENDO: ¿HAY UNA PLATAFORMA JUSTO DEBAJO (SE APOYA) O AL LADO (REBOTA)?
# (SOLO CUENTA SI VA HACIA ELLA: LA PLATAFORMA DE LA QUE SE ACABA DE CAER NO LO VUELVE A AGARRAR)
func choque_caida(centro: Vector3, vel: Vector3) -> Variant:
	if j.bloque.largo != 1 or j.partido:
		return null
	for m in lista:
		var placa: Casilla = m["casilla"]
		if not is_instance_valid(placa):
			continue
		var dx := absf(centro.x - placa.position.x)
		var dz := absf(centro.z - placa.position.z)
		if dx >= 0.95 or dz >= 0.95:
			continue
		var hacia := Vector2(placa.position.x - centro.x, placa.position.z - centro.z)
		if Vector2(vel.x, vel.z).dot(hacia) < -0.05:
			continue   # SE ESTÁ ALEJANDO DE ELLA
		var arriba := float(placa.altura)
		var pie := centro.y - 0.5
		if pie <= arriba + 0.05 and pie >= arriba - 0.45 and dx < 0.6 and dz < 0.6:
			return placa
		if centro.y < arriba + 0.3 and centro.y > arriba - 1.2:
			return true
	return null

# LA CASILLA DONDE ESTÁ AHORA (PARA EL JUEGO) ESA PLATAFORMA
func celda_de(placa: Casilla) -> Vector2i:
	for c in j.casillas:
		if j.casillas[c] == placa:
			return c
	return NADA

# EL CUBO CAYÓ ENCIMA DE UNA PLATAFORMA: QUEDA PARADO EN ELLA Y, SI ANDA, SE VA CON ELLA
func atrapar(placa: Casilla) -> void:
	var c := celda_de(placa)
	if c == NADA:
		return
	var b := j.bloque
	j.estado = "jugando"
	j.caidas_nivel = maxi(j.caidas_nivel - 1, 0)
	j.caidas.tiempo_normal()
	b.altura = float(placa.altura)
	b.colocar(c.x, c.y, "S")
	b.show()
	j.sonidos.tocar("golpe", 0.9)
	if _viajes.has(placa):
		b.position += Vector3(placa.position.x - (c.x + 0.5), 0.0, placa.position.z - (c.y + 0.5))
		await montar(placa, c)
	if j.estado == "jugando":
		j.movimiento.asentar(Vector2i(j.bloque.bx, j.bloque.bz))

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
