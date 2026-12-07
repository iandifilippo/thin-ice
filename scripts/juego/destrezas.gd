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
var oscuros: Array[CuboOscuro] = []
var _rutas: Array = []
var _gs: Array[int] = []

func _init(juego: Juego) -> void:
	j = juego

func preparar(datos: Dictionary) -> void:
	colgado = false
	col_movil = -1
	# UNO ("oscuro") O VARIOS ("oscuros") CUBOS OSCUROS. VIVEN EN EL TABLERO: AL ARMAR OTRO NIVEL SE BORRAN CON ÉL
	_rutas = datos.get("oscuros", [])
	if _rutas.is_empty() and datos.has("oscuro"):
		_rutas = [datos["oscuro"]]
	oscuros.clear()
	_gs.clear()
	for o in _rutas:
		var cubo := CuboOscuro.new()
		j.tablero.add_child(cubo)
		var c0: Vector2i = o["ruta"][0]
		cubo.colocar(c0, float(j.casillas[c0].altura))
		oscuros.append(cubo)
		_gs.append(0)

func hay_oscuros() -> bool:
	return not oscuros.is_empty()

var _rodando := 0
func rodando() -> bool:
	return _rodando > 0

# TAMBIÉN CUENTA LA CASILLA A LA QUE VA RODANDO (EL CUBO NO SE PUEDE METER AHÍ A MEDIO GIRO)
func oscuro_en(c: Vector2i) -> bool:
	for o in oscuros:
		if o.celda == c or (o.moviendo and o.destino == c):
			return true
	return false

func _tipo(c: Vector2i) -> String:
	return j.casillas[c].tipo if j.casillas.has(c) else ""

# ---------- PASO TAPADO ----------

# EL CUBO OSCURO OCUPA LA CASILLA, O ES UN TÚNEL Y EL CUBO NO ES MINI
func tapa(c: Vector2i) -> bool:
	if oscuro_en(c):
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
	if t == "Q":
		al_pisar_quebradiza(c)
	avisar_correr(c)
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
			# LA FLECHA MANTENIDA SIGUE VALIENDO: AL TERMINAR EL EMPUJE EL CUBO SIGUE RODANDO HACIA DONDE APRIETAS
			j.controles.pendiente = Vector2i.ZERO
			await j.movimiento.mover_bloque(empujes[c], true)
			return true
	return false

# ---------- LOS CUBOS OSCUROS ----------

func _siguiente(i: int) -> Vector2i:
	var ruta: Array = _rutas[i]["ruta"]
	return ruta[Plataformas.indice_ruta(ruta.size(), _gs[i] + 1)]

# A DÓNDE VAN A IR EN ESTE PASO (PARA QUE EL CUBO NO SE META AHÍ MIENTRAS RUEDAN)
func destinos() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in oscuros.size():
		out.append(oscuros[i].celda)
		out.append(_siguiente(i))
	return out

# UN PASO: CADA UNO AVANZA SI LA CASILLA ESTÁ LIBRE (NI EL CUBO NI OTRO OSCURO) Y FIRME; SI NO, ESPERA.
# RUEDAN TODOS A LA VEZ. LOS INTERRUPTORES QUE PISAN SE ACTIVAN AL LLEGAR
func paso_oscuro(yo: Vector2i, llegan := {}, se_van := {}) -> void:
	if oscuros.is_empty():
		return
	var ocupadas: Array[Vector2i] = []
	for o in oscuros:
		ocupadas.append(o.celda)
	var van: Array = []
	for i in oscuros.size():
		if (_rutas[i]["ruta"] as Array).size() < 2:
			continue
		var nx := _siguiente(i)
		var firme := llegan.has(nx) or (j.firme(nx) and not se_van.has(nx))   # LAS PLATAFORMAS YA EN SU CASILLA NUEVA
		if nx == yo or ocupadas.has(nx) or not firme:
			continue
		_gs[i] += 1
		ocupadas[i] = nx
		van.append([i, nx])
	if van.is_empty():
		return
	_rodando = van.size()
	for k in van.size():
		var cubo: CuboOscuro = oscuros[van[k][0]]
		if k < van.size() - 1:
			cubo.rodar(van[k][1], Plataformas.VIAJE - 0.02)
		else:
			await cubo.rodar(van[k][1], Plataformas.VIAJE - 0.02)
	_rodando = 0
	j.sonidos.tocar("golpe", 0.5)
	for v in van:
		if _tipo(v[1]) == "O":
			j.mec.pisar_interruptores([v[1]] as Array[Vector2i], false)

# AL TERMINAR EL PASO (CON EL CUBO YA DONDE LO DEJÓ SU PLATAFORMA): SI EL PUENTE DONDE ESTÁ PARADO SE CERRÓ, CAE
func revisar_piso() -> void:
	var b := j.bloque
	var p := Vector2i(b.bx, b.bz)
	if j.estado == "jugando" and not colgado and not b.moviendo and not j.firme(p):
		j.estado = "caido"
		b.caer_recto(Vector3.ZERO, 0.0)

# ---------- QUEBRADIZA QUE SE DESHACE (SI TE QUEDAS QUIETO ENCIMA, CAES) Y AVISO DE CORRER ----------
const DESHACE := 0.55

func al_pisar_quebradiza(c: Vector2i) -> void:
	if j.plataformas_manual:
		return   # LAS PRUEBAS AUTOMÁTICAS NO TIENEN APURO
	var intento := j.intento
	var k: Casilla = j.casillas[c]
	k.temblar()
	await j.get_tree().create_timer(DESHACE).timeout
	if j.intento != intento or j.estado != "jugando" or k.roto:
		return
	var b := j.bloque
	if Vector2i(b.bx, b.bz) == c and not b.moviendo and not colgado:
		k.golpes = k.capacidad()
		k.al_salir()
		Efectos.pedazos(j.tablero, k.global_position)
		j.sonidos.tocar("rotura", 1.0)
		j.estado = "caido"
		b.caer_recto(Vector3.ZERO, 0.0)

# SI ADELANTE VIENE UN PASILLO DE TRES O MÁS QUEBRADIZAS EN LÍNEA: "¡MANTÉN D!" EN GRANDE
const TECLA := {Vector2i(1, 0): "D", Vector2i(-1, 0): "A", Vector2i(0, 1): "S", Vector2i(0, -1): "W"}
func avisar_correr(p: Vector2i) -> void:
	for d: Vector2i in TECLA:
		var n := 0
		while _tipo(p + d * (n + 1)) == "Q":
			n += 1
		if n >= 3:
			j.hud.grande(Idioma.t("mantener") % TECLA[d])
			return
	j.hud.grande("")
