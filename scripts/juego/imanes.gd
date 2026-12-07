class_name Imanes
extends RefCounted

# LOS BLOQUES IMANTADOS (U). EL IMÁN ES UN BLOQUE: EL CUBO SE PEGA A CUALQUIERA DE SUS CARAS. LAS MISMAS REGLAS
# (Y EN EL MISMO ORDEN) QUE EL BUSCADOR QUE ARMA LOS NIVELES:
#   PARADO, AL SALIR AL VACÍO JUNTO A UN IMÁN: QUEDA PEGADO A SU CARA (SI EL IMÁN ES MÁS BAJO, BAJA HASTA QUEDAR AL LADO)
#   PARADO SOBRE UN IMÁN, AL SALIR POR UN BORDE: VOLTEA HACIA ABAJO Y QUEDA PEGADO A ESA PARED
#   PARADO FRENTE A UN IMÁN DOS O MÁS ESCALONES MÁS ALTO: TREPA A SU PARED
#   PEGADO, HACIA LA PARED: TREPA UN ESCALÓN; SI YA LLEGÓ ARRIBA, VOLTEA Y QUEDA PARADO EN LA CIMA
#   PEGADO, DE LADO: AVANZA POR LA PARED; EN UNA ESQUINA DE AFUERA LA DOBLA; EN UNA DE ADENTRO PASA A LA OTRA PARED
#   PEGADO, HACIA AFUERA: NO SE SUELTA NI AVANZA. CON PISO AL LADO A SU MISMA ALTURA, SALE RODANDO A ÉL;
#   SI VENÍA SUBIENDO O BAJANDO, BAJA UN ESCALÓN POR LA PARED; SI NO, SE QUEDA PEGADO
#   PEGADO, DE LADO SIN PARED NI ESQUINA A DONDE IR: SE QUEDA. PEGADO NUNCA SE CAE

const NADA := Vector2i.ZERO
const VERTICAL := Vector2i(9, 9)   # RUMBO CUANDO EL CUBO VENÍA SUBIENDO O BAJANDO POR LA PARED
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var j: Juego
var pared := NADA   # HACIA DÓNDE ESTÁ LA PARED A LA QUE ESTÁ PEGADO EL CUBO (NADA = NO ESTÁ PEGADO)
var hay := false    # EL NIVEL TIENE IMANES
var rumbo := NADA   # HACIA DÓNDE VENÍA AVANZANDO POR LA PARED (VER paso)

func _init(juego: Juego) -> void:
	j = juego

func preparar() -> void:
	pared = NADA
	rumbo = NADA
	hay = false
	for k in j.casillas.values():
		if k.tipo == "U":
			hay = true
			return

func _firme(c: Vector2i) -> bool:
	return j.firme(c)

func _alto(c: Vector2i) -> int:
	return j.casillas[c].altura

# LA ALTURA DEL IMÁN EN c, O -1 SI AHÍ NO HAY IMÁN
func _iman(c: Vector2i) -> int:
	var k: Casilla = j.casillas.get(c)
	return k.altura if k and k.tipo == "U" else -1

# LA CARA DE IMÁN MÁS ALTA A LA QUE SE PUEDE PEGAR EN v SIN SUBIR: [ALTURA, HACIA LA PARED] O []
func _enganche(v: Vector2i, h: int, preferida: Vector2i) -> Array:
	var mejor := []
	for e in DIRS:
		var a := _iman(v + e)
		if a < 0:
			continue
		var queda := mini(h, a - 1)
		if queda < 0:
			continue
		if mejor.is_empty() or queda > mejor[0] or (queda == mejor[0] and e == preferida):
			mejor = [queda, e]
	return mejor

