class_name Presentacion
extends RefCounted

# PRESENTACIÓN: COMO UN TUTORIAL QUE NO ESTORBA. EL JUEGO SE DETIENE UN INSTANTE (CÁMARA SUPERLENTA), LA CÁMARA
# SE ACERCA A LO IMPORTANTE Y LO DICE EN GRANDE. LUEGO VUELVE TODO SOLO.
#   LA PRIMERA VEZ QUE SE JUEGA UN NIVEL: LA CÁMARA VA AL HOYO ("¡LLEGA AL HOYO!") Y VUELVE AL CUBO.
#   PASILLOS QUE SE ROMPEN (PRIMERA VEZ EN ESE NIVEL): SE DETIENE ANTES DE ENTRAR, ENFOCA EL PASILLO Y DICE
#     "¡MANTÉN S!". SIGUE CUANDO PULSAS ESA FLECHA (Y SI LA MANTIENES, CORRES). SI YA LA VENÍAS MANTENIENDO, NO PARA
#   CADA COSA NUEVA (EMPUJADOR, PLATAFORMA, CUBO OSCURO, INTERRUPTOR, IMÁN, HIELO, PORTAL...) LA PRIMERA VEZ QUE
#     LA TIENES AL LADO EN TODO EL JUEGO: SE DETIENE, LA ENFOCA Y LA EXPLICA EN DOS O TRES PALABRAS
# CUALQUIER TECLA SALTA LA PAUSA. LO VISTO SE GUARDA EN EL PROGRESO (SE BORRA AL REINICIAR EL PROGRESO)

const LENTO := 0.03          # EL TIEMPO DEL JUEGO DURANTE LA PAUSA (CASI QUIETO)
const DURA := 1.7            # SEGUNDOS (REALES) QUE DURA UNA PAUSA QUE NO ESPERA TECLA
const ZOOM := 0.95           # CUÁNTO SE ACERCA LA CÁMARA (1 = COMO AL CAER)
# QUÉ COSAS SE PRESENTAN (TIPO DE CASILLA -> TEXTO) Y A CUÁNTAS CASILLAS DEL CUBO
const COSAS := {
	"J": "pres_J", "O": "pres_O", "X": "pres_X", "U": "pres_U", "F": "pres_F", "H": "pres_H", "G": "pres_G",
	"R": "pres_R", "W": "pres_W", "C": "pres_C", "D": "pres_D", "E": "pres_E", "T": "pres_T", "Y": "pres_Y", "Q": "pres_Q",
}

var j: Juego
var activa := false          # HAY UNA PAUSA EN CURSO
var primera := false         # ESTE NIVEL SE JUEGA POR PRIMERA VEZ
var _nivel := ""
var _vistos := {}            # LO YA PRESENTADO EN ESTE NIVEL (SE MANTIENE AL CAERSE Y REINTENTAR)
var _espera := Vector2i.ZERO # LA PAUSA TERMINA AL PULSAR ESTA FLECHA (ZERO = CUALQUIER TECLA, O AL ACABAR EL TIEMPO)
var _fin := false

func _init(juego: Juego) -> void:
	j = juego

# AL CARGAR UN NIVEL. AL REINTENTAR EL MISMO NIVEL NO SE VUELVE A PRESENTAR LO QUE YA SE VIO
func preparar() -> void:
	terminar()
	var clave := Niveles.pack + "|" + str(j.datos.get("nombre", Niveles.actual))
	if clave == _nivel:
		return
	_nivel = clave
	_vistos.clear()
	primera = Opciones.activa("presentacion") and not Progreso.visto(Niveles.pack, Niveles.actual) and Niveles.pack != "editor"
	Progreso.marcar_visto(Niveles.pack, Niveles.actual)
	if primera:
		_intro()

# EL HOYO: APENAS EL BLOQUE TOCA EL SUELO
func _intro() -> void:
	var nivel := _nivel
	# ESPERA A QUE EL NIVEL ESTÉ ARMADO Y EL BLOQUE TOQUE EL SUELO
	while is_instance_valid(j) and _nivel == nivel and (j.entrando >= 90.0 or j.bloque.apareciendo):
		await j.get_tree().process_frame
	if not is_instance_valid(j) or _nivel != nivel:
		return
	await j.get_tree().create_timer(0.15).timeout
	if j.estado != "jugando" or _vistos.has("meta") or not j.casillas.has(j.meta):
		return
	_vistos["meta"] = true
	await _pausa(_punto(j.meta), Idioma.t("pres_meta"), Vector2i.ZERO)

