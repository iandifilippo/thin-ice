class_name Destrezas
extends RefCounted

# LAS MECÁNICAS DE EDGE EN CUMBRES (LAS MISMAS REGLAS QUE EL BUSCADOR DE NIVELES):
#   COLGARSE ("agarre"): CONTRA UNA PARED O UNA COLUMNA DOS O MÁS ESCALONES MÁS ALTA (O UNA PLATAFORMA ALTA)
#     EL CUBO SE QUEDA AGARRADO DE SU COSTADO. COLGADO NO NECESITA PISO; SI ES UNA PLATAFORMA, LO LLEVA.
#     HACIA LA PARED NO HACE NADA; CUALQUIER OTRA FLECHA LO SUELTA SOBRE LO QUE HAYA DEBAJO (SI NO HAY, CAE).
#     SI AL LLEVARLO CHOCA CON UNA COLUMNA, SE SUELTA Y CAE
#   Q QUEBRADIZA: AGUANTA, PERO CUANDO EL CUBO SE BAJA, SE CAE
#   J EMPUJADOR: AL LLEGAR ENCIMA EL CUBO RUEDA SOLO UNA CASILLA HACIA "empujes"[celda] (PUEDE ENCADENARSE)
#   V ENCOGE (MINI): SUBE PAREDES DE CUALQUIER ALTO Y ENTRA EN LOS TÚNELES L, PERO NO PESA PARA LOS INTERRUPTORES.
#   Z LO VUELVE NORMAL
#   CUBO OSCURO ("oscuro"): AVANZA POR SU RUTA CON LAS PLATAFORMAS, TAPA EL PASO Y PISA INTERRUPTORES

var j: Juego
var colgado := false
var col_dir := Vector2i.ZERO
var col_movil := -1           # ÍNDICE EN plataformas.lista; -1 = COLUMNA O PARED FIJA
var col_altura := 0.0
var oscuro: CuboOscuro
var _ruta: Array = []
var _g := 0

func _init(juego: Juego) -> void:
	j = juego

func preparar(datos: Dictionary) -> void:
	colgado = false
	col_movil = -1
	_g = 0
	_ruta = datos.get("oscuro", {}).get("ruta", [])
	oscuro = null
	if not _ruta.is_empty():
		oscuro = CuboOscuro.new()
		j.tablero.add_child(oscuro)   # VIVE EN EL TABLERO: AL ARMAR OTRO NIVEL SE BORRA CON ÉL
		var c0: Vector2i = _ruta[0]
		oscuro.colocar(c0, float(j.casillas[c0].altura))

func _tipo(c: Vector2i) -> String:
	return j.casillas[c].tipo if j.casillas.has(c) else ""

# ---------- PASO TAPADO ----------

# EL CUBO OSCURO OCUPA LA CASILLA, O ES UN TÚNEL Y EL CUBO NO ES MINI
func tapa(c: Vector2i) -> bool:
	if oscuro and oscuro.celda == c:
		return true
	return _tipo(c) == "L" and not j.bloque.es_mini()

# ---------- COLGARSE ----------

func puede_colgar(c: Vector2i) -> bool:
	if not j.datos.get("agarre", false) or j.bloque.es_mini() or not j.casillas.has(c):
		return false
	var k: Casilla = j.casillas[c]
	if k.tipo == "P":
		return true
	return k.sostiene() and float(k.altura) >= j.bloque.altura + 2.0

func colgar(dir: Vector2i, c: Vector2i) -> void:
	colgado = true
	col_dir = dir
	col_altura = j.bloque.altura
	col_movil = -1
	for i in j.plataformas.lista.size():
		if j.plataformas.lista[i]["casilla"] == j.casillas[c]:
			col_movil = i
	j.sonidos.tocar("interruptor", 1.3)
	j.camara.sacudir(0.015)
	await j.bloque.agarrar(dir)

