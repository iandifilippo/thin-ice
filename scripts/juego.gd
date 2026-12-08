class_name Juego
extends Node3D

# EL NIVEL EN JUEGO: SU ESTADO, LAS TECLAS Y EL ORDEN EN QUE PASAN LAS COSAS. LO VISUAL ESTÁ EN juego.tscn
# Y CADA PARTE DE LAS REGLAS TIENE SU ARCHIVO EN scripts/juego/:
#   controles.gd   TECLADO, MANDO Y MOVIMIENTO FLUIDO      movimiento.gd  UN VOLTEO Y LO QUE PASA AL LLEGAR
#   mecanicas.gd   LAS CASILLAS ESPECIALES                 plataformas.gd LAS PLATAFORMAS QUE VAN Y VIENEN
#   partido.gd     EL BLOQUE PARTIDO EN DOS CUBOS          caidas.gd      GOLPES, CAÍDAS Y CÁMARA LENTA
#   armado.gd      ARMAR EL TABLERO DE UN NIVEL           destrezas.gd   COLGARSE, EMPUJADORES, MINI Y CUBO OSCURO

@onready var tablero: Node3D = $Tablero
@onready var bloque: Bloque = $Bloque
@onready var camara: CamaraJuego = $Camara
@onready var hud: HUD = $HUD
@onready var sonidos: Sonidos = $Sonidos

var controles: Controles
var movimiento: Movimiento
var mec: Mecanicas
var plataformas: Plataformas
var partes: Partido
var caidas: Caidas
var armado: Armado
var imanes: Imanes
var des: Destrezas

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
var estado := "jugando"       # "jugando", "caido", "gano", "tiempo" O "saliendo"
var ocupado := false          # UN MOVIMIENTO ESTÁ EN CURSO (CON TODO LO QUE PASA DESPUÉS DEL VOLTEO)
var quieto := 0.0             # SEGUNDOS SIN TOCAR NADA
var entrando := 0.0           # SEGUNDOS QUE DURA LA ENTRADA DEL NIVEL
var ayuda_puesta := false     # LA PISTA DE CONTROLES SOLO SE ESCRIBE UNA VEZ
var prismas_total := 0        # PRISMAS DEL NIVEL (EDGE): HAY QUE RECOGERLOS TODOS ANTES DEL HOYO
var prismas := 0              # LOS QUE YA SE RECOGIERON
var plataformas_manual := false   # LAS PRUEBAS AUTOMÁTICAS MUEVEN LAS PLATAFORMAS A MANO
var intento := 0              # CUÁNTAS VECES SE HA CARGADO EL NIVEL (PARA NO MEZCLAR EFECTOS VIEJOS)
var record := false           # LA ÚLTIMA VICTORIA MEJORÓ LA MARCA DEL NIVEL
var fundido: Fundido
var pausa: Pausa
var _reiniciando := false
var caidas_nivel := 0         # CAÍDAS DESDE QUE SE ENTRÓ A ESTE NIVEL (LOS REINICIOS NO LAS BORRAN): BAJAN EL RANGO
var _nivel_visto := ""
var _estado_antes := ""

func _init() -> void:
	controles = Controles.new(self)
	movimiento = Movimiento.new(self)
	mec = Mecanicas.new(self)
	plataformas = Plataformas.new(self)
	partes = Partido.new(self)
	caidas = Caidas.new(self)
	armado = Armado.new(self)
	imanes = Imanes.new(self)
	des = Destrezas.new(self)

