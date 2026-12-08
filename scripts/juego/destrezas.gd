class_name Destrezas
extends RefCounted

# LAS MECÁNICAS DE EDGE EN CUMBRES (LAS MISMAS REGLAS QUE EL BUSCADOR DE NIVELES):
#   (EL AGARRE —COLGARSE DE LAS COLUMNAS— SE QUITÓ DEL JUEGO: PRD 7.1)
#   Q QUEBRADIZA: AGUANTA, PERO CUANDO EL CUBO SE BAJA, SE CAE
#   J EMPUJADOR: AL LLEGAR ENCIMA EL CUBO RUEDA SOLO UNA CASILLA HACIA "empujes"[celda] (PUEDE ENCADENARSE)
#   V ENCOGE (MINI): SUBE PAREDES DE CUALQUIER ALTO Y ENTRA EN LOS TÚNELES L, PERO NO PESA PARA LOS INTERRUPTORES.
#   Z LO VUELVE NORMAL
#   CUBO OSCURO ("oscuro"): AVANZA POR SU RUTA CON LAS PLATAFORMAS, TAPA EL PASO Y PISA INTERRUPTORES

var j: Juego
var oscuros: Array[CuboOscuro] = []
var _rutas: Array = []
var _gs: Array[int] = []

func _init(juego: Juego) -> void:
	j = juego

func preparar(datos: Dictionary) -> void:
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
		# SU CAMINO MARCADO EN EL PISO Y LA FLECHA HACIA DONDE VA
		j.tablero.add_child(CuboOscuro.camino(o["ruta"], _alto_piso))
	_apuntar()

func _alto_piso(c: Vector2i) -> float:
	return float(j.casillas[c].altura) if j.casillas.has(c) else 0.0

func _apuntar() -> void:
	for i in oscuros.size():
		var o := oscuros[i]
		var desde: Vector2i = o.destino if o.moviendo else o.celda
		o.apuntar(desde, _siguiente(i), _alto_piso(desde))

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
		# LA FLECHA YA MUESTRA LA CASILLA QUE SIGUE DESPUÉS DE ESTA
		oscuros[i].apuntar(nx, _siguiente(i), _alto_piso(nx))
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
	_apuntar()
	j.sonidos.tocar("golpe", 0.5)
	for v in van:
		if _tipo(v[1]) == "O":
			j.mec.pisar_interruptores([v[1]] as Array[Vector2i], false)

# AL TERMINAR EL PASO (CON EL CUBO YA DONDE LO DEJÓ SU PLATAFORMA): SI EL PUENTE DONDE ESTÁ PARADO SE CERRÓ, CAE
func revisar_piso() -> void:
	var b := j.bloque
	var p := Vector2i(b.bx, b.bz)
	if j.estado == "jugando" and not b.moviendo and not j.firme(p):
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
	if Vector2i(b.bx, b.bz) == c and not b.moviendo:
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
