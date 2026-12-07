class_name Plataformas
extends RefCounted

# PLATAFORMAS QUE VAN Y VIENEN (EDGE). CADA UNA RECORRE SU RUTA (CELDAS DE AGUA) HASTA EL FINAL Y VUELVE,
# UNA CASILLA POR PASO, TODAS AL MISMO RITMO. SI EL CUBO ESTÁ ENCIMA, SE LO LLEVAN

const PERIODO := 0.6    # SEGUNDOS ENTRE UN PASO Y EL SIGUIENTE
const VIAJE := 0.48     # LO QUE DURA EL VIAJE DE UNA CASILLA A OTRA: CASI TODO EL PASO, ASÍ SE VEN ANDAR SIN PARAR

var j: Juego
var lista: Array = []          # {"casilla": Casilla, "ruta": [Vector2i]}
var tic := 0                   # CUÁNTAS VECES SE HAN MOVIDO
var en_camino := false         # HAY UN VIAJE EN CURSO
var _reloj := 0.0
var _transito: Array[Vector2i] = []   # DE DONDE SALEN Y A DONDE LLEGAN EN ESTE VIAJE

func _init(juego: Juego) -> void:
	j = juego

# EN QUÉ CASILLA DE SU RUTA ESTÁ UNA PLATAFORMA EN EL PASO t: VA HASTA EL FINAL Y VUELVE
static func indice_ruta(n: int, t: int) -> int:
	if n <= 1:
		return 0
	var k := t % (2 * (n - 1))
	return k if k < n else 2 * (n - 1) - k

func crear(datos: Dictionary) -> void:
	lista.clear()
	tic = 0
	_reloj = 0.0
	en_camino = false
	_transito.clear()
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
	if (lista.is_empty() and j.des.oscuro == null) or j.plataformas_manual:
		return
	_reloj += delta
	if _reloj >= PERIODO and not j.bloque.moviendo and not en_camino:
		_reloj = 0.0
		avanzar()

# TODAS AVANZAN UNA CASILLA. SI EL CUBO ESTÁ ENCIMA (O COLGADO DE UNA), SE LO LLEVAN. DESPUÉS DA SU PASO EL CUBO OSCURO
func avanzar() -> void:
	if j.estado != "jugando" or (lista.is_empty() and j.des.oscuro == null):
		return
	tic += 1
	var bloque := j.bloque
	var encima := Vector2i(bloque.bx, bloque.bz)
	var lleva := Vector2i(-999, -999)
	var colgado_a := Vector2i(-999, -999)
	en_camino = true
	if j.des.oscuro:
		_transito.append(j.des.oscuro.celda)
		_transito.append(j.des.destino_oscuro())
	var tw := j.create_tween().set_parallel()
	var hay := false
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
		j.casillas.erase(antes)
		j.casillas[ahora] = placa
		# DESLIZA SUAVE: ARRANCA Y FRENA DESPACIO Y DESCANSA UN RATO EN CADA CASILLA
		var destino := Vector3(ahora.x + 0.5, placa.position.y, ahora.y + 0.5)
		tw.tween_property(placa, "position", destino, VIAJE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var paso := Vector3(ahora.x - antes.x, 0, ahora.y - antes.y)
		if j.des.lleva(i):
			# COLGADO DE ESTA PLATAFORMA: VA CON ELLA
			colgado_a = encima + (ahora - antes)
			j.ocupado = true
			tw.tween_property(bloque, "position", bloque.position + paso, VIAJE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		elif not j.des.colgado and not j.partido and bloque.largo == 1 and antes == encima and not bloque.moviendo:
			lleva = ahora
			j.ocupado = true
			tw.tween_property(bloque, "position", bloque.position + paso, VIAJE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if hay:
		await tw.finished
	else:
		tw.kill()
	if lleva.x != -999:
		bloque.colocar(lleva.x, lleva.y, "S")
		j.ocupado = false
	if colgado_a.x != -999:
		j.des.al_llevarlo(colgado_a)
		j.ocupado = false
	await j.des.paso_oscuro()
	en_camino = false
	_transito.clear()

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
