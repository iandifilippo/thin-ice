class_name Movimiento
extends RefCounted

# UN MOVIMIENTO DEL BLOQUE: SI PUEDE IR, EL VOLTEO (O EL VUELCO AL VACÍO) Y TODO LO QUE PASA AL LLEGAR:
# HIELO QUE SE AGRIETA, INTERRUPTORES, RESBALOSO, TAMAÑO, PORTALES, PRISMAS Y LA META

var j: Juego
var rodando := false   # UN VOLTEO DEL JUGADOR EN CURSO: SOLO AHÍ SE GUARDA LA FLECHA SIGUIENTE (NO EN TOPES, EMPUJES NI CAÍDAS)

func _init(juego: Juego) -> void:
	j = juego

# auto: LO MUEVE UN EMPUJADOR (NO CUENTA COMO MOVIMIENTO DEL JUGADOR)
func mover_bloque(dir: Vector2i, auto := false) -> void:
	var b := j.bloque
	_auto = auto
	if not auto:
		await _esperar_plataformas(dir)
	if j.estado != "jugando":
		return
	if j.imanes.hay and b.largo == 1:
		rodando = true
		await j.imanes.mover(dir)
		rodando = false
		if j.estado == "jugando" and j.imanes.pared == Vector2i.ZERO:
			_al_quedar_quieto(Vector2i(b.bx, b.bz))
		return
	if j.des.colgado:
		await j.des.mover_colgado(dir)
		return
	var sig := Bloque.siguiente(b.bx, b.bz, b.o, dir, b.largo)
	var nuevas := Bloque.celdas_de(sig[0], sig[1], sig[2], b.largo)
	# EL CUBO OSCURO Y LOS TÚNELES (SI NO ES MINI) TAMBIÉN TAPAN
	if nuevas.any(j.des.tapa):
		_topar(dir)
		return
	# LAS PAREDES (Y LAS PUERTAS DE OTRO COLOR) NO DEJAN PASAR: SOLO UN TOPE. CON AGARRE, SE CUELGA DE ELLAS
	if nuevas.any(j.mec.tapa):
		if not auto and j.des.puede_colgar(nuevas[0]):
			contar()
			await j.des.colgar(dir, nuevas[0])
			return
		_topar(dir)
		return
	var cae := not nuevas.all(j.firme)
	if cae and j.datos.get("sin_caida", false):
		return   # EN EL TUTORIAL NO SE PUEDE CAER
	# CUMBRES: SOLO SE SUBE DE A UN ESCALÓN, Y NO SE PUEDE QUEDAR ACOSTADO ENTRE DOS ALTURAS DISTINTAS
	var h_nueva := -1
	for c in nuevas:
		if j.firme(c):
			if h_nueva >= 0 and j.casillas[c].altura != h_nueva:
				h_nueva = 99
			else:
				h_nueva = maxi(h_nueva, j.casillas[c].altura)
	# EL MINI TREPA CUALQUIER ALTO; EL NORMAL, CON AGARRE, SE CUELGA DEL COSTADO DE LA COLUMNA
	if h_nueva > int(b.altura) + 1 and not (b.es_mini() and h_nueva != 99):
		if not auto and j.des.puede_colgar(nuevas[0]):
			contar()
			await j.des.colgar(dir, nuevas[0])
			return
		_topar(dir)
		return

	# EL CUBO (LARGO 1) HACIA EL VACÍO: NO RUEDA ENTERO SOBRE EL AIRE; SE VUELCA SOBRE EL BORDE Y CAE GIRANDO
	if cae and b.largo == 1:
		_contar()
		j.sonidos.tocar("volteo", randf_range(0.9, 1.1))
		j.estado = "caido"
		j.soltar(b.celdas())
		b.caer_del_borde(dir)
		return

	var viejas := b.celdas()
	# SE SUBE A UNA PLATAFORMA QUE ESTÁ ANDANDO: AL TERMINAR DE RODAR SIGUE CON ELLA
	var montar_en: Casilla = j.plataformas.en_marcha(nuevas[0]) if b.largo == 1 and not cae else null
	_contar()
	j.hud.ayuda("")
	j.sonidos.tocar("volteo", randf_range(0.9, 1.15) - (0.0 if h_nueva <= int(b.altura) else 0.15))
	rodando = not auto
	await b.voltear(dir, sig, float(h_nueva) if h_nueva >= 0 else b.altura)
	rodando = false
	j.soltar(viejas)
	if montar_en != null and j.estado == "jugando":
		var fin := await j.plataformas.montar(montar_en, nuevas[0])
		nuevas = [fin] as Array[Vector2i]

	if cae:
		j.estado = "caido"
		j.caidas.hacer_caer(nuevas, dir)
		return   # EL AVISO SALE CUANDO TERMINA DE HUNDIRSE

	# PARADO SOBRE LA FRÁGIL: LA CASILLA SE DESPLOMA Y EL BLOQUE SE VA CON ELLA
	if sig[2] == "S" and j.casillas[nuevas[0]].tipo == "F":
		j.estado = "caido"
		j.casillas[nuevas[0]].desplomar()
		j.sonidos.tocar("rotura", 0.8)
		j.camara.sacudir(0.07)
		b.caer_recto(Vector3(dir.x, 0, dir.y), 0.15)
		return

	_pisar(nuevas, sig[2] == "S")
	for c in nuevas:
		if not j.firme(c):
			j.estado = "caido"
			b.caer_recto(Vector3.RIGHT, 0.0)
			return

	# HIELO RESBALOSO: SIGUE DERECHO HASTA SALIR DE ÉL O CHOCAR
	if not await j.mec.resbalar(dir):
		return
	# BRASA O ESCARCHA: PARADO ENCIMA, EL BLOQUE CAMBIA DE TAMAÑO
	await j.mec.cambiar_tamano()
	var donde := await _portal()
	j.mec.recoger_prismas(b.celdas())
	j.mec.actualizar_puertas()
	j.mec.contar_hielo()
	j.mec.mostrar_tamano()
	await _al_quedar_quieto(donde)