# COLGADO: HACIA LA PARED NO HACE NADA; CUALQUIER OTRA FLECHA LO SUELTA
func mover_colgado(dir: Vector2i) -> void:
	if dir == col_dir:
		j.camara.sacudir(0.015)
		j.sonidos.tocar("golpe", 0.6)
		return
	var b := j.bloque
	var p := Vector2i(b.bx, b.bz)
	colgado = false
	b.soltar_agarre()
	j.movimiento.contar()
	if j.firme(p) and float(j.casillas[p].altura) <= col_altura:
		# CAE SOBRE LO QUE HAY DEBAJO (PUEDE ESTAR MÁS ABAJO) Y CUENTA COMO HABER LLEGADO AHÍ
		var h := float(j.casillas[p].altura)
		var antes := b.position.y
		b.altura = h
		b.colocar(p.x, p.y, "S")
		var abajo := b.position.y
		b.position.y = antes
		b.moviendo = true
		await b._caer_hasta(abajo, 0.5)
		b.moviendo = false
		j.caidas.al_aterrizar(maxf(antes - abajo, 0.3))
		await j.movimiento.asentar(p)
	else:
		j.estado = "caido"
		b.caer_recto(Vector3.ZERO, 0.0)

# UNA PLATAFORMA SE MUEVE: SI ES LA QUE TIENE AGARRADA, SE LO LLEVA
func lleva(i: int) -> bool:
	return colgado and col_movil == i

func al_llevarlo(nueva: Vector2i) -> void:
	j.bloque.llevar_a(nueva)
	if not j.casillas.has(nueva):
		return
	var k: Casilla = j.casillas[nueva]
	var es_plataforma := false
	for m in j.plataformas.lista:
		if m["casilla"] == k:
			es_plataforma = true
	# CHOCA CON UNA COLUMNA MÁS ALTA QUE ÉL: SE SUELTA Y CAE
	if not es_plataforma and not k.roto and (k.tipo == "P" or float(k.altura) > col_altura):
		colgado = false
		j.estado = "caido"
		j.sonidos.tocar("golpe", 0.7)
		j.bloque.caer_recto(Vector3.ZERO, 0.0)

# ---------- AL LLEGAR A UNA CASILLA: TAMAÑO Y EMPUJADORES ----------
# DEVUELVE true SI LO EMPUJARON (EL EMPUJE YA TERMINÓ TODO LO QUE PASA DESPUÉS)
func al_llegar(c: Vector2i) -> bool:
	var b := j.bloque
	var t := _tipo(c)
	if t == "V" and not b.es_mini():
		j.sonidos.tocar("interruptor", 1.6)
		await b.poner_mini(true)
	elif t == "Z" and b.es_mini():
		j.sonidos.tocar("interruptor", 0.8)
		await b.poner_mini(false)
	if t == "J":
		var empujes: Dictionary = j.datos.get("empujes", {})
		if empujes.has(c):
			var k: Casilla = j.casillas[c]
			k.pulsar()
			j.sonidos.tocar("golpe", 1.4)
			j.camara.sacudir(0.02)
			j.controles.limpiar()
			j.controles.hasta_soltar = true
			await j.movimiento.mover_bloque(empujes[c], true)
			return true
	return false

# ---------- EL CUBO OSCURO ----------

# DÓNDE VA A ESTAR EN EL PRÓXIMO PASO (O DONDE ESTÁ, SI TIENE QUE ESPERAR)
func _siguiente() -> Vector2i:
	var n := _ruta.size()
	return _ruta[Plataformas.indice_ruta(n, _g + 1)]

func destino_oscuro() -> Vector2i:
	return _siguiente() if oscuro else Vector2i(-999, -999)

# UN PASO: AVANZA SI LA CASILLA ESTÁ LIBRE Y FIRME; SI NO, ESPERA. PISA INTERRUPTORES
func paso_oscuro() -> void:
	if oscuro == null or _ruta.size() < 2:
		return
	var b := j.bloque
	var nx := _siguiente()
	if nx == Vector2i(b.bx, b.bz) or not j.firme(nx):
		return
	_g += 1
	await oscuro.rodar(nx, Plataformas.VIAJE + 0.04)
	j.sonidos.tocar("golpe", 0.5)
	if _tipo(nx) == "O":
		j.mec.pisar_interruptores([nx] as Array[Vector2i], false)
	# SI EL PUENTE DONDE ESTÁ PARADO SE CERRÓ, CAE
	var p := Vector2i(b.bx, b.bz)
	if j.estado == "jugando" and not colgado and not j.firme(p):
		j.estado = "caido"
		b.caer_recto(Vector3.ZERO, 0.0)
