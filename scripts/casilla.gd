class_name Casilla
extends Node3D
 
# Una casilla del tablero: nieve, hielo, hielo agrietado o hoyo meta.
# La malla (Malla) y las grietas (Grieta) están en la escena casilla.tscn.
# Los tres materiales se escogen en el Inspector.
# EXTENSIÓN: O INTERRUPTOR SUAVE, X INTERRUPTOR PESADO, B PUENTE, T PARTE EL BLOQUE EN DOS
# A PUENTE QUE EMPIEZA ABIERTO (EL INTERRUPTOR LO PUEDE HUNDIR)
# F FRÁGIL (NARANJA): AGUANTA EL BLOQUE ACOSTADO, PERO SI SE PARA ENCIMA SE DESPLOMA
# PRUEBAS IAN: R HIELO RESBALOSO, W PORTAL, C PINTURA, K PUERTA DE COLOR
# D BRASA (DERRITE EL BLOQUE: PIERDE UNA CASILLA DE LARGO), E ESCARCHA (LO CONGELA: GANA UNA)
# Y PRISMA (COMO EN EDGE): UN CUBITO DE LUZ FLOTANDO SOBRE LA NIEVE; HAY QUE RECOGERLOS TODOS
 
@export var mat_nieve: Material
@export var mat_hielo: Material
@export var mat_meta: Material
@export var mat_pared: Material
 
var tipo := "N"
var altura := 0          # CUMBRES (EDGE): CUÁNTO SOBRESALE DEL PISO (0 A 3). EL BLOQUE SUBE DE A UN ESCALÓN
var golpes := 0          # cuántas veces ha aterrizado el bloque encima
var roto := false
var abierto := true      # SOLO PARA PUENTES (B): EMPIEZAN CERRADOS
var _y := 0.0            # ALTURA NORMAL DE LA CASILLA
var _adorno: Node3D      # EL DIBUJO DE ENCIMA (INTERRUPTOR O PARTIDOR)
var color := ""          # PINTURA (C) Y PUERTA (K): DE QUÉ COLOR SON
var puerta_abierta := false
var _puerta: MeshInstance3D

# LOS COLORES DE LA PINTURA, LAS PUERTAS Y EL BLOQUE PINTADO
const COLORES := {
	"rojo": Color(0.95, 0.3, 0.3),
	"amarillo": Color(1.0, 0.82, 0.25),
	"verde": Color(0.35, 0.85, 0.4),
	"morado": Color(0.7, 0.45, 0.95),
}
 
@onready var malla: MeshInstance3D = $Malla
@onready var grieta: Node3D = $Grieta
var _latido: Tween
var _cede: Tween
 
const TAM := Vector3(0.96, 0.3, 0.96)

func configurar(t: String) -> void:
	tipo = t
	_y = position.y
	# PLACA CON LAS ARISTAS BISELADAS (bisel.gd): ATRAPA LA LUZ EN LOS BORDES
	malla.mesh = Bisel.caja(TAM, 0.045)
	if tipo == "B" or tipo == "A":
		_hacer_puente()
		abierto = tipo == "A"
	elif tipo == "O" or tipo == "X" or tipo == "T":
		malla.material_override = mat_nieve
		_hacer_adorno()
	if tipo == "F":
		_hacer_fragil()
	elif tipo == "M":
		_latir()
	elif tipo == "H" or tipo == "G":
		malla.material_override = mat_hielo
	elif tipo == "B" or tipo == "A" or tipo == "O" or tipo == "X" or tipo == "T":
		pass   # YA SE ARMARON ARRIBA
	elif tipo == "D" or tipo == "E":
		malla.material_override = mat_nieve
		_hacer_brasa_o_escarcha()
	elif tipo == "R":
		_hacer_resbaloso()
	elif tipo == "W":
		malla.material_override = mat_nieve
		_hacer_portal()
	elif tipo == "C" or tipo == "K":
		malla.material_override = mat_nieve   # EL COLOR SE PONE DESPUÉS CON poner_color()
	elif tipo == "Y":
		malla.material_override = mat_nieve
		_hacer_prisma()
	elif tipo == "U":
		# IMÁN: COLUMNA MORADA; EL CUBO SE PEGA A SUS COSTADOS EN VEZ DE CAER
		malla.material_override = _mat_iman()
	elif tipo == "Q":
		# QUEBRADIZA: NARANJA ROJIZA; SE CAE CUANDO EL CUBO SE BAJA DE ELLA
		malla.material_override = _mat_tinte("Q", Color(1.0, 0.62, 0.45), Color(0.95, 0.45, 0.32), Color(0.6, 0.2, 0.18))
	elif tipo == "J" or tipo == "V" or tipo == "Z" or tipo == "L":
		_hacer_destreza()
	elif tipo == "P":
		# PARED ALTA QUE NO SE PUEDE PASAR
		malla.mesh = Bisel.caja(Vector3(0.96, 1.6, 0.96), 0.06)
		malla.position.y = 0.65
		malla.material_override = mat_pared
	else:
		malla.material_override = mat_nieve
	actualizar()
	Casilla.al_tablero(self)