func _ready() -> void:
	pausa = Pausa.new()
	hud.add_child(pausa)
	pausa.reiniciar.connect(reiniciar)
	pausa.salir.connect(_ir_al_menu)
	# EMPIEZA OSCURO Y SE ACLARA CUANDO EL NIVEL YA ESTÁ LISTO
	fundido = Fundido.new()
	hud.add_child(fundido)
	bloque.aparecio.connect(caidas.al_aparecer)
	bloque.toco_agua.connect(caidas.al_tocar_agua)
	bloque.se_hundio.connect(caidas.al_hundirse)
	bloque.aterrizo.connect(caidas.al_aterrizar)
	bloque.choque_caida = plataformas.choque_caida
	bloque.atrapado.connect(plataformas.atrapar)
	bloque.solido = firme
	bloque.tope = func(c: Vector2i) -> float: return float(casillas[c].altura) if casillas.has(c) else 0.0
	# EL AGUA VA A LA ALTURA QUE USA LA CAÍDA (UN SOLO NÚMERO PARA LAS DOS COSAS)
	($Agua as Node3D).position.y = Caida.AGUA
	hud.victoria.estrella_mostrada.connect(func(n: int) -> void: sonidos.tocar("estrella", 1.5 + n * 0.25))
	hud.victoria.siguiente.connect(siguiente_nivel)
	hud.victoria.reintentar.connect(reiniciar)
	hud.victoria.menu.connect(_ir_al_menu)
	hud.reintentar.connect(reiniciar)
	hud.pausar.connect(func() -> void:
		if estado != "saliendo":
			pausa.abrir())
	hud.al_menu.connect(_ir_al_menu)
	# LOS DOS CUBOS SE CREAN UNA VEZ CON EL MISMO HIELO DEL BLOQUE
	var hielo: Material = (bloque.get_node("Malla") as MeshInstance3D).mesh.surface_get_material(0)
	for i in 2:
		var cubo := Cubo.new(hielo)
		add_child(cubo)
		cubo.toco_agua.connect(caidas.al_tocar_agua)
		cubo.se_hundio.connect(caidas.al_hundirse)
		cubo.solido = firme
		cubos.append(cubo)
	cargar_nivel()
	# LOS EFECTOS SE DIBUJAN UNA VEZ AL EMPEZAR: ASÍ LA PRIMERA CAÍDA NO SE TRABA
	Efectos.precalentar(self)

# ---------- CARGAR NIVEL ----------

# REINICIO SUAVE: LA PANTALLA SE OSCURECE UN MOMENTO Y EL NIVEL VUELVE A ARMARSE
func reiniciar() -> void:
	if _reiniciando:
		return
	_reiniciando = true
	caidas.tiempo_normal()
	await fundido.oscurecer()
	cargar_nivel()
	_reiniciando = false

func cargar_nivel() -> void:
	intento += 1
	entrando = 99.0   # TODAVÍA NO SE JUEGA: SE ESTÁ ARMANDO
	controles.empezar()
	caidas.tiempo_normal()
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
	var inicio := armado.armar(datos)
	bloque.pintar("")
	bloque.largo = int(datos.get("largo", 2))   # CASI SIEMPRE 2; ALGUNOS NIVELES EMPIEZAN CON OTRO TAMAÑO
	bloque.altura = float(casillas[inicio].altura)
	bloque.duracion = Bloque.duracion_base(modo_edge())
	bloque.escala = 1.0
	bloque.colocar(inicio.x, inicio.y, "S")
	des.preparar(datos)
	var ola := armado.duracion_ola(datos)
	_poner_camara()
	# LA CÁMARA YA ESTÁ PUESTA: EL BLOQUE CAE DESDE JUSTO ARRIBA DEL BORDE DE LA PANTALLA
	bloque.aparecer(ola * 0.6 + 0.1, armado.altura_aparicion())
	bloque.arcoiris(modo_edge())
	bloque.modo_edge = modo_edge()
	bloque.despegar()
	imanes.preparar()
	volteos = 0
	tiempo = 0.0
	var este := Niveles.pack + ":" + str(Niveles.actual)
	if este != _nivel_visto:
		_nivel_visto = este
		caidas_nivel = 0
		intento_de_nivel = 0
	intento_de_nivel += 1
	quieto = 0.0
	estado = "jugando"
	_poner_hud()
	await get_tree().process_frame
	await get_tree().process_frame
	await _calentar()
	# UN MATERIAL DE CADA TIPO QUEDA GUARDADO: SUS SHADERS NO SE BORRAN AL CAMBIAR DE NIVEL (ERAN LOS TIRONES)
	Calor.retener(self)
	tablero.process_mode = Node.PROCESS_MODE_INHERIT
	bloque.process_mode = Node.PROCESS_MODE_INHERIT
	entrando = ola + 0.5   # EL RELOJ ARRANCA CUANDO EL BLOQUE TOCA EL HIELO
	fundido.aclarar()

