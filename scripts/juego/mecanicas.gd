class_name Mecanicas
extends RefCounted

# LO QUE HACEN LAS CASILLAS ESPECIALES AL PISARLAS: INTERRUPTORES Y PUENTES, BRASA Y ESCARCHA (TAMAÑO),
# HIELO RESBALOSO, PINTURA Y PUERTAS, DERRETIR TODO, PRISMAS, IMANES Y LAS GRIETAS QUE AVISAN

var j: Juego

func _init(juego: Juego) -> void:
	j = juego

func _k(c: Vector2i) -> Casilla:
	return j.casillas.get(c)

# ---------- INTERRUPTORES ----------

# O SE ACTIVA CON CUALQUIER PARTE DEL BLOQUE; X SOLO SI EL BLOQUE CAE PARADO ENCIMA.
# CADA INTERRUPTOR PUEDE ABRIR, CERRAR O CAMBIAR SUS PUENTES (COMO EN BLOXORZ):
#   Vector2i(x, z): [puentes]                       -> CAMBIA (EL ABIERTO SE CIERRA Y EL CERRADO SE ABRE)
#   Vector2i(x, z): {"abre": [..], "cierra": [..]}  -> SOLO ABRE O SOLO CIERRA, AUNQUE LO PISES MIL VECES
func pisar_interruptores(celdas: Array[Vector2i], parado: bool) -> void:
	for c in celdas:
		var k := _k(c)
		if k.tipo != "O" and not (k.tipo == "X" and parado):
			continue
		k.pulsar()
		j.sonidos.tocar("interruptor")
		var movio := false
		for accion in _acciones(c):
			var puente := _k(accion[0])
			var antes := puente.abierto
			match accion[1]:
				"abre":
					puente.poner_abierto(true)
				"cierra":
					puente.poner_abierto(false)
				_:
					puente.poner_abierto(not puente.abierto)
			movio = movio or puente.abierto != antes
		if movio:
			j.sonidos.tocar("puente", randf_range(0.9, 1.1))

# LISTA DE [PUENTE, "abre" / "cierra" / "cambia"] DE UN INTERRUPTOR
func _acciones(c: Vector2i) -> Array:
	var lista := []
	var e = j.enlaces.get(c, [])
	if e is Dictionary:
		for modo in ["abre", "cierra", "cambia"]:
			for p in e.get(modo, []):
				lista.append([p, modo])
	else:
		for p in e:
			lista.append([p, "cambia"])
	return lista

# ---------- TAMAÑO ----------

# PARADO SOBRE LA BRASA PIERDE UNA CASILLA DE LARGO (HASTA 1); SOBRE LA ESCARCHA GANA UNA (HASTA 3)
func cambiar_tamano() -> void:
	var b := j.bloque
	if b.o != "S":
		return
	var k := _k(Vector2i(b.bx, b.bz))
	var nuevo := b.largo
	if k.tipo == "D":
		nuevo = maxi(1, b.largo - 1)
	elif k.tipo == "E":
		nuevo = mini(3, b.largo + 1)
	if nuevo == b.largo:
		return
	# LA FLECHA CON LA QUE LLEGÓ NO SIGUE REPITIENDO: EL BLOQUE NUEVO ESPERA UNA ORDEN NUEVA
	j.controles.hasta_soltar = true
	j.sonidos.tocar("interruptor", 0.6 if nuevo < b.largo else 1.5)
	j.camara.sacudir(0.03)
	await b.cambiar_largo(nuevo)

# EL HOYO PUEDE PEDIR UN TAMAÑO ("meta_largo"). SI EL NIVEL NO LO DICE, ENTRA CUALQUIERA
func cabe_en_meta() -> bool:
	return j.bloque.largo == int(j.datos.get("meta_largo", j.bloque.largo))

func mostrar_tamano() -> void:
	if j.datos.has("meta_largo"):
		j.hud.ayuda(Idioma.t("tamano") % [j.bloque.largo, int(j.datos["meta_largo"])])

# ---------- PAREDES, PUERTAS Y PINTURA ----------

# UNA PARED O UNA PUERTA DE OTRO COLOR NO DEJAN PASAR
func tapa(c: Vector2i) -> bool:
	var k := _k(c)
	if k == null:
		return false
	if k.tipo == "P":
		return true
	return k.tipo == "K" and k.color != j.bloque.color

# PISAR UNA PINTURA TIÑE EL BLOQUE DE ESE COLOR
func pintar(celdas: Array[Vector2i]) -> void:
	for c in celdas:
		var k := _k(c)
		if k and k.tipo == "C" and k.color != j.bloque.color:
			j.bloque.pintar(k.color)
			j.sonidos.tocar("interruptor", 1.2)

# LAS PUERTAS DEL COLOR DEL BLOQUE SE HUNDEN. SI EL BLOQUE ESTÁ ENCIMA DE UNA, ESA NO SE CIERRA
func actualizar_puertas() -> void:
	var encima := j.bloque.celdas()
	for c in j.casillas:
		var k := _k(c)
		if k.tipo == "K":
			k.abrir_puerta(k.color == j.bloque.color or encima.has(c))

# ---------- HIELO RESBALOSO ----------