static var _iman: ShaderMaterial
func _mat_iman() -> Material:
	if _iman == null and mat_nieve is ShaderMaterial:
		_iman = (mat_nieve as ShaderMaterial).duplicate() as ShaderMaterial
		# MORADO ENTERO, ARRIBA Y A LOS LADOS: SE RECONOCE DE UN VISTAZO
		_iman.set_shader_parameter("color_cara", Color(0.68, 0.5, 1.0))
		_iman.set_shader_parameter("color_lado", Color(0.6, 0.4, 1.0))
		_iman.set_shader_parameter("color_fondo", Color(0.36, 0.18, 0.78))
		_iman.set_shader_parameter("luz_propia", 0.12)
		_iman.set_shader_parameter("escarcha", 0.0)
	return _iman if _iman else mat_nieve

static var _mats_altos := {}   # NIEVE Y HIELO MÁS ALTOS, UNO POR ALTURA (EL CANTO SE DEGRADA EN TODO EL ALTO)

# CUMBRES: LA PLACA SE VUELVE UNA COLUMNA DE «altura» MÁS DE ALTO Y TODO LO DE ENCIMA SUBE CON ELLA
func elevar(h: int) -> void:
	altura = h
	if h <= 0:
		return
	var alto := TAM.y + h
	if tipo == "P":
		malla.mesh = Bisel.caja(Vector3(0.96, 1.6 + h, 0.96), 0.06)
		malla.position.y = 0.65 + h / 2.0
	elif tipo != "M":
		malla.mesh = Bisel.caja(Vector3(TAM.x, alto, TAM.z), 0.045)
		malla.position.y = alto / 2.0 - TAM.y / 2.0
		var mat := malla.material_override
		if mat is ShaderMaterial:
			var clave := str(h) + ":" + str(mat.get_instance_id())
			if not _mats_altos.has(clave):
				var copia := (mat as ShaderMaterial).duplicate() as ShaderMaterial
				copia.set_shader_parameter("alto", alto)
				_mats_altos[clave] = copia
			malla.material_override = _mats_altos[clave]
	else:
		# LA META ALTA: UNA COLUMNA DE NIEVE DEBAJO DEL MARCO
		var base := MeshInstance3D.new()
		base.mesh = Bisel.caja(Vector3(TAM.x, float(h), TAM.z), 0.045)
		base.material_override = mat_nieve
		base.position.y = h / 2.0 - TAM.y / 2.0
		add_child(base)
		Casilla.al_tablero(base)
	for hijo in get_children():
		if hijo != malla and hijo != _prisma and hijo is Node3D and not (tipo == "M" and hijo.get_index() == get_child_count() - 1):
			(hijo as Node3D).position.y += h
	for hijo in malla.get_children():
		(hijo as Node3D).position.y += h / 2.0
	if _prisma:
		_flotar_prisma()
 
func capacidad() -> int:
	if tipo == "H":
		return 2
	if tipo == "G" or tipo == "Q":
		return 1
	return 999   # nieve, inicio y meta no se rompen
 
# Le quedan aterrizajes antes de romperse
func restantes() -> int:
	return capacidad() - golpes
 
func aterrizar() -> void:
	golpes += 1
	actualizar()
	_ceder()

# LA CASILLA CEDE UN POQUITO CON EL PESO DEL BLOQUE Y VUELVE A SUBIR (LOS PUENTES Y LAS PAREDES NO)
func _ceder() -> void:
	if tipo == "B" or tipo == "A" or tipo == "P" or roto:
		return
	if _cede and _cede.is_valid():
		_cede.kill()
	_cede = create_tween()
	_cede.tween_property(self, "position:y", _y - 0.06, 0.05)
	_cede.tween_property(self, "position:y", _y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 
# Se llama cuando el bloque se va de esta casilla
func al_salir() -> void:
	if golpes >= capacidad() and not roto:
		roto = true
		_hundirse_rota()

# EL HIELO ROTO NO DESAPARECE DE GOLPE: SE LADEA Y SE VA AL AGUA
func _hundirse_rota() -> void:
	if _cede and _cede.is_valid():
		_cede.kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:y", Caida.AGUA - 0.6, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:x", randf_range(-0.5, 0.5), 0.6)
	tw.tween_property(self, "rotation:z", randf_range(-0.5, 0.5), 0.6)
	tw.chain().tween_callback(hide)
 
# EL BLOQUE SE PUEDE PARAR ENCIMA: NO ESTÁ ROTA Y, SI ES PUENTE, ESTÁ ABIERTO
func sostiene() -> bool:
	return not roto and abierto

static var _hielo_roto: ShaderMaterial   # EL MISMO HIELO, CON GRIETAS (SE HACE UNA SOLA VEZ)