# LA PRIMERA VEZ QUE SE ENTRA A UN NIVEL, CON LA PANTALLA TODAVÍA OSCURA, SE DIBUJA UN MUESTRARIO CON TODAS LAS
# CASILLAS, CUBOS Y EFECTOS DELANTE DE LA CÁMARA: ASÍ LA TARJETA COMPILA TODOS SUS SHADERS AHORA Y NO EN MEDIO DEL
# JUEGO (ESO ERAN LOS TIRONES AL ENTRAR A UN NIVEL O AL PISAR ALGO NUEVO)
static var _calentado := false
static var _prismas_dicho := {}   # PAQUETES DONDE YA SE DIJO LO DE LOS PRISMAS (EN ESTA SESIÓN)
var intento_de_nivel := 0          # 1 = PRIMERA VEZ QUE SE CARGA ESTE NIVEL; SUBE CON CADA REINTENTO

func _calentar() -> void:
	if _calentado:
		return
	_calentado = true
	var muestra := Node3D.new()
	add_child(muestra)
	var foco := camara.global_position + (-camara.global_transform.basis.z) * 7.0
	var letras := "NIMPHGOXBATFRWCKDEYUQJVZL"
	for i in letras.length():
		var k := preload("res://escenas/casilla.tscn").instantiate() as Casilla
		k.position = foco + Vector3((i % 6) - 2.5, -1.0, (i / 6) - 2.0)
		muestra.add_child(k)
		k.configurar(letras[i])
		k.elevar(i % 3)
		if letras[i] == "C" or letras[i] == "K":
			k.poner_color("rojo")
	var oscuro := CuboOscuro.new()
	muestra.add_child(oscuro)
	oscuro.position = foco + Vector3(2.0, 0.5, 2.0)
	for e in [Vector3(-1, 0, 0), Vector3(1, 0, 1)]:
		Efectos.salpicadura(muestra, foco + e)
		Efectos.pedazos(muestra, foco + e)
		Efectos.polvo(muestra, foco + e)
		Efectos.onda(muestra, foco + e)
	for i in 3:
		await get_tree().process_frame
	Calor.retener(muestra)
	muestra.queue_free()

# CÁMARA FIJA MIRANDO AL CENTRO DEL TABLERO; EN CUMBRES VA DE LADO, ENCUADRA EL NIVEL Y SIGUE AL CUBO
func _poner_camara() -> void:
	var filas: Array = datos["filas"]
	var ancho: float = filas[0].length()
	var alto: float = filas.size()
	var mas_alta := 0
	for k in casillas.values():
		mas_alta = maxi(mas_alta, k.altura)
	camara.enfocar(Vector3(ancho / 2.0, mas_alta * 0.35, alto / 2.0), ancho, alto + mas_alta * 0.9)
	camara.seguir(bloque if modo_edge() else null, armado.puntos_camara())

func _poner_hud() -> void:
	mostrar_info()
	hud.titulo(Idioma.t(Niveles.pack), Niveles.actual + 1, Idioma.nivel(datos["nombre"]))
	hud.progreso(Niveles.actual + 1, Niveles.cantidad())
	hud.limpiar()
	ayuda_puesta = false
	# EL MENSAJE DE ABAJO SALE SOLO AL ENTRAR AL NIVEL (NO EN CADA REINTENTO) Y SE VA SOLO.
	# EN LOS TUTORIALES SE QUEDA, PORQUE ES LA LECCIÓN
	var nuevo := intento_de_nivel == 1
	var dura := 0.0 if Niveles.pack.begins_with("tutorial") else 4.5
	if nuevo and datos.get("sin_caida", false):
		hud.mensaje(Idioma.t("llevar_parado"), dura)
	# EL PRIMER NIVEL DE CADA MECÁNICA LA EXPLICA
	if datos.has("mensaje") and (nuevo or dura == 0.0):
		hud.mensaje(Idioma.t(datos["mensaje"]), dura)
	mec.contar_hielo()
	mec.mostrar_tamano()
	# PRISMAS: CUÁNTOS HAY QUE RECOGER
	prismas = 0
	prismas_total = 0
	for k in casillas.values():
		if k.prisma:
			prismas_total += 1
	hud.prismas(0, prismas_total)
	# LO DE LOS PRISMAS SE DICE UNA SOLA VEZ POR PAQUETE (NO EN CADA NIVEL)
	if prismas_total > 0 and not datos.has("mensaje") and nuevo and not _prismas_dicho.has(Niveles.pack):
		_prismas_dicho[Niveles.pack] = true
		hud.mensaje(Idioma.t("msg_prismas_edge" if modo_edge() else "msg_prismas"), dura)
	# CONTRA EL RELOJ: TIEMPO LÍMITE DEL NIVEL. DEBAJO DEL RELOJ, LA MEJOR MARCA
	hud.reloj.limite = float(datos.get("tiempo", 0))
	hud.marca({} if Niveles.pack == "editor" else Progreso.marca(Niveles.pack, Niveles.actual))
	if hud.reloj.limite > 0.0 and nuevo:
		hud.mensaje(Idioma.t("contra_reloj") % [int(hud.reloj.limite) / 60, int(hud.reloj.limite) % 60])