# UNA PLATAFORMA VIENE LLEGANDO A DONDE VA EL CUBO PERO TODAVÍA NO ESTÁ DEBAJO: ESPERA A QUE LLEGUE A LA MITAD DEL VIAJE
# (UN INSTANTE) Y AHÍ RUEDA ENCIMA Y SE MONTA. NADA DE CAERSE POR UNA DÉCIMA DE SEGUNDO
func _esperar_plataformas(dir: Vector2i) -> void:
	if not j.plataformas.en_camino:
		return
	for c in j.bloque.celdas():
		var t := c + dir
		while j.plataformas.en_camino and j.plataformas.llega_a(t) and j.plataformas.en_marcha(t) == null:
			await j.get_tree().process_frame

var _auto := false

func _contar() -> void:
	if not _auto:
		contar()

func contar() -> void:
	j.volteos += 1
	j.mostrar_info()

# CONTRA UNA PARED O UN ESCALÓN MUY ALTO: SOLO UN TOPE
func _topar(dir: Vector2i) -> void:
	j.camara.sacudir(0.02)
	j.sonidos.tocar("golpe", 0.6)
	j.bloque.topar(dir)

# EL GOLPE DE LLEGADA: GRIETA SI EL HIELO SE AGRIETA, SI NO UN GOLPE SECO. DESPUÉS PINTURA, PRISMAS E INTERRUPTORES
func _pisar(nuevas: Array[Vector2i], parado: bool) -> void:
	var b := j.bloque
	var se_agrieto := false
	for c in nuevas:
		var k: Casilla = j.casillas[c]
		# EL CUBO (LARGO 1) ES LIVIANO: NO GASTA EL HIELO
		if b.largo == 1 and (k.tipo == "H" or k.tipo == "G"):
			k._ceder()
			continue
		k.aterrizar()
		if (k.tipo == "H" or k.tipo == "G") and k.restantes() <= 1:
			se_agrieto = true
	j.mec.pintar(nuevas)
	j.mec.recoger_prismas(nuevas)
	b.aplastar()
	j.camara.sacudir(0.03)
	if se_agrieto:
		j.sonidos.tocar("grieta", randf_range(0.92, 1.08))
	else:
		j.sonidos.tocar("golpe", randf_range(0.9, 1.1))
	# INTERRUPTORES: PUEDEN ABRIR O CERRAR PUENTES, INCLUSO EL QUE ESTÁ DEBAJO
	# EL INTERRUPTOR DE CRUZ NECESITA PESO: EL CUBO NO LO ACTIVA
	if not b.es_mini():
		j.mec.pisar_interruptores(nuevas, parado and b.largo >= 2)
	# EL INTERRUPTOR DE CRUZ PISADO ACOSTADO: SE AVISA QUE NECESITA EL BLOQUE PARADO
	if not (parado and b.largo >= 2):
		for c in nuevas:
			if j.casillas[c].tipo == "X":
				j.hud.ayuda(Idioma.t("x_parado"))

