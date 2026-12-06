extends Node3D

# REGLAS DEL JUEGO Y TECLAS. LO VISUAL ESTÁ EN juego.tscn

@onready var tablero: Node3D = $Tablero
@onready var bloque: Bloque = $Bloque
@onready var camara: CamaraJuego = $Camara
@onready var hud: HUD = $HUD
@onready var sonidos: Sonidos = $Sonidos

var datos: Dictionary
var casillas := {}            # Vector2i -> Casilla
var meta := Vector2i.ZERO
var enlaces := {}             # INTERRUPTOR (Vector2i) -> PUENTES QUE ABRE O CIERRA
var partir := {}              # CASILLA T (Vector2i) -> LAS DOS CASILLAS DONDE CAEN LOS CUBOS
var portales := {}            # PORTAL (Vector2i) -> SU PAREJA (Vector2i), EN LOS DOS SENTIDOS
var cubos: Array[Cubo] = []   # LAS DOS MITADES CUANDO EL BLOQUE SE PARTE
var partido := false
var activo := 0               # CUÁL CUBO SE MUEVE (ESPACIO CAMBIA)

var volteos := 0
var tiempo := 0.0
var estado := "jugando"       # "jugando", "caido", "gano" O "tiempo"
var quieto := 0.0             # SEGUNDOS SIN TOCAR NADA
var entrando := 0.0           # SEGUNDOS QUE DURA LA ENTRADA DEL NIVEL
var ayuda_puesta := false     # LA PISTA DE CONTROLES SOLO SE ESCRIBE UNA VEZ
var fundido: Fundido
var pausa: Pausa
var moviles: Array = []        # PLATAFORMAS QUE SE MUEVEN (EDGE): {"casilla", "ruta", "paso"}
var tic := 0                   # CUÁNTAS VECES SE HAN MOVIDO LAS PLATAFORMAS
var plataformas_manual := false   # LAS PRUEBAS AUTOMÁTICAS LAS MUEVEN A MANO (avanzar_plataformas)
var _reloj_tic := 0.0
const PERIODO_TIC := 0.85      # SEGUNDOS ENTRE UN PASO Y EL SIGUIENTE DE LAS PLATAFORMAS (TODAS IGUAL)
var prismas_total := 0        # PRISMAS DEL NIVEL (EDGE): HAY QUE RECOGERLOS TODOS ANTES DEL HOYO
var prismas := 0              # LOS QUE YA SE RECOGIERON

func _ready() -> void:
	# EMPIEZA OSCURO Y SE ACLARA CUANDO EL NIVEL YA ESTÁ LISTO
	pausa = Pausa.new()
	$HUD.add_child(pausa)
	pausa.reiniciar.connect(_reiniciar)
	pausa.salir.connect(_ir_al_menu)
	fundido = Fundido.new()
	$HUD.add_child(fundido)
	bloque.aparecio.connect(_al_aparecer_bloque)
	bloque.toco_agua.connect(_al_tocar_agua)
	bloque.se_hundio.connect(_al_hundirse)
	bloque.se_atasco.connect(_al_atascarse)
	bloque.solido = _firme
	bloque.tope = func(c: Vector2i) -> float: return float(casillas[c].altura) if casillas.has(c) else 0.0
	bloque.aterrizo.connect(_al_aterrizar)
	# EL AGUA VA A LA ALTURA QUE USA LA CAÍDA (UN SOLO NÚMERO PARA LAS DOS COSAS)
	($Agua as Node3D).position.y = Caida.AGUA
	hud.victoria.estrella_mostrada.connect(_al_mostrar_estrella)
	hud.victoria.siguiente.connect(siguiente_nivel)
	hud.victoria.reintentar.connect(_reiniciar)
	hud.victoria.menu.connect(_ir_al_menu)
	hud.reintentar.connect(_reiniciar)
	hud.pausar.connect(func() -> void:
		if estado != "saliendo":
			pausa.abrir())
	hud.al_menu.connect(_ir_al_menu)
	# LOS DOS CUBOS SE CREAN UNA VEZ CON EL MISMO HIELO DEL BLOQUE
	var hielo: Material = (bloque.get_node("Malla") as MeshInstance3D).mesh.surface_get_material(0)
	for i in 2:
		var cubo := Cubo.new(hielo)
		add_child(cubo)
		cubo.toco_agua.connect(_al_tocar_agua)
		cubo.se_hundio.connect(_al_hundirse)
		cubo.solido = _firme
		cubos.append(cubo)
	cargar_nivel()
	# LOS EFECTOS SE DIBUJAN UNA VEZ AL EMPEZAR: ASÍ LA PRIMERA CAÍDA NO SE TRABA
	Efectos.precalentar(self)

# DESDE QUÉ ALTURA CAE EL BLOQUE AL EMPEZAR: LA MÁS BAJA DESDE LA QUE TODAVÍA NO SE VE (SALE POR ARRIBA DE LA PANTALLA).
# CON LA CÁMARA EN PERSPECTIVA, SI EMPIEZA DEMASIADO ALTO QUEDA AL LADO DE LA CÁMARA Y SE VE SALIENDO DESDE ABAJO DEL TABLERO
func _altura_aparicion() -> float:
	var base := bloque.position
	var h := 2.0
	while h < 12.0:
		var punta := base + Vector3(0.0, h + bloque.largo * 0.5 + 0.3, 0.0)
		if camara.is_position_behind(punta):
			return maxf(h - 1.0, 2.0)
		if camara.unproject_position(punta).y < -30.0:
			return h + 0.8
		h += 0.25
	return h

# EL BLOQUE CAE AL EMPEZAR: GOLPE, POLVO Y TEMBLOR
func _al_aparecer_bloque() -> void:
	# APENAS TOCA EL SUELO YA SE PUEDE MOVER (Y ARRANCA EL RELOJ). NADA DE LO PRESIONADO EN EL AIRE QUEDA GUARDADO
	entrando = 0.0
	_pendiente = Vector2i.ZERO
	camara.sacudir(0.06)
	sonidos.tocar("golpe", 0.8)
	Efectos.polvo(tablero, Vector3(bloque.bx + 0.5, bloque.altura + 0.02, bloque.bz + 0.5))

# CUMBRES: BAJÓ A UN PISO MÁS BAJO. MIENTRAS MÁS ALTO CAYÓ, MÁS FUERTE EL GOLPE
func _al_aterrizar(caida: float) -> void:
	camara.sacudir(0.015 + 0.012 * caida)
	sonidos.tocar("golpe", 1.0 - 0.06 * minf(caida, 3.0))
	Efectos.polvo(tablero, Vector3(bloque.bx + 0.5, bloque.altura + 0.02, bloque.bz + 0.5))