# EL TEXTO SOLO SE CAMBIA CUANDO CAMBIA (CAMBIARLO CADA FRAME GASTA)
func mostrar_info() -> void:
	hud.info(volteos, datos["par"])

# ---------- CADA FRAME ----------

func _process(delta: float) -> void:
	# JUSTO CUANDO PIERDE EL PISO, UN INSTANTE DE CÁMARA LENTA
	if estado != _estado_antes:
		if estado == "caido":
			caidas_nivel += 1
			if not modo_edge():
				caidas.camara_lenta()
		_estado_antes = estado
	# CUMBRES, COMO EN EDGE: AL CAER NO HAY PANTALLA DE DERROTA. EN CUANTO EL CUBO BAJA DEL TABLERO,
	# EL NIVEL VUELVE A EMPEZAR SOLO (ASÍ SE REINTENTA AL TOQUE)
	if estado == "caido" and modo_edge() and not _reiniciando and bloque.position.y < -2.6:
		reiniciar()
	if bloque.apareciendo:
		entrando = maxf(entrando - delta, 0.01)   # EL RELOJ ARRANCA RECIÉN CUANDO EL BLOQUE TOCA EL SUELO
	elif estado == "jugando":
		tiempo += delta   # AL CAERSE O GANAR EL RELOJ SE DETIENE
		controles.cada_frame(delta)
		plataformas.cada_frame(delta)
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

func _unhandled_input(event: InputEvent) -> void:
	var codigo := controles.tecla_de(event)
	if codigo == KEY_NONE:
		return
	quieto = 0.0
	var es_flecha := Controles.TECLAS_DIR.has(codigo)
	# MIENTRAS EL BLOQUE APARECE CAYENDO, LA FLECHA SE GUARDA: SALE APENAS TOCA EL SUELO (SE EMPIEZA A JUGAR AL TOQUE)
	if bloque.apareciendo and es_flecha:
		controles.guardar(Controles.TECLAS_DIR[codigo])
		return
	# MIENTRAS RUEDA, LA FLECHA SE GUARDA PARA CUANDO TERMINE. MIENTRAS PASA ALGO SOLO (UN TOPE, UN EMPUJE, UNA CAÍDA,
	# UN CAMBIO DE TAMAÑO) LA FLECHA SE PIERDE: ASÍ NADA SE EJECUTA TARDE NI DE MÁS
	if en_movimiento():
		if es_flecha and estado == "jugando" and (movimiento.rodando or plataformas.llevando):
			# ENCIMA DE UNA PLATAFORMA QUE ANDA: LA FLECHA ESPERA HASTA QUE LLEGUE A SU CASILLA (AHÍ SE BAJA)
			controles.guardar(Controles.TECLAS_DIR[codigo], plataformas.llevando)
		return
	if es_flecha:
		mover(Controles.TECLAS_DIR[codigo])
		return
	match codigo:
		KEY_R:
			reiniciar()
		KEY_ESCAPE:
			if estado != "saliendo":
				pausa.abrir()
		KEY_SPACE:
			if partido and estado == "jugando":
				partes.cambiar_cubo()
			elif estado == "gano":
				siguiente_nivel()
		KEY_ENTER, KEY_KP_ENTER:
			if estado == "gano":
				siguiente_nivel()