# QUÉ PASA SI EL CUBO EN c (ALTURA h, PEGADO A pared, VINIENDO POR rumbo) VA HACIA d.
# {"tipo", "celda", "h", "pared", "rumbo"}; tipo: rueda, baja, sube, trepa, desciende, repta, esquina, topa O cae.
# RUMBO: HACIA DÓNDE VENÍA AVANZANDO POR LA PARED; VERTICAL SI SUBÍA O BAJABA; NADA SI NADA
func paso(c: Vector2i, h: int, d: Vector2i, ru := Vector2i.ZERO) -> Dictionary:
	var v := c + d
	if pared == NADA:
		if _firme(v):
			if j.casillas[v].tipo == "P":
				return _r("topa", c, h, NADA, NADA)
			if _alto(v) > h + 1:
				return _r("trepa", c, h + 1, d, VERTICAL) if _iman(v) >= 0 else _r("topa", c, h, NADA, NADA)
			return _r("rueda", v, _alto(v), NADA, NADA)
		var at := _enganche(v, h, -d)
		if not at.is_empty() and at[0] == h:
			return _r("rueda", v, h, at[1], d if d != at[1] else NADA)
		if _iman(c) >= 0 and h >= 1:
			return _r("baja", v, h - 1, -d, VERTICAL)
		if not at.is_empty():
			return _r("rueda", v, at[0], at[1], VERTICAL)
		return _r("cae", v, h, NADA, NADA)
	# PEGADO A LA PARED
	if d == pared:
		var a := _alto(c + pared)
		return _r("sube", c + pared, a, NADA, NADA) if a == h + 1 else _r("trepa", c, h + 1, pared, VERTICAL)
	if d == -pared:
		# HACIA AFUERA EL IMÁN NO LO SUELTA (NO CAE) Y NO LO HACE AVANZAR NI SUBIR (ESO ES DE LAS FLECHAS DE LADO).
		# SI AL LADO HAY PISO A SU MISMA ALTURA, SE DESPEGA Y SALE RODANDO A ÉL. SI VENÍA SUBIENDO O BAJANDO POR LA
		# PARED, BAJA UN ESCALÓN (Y SI ABAJO HAY PISO, QUEDA PARADO EN ÉL). SI NO, SE QUEDA (TOPA)
		if _firme(v) and j.casillas[v].tipo != "P" and _alto(v) == h:
			return _r("rueda", v, h, NADA, NADA)
		if ru == VERTICAL:
			if _firme(c) and _alto(c) == h - 1:
				return _r("desciende", c, h - 1, NADA, NADA)
			if h - 1 < 0 or (_firme(c) and _alto(c) > h - 1):
				return _r("topa", c, h, pared, ru)
			return _r("desciende", c, h - 1, pared, VERTICAL)
		return _r("topa", c, h, pared, ru)
	if _firme(v):
		if j.casillas[v].tipo == "P":
			return _r("topa", c, h, pared, ru)
		if _alto(v) > h + 1:
			return _r("trepa", c, h + 1, d, VERTICAL) if _iman(v) >= 0 else _r("topa", c, h, pared, ru)
		return _r("rueda", v, _alto(v), NADA, NADA)
	if _iman(v + pared) >= h + 1:
		return _r("repta", v, h, pared, d)
	var at2 := _enganche(v, h, pared)
	if not at2.is_empty() and at2[0] == h:
		return _r("repta", v, h, at2[1], d)
	var w := c + pared + d
	if not _firme(v + pared) and not _firme(w) and _iman(c + pared) >= 0:
		return _r("esquina", w, h, -d, pared)
	if not at2.is_empty():
		return _r("rueda", v, at2[0], at2[1], VERTICAL)
	# DE LADO SIN PARED NI ESQUINA A DONDE IR: EL IMÁN NO LO SUELTA (SE QUEDA)
	return _r("topa", c, h, pared, ru)

func _r(tipo: String, celda: Vector2i, h: int, hacia: Vector2i, ru: Vector2i) -> Dictionary:
	return {"tipo": tipo, "celda": celda, "h": h, "pared": hacia, "rumbo": ru}

# ---------- EL MOVIMIENTO ----------