# SALPICADURA CUANDO EL BLOQUE ENTRA AL AGUA
func _al_tocar_agua(donde: Vector3) -> void:
	if estado != "caido":
		return
	Efectos.salpicadura(tablero, donde)   # DENTRO DEL TABLERO: AL REINICIAR SE BORRA
	sonidos.tocar("salpicadura", randf_range(0.95, 1.05))
	camara.sacudir(0.04)
	# LA CÁMARA SE ASOMA UN POCO HACIA DONDE CAYÓ, Y DOS ONDAS MÁS MIENTRAS EL HIELO SALE A FLOTE
	camara.asomarse(donde)
	for espera in [0.45, 1.0]:
		get_tree().create_timer(espera).timeout.connect(_onda_tardia.bind(donde, _intento))

# SOLO SI SIGUE EN LA MISMA CAÍDA (NO SI YA REINICIÓ)
func _onda_tardia(donde: Vector3, intento: int) -> void:
	if estado == "caido" and intento == _intento:
		Efectos.onda(tablero, donde)

# SE TRABÓ EN UN HUECO MÁS ANGOSTO QUE ÉL: GOLPE SECO Y LA CÁMARA SE ACERCA A VERLO
func _al_atascarse() -> void:
	_trabado = true
	sonidos.tocar("golpe", 0.7)
	camara.sacudir(0.05)
	camara.asomarse(bloque.position, 0.8)

# EL AVISO SALE DESPUÉS DE LA CAÍDA, ASÍ NO TAPA LA ANIMACIÓN
func _al_hundirse() -> void:
	if estado == "caido" and not _modo_edge():
		# NO ES LO MISMO CAERSE AL AGUA QUE QUEDAR TRABADO ENTRE DOS CASILLAS
		hud.aviso(Idioma.t("atascado" if _trabado else "te_caiste"))
		hud.derrota()

# CADA ESTRELLA SUENA MÁS AGUDA QUE LA ANTERIOR
func _al_mostrar_estrella(numero: int) -> void:
	sonidos.tocar("estrella", 1.5 + numero * 0.25)

# ---------- CARGAR NIVEL ----------

# REINICIO SUAVE: LA PANTALLA SE OSCURECE UN MOMENTO Y EL NIVEL VUELVE A ARMARSE
var _reiniciando := false
var _trabado := false         # EL BLOQUE QUEDÓ TRABADO EN UN HUECO (NO CAYÓ AL AGUA)
var _lenta: Tween             # LA CÁMARA LENTA DEL MOMENTO EN QUE PIERDE EL PISO
var _estado_antes := ""
var _marca_antes := {}        # LA MEJOR MARCA QUE HABÍA ANTES DE ESTA VICTORIA
var record := false           # LA ÚLTIMA VICTORIA MEJORÓ LA MARCA DEL NIVEL
var _intento := 0             # CUÁNTAS VECES SE HA CARGADO EL NIVEL (PARA NO MEZCLAR EFECTOS VIEJOS)
func _reiniciar() -> void:
	if _reiniciando:
		return
	_reiniciando = true
	_tiempo_normal()
	await fundido.oscurecer()
	cargar_nivel()
	_reiniciando = false

func cargar_nivel() -> void:
	_intento += 1
	_trabado = false
	_pendiente = Vector2i.ZERO
	_sostenido = 0.0
	_tiempo_normal()
	# EL TABLERO ESPERA DOS FRAMES QUIETO: LO PESADO DE CARGAR PASA ANTES DE LA ANIMACIÓN DE ENTRADA
	tablero.process_mode = Node.PROCESS_MODE_DISABLED
	bloque.process_mode = Node.PROCESS_MODE_DISABLED
	datos = Niveles.nivel()
	enlaces = datos.get("interruptores", {})
	partir = datos.get("partir", {})
	portales.clear()
	for pareja in datos.get("portales", []):
		portales[pareja[0]] = pareja[1]
		portales[pareja[1]] = pareja[0]
	partido = false
	for cubo in cubos:
		cubo.ocultar()
	for hijo in tablero.get_children():
		hijo.queue_free()
	casillas.clear()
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
			tablero.add_child(c)
			c.configurar(letra)
			# ENTRADA EN OLA: PRIMERO LAS DE ARRIBA A LA IZQUIERDA
			c.entrar((x + z) * 0.035)
			casillas[Vector2i(x, z)] = c
			# CUMBRES: LA ALTURA DE CADA CASILLA VIENE EN "alturas" (UN DÍGITO POR CASILLA)
			if datos.has("alturas"):
				var fila_alturas: String = datos["alturas"][z]
				var digito := fila_alturas[x] if x < fila_alturas.length() else "0"
				c.elevar(int(digito) if digito.is_valid_int() else 0)
			if letra == "I":
				inicio = Vector2i(x, z)
			elif letra == "M":
				meta = Vector2i(x, z)
	# PLATAFORMAS QUE SE MUEVEN: CADA UNA VA Y VIENE POR SU RUTA (CELDAS DE AGUA), UNA CASILLA POR PASO
	moviles.clear()
	tic = 0
	_reloj_tic = 0.0
	for m in datos.get("moviles", []):
		var ruta: Array = m["ruta"]
		var placa := preload("res://escenas/casilla.tscn").instantiate() as Casilla
		var c0: Vector2i = ruta[0]
		placa.position = Vector3(c0.x + 0.5, -0.15, c0.y + 0.5)
		tablero.add_child(placa)
		placa.configurar("N")
		placa.elevar(int(m.get("altura", 0)))
		placa.hacer_movil()
		placa.entrar((c0.x + c0.y) * 0.035)
		casillas[c0] = placa
		moviles.append({"casilla": placa, "ruta": ruta, "paso": 0})
	# PINTURAS Y PUERTAS DE COLOR; EL BLOQUE EMPIEZA SIN COLOR
	var colores: Dictionary = datos.get("colores", {})
	for c in colores:
		casillas[c].poner_color(colores[c])
	bloque.pintar("")
	bloque.largo = int(datos.get("largo", 2))   # CASI SIEMPRE 2; ALGUNOS NIVELES EMPIEZAN CON OTRO TAMAÑO
	bloque.altura = float(casillas[inicio].altura)
	bloque.duracion = 0.17
	bloque.colocar(inicio.x, inicio.y, "S")
	var ultima: float = (filas[0].length() + filas.size()) * 0.035
	entrando = ultima + 0.75   # EL RELOJ ARRANCA CUANDO EL BLOQUE TOCA EL HIELO

	# CÁMARA FIJA MIRANDO AL CENTRO DEL TABLERO
	var ancho: float = filas[0].length()
	var alto: float = filas.size()
	var mas_alta := 0
	for k in casillas.values():
		mas_alta = maxi(mas_alta, k.altura)
	camara.enfocar(Vector3(ancho / 2.0, mas_alta * 0.35, alto / 2.0), ancho, alto + mas_alta * 0.9)
	# CUMBRES (EDGE): LA CÁMARA VA DE LADO, MÁS CERCA, Y SIGUE AL CUBO
	# LAS ESQUINAS DE CADA CASILLA (ARRIBA Y ABAJO) Y LAS RUTAS DE LAS PLATAFORMAS: LO QUE LA CÁMARA TIENE QUE MOSTRAR
	var puntos := PackedVector3Array()
	for c: Vector2i in casillas:
		var arriba := float(casillas[c].altura) + 1.0
		for e in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			puntos.append(Vector3(c.x + e.x, arriba, c.y + e.y))
			puntos.append(Vector3(c.x + e.x, -0.3, c.y + e.y))
	for m in moviles:
		for r: Vector2i in m["ruta"]:
			puntos.append(Vector3(r.x + 0.5, float(m["casilla"].altura) + 1.0, r.y + 0.5))
	camara.seguir(bloque if _modo_edge() else null, puntos)
	# LA CÁMARA YA ESTÁ PUESTA: EL BLOQUE CAE DESDE JUSTO ARRIBA DEL BORDE DE LA PANTALLA
	bloque.aparecer(ultima + 0.2, _altura_aparicion())
	bloque.arcoiris(_modo_edge())

	volteos = 0
	_mostrar_info()
	tiempo = 0.0
	quieto = 0.0
	estado = "jugando"
	hud.titulo(Idioma.t(Niveles.pack), Niveles.actual + 1, Idioma.nivel(datos["nombre"]))
	# CONTADOR DE NIVEL ACTUAL / TOTAL
	hud.progreso(Niveles.actual + 1, Niveles.cantidad())
	hud.limpiar()
	ayuda_puesta = false
	if datos.get("sin_caida", false):
		hud.mensaje(Idioma.t("llevar_parado"))
	# PRUEBAS IAN: EL PRIMER NIVEL DE CADA MECÁNICA LA EXPLICA
	if datos.has("mensaje"):
		hud.mensaje(Idioma.t(datos["mensaje"]))
	_contar_hielo()
	_mostrar_tamano()
	# PRISMAS: CUÁNTOS HAY QUE RECOGER
	prismas = 0
	prismas_total = 0
	for k in casillas.values():
		if k.prisma:
			prismas_total += 1
	hud.prismas(0, prismas_total)
	if prismas_total > 0 and not datos.has("mensaje"):
		hud.mensaje(Idioma.t("msg_prismas"))
	# CONTRA EL RELOJ: TIEMPO LÍMITE DEL NIVEL
	hud.reloj.limite = float(datos.get("tiempo", 0))
	# DEBAJO DEL RELOJ: LA MEJOR MARCA DE ESTE NIVEL
	hud.marca({} if Niveles.pack == "editor" else Progreso.marca(Niveles.pack, Niveles.actual))
	if hud.reloj.limite > 0.0:
		hud.mensaje(Idioma.t("contra_reloj") % [int(hud.reloj.limite) / 60, int(hud.reloj.limite) % 60])
	await get_tree().process_frame
	await get_tree().process_frame
	tablero.process_mode = Node.PROCESS_MODE_INHERIT
	bloque.process_mode = Node.PROCESS_MODE_INHERIT
	entrando = ultima + 0.75   # EL RELOJ ARRANCA CUANDO EL BLOQUE TOCA EL HIELO
	fundido.aclarar()

