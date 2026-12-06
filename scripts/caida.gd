class_name Caida
extends RefCounted

# CAÍDA CON FÍSICA SENCILLA, COMO EN BLOXORZ:
# 1. SI QUEDA APOYADO EN UN BORDE, SE VUELCA SOBRE ÉL Y LA GRAVEDAD LO HACE GIRAR CADA VEZ MÁS RÁPIDO
# 2. CUANDO YA PASÓ EL BORDE, SE SUELTA Y VUELA CON EL IMPULSO QUE TRAÍA, SIGUIENDO EL GIRO
# 3. AL ENTRAR AL AGUA SE ZAMBULLE, VUELVE A SALIR (EL HIELO FLOTA), SE MECE Y QUEDA FLOTANDO ACOSTADO
# EL DUEÑO (BLOQUE O CUBO) LLAMA paso() CADA FRAME; CUANDO listo SE PONE EN true, YA PUEDE SALIR EL AVISO
# EN EL AIRE NO ATRAVIESA LAS CASILLAS: SI UNA ESQUINA SE METE EN UNA, LO EMPUJA HACIA AFUERA

const GRAVEDAD := 22.0
const AGUA := -5.0           # EL TABLERO FLOTA ALTO SOBRE EL AGUA: ASÍ LA CAÍDA SE VE LARGA
const SUELTA := PI / 3.0     # AL VOLCARSE SOBRE UN BORDE, A LOS 60 GRADOS SE SUELTA Y SIGUE GIRANDO EN EL AIRE
const TIEMPO_EN_AGUA := 0.9     # A LOS 0.9 s DEL CHAPUZÓN SALE EL AVISO (EL BLOQUE SIGUE FLOTANDO)
const FLOTA := 0.6              # QUÉ PARTE DEL HIELO QUEDA BAJO EL AGUA CUANDO YA FLOTA QUIETO
const PISO_ARRIBA := 0.0      # LAS CASILLAS VAN DE y = -0.3 A y = 0
const PISO_ABAJO := -0.3
const MARGEN := 0.02          # LA CASILLA MIDE 0.96, NO 1
const NINGUNA := Vector2i(-99999, -99999)

var cuerpo: Node3D
var medio: Vector3            # MITAD DEL TAMAÑO DEL CUERPO EN SUS EJES (EL BLOQUE: 0.5, 1, 0.5)
var pivote := Vector3.ZERO
var volcando := false
var eje := Vector3.FORWARD    # ALREDEDOR DE QUÉ GIRA
var giro := 0.0               # VELOCIDAD DE GIRO EN RADIANES POR SEGUNDO
var _girado := 0.0            # CUÁNTO LLEVA GIRADO SOBRE EL BORDE
var atascado := false         # SE TRABÓ CONTRA OTRA CASILLA AL VOLCARSE (UN HUECO MÁS ANGOSTO QUE EL BLOQUE)
var al_atascarse: Callable
var _t_atasco := 0.0
var listo := false            # YA TERMINÓ LO IMPORTANTE (CHAPUZÓN O TRABA): EL JUEGO PUEDE AVISAR
var vel := Vector3.ZERO       # VELOCIDAD CUANDO YA VA EN EL AIRE
var al_tocar_agua: Callable
var solido: Callable          # (Vector2i) -> bool: SI ESA CASILLA SIGUE EN PIE. LO PONE EL JUEGO
var tope: Callable            # (Vector2i) -> float: A QUÉ ALTURA LLEGA ESA CASILLA (CUMBRES: LAS COLUMNAS Y TORRES)
var trabarse := true          # false: SI AL VOLCARSE CHOCA CON UNA COLUMNA, SE SUELTA Y CAE PEGADO A ELLA (NO LA ATRAVIESA)

func _arriba(c: Vector2i) -> float:
	return float(tope.call(c)) if tope.is_valid() else PISO_ARRIBA
var _en_agua := false
var _t_agua := 0.0

func _init(c: Node3D, mitad: Vector3) -> void:
	cuerpo = c
	medio = mitad