func mover(d: Vector2i) -> void:
	var b := j.bloque
	var c := Vector2i(b.bx, b.bz)
	var h := int(b.altura)
	var r := paso(c, h, d, rumbo)
	var tipo: String = r["tipo"]
	if tipo == "topa":
		j.camara.sacudir(0.02)
		j.sonidos.tocar("golpe", 0.6)
		b.topar(d)
		return
	j.volteos += 1
	j.mostrar_info()
	var celda: Vector2i = r["celda"]
	var h2: int = r["h"]
	var nueva: Vector2i = r["pared"]
	var estaba := pared
	rumbo = r["rumbo"]
	if tipo == "cae":
		pared = NADA
		b.despegar()
		j.estado = "caido"
		j.soltar(b.celdas())
		j.sonidos.tocar("volteo", randf_range(0.9, 1.1))
		# SE VUELCA SOBRE EL BORDE (O, SI ESTABA PEGADO, SE SUELTA) Y CAE DERECHO
		b.caer_limpio(r["celda"] - c, estaba == NADA)
		return
	j.sonidos.tocar("volteo", randf_range(0.95, 1.1))
	var viejas := b.celdas()
	b.despegar()
	match tipo:
		"rueda":
			await b.voltear(celda - c, [celda.x, celda.y, "S"], float(h2))
		"baja":
			# DESDE LA CIMA: VOLTEA MEDIA VUELTA SOBRE EL BORDE Y QUEDA PEGADO A LA PARED, UN ESCALÓN MÁS ABAJO
			await b.girar_sobre(_borde(c, d, float(h)), _eje_rodar(d), PI, celda, float(h2), 1.7)
		"sube":
			# DESDE LA PARED: MEDIA VUELTA SOBRE EL BORDE DE ARRIBA Y QUEDA PARADO EN LA CIMA
			await b.girar_sobre(_borde(c, estaba, float(h + 1)), _eje_rodar(estaba), PI, celda, float(h2), 1.7)
		"desciende":
			# BAJA UN ESCALÓN POR LA PARED: GIRA SOBRE LA ARISTA DE ABAJO, DEL LADO DE LA PARED
			await b.girar_sobre(_borde(c, estaba, float(h)), _eje_rodar(estaba), -PI / 2, celda, float(h2), 1.0)
		"trepa":
			# SUBE UN ESCALÓN POR LA PARED: GIRA SOBRE EL BORDE DE ARRIBA, DEL LADO DE LA PARED
			var hacia: Vector2i = nueva
			await b.girar_sobre(_borde(c, hacia, float(h + 1)), _eje_rodar(hacia), PI / 2, celda, float(h2), 1.2)
		"repta", "esquina":
			# POR LA PARED: GIRA SOBRE LA ARISTA VERTICAL QUE TOCA LA PARED (EN LA ESQUINA, MEDIA VUELTA).
			var hacia := celda - c if tipo == "repta" else _lado_esquina(c, estaba, celda)
			var arista := Vector3(c.x + 0.5 + (estaba.x + hacia.x) * 0.5, float(h) + 0.5, c.y + 0.5 + (estaba.y + hacia.y) * 0.5)
			var angulo := PI if tipo == "esquina" else PI / 2
			await b.girar_sobre(arista, _eje_vertical(c, h, arista, hacia), angulo, celda, float(h2), 1.0 if tipo == "repta" else 1.6)
	j.soltar(viejas)
	pared = nueva
	if pared != NADA:
		b.pegar(pared)
		j.sonidos.tocar("interruptor", randf_range(1.3, 1.45))
		j.camara.sacudir(0.012)
		return
	# QUEDÓ PARADO EN UN PISO: LO DE SIEMPRE (GOLPE, PRISMAS, META)
	var k: Casilla = j.casillas[celda]
	k.aterrizar()
	b.aplastar()
	j.camara.sacudir(0.02)
	j.sonidos.tocar("golpe", randf_range(0.95, 1.1))
	var pisada: Array[Vector2i] = [celda]
	j.mec.recoger_prismas(pisada)
	j.mec.contar_hielo()

# EN UNA ESQUINA: HACIA QUÉ LADO SALIÓ (LA CELDA FINAL ES c + pared + lado)
func _lado_esquina(c: Vector2i, hacia_pared: Vector2i, celda: Vector2i) -> Vector2i:
	return celda - c - hacia_pared

# EL BORDE DE ARRIBA DE LA CASILLA c HACIA d, A LA ALTURA y
func _borde(c: Vector2i, d: Vector2i, y: float) -> Vector3:
	return Vector3(c.x + 0.5 + d.x * 0.5, y, c.y + 0.5 + d.y * 0.5)

# EL MISMO EJE DE UN VOLTEO NORMAL HACIA d
func _eje_rodar(d: Vector2i) -> Vector3:
	return Vector3.UP.cross(Vector3(d.x, 0, d.y))

# EJE VERTICAL HACIA ARRIBA O ABAJO, EL QUE HACE QUE EL CUBO SALGA HACIA d (Y NO HACIA DENTRO DE LA PARED)
func _eje_vertical(c: Vector2i, h: int, arista: Vector3, d: Vector2i) -> Vector3:
	var radio := Vector3(c.x + 0.5, float(h) + 0.5, c.y + 0.5) - arista
	return Vector3.UP if Vector3.UP.cross(radio).dot(Vector3(d.x, 0, d.y)) > 0.0 else Vector3.DOWN