# EL TEXTO SOLO SE CAMBIA CUANDO CAMBIA (CAMBIARLO CADA FRAME GASTA)
func _mostrar_info() -> void:
	hud.info(volteos, datos["par"])

# ---------- CADA FRAME ----------

func _process(delta: float) -> void:
	# JUSTO CUANDO PIERDE EL PISO, UN INSTANTE DE CÁMARA LENTA
	if estado != _estado_antes:
		if estado == "caido" and not _modo_edge():
			_camara_lenta()
		_estado_antes = estado
	# CUMBRES, COMO EN EDGE: AL CAER NO HAY PANTALLA DE DERROTA. EN CUANTO EL CUBO BAJA DEL TABLERO,
	# EL NIVEL VUELVE A EMPEZAR SOLO (ASÍ SE REINTENTA AL TOQUE)
	if estado == "caido" and _modo_edge() and not _reiniciando and bloque.position.y < -2.2:
		_reiniciar()
	if bloque.apareciendo:
		entrando = maxf(entrando - delta, 0.01)   # EL RELOJ ARRANCA RECIÉN CUANDO EL BLOQUE TOCA EL SUELO
	elif estado == "jugando":
		tiempo += delta   # AL CAERSE O GANAR EL RELOJ SE DETIENE
		_mover_fluido(delta)
		if not moviles.is_empty() and not plataformas_manual:
			_reloj_tic += delta
			if _reloj_tic >= PERIODO_TIC and not bloque.moviendo and not _plataformas_en_camino:
				_reloj_tic = 0.0
				avanzar_plataformas()
	_rayos_x()
	quieto += delta
	if datos.get("sin_caida", false) and volteos == 0 and quieto > 4.0 and not ayuda_puesta:
		ayuda_puesta = true
		hud.ayuda(Idioma.t("ayuda_mover"))
	hud.reloj.mostrar(tiempo)
	if hud.reloj.se_acabo(tiempo) and estado == "jugando":
		estado = "tiempo"
		hud.aviso(Idioma.t("sin_tiempo"))
		hud.derrota()

# ---------- TECLAS ----------

# EL MANDO HACE LO MISMO QUE EL TECLADO: CRUCETA O PALANCA MUEVEN, A = ESPACIO,
# X = REINICIAR, START = PAUSA. CADA BOTÓN SE CONVIERTE EN SU TECLA
const BOTONES := {
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_A: KEY_SPACE, JOY_BUTTON_X: KEY_R, JOY_BUTTON_START: KEY_ESCAPE,
}
var _palanca := Vector2.ZERO      # DÓNDE ESTÁ LA PALANCA IZQUIERDA
var _palanca_dir := Vector2i.ZERO # LA DIRECCIÓN QUE YA SE CONTÓ (PARA NO REPETIR MIENTRAS SIGUE INCLINADA)

# DEVUELVE LA TECLA QUE EQUIVALE A ESTE EVENTO, O KEY_NONE
func _tecla_de(event: InputEvent) -> Key:
	var tecla := event as InputEventKey
	if tecla != null:
		return tecla.keycode if tecla.pressed and not tecla.echo else KEY_NONE
	var boton := event as InputEventJoypadButton
	if boton != null:
		if not boton.pressed or not BOTONES.has(boton.button_index):
			return KEY_NONE
		var equivale: Key = BOTONES[boton.button_index]
		return equivale
	var eje := event as InputEventJoypadMotion
	if eje != null and (eje.axis == JOY_AXIS_LEFT_X or eje.axis == JOY_AXIS_LEFT_Y):
		if eje.axis == JOY_AXIS_LEFT_X:
			_palanca.x = eje.axis_value
		else:
			_palanca.y = eje.axis_value
		var dir := Vector2i.ZERO
		if _palanca.length() > 0.6:
			dir = Vector2i(signi(roundi(_palanca.x)), 0) if absf(_palanca.x) > absf(_palanca.y) else Vector2i(0, signi(roundi(_palanca.y)))
		elif _palanca.length() > 0.3:
			return KEY_NONE   # NI INCLINADA NI SUELTA: NO CAMBIA NADA
		if dir == _palanca_dir:
			return KEY_NONE
		_palanca_dir = dir
		if dir.x > 0:
			return KEY_RIGHT
		if dir.x < 0:
			return KEY_LEFT
		if dir.y < 0:
			return KEY_UP
		if dir.y > 0:
			return KEY_DOWN
	return KEY_NONE