func actualizar() -> void:
	if _fantasma:
		# PUENTE: ABIERTO SE VE LA PLACA; CERRADO, EL FANTASMA
		visible = not roto
		malla.visible = abierto
		_fantasma.visible = not abierto
	else:
		visible = not roto and abierto
	# CUANDO SOLO LE QUEDA UN GOLPE EL HIELO SE VE QUEBRADO (LAS GRIETAS LAS DIBUJA EL SHADER)
	grieta.visible = false
	if (tipo == "H" or tipo == "G") and mat_hielo is ShaderMaterial:
		if _hielo_roto == null:
			_hielo_roto = mat_hielo.duplicate() as ShaderMaterial
			_hielo_roto.set_shader_parameter("grieta", 1.0)
		var quebrada := restantes() == 1
		if quebrada and malla.material_override != _hielo_roto and golpes > 0:
			# SE ACABA DE AGRIETAR: SALTA POLVO DE HIELO Y LA PLACA SE HUNDE UN PELO (QUEDA MÁS BAJA QUE LAS SANAS)
			Efectos.polvo(self, Vector3(0, TAM.y / 2.0, 0))
			_y -= 0.03
		malla.material_override = _hielo_roto if quebrada else mat_hielo

# TIEMBLA MEDIO SEGUNDO PARA AVISAR QUE SE VA A ROMPER
func temblar() -> void:
	var tw := create_tween()
	for i in 10:
		tw.tween_property(malla, "position:x", randf_range(-0.04, 0.04), 0.045)
	tw.tween_property(malla, "position:x", 0.0, 0.05)

# SUBE DESDE EL AGUA AL EMPEZAR EL NIVEL
# SUBE DESDE ABAJO Y FRENA SUAVE HASTA SU LUGAR, SIN PASARSE NI REBOTAR
func entrar(retraso: float) -> void:
	var destino := position.y
	position.y = destino - 3.5
	var tw := create_tween()
	tw.tween_interval(retraso)
	tw.tween_property(self, "position:y", destino, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# LA META ES UN AGUJERO EN EL HIELO: UN MARCO DE NIEVE, AGUA NEGRA ADENTRO, UN FILO DE LUZ
# DEL COLOR DE LA AURORA QUE LATE Y CHISPITAS QUE SUBEN. SIN LUCES EXTRA (EN COMPATIBILITY BAJAN LOS FPS)
var _filo: StandardMaterial3D

func _latir() -> void:
	malla.visible = false
	var hueco := 0.62
	var lado := (TAM.x - hueco) / 2.0
	for i in 4:
		var horizontal := i < 2
		var largo := TAM.x if horizontal else hueco
		var barra := MeshInstance3D.new()
		barra.mesh = Bisel.caja(Vector3(largo, TAM.y, lado) if horizontal else Vector3(lado, TAM.y, largo), 0.03)
		barra.material_override = mat_nieve
		var corrido := (hueco + lado) / 2.0 * (1.0 if i % 2 == 0 else -1.0)
		barra.position = Vector3(0, 0, corrido) if horizontal else Vector3(corrido, 0, 0)
		add_child(barra)
	# EL AGUA DE ADENTRO: CASI NEGRA, MÁS CLARA EN LA ORILLA
	var fondo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(hueco, hueco)
	fondo.mesh = plano
	fondo.position.y = 0.05
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.0, 0.02, 0.04)
	negro.roughness = 0.05
	negro.metallic_specular = 0.8
	fondo.material_override = negro
	add_child(fondo)
	# EL FILO QUE BRILLA: CUATRO LISTONES FINOS JUSTO EN EL BORDE DEL HUECO
	# DEL COLOR DE LA AURORA DE ESTE MODO
	var a: Array = Ambiente.aurora(Niveles.pack)
	_filo = StandardMaterial3D.new()
	_filo.albedo_color = Color.BLACK
	_filo.emission_enabled = true
	_filo.emission = (a[0] as Color).lerp(Color.WHITE, 0.25)
	_filo.emission_energy_multiplier = 2.6
	for i in 4:
		var liston := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(hueco + 0.04, 0.03, 0.04) if i < 2 else Vector3(0.04, 0.03, hueco + 0.04)
		liston.mesh = caja
		var orilla := hueco / 2.0 * (1.0 if i % 2 == 0 else -1.0)
		liston.position = Vector3(0, TAM.y / 2.0 - 0.01, orilla) if i < 2 else Vector3(orilla, TAM.y / 2.0 - 0.01, 0)
		liston.material_override = _filo
		add_child(liston)
	# CHISPITAS QUE SUBEN DESDE EL AGUA
	var motas := CPUParticles3D.new()
	motas.amount = 14
	motas.lifetime = 1.8
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motas.emission_box_extents = Vector3(hueco / 2.0, 0.01, hueco / 2.0)
	motas.direction = Vector3.UP
	motas.spread = 6.0
	motas.gravity = Vector3.ZERO
	motas.initial_velocity_min = 0.25
	motas.initial_velocity_max = 0.5
	motas.scale_amount_min = 0.5
	motas.scale_amount_max = 1.0
	var punto := SphereMesh.new()
	punto.radius = 0.012
	punto.height = 0.024
	punto.radial_segments = 6
	punto.rings = 3
	punto.material = _filo
	motas.mesh = punto
	motas.position.y = 0.1
	add_child(motas)
	_latido = create_tween().set_loops()
	_latido.tween_property(_filo, "emission_energy_multiplier", 3.2, 0.8).set_trans(Tween.TRANS_SINE)
	_latido.tween_property(_filo, "emission_energy_multiplier", 1.4, 0.8).set_trans(Tween.TRANS_SINE)