# SE VUELCA SOBRE UN BORDE. giro_inicial: CON CUÁNTA VELOCIDAD ARRANCA (SI VENÍA RODANDO, MÁS)
func desde_borde(punto: Vector3, hacia: Vector3, giro_inicial: float) -> void:
	volcando = true
	pivote = punto
	eje = Vector3.UP.cross(hacia).normalized()
	giro = giro_inicial

# EL VOLTEO YA LO INCLINÓ ESTE ÁNGULO ANTES DE PASARLE EL CONTROL A LA FÍSICA
func ya_girado(angulo: float) -> void:
	_girado = angulo

# NO HAY NADA DEBAJO: SALE YA EN EL AIRE CON EL IMPULSO QUE TRAÍA
func en_el_aire(hacia: Vector3, velocidad: float, giro_inicial: float) -> void:
	volcando = false
	vel = hacia * velocidad
	if hacia.length() > 0.01:
		eje = Vector3.UP.cross(hacia).normalized()
	giro = giro_inicial

func paso(delta: float) -> void:
	# TRABADO: SE QUEDA QUIETO Y AL RATO SALE EL AVISO (EL BLOQUE QUEDA AHÍ, NO SE VA AL AGUA)
	if atascado:
		_t_atasco += delta
		listo = _t_atasco >= 0.8
		return
	if _en_agua:
		_flotar(delta)
		return
	if volcando:
		_volcar(delta)
	else:
		_volar(delta)
	if _punto_mas_bajo() < AGUA:
		_en_agua = true
		if al_tocar_agua.is_valid():
			al_tocar_agua.call(Vector3(cuerpo.position.x, AGUA + 0.05, cuerpo.position.z))

# GIRA SOBRE EL BORDE. LA GRAVEDAD EMPUJA MÁS MIENTRAS MÁS INCLINADO ESTÁ (COMO UN PALO QUE SE CAE)
func _volcar(delta: float) -> void:
	var r := cuerpo.position - pivote
	var empuje := r.cross(Vector3(0, -GRAVEDAD, 0)).dot(eje)
	giro += empuje / (4.0 / 3.0 * r.length_squared()) * delta
	var antes := cuerpo.transform
	_girar_alrededor(pivote, giro * delta)
	# SI AL VOLCARSE CHOCA CON OTRA CASILLA (EL HUECO ES MÁS ANGOSTO QUE EL BLOQUE), SE TRABA AHÍ
	if solido.is_valid() and _choque() != NINGUNA:
		cuerpo.transform = antes
		if not trabarse:
			# CHOCÓ CON UNA COLUMNA: DEJA DE GIRAR SOBRE EL BORDE Y CAE ROZÁNDOLA, SIN METERSE
			volcando = false
			vel = Vector3(0.0, -0.5, 0.0)
			giro *= 0.3
			return
		atascado = true
		giro = 0.0
		if al_atascarse.is_valid():
			al_atascarse.call()
		return
	_girado += giro * delta
	# A LOS 60 GRADOS SE SUELTA DEL BORDE Y SIGUE CON LA VELOCIDAD Y EL GIRO QUE LLEVABA:
	# ASÍ DA LA VUELTA EN EL AIRE LEJOS DEL BORDE (SI SE SOLTARA MÁS TARDE, BAJARÍA PEGADO A LA PARED)
	r = cuerpo.position - pivote
	if r.y <= 0.0 or _girado >= SUELTA:
		volcando = false
		vel = (eje * giro).cross(r)

# EN EL AIRE: CAE CON GRAVEDAD Y SIGUE GIRANDO. EN EL AGUA EL GIRO Y LA VELOCIDAD SE FRENAN
func _volar(delta: float) -> void:
	vel.y -= GRAVEDAD * delta
	cuerpo.position += vel * delta
	_girar_alrededor(cuerpo.position, giro * delta)
	# MIENTRAS ALGUNA PARTE ESTÉ A LA ALTURA DE LAS CASILLAS PUEDE CHOCAR CON ELLAS (AUNQUE YA TOQUE EL AGUA)
	if _punto_mas_alto() > PISO_ABAJO:
		_no_traspasar()