# MOVIMIENTO FLUIDO (COMO EN EDGE): SI SE PULSA UNA FLECHA MIENTRAS EL BLOQUE RUEDA, SE GUARDA Y SALE
# APENAS TERMINA; Y SI SE DEJA PRESIONADA, EL BLOQUE SIGUE RODANDO SIN PARAR
const TECLAS_DIR := {KEY_D: Vector2i(1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_A: Vector2i(-1, 0), KEY_LEFT: Vector2i(-1, 0),
	KEY_W: Vector2i(0, -1), KEY_UP: Vector2i(0, -1), KEY_S: Vector2i(0, 1), KEY_DOWN: Vector2i(0, 1)}
const BOTONES_DIR := {JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0), JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0),
	JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1)}
var _pendiente := Vector2i.ZERO   # LA FLECHA QUE SE PULSÓ MIENTRAS RODABA
var _sostenido := 0.0             # CUÁNTO LLEVA PRESIONADA UNA FLECHA
var ocupado := false              # UN MOVIMIENTO ESTÁ EN CURSO (CON TODO LO QUE PASA DESPUÉS DEL VOLTEO)

func _en_movimiento() -> bool:
	return ocupado or bloque.moviendo or cubos[0].moviendo or cubos[1].moviendo

# LA FLECHA QUE ESTÁ PRESIONADA AHORA MISMO (TECLADO O CRUCETA)
func _direccion_sostenida() -> Vector2i:
	for tecla in TECLAS_DIR:
		if Input.is_key_pressed(tecla):
			return TECLAS_DIR[tecla]
	for boton in BOTONES_DIR:
		if Input.is_joy_button_pressed(0, boton):
			return BOTONES_DIR[boton]
	return Vector2i.ZERO

# SE LLAMA CADA FRAME: SUELTA LA FLECHA GUARDADA O REPITE LA QUE SIGUE PRESIONADA
func _mover_fluido(delta: float) -> void:
	if estado != "jugando" or get_tree().paused or bloque.apareciendo:
		_pendiente = Vector2i.ZERO
		_sostenido = 0.0
		return
	var dir := _direccion_sostenida()
	_sostenido = _sostenido + delta if dir != Vector2i.ZERO else 0.0
	if _en_movimiento():
		return
	if _pendiente != Vector2i.ZERO:
		var d := _pendiente
		_pendiente = Vector2i.ZERO
		mover(d)
	elif dir != Vector2i.ZERO and _sostenido > 0.28:
		mover(dir)

func _unhandled_input(event: InputEvent) -> void:
	var codigo := _tecla_de(event)
	if codigo == KEY_NONE:
		return
	quieto = 0.0
	# MIENTRAS EL BLOQUE APARECE CAYENDO, LAS FLECHAS NO CUENTAN (NI SE GUARDAN): EL CONTROL EMPIEZA AL TOCAR EL SUELO
	if bloque.apareciendo and TECLAS_DIR.has(codigo):
		return
	# MIENTRAS ALGO RUEDA, LA FLECHA SE GUARDA PARA CUANDO TERMINE (LAS DEMÁS TECLAS SE IGNORAN)
	if _en_movimiento():
		if TECLAS_DIR.has(codigo) and estado == "jugando":
			_pendiente = TECLAS_DIR[codigo]
		return
	match codigo:
		KEY_R:
			_reiniciar()
		KEY_ESCAPE:
			if estado != "saliendo":
				pausa.abrir()
		# LA CÁMARA YA NO GIRA: W A S D Y LAS FLECHAS HACEN LO MISMO
		KEY_D, KEY_RIGHT:
			mover(Vector2i(1, 0))
		KEY_A, KEY_LEFT:
			mover(Vector2i(-1, 0))
		KEY_W, KEY_UP:
			mover(Vector2i(0, -1))
		KEY_S, KEY_DOWN:
			mover(Vector2i(0, 1))
		KEY_SPACE:
			if partido and estado == "jugando":
				_cambiar_cubo()
			elif estado == "gano":
				siguiente_nivel()
		KEY_ENTER, KEY_KP_ENTER:
			if estado == "gano":
				siguiente_nivel()

# ---------- REGLAS ----------

func mover(dir: Vector2i) -> void:
	if estado != "jugando" or ocupado:
		return
	ocupado = true
	if partido:
		await mover_cubo(dir)
	else:
		await _mover_bloque(dir)
	ocupado = false