# AL GANAR EL FILO SE PRENDE BLANCO
func celebrar() -> void:
	if _latido:
		_latido.kill()
	if _filo:
		_filo.emission = Color(0.85, 1.0, 0.95)
		_filo.emission_energy_multiplier = 5.0

# ---------- MECÁNICAS DE EDGE (destrezas.gd) ----------

static var _tintes := {}
func _mat_tinte(clave: String, cara: Color, lado: Color, fondo: Color) -> Material:
	if not _tintes.has(clave) and mat_nieve is ShaderMaterial:
		var m := (mat_nieve as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("color_cara", cara)
		m.set_shader_parameter("color_lado", lado)
		m.set_shader_parameter("color_fondo", fondo)
		m.set_shader_parameter("luz_propia", 0.1)
		m.set_shader_parameter("escarcha", 0.0)
		_tintes[clave] = m
	return _tintes.get(clave, mat_nieve)

# J EMPUJADOR (FLECHA AMARILLA), V MINI (CUBITO ROSADO), Z NORMAL (MARCO VERDE), L TÚNEL (TECHO BAJO DE VIDRIO)
func _hacer_destreza() -> void:
	_adorno = Node3D.new()
	_adorno.position.y = 0.17
	add_child(_adorno)
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 0.55
	if tipo == "J":
		malla.material_override = _mat_tinte("J", Color(1.0, 0.92, 0.6), Color(0.95, 0.75, 0.35), Color(0.6, 0.4, 0.15))
		mat.albedo_color = Color(1.0, 0.78, 0.2)
		mat.emission = Color(1.0, 0.65, 0.1)
		# UNA FLECHA DOBLE (>>) QUE APUNTA A +X; poner_empuje LA GIRA
		var barra := BoxMesh.new()
		barra.size = Vector3(0.34, 0.05, 0.09)
		for dx in [-0.12, 0.12]:
			_pieza(barra, mat, Vector3(dx - 0.05, 0, -0.1), -PI / 4)
			_pieza(barra, mat, Vector3(dx - 0.05, 0, 0.1), PI / 4)
	elif tipo == "V":
		malla.material_override = _mat_tinte("V", Color(1.0, 0.7, 0.92), Color(0.92, 0.5, 0.85), Color(0.55, 0.2, 0.5))
		mat.albedo_color = Color(1.0, 0.4, 0.85)
		mat.emission = Color(1.0, 0.3, 0.8)
		var cubito := BoxMesh.new()
		cubito.size = Vector3.ONE * 0.18
		_pieza(cubito, mat, Vector3(0, 0.16, 0), PI / 4)
		var tw := create_tween().set_loops()
		tw.tween_property(_adorno, "rotation:y", TAU, 2.4).from(0.0)
	elif tipo == "Z":
		malla.material_override = _mat_tinte("Z", Color(0.72, 1.0, 0.78), Color(0.5, 0.9, 0.58), Color(0.2, 0.5, 0.28))
		mat.albedo_color = Color(0.35, 1.0, 0.5)
		mat.emission = Color(0.25, 0.95, 0.4)
		var lado := BoxMesh.new()
		lado.size = Vector3(0.56, 0.05, 0.07)
		for k in 4:
			var a := k * PI / 2
			_pieza(lado, mat, Vector3(cos(a), 0, sin(a)) * 0.25, a + PI / 2)
	else:
		# TÚNEL: CUATRO POSTES Y UN TECHO DE VIDRIO A MEDIA ALTURA: EL CUBO NORMAL NO CABE, EL MINI SÍ
		malla.material_override = mat_nieve
		mat.albedo_color = Color(0.5, 0.85, 1.0, 0.35)
		mat.emission = Color(0.4, 0.8, 1.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var techo := BoxMesh.new()
		techo.size = Vector3(0.96, 0.06, 0.96)
		_pieza(techo, mat, Vector3(0, 0.42, 0), 0.0)
		var poste := BoxMesh.new()
		poste.size = Vector3(0.08, 0.45, 0.08)
		var gris := StandardMaterial3D.new()
		gris.albedo_color = Color(0.75, 0.88, 1.0)
		for e in [Vector3(-0.44, 0.2, -0.44), Vector3(0.44, 0.2, -0.44), Vector3(-0.44, 0.2, 0.44), Vector3(0.44, 0.2, 0.44)]:
			_pieza(poste, gris, e, 0.0)
		var marco := Casilla.aristas(Vector3(0.97, 0.07, 0.97), Color(0.5, 0.9, 1.0), 0.02)
		marco.position.y = 0.42
		_adorno.add_child(marco)

func poner_empuje(dir: Vector2i) -> void:
	if _adorno:
		_adorno.rotation.y = -atan2(float(dir.y), float(dir.x))

# ---------- EXTENSIÓN ----------

# FRÁGIL: NIEVE NARANJA
func _hacer_fragil() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.58, 0.32)
	mat.roughness = 0.7
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.2)
	mat.emission_energy_multiplier = 0.25
	malla.material_override = mat

