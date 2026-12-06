class_name Partido
extends RefCounted

# EL BLOQUE PARTIDO EN DOS CUBOS (CASILLA T). ESPACIO CAMBIA DE CUBO; SI QUEDAN LADO A LADO SE JUNTAN OTRA VEZ

var j: Juego

func _init(juego: Juego) -> void:
	j = juego

# PARADO SOBRE T: EL BLOQUE SE PARTE Y CADA MITAD CAE EN SU CASILLA
func partir(t: Vector2i) -> void:
	j.partido = true
	j.bloque.hide()
	var destinos: Array = j.partir[t]
	for i in 2:
		j.cubos[i].colocar(destinos[i])
		j.cubos[i].aparecer()
	j.activo = 0
	marcar_activo()
	j.sonidos.tocar("volteo", 1.6)
	j.hud.ayuda(Idioma.t("espacio_cubo"))

func cambiar_cubo() -> void:
	j.activo = 1 - j.activo
	marcar_activo()
	j.sonidos.tocar("interruptor", 1.4)

func marcar_activo() -> void:
	for i in 2:
		j.cubos[i].marcar(i == j.activo)

# UN CUBO RUEDA UNA CASILLA. NO PISA PAREDES NI AL OTRO CUBO.
# ES LIVIANO: ACTIVA LOS INTERRUPTORES SUAVES (O) PERO NO LOS PESADOS (X)
func mover_cubo(dir: Vector2i) -> void:
	var cubo: Cubo = j.cubos[j.activo]
	var otro: Cubo = j.cubos[1 - j.activo]
	var destino := cubo.celda + dir
	if destino == otro.celda:
		return
	if j.casillas.has(destino) and j.casillas[destino].tipo == "P":
		j.camara.sacudir(0.02)
		j.sonidos.tocar("golpe", 0.6)
		return
	var cae := not j.firme(destino)
	var vieja: Array[Vector2i] = [cubo.celda]
	j.volteos += 1
	j.mostrar_info()
	j.sonidos.tocar("volteo", randf_range(1.2, 1.4))
	await cubo.rodar(dir)
	j.soltar(vieja)
	if cae:
		j.estado = "caido"
		# SI DEL OTRO LADO DEL HUECO HAY HIELO, CAE DERECHO; SI NO, CON EL IMPULSO QUE TRAÍA
		cubo.caer(Vector3.ZERO if j.firme(destino + dir) else Vector3(dir.x, 0, dir.y))
		return
	var k: Casilla = j.casillas[destino]
	k.aterrizar()
	j.camara.sacudir(0.015)
	if (k.tipo == "H" or k.tipo == "G") and k.restantes() <= 1:
		j.sonidos.tocar("grieta", randf_range(1.1, 1.25))
	else:
		j.sonidos.tocar("golpe", randf_range(1.2, 1.35))
	var pisada: Array[Vector2i] = [destino]
	j.mec.recoger_prismas(pisada)
	j.mec.pisar_interruptores(pisada, false)
	# UN PUENTE PUDO CERRARSE DEBAJO DE ALGUNO DE LOS DOS
	for c: Cubo in j.cubos:
		if not j.firme(c.celda):
			j.estado = "caido"
			c.caer()
			return
	var d := destino - otro.celda
	if absi(d.x) + absi(d.y) == 1:
		juntar()

# QUEDARON LADO A LADO: VUELVEN A SER UN BLOQUE ACOSTADO
func juntar() -> void:
	var a: Vector2i = j.cubos[0].celda
	var b: Vector2i = j.cubos[1].celda
	var orientacion := "X" if a.y == b.y else "Z"
	for cubo: Cubo in j.cubos:
		cubo.ocultar()
	j.partido = false
	j.hud.ayuda("")
	j.bloque.colocar(mini(a.x, b.x), mini(a.y, b.y), orientacion)
	j.bloque.aplastar()
	j.sonidos.tocar("golpe", 0.8)
	j.sonidos.tocar("interruptor", 0.8)
	j.camara.sacudir(0.04)
	j.mec.avisar_grietas()