func _mover_bloque(dir: Vector2i) -> void:
	# SI UNA PLATAFORMA VA LLEGANDO O SALIENDO DE DONDE VA EL BLOQUE, ESPERA A QUE TERMINE SU VIAJE
	# (DURA UN INSTANTE) Y DECIDE CON LA PLATAFORMA YA QUIETA: NADA DE CAERSE POR UNA DÉCIMA DE SEGUNDO
	if _plataformas_en_camino:
		var cerca := bloque.celdas()
		var hacia: Array[Vector2i] = []
		for c in cerca:
			hacia.append(c + dir)
			hacia.append(c + dir * 2)
		if _en_transito(hacia):
			while _plataformas_en_camino:
				await get_tree().process_frame
			if estado != "jugando":
				return
	var sig := Bloque.siguiente(bloque.bx, bloque.bz, bloque.o, dir, bloque.largo)
	var nuevas := Bloque.celdas_de(sig[0], sig[1], sig[2], bloque.largo)
	# LAS PAREDES (Y LAS PUERTAS DE OTRO COLOR) NO DEJAN PASAR: SOLO UN TOPE
	for c in nuevas:
		if _tapa(c):
			camara.sacudir(0.02)
			sonidos.tocar("golpe", 0.6)
			bloque.topar(dir)
			return
	var cae := false
	for c in nuevas:
		if not _firme(c):
			cae = true
	# IMÁN: SI AL LADO DEL VACÍO HAY UNA COLUMNA IMANTADA QUE LLEGA A SU ALTURA, EL CUBO SE QUEDA PEGADO
	var colgado := cae and bloque.largo == 1 and _iman_al_lado(nuevas[0], int(bloque.altura))
	if colgado:
		cae = false
	if cae and datos.get("sin_caida", false):
		return   # EN EL TUTORIAL NO SE PUEDE CAER
	# CUMBRES: SOLO SE SUBE DE A UN ESCALÓN, Y NO SE PUEDE QUEDAR ACOSTADO ENTRE DOS ALTURAS DISTINTAS
	var h_nueva := int(bloque.altura) if colgado else -1
	for c in nuevas:
		if _firme(c):
			if h_nueva >= 0 and casillas[c].altura != h_nueva:
				h_nueva = 99
			else:
				h_nueva = maxi(h_nueva, casillas[c].altura)
	if h_nueva > int(bloque.altura) + 1:
		camara.sacudir(0.02)
		sonidos.tocar("golpe", 0.6)
		bloque.topar(dir)
		return

	# EL CUBO (LARGO 1) HACIA EL VACÍO: NO RUEDA ENTERO SOBRE EL AIRE; SE VUELCA SOBRE EL BORDE Y CAE GIRANDO
	if cae and bloque.largo == 1:
		volteos += 1
		_mostrar_info()
		sonidos.tocar("volteo", randf_range(0.9, 1.1))
		estado = "caido"
		_soltar(bloque.celdas())
		bloque.caer_del_borde(dir)
		return

	var viejas := bloque.celdas()
	volteos += 1
	_mostrar_info()
	hud.ayuda("")
	sonidos.tocar("volteo", randf_range(0.9, 1.15) - (0.0 if h_nueva <= int(bloque.altura) else 0.15))
	await bloque.voltear(dir, sig, float(h_nueva) if h_nueva >= 0 else bloque.altura)
	_soltar(viejas)
	if colgado:
		# PEGADO AL IMÁN: UN CHASQUIDO METÁLICO Y SIGUE JUGANDO
		sonidos.tocar("interruptor", randf_range(1.25, 1.4))
		bloque.aplastar()
		camara.sacudir(0.02)
		return

	if cae:
		estado = "caido"
		_hacer_caer(nuevas, dir)
		return   # EL AVISO SALE CUANDO TERMINA DE HUNDIRSE (_al_hundirse)

	# PARADO SOBRE LA FRÁGIL: LA CASILLA SE DESPLOMA Y EL BLOQUE SE VA CON ELLA
	if sig[2] == "S" and casillas[nuevas[0]].tipo == "F":
		estado = "caido"
		casillas[nuevas[0]].desplomar()
		sonidos.tocar("rotura", 0.8)
		camara.sacudir(0.07)
		bloque.caer_recto(Vector3(dir.x, 0, dir.y), 0.15)
		return

	# GRIETA SI EL HIELO SE AGRIETA, SI NO UN GOLPE SECO
	var se_agrieto := false
	for c in nuevas:
		var k: Casilla = casillas[c]
		# EL CUBO (LARGO 1) ES LIVIANO: NO GASTA EL HIELO
		if bloque.largo == 1 and (k.tipo == "H" or k.tipo == "G"):
			k._ceder()
			continue
		k.aterrizar()
		if (k.tipo == "H" or k.tipo == "G") and k.restantes() <= 1:
			se_agrieto = true
	_pintar(nuevas)
	_recoger_prismas(nuevas)
	# GOLPE: EL BLOQUE SE APLASTA Y LA CÁMARA TIEMBLA POQUITO
	bloque.aplastar()
	camara.sacudir(0.03)
	if se_agrieto:
		sonidos.tocar("grieta", randf_range(0.92, 1.08))
	else:
		sonidos.tocar("golpe", randf_range(0.9, 1.1))

	# INTERRUPTORES: PUEDEN ABRIR O CERRAR PUENTES, INCLUSO EL QUE ESTÁ DEBAJO
	# EL INTERRUPTOR DE CRUZ NECESITA PESO: EL CUBO NO LO ACTIVA
	_pisar_interruptores(nuevas, sig[2] == "S" and bloque.largo >= 2)
	for c in nuevas:
		if not _firme(c):
			estado = "caido"
			bloque.caer_recto(Vector3.RIGHT, 0.0)
			return

	# HIELO RESBALOSO: SIGUE DERECHO HASTA SALIR DE ÉL O CHOCAR
	if not await _resbalar(dir):
		return
	# BRASA O ESCARCHA: PARADO ENCIMA, EL BLOQUE CAMBIA DE TAMAÑO
	await _cambiar_tamano()
	# PORTAL: PARADO ENCIMA, SALE PARADO POR SU PAREJA
	var donde := Vector2i(bloque.bx, bloque.bz)
	if bloque.o == "S" and portales.has(donde):
		donde = portales[donde]
		sonidos.tocar("interruptor", 0.7)
		bloque.altura = float(casillas[donde].altura)
		await bloque.teletransportar(donde.x, donde.y)
		casillas[donde].aterrizar()
		bloque.aplastar()
	_recoger_prismas(bloque.celdas())
	_actualizar_puertas()
	_contar_hielo()
	_mostrar_tamano()

	if bloque.o == "S" and donde == meta and _todo_derretido():
		if prismas < prismas_total:
			# FALTAN PRISMAS: EL HOYO NO SE ABRE TODAVÍA
			hud.ayuda(Idioma.t("faltan_prismas") % (prismas_total - prismas))
			sonidos.tocar("golpe", 0.5)
			camara.sacudir(0.03)
		elif _cabe_en_meta():
			_ganar()
		else:
			# EL HOYO PIDE OTRO TAMAÑO: NO ENTRA, PERO PUEDE SEGUIR JUGANDO
			hud.ayuda(Idioma.t("no_cabe"))
			sonidos.tocar("golpe", 0.5)
			camara.sacudir(0.03)
	elif bloque.o == "S" and bloque.largo == 2 and partir.has(donde):
		_partir(donde)
	elif not datos.get("derretir_todo", false):
		_avisar_grietas()

# SE ROMPEN AL SALIR SI YA NO AGUANTAN MÁS
func _soltar(viejas: Array[Vector2i]) -> void:
	var se_rompio := false
	for c in viejas:
		if not casillas.has(c):
			continue   # VENÍA COLGADO DE UN IMÁN
		var k: Casilla = casillas[c]
		var antes := k.roto
		k.al_salir()
		if k.roto and not antes:
			se_rompio = true
			Efectos.pedazos(tablero, k.global_position)
	if se_rompio:
		sonidos.tocar("rotura", randf_range(0.9, 1.05))
		camara.sacudir(0.07)

# ---------- BLOQUE PARTIDO EN DOS CUBOS ----------

# PARADO SOBRE T: EL BLOQUE SE PARTE Y CADA MITAD CAE EN SU CASILLA
func _partir(t: Vector2i) -> void:
	partido = true
	bloque.hide()
	var destinos: Array = partir[t]
	for i in 2:
		cubos[i].colocar(destinos[i])
		cubos[i].aparecer()
	activo = 0
	_marcar_activo()
	sonidos.tocar("volteo", 1.6)
	hud.ayuda(Idioma.t("espacio_cubo"))