func _resbalosas(celdas: Array[Vector2i]) -> bool:
	for c in celdas:
		var k := _k(c)
		if k == null or k.tipo != "R":
			return false
	return true

# MIENTRAS TODO LO DE ABAJO SEA RESBALOSO, SE DESLIZA (SIN VOLTEARSE) HASTA CHOCAR O SALIR.
# PRIMERO CALCULA HASTA DÓNDE LLEGA Y DESPUÉS SE DESLIZA DE UN SOLO TIRÓN, SIN FRENAR EN CADA CASILLA.
# DEVUELVE false SI SE CAYÓ AL AGUA RESBALANDO
func resbalar(dir: Vector2i) -> bool:
	var b := j.bloque
	var tramo: Array = []   # LAS CELDAS DEL BLOQUE EN CADA CASILLA DEL CAMINO
	var x := b.bx
	var z := b.bz
	var choca := false
	var cae := false
	while _resbalosas(Bloque.celdas_de(x, z, b.o, b.largo)):
		var nuevas := Bloque.celdas_de(x + dir.x, z + dir.y, b.o, b.largo)
		if nuevas.any(tapa):
			choca = true
			break
		x += dir.x
		z += dir.y
		tramo.append(nuevas)
		if not nuevas.all(j.firme):
			cae = true
			break
	if tramo.is_empty():
		if choca:
			_choque()
		return true
	j.controles.hasta_soltar = true
	j.sonidos.tocar("volteo", randf_range(1.6, 1.8))
	var viejas := b.celdas()
	# AL PASAR POR CADA CASILLA: SE SUELTA LA ANTERIOR Y SE PISA LA NUEVA
	var al_pasar := func(i: int) -> void:
		var antes: Array[Vector2i] = viejas if i == 0 else tramo[i - 1]
		j.soltar(antes)
		var pisadas: Array[Vector2i] = tramo[i]
		if not pisadas.all(j.firme):
			return
		for c in pisadas:
			_k(c).aterrizar()
		pintar(pisadas)
		recoger_prismas(pisadas)
	# SI SALE DEL HIELO FRENA DE A POCO; SI CHOCA O SE CAE, VA A TODA VELOCIDAD HASTA EL FINAL
	await b.deslizar(dir, tramo.size(), al_pasar, not (choca or cae))
	if cae:
		j.estado = "caido"
		j.caidas.hacer_caer(tramo[-1], dir)
		return false
	if choca:
		_choque()
	return true

func _choque() -> void:
	j.camara.sacudir(0.02)
	j.sonidos.tocar("golpe", 0.6)

# ---------- DERRETIR TODO ----------

# LA META SOLO CUENTA CUANDO YA NO QUEDA HIELO
func todo_derretido() -> bool:
	return not j.datos.get("derretir_todo", false) or hielo_que_falta() == 0

func hielo_que_falta() -> int:
	var n := 0
	for k in j.casillas.values():
		if (k.tipo == "H" or k.tipo == "G") and not k.roto:
			n += 1
	return n

func contar_hielo() -> void:
	if j.datos.get("derretir_todo", false):
		j.hud.ayuda(Idioma.t("faltan") % hielo_que_falta())

# ---------- PRISMAS E IMANES (EDGE) ----------

# CUALQUIER PARTE DEL BLOQUE (O UN CUBO) QUE PASE POR UN PRISMA LO RECOGE. CADA UNO SUENA MÁS AGUDO
func recoger_prismas(celdas: Array[Vector2i]) -> void:
	for c in celdas:
		var k := _k(c)
		if k == null or not k.recoger_prisma():
			continue
		j.prismas += 1
		j.sonidos.tocar("prisma", 1.0 + 0.12 * j.prismas)
		j.hud.prismas(j.prismas, j.prismas_total)
		j.bloque.destellar()
		# COMO EN EDGE: CADA PRISMA HACE AL BLOQUE UN POCO MÁS RÁPIDO
		j.bloque.duracion = 0.17 * (1.0 - 0.07 * mini(j.prismas, 4))
		if j.prismas == j.prismas_total:
			j.hud.ayuda(Idioma.t("prismas_listos"))

# COLGADO: CELDA VACÍA (QUE NO SEA DE UNA PLATAFORMA) JUNTO A UNA COLUMNA IMANTADA QUE LLEGA A SU ALTURA
func iman_al_lado(c: Vector2i, h: int) -> bool:
	if j.plataformas.en_ruta(c):
		return false
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var k := _k(c + d)
		if k and k.tipo == "U" and k.altura >= h:
			return true
	return false

# ---------- GRIETAS ----------

# LAS GRIETAS A UN VOLTEO DE DISTANCIA TIEMBLAN
func avisar_grietas() -> void:
	var b := j.bloque
	var avisadas := {}
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var s := Bloque.siguiente(b.bx, b.bz, b.o, d, b.largo)
		for c in Bloque.celdas_de(s[0], s[1], s[2], b.largo):
			var k := _k(c)
			if k == null or avisadas.has(c):
				continue
			if not k.roto and (k.tipo == "H" or k.tipo == "G") and k.restantes() == 1:
				avisadas[c] = true
				k.temblar()
