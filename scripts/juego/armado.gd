class_name Armado
extends RefCounted

# ARMA EL TABLERO DE UN NIVEL: LAS CASILLAS (CON SU ALTURA EN CUMBRES), LAS PLATAFORMAS Y LOS COLORES,
# Y DICE QUÉ TIENE QUE MOSTRAR LA CÁMARA Y DESDE DÓNDE CAE EL BLOQUE AL EMPEZAR

const OLA := 0.035   # RETRASO DE LA ENTRADA POR CASILLA: SUBEN EN OLA DESDE ARRIBA A LA IZQUIERDA

var j: Juego

func _init(juego: Juego) -> void:
	j = juego

# DEVUELVE LA CASILLA DE INICIO
func armar(datos: Dictionary) -> Vector2i:
	for hijo in j.tablero.get_children():
		hijo.queue_free()
	j.casillas.clear()
	var inicio := Vector2i.ZERO
	var filas: Array = datos["filas"]
	for z in filas.size():
		var fila: String = filas[z]
		for x in fila.length():
			var letra := fila[x]
			if letra == ".":
				continue
			var c := preload("res://escenas/casilla.tscn").instantiate() as Casilla
			c.position = Vector3(x + 0.5, -0.15, z + 0.5)
			j.tablero.add_child(c)
			c.configurar(letra)
			c.entrar((x + z) * OLA)
			j.casillas[Vector2i(x, z)] = c
			# CUMBRES: LA ALTURA DE CADA CASILLA VIENE EN "alturas" (UN DÍGITO POR CASILLA)
			if datos.has("alturas"):
				var fila_alturas: String = datos["alturas"][z]
				var digito := fila_alturas[x] if x < fila_alturas.length() else "0"
				c.elevar(int(digito) if digito.is_valid_int() else 0)
			if letra == "I":
				inicio = Vector2i(x, z)
			elif letra == "M":
				j.meta = Vector2i(x, z)
	j.plataformas.crear(datos)
	# EMPUJADORES: LA FLECHA MIRA HACIA DONDE EMPUJAN
	var empujes: Dictionary = datos.get("empujes", {})
	for c in empujes:
		if j.casillas.has(c):
			j.casillas[c].poner_empuje(empujes[c])
	# PINTURAS Y PUERTAS DE COLOR
	var colores: Dictionary = datos.get("colores", {})
	for c in colores:
		j.casillas[c].poner_color(colores[c])
	return inicio

# CUÁNTO DURA LA OLA DE ENTRADA DE ESTE TABLERO
func duracion_ola(datos: Dictionary) -> float:
	var filas: Array = datos["filas"]
	return (filas[0].length() + filas.size()) * OLA

# LAS ESQUINAS DE CADA CASILLA (ARRIBA Y ABAJO) Y LAS RUTAS DE LAS PLATAFORMAS: LO QUE LA CÁMARA TIENE QUE MOSTRAR
func puntos_camara() -> PackedVector3Array:
	var puntos := PackedVector3Array()
	for c: Vector2i in j.casillas:
		var arriba := float(j.casillas[c].altura) + 1.0
		for e in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			puntos.append(Vector3(c.x + e.x, arriba, c.y + e.y))
			puntos.append(Vector3(c.x + e.x, -0.3, c.y + e.y))
	puntos.append_array(j.plataformas.puntos())
	return puntos

# DESDE QUÉ ALTURA CAE EL BLOQUE AL EMPEZAR: LA MÁS BAJA DESDE LA QUE TODAVÍA NO SE VE (SALE POR ARRIBA DE LA PANTALLA).
# CON LA CÁMARA EN PERSPECTIVA, SI EMPIEZA DEMASIADO ALTO QUEDA AL LADO DE LA CÁMARA Y SE VE SALIENDO DESDE ABAJO DEL TABLERO
func altura_aparicion() -> float:
	var base := j.bloque.position
	var h := 2.0
	while h < 12.0:
		var punta := base + Vector3(0.0, h + j.bloque.largo * 0.5 + 0.3, 0.0)
		if j.camara.is_position_behind(punta):
			return maxf(h - 1.0, 2.0)
		if j.camara.unproject_position(punta).y < -30.0:
			return h + 0.8
		h += 0.25
	return h