func _cambiar_cubo() -> void:
	activo = 1 - activo
	_marcar_activo()
	sonidos.tocar("interruptor", 1.4)

func _marcar_activo() -> void:
	for i in 2:
		cubos[i].marcar(i == activo)

# UN CUBO RUEDA UNA CASILLA. NO PISA PAREDES NI AL OTRO CUBO.
# ES LIVIANO: ACTIVA LOS INTERRUPTORES SUAVES (O) PERO NO LOS PESADOS (X)
func mover_cubo(dir: Vector2i) -> void:
	var cubo := cubos[activo]
	var otro := cubos[1 - activo]
	var destino := cubo.celda + dir
	if destino == otro.celda:
		return
	if casillas.has(destino) and casillas[destino].tipo == "P":
		camara.sacudir(0.02)
		sonidos.tocar("golpe", 0.6)
		return
	var cae := not _firme(destino)
	var vieja: Array[Vector2i] = [cubo.celda]
	volteos += 1
	_mostrar_info()
	sonidos.tocar("volteo", randf_range(1.2, 1.4))
	await cubo.rodar(dir)
	_soltar(vieja)
	if cae:
		estado = "caido"
		# SI DEL OTRO LADO DEL HUECO HAY HIELO, CAE DERECHO; SI NO, CON EL IMPULSO QUE TRAÍA
		cubo.caer(Vector3.ZERO if _firme(destino + dir) else Vector3(dir.x, 0, dir.y))
		return
	var k: Casilla = casillas[destino]
	k.aterrizar()
	camara.sacudir(0.015)
	if (k.tipo == "H" or k.tipo == "G") and k.restantes() <= 1:
		sonidos.tocar("grieta", randf_range(1.1, 1.25))
	else:
		sonidos.tocar("golpe", randf_range(1.2, 1.35))
	var pisada: Array[Vector2i] = [destino]
	_recoger_prismas(pisada)
	_pisar_interruptores(pisada, false)
	# UN PUENTE PUDO CERRARSE DEBAJO DE ALGUNO DE LOS DOS
	for c in cubos:
		if not _firme(c.celda):
			estado = "caido"
			c.caer()
			return
	# SI QUEDAN LADO A LADO SE JUNTAN OTRA VEZ EN UN BLOQUE ACOSTADO
	var d := destino - otro.celda
	if absi(d.x) + absi(d.y) == 1:
		_juntar()

func _juntar() -> void:
	var a := cubos[0].celda
	var b := cubos[1].celda
	var orientacion := "X" if a.y == b.y else "Z"
	for cubo in cubos:
		cubo.ocultar()
	partido = false
	hud.ayuda("")
	bloque.colocar(mini(a.x, b.x), mini(a.y, b.y), orientacion)
	bloque.aplastar()
	sonidos.tocar("golpe", 0.8)
	sonidos.tocar("interruptor", 0.8)
	camara.sacudir(0.04)
	_avisar_grietas()

# CUMBRES E IMANES: CUBO QUE SUBE ESCALONES, CÁMARA QUE LO SIGUE Y REAPARICIÓN SIN PANTALLA DE DERROTA
func _modo_edge() -> bool:
	return datos.has("alturas")

func _iman_al_lado(c: Vector2i, h: int) -> bool:
	for m in moviles:
		if (m["ruta"] as Array).has(c):
			return false
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var k: Casilla = casillas.get(c + d)
		if k and k.tipo == "U" and k.altura >= h:
			return true
	return false

func _firme(c: Vector2i) -> bool:
	return casillas.has(c) and casillas[c].sostiene()

# O SE ACTIVA CON CUALQUIER PARTE DEL BLOQUE; X SOLO SI EL BLOQUE CAE PARADO ENCIMA.
# CADA INTERRUPTOR PUEDE ABRIR, CERRAR O CAMBIAR SUS PUENTES (COMO EN BLOXORZ):
#   Vector2i(x, z): [puentes]                       -> CAMBIA (EL ABIERTO SE CIERRA Y EL CERRADO SE ABRE)
#   Vector2i(x, z): {"abre": [..], "cierra": [..]}  -> SOLO ABRE O SOLO CIERRA, AUNQUE LO PISES MIL VECES
func _pisar_interruptores(celdas: Array[Vector2i], parado: bool) -> void:
	for c in celdas:
		var k: Casilla = casillas[c]
		if k.tipo == "O" or (k.tipo == "X" and parado):
			k.pulsar()
			sonidos.tocar("interruptor")
			var movio := false
			for accion in _acciones(c):
				var puente: Casilla = casillas[accion[0]]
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
				sonidos.tocar("puente", randf_range(0.9, 1.1))

# LISTA DE [PUENTE, "abre" / "cierra" / "cambia"] DE UN INTERRUPTOR
func _acciones(c: Vector2i) -> Array:
	var lista := []
	var e = enlaces.get(c, [])
	if e is Dictionary:
		for modo in ["abre", "cierra", "cambia"]:
			for p in e.get(modo, []):
				lista.append([p, modo])
	else:
		for p in e:
			lista.append([p, "cambia"])
	return lista

# ---------- PRUEBAS IAN: RESBALOSO, PORTALES, COLORES Y DERRETIR TODO ----------

# PARADO SOBRE LA BRASA PIERDE UNA CASILLA DE LARGO (HASTA 1); SOBRE LA ESCARCHA GANA UNA (HASTA 3)
func _cambiar_tamano() -> void:
	if bloque.o != "S":
		return
	var k: Casilla = casillas[Vector2i(bloque.bx, bloque.bz)]
	var nuevo := bloque.largo
	if k.tipo == "D":
		nuevo = maxi(1, bloque.largo - 1)
	elif k.tipo == "E":
		nuevo = mini(3, bloque.largo + 1)
	if nuevo == bloque.largo:
		return
	sonidos.tocar("interruptor", 0.6 if nuevo < bloque.largo else 1.5)
	camara.sacudir(0.03)
	await bloque.cambiar_largo(nuevo)

# EL HOYO PUEDE PEDIR UN TAMAÑO ("meta_largo"). SI EL NIVEL NO LO DICE, ENTRA CUALQUIERA
func _cabe_en_meta() -> bool:
	return bloque.largo == int(datos.get("meta_largo", bloque.largo))

func _mostrar_tamano() -> void:
	if datos.has("meta_largo"):
		hud.ayuda(Idioma.t("tamano") % [bloque.largo, int(datos["meta_largo"])])

# UNA PARED O UNA PUERTA DE OTRO COLOR NO DEJAN PASAR
func _tapa(c: Vector2i) -> bool:
	if not casillas.has(c):
		return false
	var k: Casilla = casillas[c]
	if k.tipo == "P":
		return true
	return k.tipo == "K" and k.color != bloque.color

func _todo_resbaloso() -> bool:
	for c in bloque.celdas():
		if not casillas.has(c) or casillas[c].tipo != "R":
			return false
	return true