# LA FRÁGIL SE VA AL AGUA CON EL BLOQUE ENCIMA
func desplomar() -> void:
	roto = true
	var tw := create_tween()
	tw.tween_property(self, "position:y", Caida.AGUA - 2.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(hide)

# PUENTE: TABLAS MÁS OSCURAS. CERRADO NO DESAPARECE: QUEDA UN BLOQUE FANTASMA (TRANSPARENTE CON LAS ARISTAS
# DE LUZ, COMO EN EDGE) QUE MARCA DÓNDE VA A APARECER CUANDO SE PISE SU INTERRUPTOR
var _fantasma: Node3D

func _hacer_puente() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.58, 0.68, 0.86)
	mat.roughness = 0.8
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.2
	malla.material_override = mat
	# DOS RANURAS PARA QUE SE VEA COMO TABLAS (VAN DENTRO DE LA MALLA: APARECEN Y SE VAN CON ELLA)
	for x in [-0.16, 0.16]:
		var ranura := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.03, 0.02, 0.9)
		ranura.mesh = caja
		var oscuro := StandardMaterial3D.new()
		oscuro.albedo_color = Color(0.3, 0.36, 0.48)
		ranura.material_override = oscuro
		ranura.position = Vector3(x, 0.16, 0)
		malla.add_child(ranura)
	_fantasma = Node3D.new()
	add_child(_fantasma)
	var cuerpo := MeshInstance3D.new()
	var caja_f := BoxMesh.new()
	caja_f.size = TAM * 0.98
	cuerpo.mesh = caja_f
	var vidrio := StandardMaterial3D.new()
	vidrio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio.albedo_color = Color(0.55, 0.8, 1.0, 0.1)
	vidrio.cull_mode = BaseMaterial3D.CULL_DISABLED
	cuerpo.material_override = vidrio
	cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantasma.add_child(cuerpo)
	_fantasma.add_child(Casilla.aristas(TAM * 0.98, Color(1.0, 0.85, 0.35), 0.022))
	abierto = false

# DOCE LISTONES DE LUZ EN LAS ARISTAS DE UNA CAJA (LOS BLOQUES FANTASMA Y LAS PLATAFORMAS QUE SE MUEVEN)
static func aristas(tam: Vector3, color: Color, grueso := 0.025) -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.disable_fog = true
	var h := tam / 2.0
	for eje in 3:
		for a in [-1.0, 1.0]:
			for b in [-1.0, 1.0]:
				var m := MeshInstance3D.new()
				var caja := BoxMesh.new()
				var pos := Vector3.ZERO
				if eje == 0:
					caja.size = Vector3(tam.x, grueso, grueso)
					pos = Vector3(0, a * h.y, b * h.z)
				elif eje == 1:
					caja.size = Vector3(grueso, tam.y, grueso)
					pos = Vector3(a * h.x, 0, b * h.z)
				else:
					caja.size = Vector3(grueso, grueso, tam.z)
					pos = Vector3(a * h.x, b * h.y, 0)
				m.mesh = caja
				m.material_override = mat
				m.position = pos
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(m)
	return n

# EL DIBUJO DE ENCIMA: O = DISCO REDONDO, X = CRUZ, T = DOS CUADRITOS (EL BLOQUE PARTIDO)
func _hacer_adorno() -> void:
	_adorno = Node3D.new()
	_adorno.position.y = 0.17
	add_child(_adorno)
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	# LOS INTERRUPTORES SE VEN DE LEJOS: EL REDONDO ES AZUL CIELO, EL DE CRUZ ES NARANJA
	if tipo == "O":
		mat.albedo_color = Color(0.3, 0.62, 1.0)
		mat.emission = Color(0.25, 0.6, 1.0)
		var disco := CylinderMesh.new()
		disco.top_radius = 0.28
		disco.bottom_radius = 0.31
		disco.height = 0.05
		_pieza(disco, mat, Vector3.ZERO, 0.0)
		# UN ARO BLANCO ALREDEDOR: EL BOTÓN TIENE BORDE
		var aro := TorusMesh.new()
		aro.inner_radius = 0.29
		aro.outer_radius = 0.34
		var borde := StandardMaterial3D.new()
		borde.albedo_color = Color(0.9, 0.96, 1.0)
		borde.emission_enabled = true
		borde.emission = Color(0.7, 0.85, 1.0)
		borde.emission_energy_multiplier = 0.3
		_pieza(aro, borde, Vector3(0, 0.01, 0), 0.0)
	elif tipo == "X":
		mat.albedo_color = Color(1.0, 0.55, 0.25)
		mat.emission = Color(1.0, 0.45, 0.15)
		var barra := BoxMesh.new()
		barra.size = Vector3(0.66, 0.05, 0.16)
		_pieza(barra, mat, Vector3.ZERO, PI / 4)
		_pieza(barra, mat, Vector3.ZERO, -PI / 4)
	else:
		mat.albedo_color = Color(0.62, 0.48, 0.9)
		mat.emission = Color(0.55, 0.35, 0.95)
		var cuadro := BoxMesh.new()
		cuadro.size = Vector3(0.26, 0.05, 0.26)
		_pieza(cuadro, mat, Vector3(-0.17, 0, 0), 0.0)
		_pieza(cuadro, mat, Vector3(0.17, 0, 0), 0.0)
	mat.emission_energy_multiplier = 0.55