# SI ALGUNA ESQUINA O BORDE DEL CUERPO ESTÁ DENTRO DE UNA CASILLA (O UNA CASILLA DENTRO DEL CUERPO),
# LO EMPUJA DE A POQUITO HACIA AFUERA DE ESA CASILLA, LE QUITA LA VELOCIDAD QUE LO METÍA, FRENA EL GIRO
# Y LO ENDEREZA UN POCO (ASÍ, SI CAE POR UN HUECO, NO SE QUEDA ATRAVESADO)
func _no_traspasar() -> void:
	if not solido.is_valid():
		return
	for i in 12:
		var c := _choque()
		if c == NINGUNA:
			return
		var afuera := Vector3(cuerpo.position.x - (c.x + 0.5), 0.0, cuerpo.position.z - (c.y + 0.5))
		if afuera.length() < 0.001:
			afuera = Vector3(vel.x, 0.0, vel.z)
		if afuera.length() < 0.001:
			return
		afuera = afuera.normalized()
		cuerpo.position += afuera * 0.03
		var metiendo := vel.dot(-afuera)
		if metiendo > 0.0:
			vel += afuera * metiendo
		giro *= 0.7
		_enderezar(0.15)

# EN EL AGUA: EL HIELO FLOTA. MIENTRAS MÁS HUNDIDO, MÁS LO EMPUJA EL AGUA HACIA ARRIBA;
# EL AGUA FRENA EL MOVIMIENTO Y EL GIRO, Y POCO A POCO LO DEJA ACOSTADO, MECIÉNDOSE CON LAS OLAS
func _flotar(delta: float) -> void:
	_t_agua += delta
	listo = _t_agua >= TIEMPO_EN_AGUA
	var abajo := _punto_mas_bajo()
	var arriba := _punto_mas_alto()
	var hundido := clampf((AGUA - abajo) / maxf(arriba - abajo, 0.01), 0.0, 1.0)
	vel.y += (GRAVEDAD * hundido / FLOTA - GRAVEDAD) * delta
	vel.y += sin(_t_agua * 2.0) * 0.25 * delta   # OLITAS
	if hundido > 0.0:
		vel.y *= exp(-3.5 * delta)
	var freno := exp(-1.5 * delta)
	vel.x *= freno
	vel.z *= freno
	giro *= exp(-3.0 * delta)
	cuerpo.position += vel * delta
	_girar_alrededor(cuerpo.position, giro * delta)
	if hundido > 0.0:
		cuerpo.basis = cuerpo.basis.orthonormalized().slerp(_acostado(), 1.0 - exp(-2.5 * delta))

# LA POSICIÓN ACOSTADA (ALINEADA CON EL TABLERO) MÁS CERCANA. EL LADO LARGO QUEDA HORIZONTAL
func _acostado() -> Basis:
	var b := cuerpo.basis.orthonormalized()
	var cols := [b.x, b.y, b.z]
	var ejes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var largo := 1 if medio.y > medio.x + 0.01 else -1
	var orden := [1, 0, 2] if largo == 1 else [0, 1, 2]
	var usados := []
	var res := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for j in orden:
		var col: Vector3 = cols[j]
		var mejor := -1
		for k in 3:
			if usados.has(k) or (j == largo and k == 1):
				continue
			if mejor == -1 or absf(col[k]) > absf(col[mejor]):
				mejor = k
		usados.append(mejor)
		var signo := 1.0 if col[mejor] >= 0.0 else -1.0
		res[j] = ejes[mejor] * signo
	var c0: Vector3 = res[0]
	var c1: Vector3 = res[1]
	var c2: Vector3 = res[2]
	var d := Basis(c0, c1, c2)
	if d.determinant() < 0.0:
		var ultimo: int = orden[2]
		res[ultimo] = -(res[ultimo] as Vector3)
		c0 = res[0]
		c1 = res[1]
		c2 = res[2]
		d = Basis(c0, c1, c2)
	return d