# CADA VEZ QUE EL BLOQUE QUEDA QUIETO: ¿HAY ALGO PARA PRESENTAR AL LADO?
func revisar() -> void:
	if activa or j.estado != "jugando" or not Opciones.activa("presentacion"):
		return
	var b := j.bloque
	var celdas: Array[Vector2i] = b.celdas()
	# 1. PASILLO QUE SE ROMPE ADELANTE (PRIMERA VEZ EN ESTE NIVEL)
	if primera and j.modo_edge() and not _vistos.has("correr"):
		var c := Vector2i(b.bx, b.bz)
		for d: Vector2i in Destrezas.TECLA:
			var n := 0
			while _tipo(c + d * (n + 1)) == "Q":
				n += 1
			if n >= 3:
				_vistos["correr"] = true
				Progreso.aprender("Q")
				if j.controles.direccion_sostenida() == d:
					return   # YA LA VIENE MANTENIENDO: QUE CORRA SIN PARAR
				await _pausa(_punto(c + d * mini(n, 3)), Idioma.t("mantener") % Destrezas.TECLA[d], d)
				return
	# 2. COSAS NUEVAS AL LADO (LA PRIMERA VEZ EN TODO EL JUEGO)
	var cerca: Array[Vector2i] = []
	for c in celdas:
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not cerca.has(c + d):
				cerca.append(c + d)
	for c in cerca:
		var t := _tipo(c)
		if COSAS.has(t) and not Progreso.aprendido(t):
			Progreso.aprender(t)
			await _pausa(_punto(c), Idioma.t(COSAS[t]), Vector2i.ZERO)
			return
	# PLATAFORMAS Y CUBOS OSCUROS (A DOS CASILLAS)
	if not Progreso.aprendido("movil"):
		for m in j.plataformas.lista:
			for r: Vector2i in m["ruta"]:
				if _cerca(celdas, r, 2):
					Progreso.aprender("movil")
					await _pausa((m["casilla"] as Node3D).global_position, Idioma.t("pres_movil"), Vector2i.ZERO)
					return
	if not Progreso.aprendido("oscuro"):
		for o in j.des.oscuros:
			if _cerca(celdas, o.celda, 2):
				Progreso.aprender("oscuro")
				await _pausa(o.global_position, Idioma.t("pres_oscuro"), Vector2i.ZERO)
				return

func _cerca(celdas: Array[Vector2i], p: Vector2i, r: int) -> bool:
	for c in celdas:
		if absi(c.x - p.x) <= r and absi(c.y - p.y) <= r:
			return true
	return false

func _tipo(c: Vector2i) -> String:
	var k: Casilla = j.casillas.get(c)
	return k.tipo if k != null and not k.roto else ""

func _punto(c: Vector2i) -> Vector3:
	var k: Casilla = j.casillas.get(c)
	if k == null:
		return Vector3(c.x + 0.5, 0.0, c.y + 0.5)
	return k.global_position + Vector3(0, float(k.altura) * 0.6 if j.modo_edge() else 0.0, 0)

# LA PAUSA: CASI QUIETO, LA CÁMARA SE ACERCA, EL TEXTO EN GRANDE. TERMINA AL PULSAR LA FLECHA ESPERADA
# (O CUALQUIER TECLA, O AL ACABAR EL TIEMPO SI NO ESPERA NINGUNA)
func _pausa(punto: Vector3, texto: String, espera: Vector2i) -> void:
	activa = true
	_fin = false
	_espera = espera
	var nivel := _nivel
	j.caidas.tiempo_normal()
	Engine.time_scale = LENTO
	j.camara.asomarse(punto, ZOOM, true, 1.0, 0.55)
	j.hud.grande(texto.to_upper())
	j.sonidos.tocar("interruptor", 0.6)
	var t0 := Time.get_ticks_msec()
	while not _fin and is_instance_valid(j) and _nivel == nivel and j.estado == "jugando":
		await j.get_tree().create_timer(0.03, true, false, true).timeout
		if espera == Vector2i.ZERO and Time.get_ticks_msec() - t0 > DURA * 1000.0:
			break
	terminar()

# VUELVE TODO A LA NORMALIDAD (LA CÁMARA SE ALEJA SUAVE)
func terminar() -> void:
	if not activa:
		return
	activa = false
	_fin = true
	Engine.time_scale = 1.0
	if is_instance_valid(j):
		j.camara.asomarse(j.camara.centro, 0.0, true, 0.6, 0.6)
		if _espera == Vector2i.ZERO:
			j.hud.grande("")

# UNA TECLA DURANTE LA PAUSA. DEVUELVE true SI LA TECLA SE QUEDA AQUÍ (NO MUEVE NADA)
func tecla(codigo: Key) -> bool:
	if not activa:
		return false
	var dir: Vector2i = Controles.TECLAS_DIR.get(codigo, Vector2i.ZERO)
	if _espera != Vector2i.ZERO:
		if dir == _espera:
			terminar()
			return false   # ESA FLECHA SÍ MUEVE: ARRANCA A CORRER
		if codigo == KEY_ESCAPE or codigo == KEY_R:
			terminar()
			return false
		return true
	terminar()
	return not (codigo == KEY_ESCAPE or codigo == KEY_R)