# PORTAL: PARADO ENCIMA, SALE PARADO POR SU PAREJA. DEVUELVE DÓNDE QUEDÓ
func _portal() -> Vector2i:
	var b := j.bloque
	var donde := Vector2i(b.bx, b.bz)
	if b.o == "S" and j.portales.has(donde):
		donde = j.portales[donde]
		j.controles.hasta_soltar = true
		j.sonidos.tocar("interruptor", 0.7)
		b.altura = float(j.casillas[donde].altura)
		await b.teletransportar(donde.x, donde.y)
		j.casillas[donde].aterrizar()
		b.aplastar()
	return donde

# YA QUIETO: ¿GANÓ, LE FALTAN PRISMAS, NO CABE EN EL HOYO O SE PARTE?
func _al_quedar_quieto(donde: Vector2i) -> void:
	var b := j.bloque
	if j.modo_edge() and await j.des.al_llegar(donde):
		return
	if b.o == "S" and donde == j.meta and j.mec.todo_derretido():
		if j.prismas < j.prismas_total and not j.modo_edge():
			# FALTAN PRISMAS: EL HOYO NO SE ABRE TODAVÍA (EN CUMBRES SON OPCIONALES: ENTRA Y PIERDE ESTRELLAS)
			j.hud.ayuda(Idioma.t("faltan_prismas") % (j.prismas_total - j.prismas))
			_no_entra()
		elif j.mec.cabe_en_meta():
			j.ganar()
		else:
			# EL HOYO PIDE OTRO TAMAÑO: NO ENTRA, PERO PUEDE SEGUIR JUGANDO
			j.hud.ayuda(Idioma.t("no_cabe"))
			_no_entra()
	elif b.o == "S" and b.largo == 2 and j.partir.has(donde):
		j.partes.partir(donde)
	elif not j.datos.get("derretir_todo", false):
		j.mec.avisar_grietas()
	# ¿ALGO NUEVO AL LADO? (LA PRESENTACIÓN SE ENCARGA; NO SE ESPERA: EL BLOQUE YA QUEDA LIBRE)
	if j.estado == "jugando":
		j.pres.revisar()

func _no_entra() -> void:
	j.sonidos.tocar("golpe", 0.5)
	j.camara.sacudir(0.03)

# LLEGÓ A UNA CASILLA SIN VOLTEARSE (SE SOLTÓ DE UNA PARED): LO MISMO QUE AL TERMINAR UN VOLTEO
func asentar(c: Vector2i) -> void:
	_auto = false
	_pisar([c] as Array[Vector2i], true)
	j.mec.recoger_prismas([c] as Array[Vector2i])
	j.mec.actualizar_puertas()
	await _al_quedar_quieto(c)