# MIENTRAS TODO LO DE ABAJO SEA RESBALOSO, SE DESLIZA (SIN VOLTEARSE) HASTA CHOCAR O SALIR.
# DEVUELVE false SI SE CAYÓ AL AGUA RESBALANDO
func _resbalar(dir: Vector2i) -> bool:
	while _todo_resbaloso():
		var nuevas := Bloque.celdas_de(bloque.bx + dir.x, bloque.bz + dir.y, bloque.o, bloque.largo)
		for c in nuevas:
			if _tapa(c):
				camara.sacudir(0.02)
				sonidos.tocar("golpe", 0.6)
				return true
		var viejas := bloque.celdas()
		sonidos.tocar("volteo", randf_range(1.6, 1.8))
		await bloque.deslizar(dir)
		_soltar(viejas)
		for c in nuevas:
			if not _firme(c):
				estado = "caido"
				_hacer_caer(nuevas, dir)
				return false
		for c in nuevas:
			casillas[c].aterrizar()
		_pintar(nuevas)
		_recoger_prismas(nuevas)
	return true

# PISAR UNA PINTURA TIÑE EL BLOQUE DE ESE COLOR
func _pintar(celdas: Array[Vector2i]) -> void:
	for c in celdas:
		var k: Casilla = casillas[c]
		if k.tipo == "C" and k.color != bloque.color:
			bloque.pintar(k.color)
			sonidos.tocar("interruptor", 1.2)

# LAS PUERTAS DEL COLOR DEL BLOQUE SE HUNDEN. SI EL BLOQUE ESTÁ ENCIMA DE UNA, ESA NO SE CIERRA
func _actualizar_puertas() -> void:
	var encima := bloque.celdas()
	for c in casillas:
		var k: Casilla = casillas[c]
		if k.tipo == "K":
			k.abrir_puerta(k.color == bloque.color or encima.has(c))

# DERRETIR TODO: LA META SOLO CUENTA CUANDO YA NO QUEDA HIELO
func _todo_derretido() -> bool:
	return not datos.get("derretir_todo", false) or _hielo_que_falta() == 0

func _hielo_que_falta() -> int:
	var n := 0
	for k in casillas.values():
		if (k.tipo == "H" or k.tipo == "G") and not k.roto:
			n += 1
	return n

func _contar_hielo() -> void:
	if datos.get("derretir_todo", false):
		hud.ayuda(Idioma.t("faltan") % _hielo_que_falta())

# RAYOS X: EN CUMBRES LAS COLUMNAS QUE TAPAN AL CUBO SE VUELVEN UNA REJILLA (EL SHADER LO HACE CON ESTOS DOS DATOS)
func _rayos_x() -> void:
	var activo := _modo_edge() and bloque.visible
	RenderingServer.global_shader_parameter_set("cubo_radio", 1.25 if activo else 0.0)
	if activo:
		RenderingServer.global_shader_parameter_set("cubo_pos", bloque.global_position)

# ---------- PLATAFORMAS QUE SE MUEVEN (EDGE) ----------

# EN QUÉ CASILLA DE SU RUTA ESTÁ UNA PLATAFORMA EN EL PASO t: VA HASTA EL FINAL Y VUELVE
static func indice_ruta(n: int, t: int) -> int:
	if n <= 1:
		return 0
	var k := t % (2 * (n - 1))
	return k if k < n else 2 * (n - 1) - k