# GIRA EL CUERPO UN POCO HACIA LA POSICIÓN DERECHA (ALINEADA CON EL TABLERO) MÁS CERCANA
func _enderezar(cuanto: float) -> void:
	var b := cuerpo.basis.orthonormalized()
	var ejes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var usados := []
	var columnas := []
	for col in [b.x, b.y, b.z]:
		var mejor := -1
		for k in 3:
			if usados.has(k):
				continue
			if mejor == -1 or absf(col[k]) > absf(col[mejor]):
				mejor = k
		usados.append(mejor)
		columnas.append(ejes[mejor] * signf(col[mejor]))
	var c0: Vector3 = columnas[0]
	var c1: Vector3 = columnas[1]
	var c2: Vector3 = columnas[2]
	var destino := Basis(c0, c1, c2)
	if destino.determinant() < 0.0:
		destino.z = -destino.z
	cuerpo.basis = b.slerp(destino, cuanto)

# LA CASILLA CON LA QUE CHOCA, O NINGUNA
func _choque() -> Vector2i:
	var b := cuerpo.basis
	var pos := cuerpo.position
	# PUNTOS REPARTIDOS SOBRE LAS CARAS DEL CUERPO
	var pasos := [-1.0, -0.5, 0.0, 0.5, 1.0]
	for sx in pasos:
		for sy in pasos:
			for sz in pasos:
				if absf(sx) < 1.0 and absf(sy) < 1.0 and absf(sz) < 1.0:
					continue
				var p: Vector3 = pos + b.x * (medio.x * sx) + b.y * (medio.y * sy) + b.z * (medio.z * sz)
				# LA CASILLA MIDE 0.96: SE DEJA UN MARGEN DE 0.02 POR LADO
				var c := Vector2i(floori(p.x), floori(p.z))
				if p.y > PISO_ABAJO and solido.call(c) and p.y < _arriba(c) - 0.01:
					var fx := p.x - c.x
					var fz := p.z - c.y
					if fx > MARGEN and fx < 1.0 - MARGEN and fz > MARGEN and fz < 1.0 - MARGEN:
						return c
	# LOS BORDES DE ARRIBA DE LAS CASILLAS CERCANAS, POR SI UNO SE METE EN UNA CARA DEL CUERPO
	var cx := floori(pos.x)
	var cz := floori(pos.z)
	var inversa := b.transposed()
	for x in range(cx - 2, cx + 3):
		for z in range(cz - 2, cz + 3):
			var c := Vector2i(x, z)
			if not solido.call(c):
				continue
			var a := MARGEN
			var d := 1.0 - MARGEN
			# ESQUINAS Y MITADES DE LOS BORDES DE LA CASILLA, DESDE ARRIBA HASTA ABAJO (LAS COLUMNAS SON ALTAS)
			var techo := _arriba(c)
			var alturas: Array[float] = []
			var y0 := techo
			while y0 > PISO_ABAJO:
				alturas.append(y0)
				y0 -= 0.4
			alturas.append(PISO_ABAJO)
			for y in alturas:
				for q in [Vector3(x + a, y, z + a), Vector3(x + d, y, z + a), Vector3(x + a, y, z + d), Vector3(x + d, y, z + d),
						Vector3(x + 0.5, y, z + a), Vector3(x + 0.5, y, z + d), Vector3(x + a, y, z + 0.5), Vector3(x + d, y, z + 0.5)]:
					var local: Vector3 = inversa * (q - pos)
					if absf(local.x) < medio.x - 0.01 and absf(local.y) < medio.y - 0.01 and absf(local.z) < medio.z - 0.01:
						return c
	return NINGUNA

func _girar_alrededor(punto: Vector3, angulo: float) -> void:
	var b := Basis(eje, angulo)
	cuerpo.position = punto + b * (cuerpo.position - punto)
	cuerpo.basis = (b * cuerpo.basis).orthonormalized()

# LA PARTE MÁS ALTA DEL CUERPO
func _punto_mas_alto() -> float:
	var b := cuerpo.basis
	return cuerpo.position.y + absf(b.x.y) * medio.x + absf(b.y.y) * medio.y + absf(b.z.y) * medio.z

# CUÁNTO BAJA LA PARTE MÁS BAJA DEL CUERPO SEGÚN CÓMO ESTÉ GIRADO
func _punto_mas_bajo() -> float:
	var b := cuerpo.basis
	return cuerpo.position.y - absf(b.x.y) * medio.x - absf(b.y.y) * medio.y - absf(b.z.y) * medio.z