func en_movimiento() -> bool:
	return ocupado or bloque.moviendo or cubos[0].moviendo or cubos[1].moviendo

# ---------- REGLAS BÁSICAS ----------

func mover(dir: Vector2i) -> void:
	if estado != "jugando" or ocupado:
		return
	ocupado = true
	if partido:
		await partes.mover_cubo(dir)
	else:
		await movimiento.mover_bloque(dir)
	ocupado = false

func avanzar_plataformas() -> void:
	plataformas.avanzar()

func firme(c: Vector2i) -> bool:
	return casillas.has(c) and casillas[c].sostiene()

# CUMBRES E IMANES: CUBO QUE SUBE ESCALONES, CÁMARA QUE LO SIGUE Y REAPARICIÓN SIN PANTALLA DE DERROTA
func modo_edge() -> bool:
	return datos.has("alturas")

# LAS CASILLAS QUE DEJA EL BLOQUE SE ROMPEN SI YA NO AGUANTAN MÁS
func soltar(viejas: Array[Vector2i]) -> void:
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

# ---------- FINAL ----------

func ganar() -> void:
	estado = "gano"
	# EL BLOQUE ENTRA AL HOYO Y LA META SE PONE VERDE. LAS ESTRELLAS SALEN EN LA PANTALLA DE VICTORIA
	if modo_edge():
		bloque.entrar_meta()
	else:
		bloque.hundir(2.6, 0.6)
	(casillas[meta] as Casilla).celebrar()
	# LA CÁMARA SE ACERCA UN POCO A LA META PARA CELEBRAR
	camara.asomarse(Vector3(meta.x + 0.5, 0.0, meta.y + 0.5), 0.45)
	var par: int = datos["par"]
	var estrellas := 1
	if volteos <= par:
		estrellas = 3
	elif volteos <= par * 1.5:
		estrellas = 2
	# CUMBRES: LOS PRISMAS SON OPCIONALES. SI FALTA ALGUNO, COMO MUCHO 2 ESTRELLAS; SI FALTA MÁS DE LA MITAD, 1
	if modo_edge() and prismas < prismas_total:
		estrellas = mini(estrellas, 2 if prismas * 2 >= prismas_total else 1)
	var marca_antes := {} if Niveles.pack == "editor" else Progreso.marca(Niveles.pack, Niveles.actual)
	if Niveles.pack == "editor":
		# PROBANDO UN NIVEL PROPIO: QUEDA ANOTADO QUE SU AUTOR LO GANÓ Y EN CUÁNTOS MOVIMIENTOS
		if MisNiveles.ganado == 0 or volteos < MisNiveles.ganado:
			MisNiveles.ganado = volteos
		estrellas = 3
	else:
		Progreso.guardar(Niveles.pack, Niveles.actual, estrellas)
		Progreso.guardar_orbes(Niveles.pack, Niveles.actual, prismas)
		record = Progreso.guardar_marca(Niveles.pack, Niveles.actual, volteos, tiempo)
	hud.victoria.mostrar(estrellas, volteos, tiempo, marca_antes, record, par, caidas_nivel, int(datos.get("esperas", 0)))

func siguiente_nivel() -> void:
	if _reiniciando:
		return
	Niveles.actual += 1
	if Niveles.actual >= Niveles.cantidad():
		Niveles.actual = 0
		_ir_al_menu()
		return
	# PASA AL SIGUIENTE CON EL MISMO OSCURECER SUAVE DEL REINICIO
	_reiniciando = true
	await fundido.oscurecer()
	cargar_nivel()
	_reiniciando = false

func _ir_al_menu() -> void:
	caidas.tiempo_normal()
	estado = "saliendo"
	Niveles.volver_a_niveles = true   # EL MENÚ ABRE LA LISTA DE NIVELES DE ESTE MODO
	await fundido.oscurecer()
	get_tree().paused = false
	# DESDE UNA PRUEBA DEL MODO CREATIVO SE VUELVE AL EDITOR
	get_tree().change_scene_to_file("res://escenas/editor.tscn" if Niveles.pack == "editor" else "res://escenas/menu.tscn")

func _exit_tree() -> void:
	Engine.time_scale = 1.0