# TODAS LAS PLATAFORMAS AVANZAN UNA CASILLA. SI EL CUBO ESTÁ ENCIMA, SE LO LLEVAN
func avanzar_plataformas() -> void:
	if moviles.is_empty() or estado != "jugando":
		return
	tic += 1
	var encima := Vector2i(bloque.bx, bloque.bz)
	var lleva: Dictionary = {}
	_plataformas_en_camino = true
	var tw := create_tween().set_parallel()
	for m in moviles:
		var ruta: Array = m["ruta"]
		var antes: Vector2i = ruta[indice_ruta(ruta.size(), tic - 1)]
		var ahora: Vector2i = ruta[indice_ruta(ruta.size(), tic)]
		if antes == ahora:
			continue
		var placa: Casilla = m["casilla"]
		_transito.append(antes)
		_transito.append(ahora)
		casillas.erase(antes)
		casillas[ahora] = placa
		var destino := Vector3(ahora.x + 0.5, placa.position.y, ahora.y + 0.5)
		# DESLIZA SUAVE: ARRANCA Y FRENA DESPACIO Y DESCANSA UN RATO EN CADA CASILLA
		tw.tween_property(placa, "position", destino, MOVIMIENTO_PLATAFORMA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if not partido and bloque.largo == 1 and antes == encima and not bloque.moviendo:
			lleva = {"de": antes, "a": ahora}
			ocupado = true
			tw.tween_property(bloque, "position", bloque.position + Vector3(ahora.x - antes.x, 0, ahora.y - antes.y), MOVIMIENTO_PLATAFORMA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not lleva.is_empty():
		var a: Vector2i = lleva["a"]
		bloque.colocar(a.x, a.y, "S")
		ocupado = false
	_plataformas_en_camino = false
	_transito.clear()

const MOVIMIENTO_PLATAFORMA := 0.28   # EL VIAJE DE UNA CASILLA A OTRA: RÁPIDO, COMO EN EDGE
var _plataformas_en_camino := false

var _transito: Array[Vector2i] = []   # LAS CASILLAS DE DONDE SALEN Y A DONDE LLEGAN LAS PLATAFORMAS EN ESTE VIAJE

func _en_transito(celdas: Array[Vector2i]) -> bool:
	for c in celdas:
		if _transito.has(c):
			return true
	return false

func _es_movil(celdas: Array[Vector2i]) -> bool:
	for m in moviles:
		for c in celdas:
			if casillas.get(c) == m["casilla"]:
				return true
	return false

# ---------- PRISMAS (EDGE) ----------

# CUALQUIER PARTE DEL BLOQUE (O UN CUBO) QUE PASE POR UN PRISMA LO RECOGE. CADA UNO SUENA MÁS AGUDO
func _recoger_prismas(celdas: Array[Vector2i]) -> void:
	for c in celdas:
		var k: Casilla = casillas[c]
		if k.recoger_prisma():
			prismas += 1
			sonidos.tocar("prisma", 1.0 + 0.12 * prismas)
			hud.prismas(prismas, prismas_total)
			bloque.destellar()
			# COMO EN EDGE: CADA PRISMA HACE AL BLOQUE UN POCO MÁS RÁPIDO
			bloque.duracion = 0.17 * (1.0 - 0.07 * mini(prismas, 4))
			if prismas == prismas_total:
				hud.ayuda(Idioma.t("prismas_listos"))

# SI MEDIO BLOQUE SIGUE SOBRE EL HIELO, SE VUELCA SOBRE ESE BORDE. SI NO, CAE DERECHO
func _hacer_caer(nuevas: Array[Vector2i], dir: Vector2i) -> void:
	var hacia := Vector3(dir.x, 0, dir.y)
	# BUSCA UN BORDE: UNA CASILLA FIRME PEGADA A UNA QUE NO LO ES (SOLO SI EL RESTO DEL LADO DEL HUECO ESTÁ VACÍO)
	var apoyo := Vector2i.ZERO
	var hueco := Vector2i.ZERO
	var hay_borde := false
	var firmes := 0
	for c in nuevas:
		if _firme(c):
			firmes += 1
	if nuevas.size() >= 2 and firmes > 0 and firmes < nuevas.size():
		var cambios := 0
		for i in range(1, nuevas.size()):
			if _firme(nuevas[i]) != _firme(nuevas[i - 1]):
				cambios += 1
				apoyo = nuevas[i - 1] if _firme(nuevas[i - 1]) else nuevas[i]
				hueco = nuevas[i] if _firme(nuevas[i - 1]) else nuevas[i - 1]
		hay_borde = cambios == 1   # FIRME DE UN LADO Y VACÍO DEL OTRO (NO UN HUECO EN EL MEDIO)
	if hay_borde:
		var lado := Vector3(hueco.x - apoyo.x, 0, hueco.y - apoyo.y)
		# EL BORDE ENTRE LA CASILLA FIRME Y EL HUECO, A LA ALTURA DEL HIELO
		var pivote := Vector3(apoyo.x + 0.5, float(casillas[apoyo].altura), apoyo.y + 0.5) + lado * 0.5
		# SI VENÍA RODANDO HACIA EL HUECO, SIGUE CON ESE IMPULSO
		var empuje := 0.5 if lado == hacia else 0.15
		# SI LA MAYOR PARTE DEL BLOQUE QUEDÓ SOBRE EL HIELO, NECESITA MÁS IMPULSO PARA TERMINAR DE VOLCARSE
		if firmes * 2 > nuevas.size():
			empuje = 1.2
		bloque.volcar(pivote, lado, empuje)
		# MEDIO BLOQUE GOLPEA EL BORDE ANTES DE IRSE AL AGUA
		sonidos.tocar("golpe", 0.8)
		camara.sacudir(0.02)
	elif _hielo_enfrente(nuevas, dir):
		# CAE EN UN HUECO CON HIELO DEL OTRO LADO: SE VA DERECHO ABAJO, SIN GIRAR NI CHOCAR CON ESE HIELO
		bloque.caer_recto(hacia, 0.0)
	else:
		bloque.caer_recto(hacia)

# SI JUSTO DESPUÉS DE LAS CASILLAS DONDE CAE (EN LA DIRECCIÓN DEL MOVIMIENTO) HAY HIELO FIRME
func _hielo_enfrente(nuevas: Array[Vector2i], dir: Vector2i) -> bool:
	for c in nuevas:
		var siguiente := c + dir
		if not nuevas.has(siguiente) and _firme(siguiente):
			return true
	return false

# LAS GRIETAS A UN VOLTEO DE DISTANCIA TIEMBLAN
func _avisar_grietas() -> void:
	var avisadas := {}
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var s := Bloque.siguiente(bloque.bx, bloque.bz, bloque.o, d, bloque.largo)
		for c in Bloque.celdas_de(s[0], s[1], s[2], bloque.largo):
			if not casillas.has(c) or avisadas.has(c):
				continue
			var k: Casilla = casillas[c]
			if not k.roto and (k.tipo == "H" or k.tipo == "G") and k.restantes() == 1:
				avisadas[c] = true
				k.temblar()

func _ganar() -> void:
	estado = "gano"
	# EL BLOQUE ENTRA AL HOYO Y LA META SE PONE VERDE. LAS ESTRELLAS SALEN EN LA PANTALLA DE VICTORIA
	bloque.hundir(2.6, 0.6)
	var hoyo: Casilla = casillas[meta]
	hoyo.celebrar()
	# LA CÁMARA SE ACERCA UN POCO A LA META PARA CELEBRAR
	camara.asomarse(Vector3(meta.x + 0.5, 0.0, meta.y + 0.5), 0.45)
	var par: int = datos["par"]
	var estrellas := 1
	if volteos <= par:
		estrellas = 3
	elif volteos <= par * 1.5:
		estrellas = 2
	_marca_antes = {} if Niveles.pack == "editor" else Progreso.marca(Niveles.pack, Niveles.actual)
	if Niveles.pack == "editor":
		# PROBANDO UN NIVEL PROPIO: QUEDA ANOTADO QUE SU AUTOR LO GANÓ Y EN CUÁNTOS MOVIMIENTOS
		if MisNiveles.ganado == 0 or volteos < MisNiveles.ganado:
			MisNiveles.ganado = volteos
		estrellas = 3
	else:
		Progreso.guardar(Niveles.pack, Niveles.actual, estrellas)
		record = Progreso.guardar_marca(Niveles.pack, Niveles.actual, volteos, tiempo)
	# PANTALLA DE VICTORIA CON LAS ESTRELLAS
	hud.victoria.mostrar(estrellas, volteos, tiempo, _marca_antes, record, par)

func siguiente_nivel() -> void:
	if _reiniciando:
		return
	Niveles.actual += 1
	if Niveles.actual >= Niveles.cantidad():
		Niveles.actual = 0
		_ir_al_menu()
	else:
		# PASA AL SIGUIENTE CON EL MISMO OSCURECER SUAVE DEL REINICIO
		_reiniciando = true
		await fundido.oscurecer()
		cargar_nivel()
		_reiniciando = false

# TODO VA LENTO UN MOMENTO Y VUELVE SUAVE A LA VELOCIDAD NORMAL (EL TWEEN NO SE FRENA CON LA CÁMARA LENTA)
func _camara_lenta() -> void:
	_tiempo_normal()
	if not Opciones.activa("camara_lenta"):
		return
	Engine.time_scale = 0.4
	_lenta = create_tween()
	_lenta.set_ignore_time_scale(true)
	_lenta.tween_interval(0.12)
	_lenta.tween_method(_poner_tiempo, 0.4, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _poner_tiempo(v: float) -> void:
	Engine.time_scale = v

func _tiempo_normal() -> void:
	if _lenta and _lenta.is_valid():
		_lenta.kill()
	Engine.time_scale = 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	RenderingServer.global_shader_parameter_set("cubo_radio", 0.0)

func _ir_al_menu() -> void:
	_tiempo_normal()
	estado = "saliendo"
	Niveles.volver_a_niveles = true   # EL MENÚ ABRE LA LISTA DE NIVELES DE ESTE MODO
	await fundido.oscurecer()
	get_tree().paused = false
	# DESDE UNA PRUEBA DEL MODO CREATIVO SE VUELVE AL EDITOR
	var destino := "res://escenas/editor.tscn" if Niveles.pack == "editor" else "res://escenas/menu.tscn"
	get_tree().change_scene_to_file(destino)