func _pieza(malla_pieza: Mesh, mat: Material, donde: Vector3, giro: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla_pieza
	m.material_override = mat
	m.position = donde
	m.rotation.y = giro
	_adorno.add_child(m)

# EL INTERRUPTOR SE HUNDE UN POQUITO Y BRILLA AL PISARLO
func pulsar() -> void:
	if _adorno == null:
		return
	var mat := (_adorno.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
	# SE HUNDE UN POCO Y VUELVE A SU ALTURA (LA DE LA COLUMNA: ANTES VOLVÍA A LA DEL PISO Y SE ESCONDÍA DENTRO)
	if not _adorno.has_meta("y0"):
		_adorno.set_meta("y0", _adorno.position.y)
	var base: float = _adorno.get_meta("y0")
	var tw := create_tween()
	tw.tween_property(_adorno, "position:y", base - 0.04, 0.06)
	tw.parallel().tween_property(mat, "emission_energy_multiplier", 2.0, 0.06)
	tw.tween_property(_adorno, "position:y", base, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "emission_energy_multiplier", 0.55, 0.5)

# EL PUENTE SE MATERIALIZA DENTRO DE SU FANTASMA AL ABRIRSE Y SE DESHACE AL CERRARSE
func poner_abierto(valor: bool) -> void:
	if (tipo != "B" and tipo != "A") or abierto == valor:
		return
	abierto = valor
	var tw := create_tween()
	if abierto:
		_fantasma.visible = false
		malla.visible = true
		malla.scale = Vector3(0.2, 0.2, 0.2)
		tw.tween_property(malla, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_fantasma.visible = true
		tw.tween_property(malla, "scale", Vector3(0.05, 0.05, 0.05), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			malla.visible = abierto
			malla.scale = Vector3.ONE)

# ---------- PRUEBAS IAN ----------

# BRASA (D): PLACA ROJA CON UNA LLAMA QUE LATE. ESCARCHA (E): PLACA AZUL CON UN COPO DE TRES BARRAS
func _hacer_brasa_o_escarcha() -> void:
	_adorno = Node3D.new()
	_adorno.position.y = 0.17
	add_child(_adorno)
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	var placa := CylinderMesh.new()
	placa.top_radius = 0.36
	placa.bottom_radius = 0.4
	placa.height = 0.04
	if tipo == "D":
		mat.albedo_color = Color(1.0, 0.42, 0.2)
		mat.emission = Color(1.0, 0.35, 0.1)
		_pieza(placa, mat, Vector3.ZERO, 0.0)
		var llama := CylinderMesh.new()
		llama.top_radius = 0.0
		llama.bottom_radius = 0.16
		llama.height = 0.34
		var amarillo := StandardMaterial3D.new()
		amarillo.albedo_color = Color(1.0, 0.8, 0.25)
		amarillo.emission_enabled = true
		amarillo.emission = Color(1.0, 0.7, 0.2)
		amarillo.emission_energy_multiplier = 0.9
		_pieza(llama, amarillo, Vector3(0, 0.18, 0), 0.0)
	else:
		mat.albedo_color = Color(0.45, 0.75, 1.0)
		mat.emission = Color(0.4, 0.7, 1.0)
		_pieza(placa, mat, Vector3.ZERO, 0.0)
		var blanco := StandardMaterial3D.new()
		blanco.albedo_color = Color.WHITE
		blanco.emission_enabled = true
		blanco.emission = Color(0.85, 0.95, 1.0)
		blanco.emission_energy_multiplier = 0.6
		var barra := BoxMesh.new()
		barra.size = Vector3(0.56, 0.04, 0.07)
		for giro in [0.0, PI / 3.0, -PI / 3.0]:
			_pieza(barra, blanco, Vector3(0, 0.03, 0), giro)
	mat.emission_energy_multiplier = 0.5
	var late := create_tween().set_loops()
	late.tween_property(mat, "emission_energy_multiplier", 1.1, 0.7).set_trans(Tween.TRANS_SINE)
	late.tween_property(mat, "emission_energy_multiplier", 0.4, 0.7).set_trans(Tween.TRANS_SINE)

# RESBALOSO: HIELO CLARO Y BRILLANTE CON DOS RAYAS BLANCAS
func _hacer_resbaloso() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.95, 1.0)
	mat.metallic = 0.4
	mat.roughness = 0.05
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.85, 1.0)
	mat.emission_energy_multiplier = 0.35
	malla.material_override = mat
	_adorno = Node3D.new()
	_adorno.position.y = 0.16
	add_child(_adorno)
	var raya := StandardMaterial3D.new()
	raya.albedo_color = Color.WHITE
	raya.emission_enabled = true
	raya.emission = Color.WHITE
	raya.emission_energy_multiplier = 0.3
	var barra := BoxMesh.new()
	barra.size = Vector3(0.5, 0.02, 0.05)
	_pieza(barra, raya, Vector3(-0.1, 0, -0.1), PI / 4)
	_pieza(barra, raya, Vector3(0.12, 0, 0.12), PI / 4)

# PORTAL: UN ARO MORADO QUE LATE, CON EL CENTRO OSCURO
func _hacer_portal() -> void:
	_adorno = Node3D.new()
	_adorno.position.y = 0.17
	add_child(_adorno)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.3, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.35, 1.0)
	mat.emission_energy_multiplier = 0.8
	var aro := TorusMesh.new()
	aro.inner_radius = 0.24
	aro.outer_radius = 0.36
	_pieza(aro, mat, Vector3.ZERO, 0.0)
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.15, 0.08, 0.3)
	var disco := CylinderMesh.new()
	disco.top_radius = 0.24
	disco.bottom_radius = 0.24
	disco.height = 0.02
	_pieza(disco, oscuro, Vector3.ZERO, 0.0)
	var latido := create_tween().set_loops()
	latido.tween_property(mat, "emission_energy_multiplier", 1.4, 0.8).set_trans(Tween.TRANS_SINE)
	latido.tween_property(mat, "emission_energy_multiplier", 0.5, 0.8).set_trans(Tween.TRANS_SINE)

# PINTURA (C): UN CHARCO Y TRES GOTAS DEL COLOR. PUERTA (K): UN MURO DEL COLOR
func poner_color(nombre: String) -> void:
	color = nombre
	var c: Color = COLORES.get(nombre, Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	if tipo == "C":
		mat.emission_energy_multiplier = 0.35
		_adorno = Node3D.new()
		_adorno.position.y = 0.16
		add_child(_adorno)
		var charco := CylinderMesh.new()
		charco.top_radius = 0.26
		charco.bottom_radius = 0.28
		charco.height = 0.03
		_pieza(charco, mat, Vector3.ZERO, 0.0)
		var gota := CylinderMesh.new()
		gota.top_radius = 0.07
		gota.bottom_radius = 0.08
		gota.height = 0.03
		for donde in [Vector3(0.33, 0, 0.1), Vector3(-0.2, 0, 0.3), Vector3(-0.28, 0, -0.25)]:
			_pieza(gota, mat, donde, 0.0)
	elif tipo == "K":
		mat.emission_energy_multiplier = 0.4
		_puerta = MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.92, 1.0, 0.92)
		_puerta.mesh = caja
		_puerta.material_override = mat
		_puerta.position.y = 0.65
		add_child(_puerta)
	Casilla.al_tablero(self)

# LA PUERTA SE HUNDE EN EL PISO CUANDO SE ABRE Y SUBE CUANDO SE CIERRA
func abrir_puerta(valor: bool) -> void:
	if _puerta == null or puerta_abierta == valor:
		return
	puerta_abierta = valor
	var tw := create_tween()
	tw.tween_property(_puerta, "position:y", -0.45 if valor else 0.65, 0.25).set_trans(Tween.TRANS_QUAD)

# ---------- LUZ PROPIA DEL TABLERO ----------

# LAS CASILLAS, EL BLOQUE Y LOS CUBOS VAN EN LA CAPA 2. AHÍ SOLO LLEGA LA LUZ FIJA DEL TABLERO (ambiente.gd),
# SIN EL COLOR DEL CICLO DE DÍA, SIN NIEBLA Y SIN LA LUZ DEL CIELO. ASÍ EL NIVEL SE VE IGUAL A CUALQUIER HORA
# Y EL CIELO Y EL AGUA SIGUEN CAMBIANDO DE COLOR
const CAPA_TABLERO := 2

static func al_tablero(nodo: Node) -> void:
	if nodo is VisualInstance3D:
		(nodo as VisualInstance3D).layers = CAPA_TABLERO
	if nodo is MeshInstance3D:
		var m := nodo as MeshInstance3D
		_fijar(m.material_override)
		if m.mesh:
			for i in m.mesh.get_surface_count():
				_fijar(m.mesh.surface_get_material(i))
	for hijo in nodo.get_children():
		al_tablero(hijo)

static func _fijar(mat: Material) -> void:
	if mat is BaseMaterial3D:
		mat.set("disable_fog", true)
		mat.set("disable_ambient_light", true)

# ---------- PRISMAS (EDGE) ----------

var prisma := false            # TODAVÍA TIENE SU PRISMA
var _prisma: MeshInstance3D
var _mat_prisma: StandardMaterial3D
var _halo_prisma: StandardMaterial3D
var _gira: Tween
static var _malla_prisma: ArrayMesh

# UN CUBITO BISELADO QUE FLOTA, GIRA Y CAMBIA DE COLOR COMO UN ARCOÍRIS LENTO
func _hacer_prisma() -> void:
	prisma = true
	if _malla_prisma == null:
		_malla_prisma = Bisel.caja(Vector3(0.34, 0.34, 0.34), 0.05, 2)
	_prisma = MeshInstance3D.new()
	_prisma.mesh = _malla_prisma
	_mat_prisma = StandardMaterial3D.new()
	_mat_prisma.albedo_color = Color(0.1, 0.1, 0.12)
	_mat_prisma.metallic = 0.3
	_mat_prisma.roughness = 0.3
	_mat_prisma.emission_enabled = true
	_mat_prisma.emission = Color(1.0, 0.4, 0.7)
	_mat_prisma.emission_energy_multiplier = 0.7   # BRILLO SUAVE: SE VE DE LEJOS SIN ENCANDILAR
	_prisma.material_override = _mat_prisma
	_prisma.position.y = 0.62
	_prisma.rotation = Vector3(0.6, 0.0, 0.5)
	add_child(_prisma)
	# UN HALO SUAVE ALREDEDOR, QUE SUMA LUZ
	var halo := MeshInstance3D.new()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.75, 0.75)
	var mat_halo := Efectos.material_mota(Color(1.0, 0.6, 0.85, 0.1))
	mat_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cuadro.material = mat_halo
	halo.mesh = cuadro
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prisma.add_child(halo)
	_halo_prisma = mat_halo
	Casilla.al_tablero(_prisma)
	_flotar_prisma()
	# EL COLOR DA LA VUELTA AL ARCOÍRIS
	var arco := create_tween().set_loops()
	arco.tween_method(_tenir_prisma, 0.0, 1.0, 6.0)

# GIRA Y SUBE Y BAJA SOBRE SU CASILLA (A LA ALTURA QUE TENGA: EN CUMBRES SE VUELVE A LLAMAR AL ELEVARLA)
func _flotar_prisma() -> void:
	if _gira and _gira.is_valid():
		_gira.kill()
	var base := 0.62 + altura
	_prisma.position.y = base
	_gira = create_tween().set_loops()
	_gira.tween_property(_prisma, "rotation:y", TAU, 4.0).from(0.0)
	_gira.parallel().tween_property(_prisma, "position:y", base + 0.1, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gira.parallel().tween_property(_prisma, "position:y", base, 1.3).set_delay(1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _tenir_prisma(h: float) -> void:
	if _mat_prisma:
		_mat_prisma.emission = Color.from_hsv(h, 0.55, 1.0)
	if _halo_prisma:
		_halo_prisma.albedo_color = Color(Color.from_hsv(h, 0.45, 1.0), 0.1)

# EL BLOQUE PASÓ POR ENCIMA: EL PRISMA SE INFLA, SE PONE BLANCO Y DESAPARECE EN CHISPAS
func recoger_prisma() -> bool:
	if not prisma:
		return false
	prisma = false
	if _gira:
		_gira.kill()
	# SALE DE UNA VEZ POR ENCIMA DEL BLOQUE (NUNCA SE VE ATRAVESÁNDOLO), SE ENCOGE GIRANDO Y SE APAGA
	_prisma.position.y = altura + 1.35
	_mat_prisma.emission = Color.WHITE
	_mat_prisma.emission_energy_multiplier = 1.4
	var tw := create_tween().set_parallel()
	tw.tween_property(_prisma, "position:y", altura + 1.9, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_prisma, "rotation:y", _prisma.rotation.y + PI, 0.22)
	tw.tween_property(_prisma, "scale", Vector3(0.05, 0.05, 0.05), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_prisma.queue_free)
	return true

# ---------- PLATAFORMAS QUE SE MUEVEN (EDGE) ----------

# UNA PLACA CON LAS ARISTAS DE LUZ: SE VE DE LEJOS QUE ES DISTINTA. juego.gd LA MUEVE POR SU RUTA
func hacer_movil() -> void:
	var alto := TAM.y + altura
	var marco := Casilla.aristas(Vector3(TAM.x, alto, TAM.z) * 1.01, Color(0.45, 0.95, 1.0), 0.024)
	marco.position.y = alto / 2.0 - TAM.y / 2.0
	add_child(marco)
