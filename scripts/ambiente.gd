class_name Ambiente
extends Node3D

# AMBIENTE DEL JUEGO: NOCHE POLAR CON AURORA, NIEVE SUAVE, AGUA OSCURA Y LAS LUCES DEL TABLERO.
# TOMA LOS NODOS WorldEnvironment, Luz Y Agua DE juego.tscn, ASÍ NO HAY QUE TOCAR juego.gd.
# CADA MODO TIENE SU AURORA (paleta). TODO USA SHADERS SIN TEXTURAS: FUNCIONA EN COMPATIBILITY (WEB).

@export var cantidad := 90
@export var altura := 7.0     # DESDE QUÉ ALTURA CAEN LOS COPOS
@export var radio := 14.0     # CUÁNTO SE EXTIENDE LA NIEVE ALREDEDOR DEL TABLERO

# COLORES DE LA AURORA POR MODO: [ABAJO, ARRIBA, FUERZA]
const AURORAS := {
	"facil": [Color(0.2, 1.0, 0.55), Color(0.2, 0.75, 1.0), 1.0],
	"intermedio": [Color(0.15, 0.9, 1.0), Color(0.25, 0.35, 1.0), 1.0],
	"dificil": [Color(0.25, 1.0, 0.5), Color(0.6, 0.25, 1.0), 1.1],
	"puentes": [Color(0.1, 1.0, 0.75), Color(0.15, 0.85, 0.35), 1.0],
	"troll": [Color(1.0, 0.25, 0.75), Color(0.5, 0.2, 1.0), 1.1],
	"portales": [Color(0.7, 0.3, 1.0), Color(0.2, 0.6, 1.0), 1.0],
	"pintura": [Color(1.0, 0.55, 0.2), Color(0.3, 0.9, 0.5), 1.1],
	"resbaloso": [Color(0.5, 0.9, 1.0), Color(0.8, 0.9, 1.0), 1.0],
	"resbaloso2": [Color(0.6, 0.95, 1.0), Color(0.4, 0.6, 1.0), 1.1],
	"deshielo": [Color(1.0, 0.65, 0.2), Color(1.0, 0.2, 0.45), 1.0],
	"deshielo2": [Color(1.0, 0.45, 0.2), Color(0.9, 0.15, 0.5), 1.1],
	"forja": [Color(1.0, 0.45, 0.15), Color(1.0, 0.85, 0.3), 1.0],
	"cumbres": [Color(0.9, 0.9, 1.0), Color(0.4, 0.5, 1.0), 1.1],
	"imposible": [Color(1.0, 0.3, 0.3), Color(0.6, 0.1, 0.6), 1.3],
	"despegue": [Color(0.4, 0.9, 1.0), Color(0.9, 0.3, 0.8), 1.15],
	"quiebre": [Color(1.0, 0.5, 0.3), Color(0.8, 0.2, 0.4), 1.1],
	"rebote": [Color(1.0, 0.85, 0.3), Color(1.0, 0.45, 0.2), 1.1],
	"expedicion": [Color(0.4, 1.0, 0.7), Color(0.3, 0.6, 1.0), 1.15],
	"sombra": [Color(1.0, 0.25, 0.35), Color(0.4, 0.1, 0.5), 1.2],
	"aventura": [Color(0.75, 0.5, 1.0), Color(1.0, 0.4, 0.6), 1.2],
	"mundial": [Color(1.0, 0.85, 0.4), Color(1.0, 0.4, 0.6), 1.2],
	"maestro": [Color(0.5, 0.75, 1.0), Color(0.3, 0.4, 1.0), 1.1],
	"relampago": [Color(1.0, 0.9, 0.3), Color(0.4, 0.7, 1.0), 1.1],
	"travesia": [Color(0.3, 0.9, 0.8), Color(0.5, 0.4, 1.0), 1.1],
	"cumbres2": [Color(0.9, 0.9, 1.0), Color(0.4, 0.5, 1.0), 1.1],
	"prismas2": [Color(1.0, 0.3, 0.6), Color(0.3, 0.6, 1.0), 1.2],
	"forja2": [Color(1.0, 0.45, 0.15), Color(1.0, 0.85, 0.3), 1.0],
	"portales2": [Color(0.7, 0.3, 1.0), Color(0.2, 0.6, 1.0), 1.0],
	"pintura2": [Color(1.0, 0.55, 0.2), Color(0.3, 0.9, 0.5), 1.1],
	"deshielo3": [Color(1.0, 0.65, 0.2), Color(1.0, 0.2, 0.45), 1.0],
	"puentes2": [Color(0.1, 1.0, 0.75), Color(0.15, 0.85, 0.35), 1.0],
	"imanes": [Color(0.8, 0.5, 1.0), Color(0.35, 0.3, 1.0), 1.1],
	"imanes2": [Color(0.8, 0.5, 1.0), Color(0.35, 0.3, 1.0), 1.1],
	"archipielago": [Color(0.7, 0.55, 1.0), Color(0.3, 0.8, 0.9), 1.15],
	"prismas": [Color(1.0, 0.3, 0.6), Color(0.3, 0.6, 1.0), 1.2],
	"mania6": [Color(0.2, 0.9, 0.8), Color(0.2, 0.5, 1.0), 0.9],
	"mania7": [Color(0.25, 0.85, 0.9), Color(0.25, 0.45, 1.0), 0.9],
	"mania8": [Color(0.3, 0.8, 1.0), Color(0.5, 0.3, 1.0), 0.9],
	"mania9": [Color(0.35, 0.7, 1.0), Color(0.6, 0.3, 1.0), 0.9],
	"mania10": [Color(0.4, 0.6, 1.0), Color(0.8, 0.3, 1.0), 0.9],
	"mania12": [Color(0.5, 0.5, 1.0), Color(0.9, 0.3, 0.9), 0.9],
	"mios": [Color(1.0, 0.55, 0.25), Color(1.0, 0.25, 0.6), 1.0],
}
const AURORA_MENU := [Color(0.2, 1.0, 0.6), Color(0.55, 0.3, 1.0), 1.9]

# MUNDO 5 (PRD): EN ESTOS PAQUETES EL AGUA ES LAVA, EL CIELO ARDE, SUBEN BRASAS Y LA LAVA SALTA
const LAVA := ["volcan"]
const AURORA_LAVA := [Color(1.0, 0.35, 0.05), Color(0.85, 0.1, 0.15), 0.9]

static func es_lava(pack := "") -> bool:
	return (pack if pack != "" else Niveles.pack) in LAVA

static var actual: Ambiente   # EL QUE ESTÁ EN PANTALLA (EL MENÚ LE CAMBIA LA NIEVE Y LA CALIDAD EN VIVO)

var _nieve: CPUParticles3D
var _luz_principal: DirectionalLight3D
var _entorno: Environment
var _camara: CamaraJuego
var _luz_borde: DirectionalLight3D
var _agua: ShaderMaterial
var _lava := false
var _juego: Node
var _proximo_chorro := 0.6

# LA AURORA DE UN MODO ("" = LA DEL MENÚ). SI SE COMPRÓ Y PUSO UN CIELO EN LA TIENDA, MANDA ESE
static func aurora(pack: String) -> Array:
	if pack == "editor":
		pack = "mios"
	var a: Array = AURORAS.get(pack, AURORA_MENU)
	if es_lava(pack):
		return AURORA_LAVA
	var comprado := Tienda.colores_cielo()
	if not comprado.is_empty():
		return [comprado[0], comprado[1], a[2]]
	return a

# EL CIELO CAMBIÓ EN LA TIENDA: SE VUELVE A PINTAR AL TOQUE
func refrescar_cielo() -> void:
	mostrar_cielo(Tienda.colores_cielo())

# PINTA LA AURORA CON ESTOS DOS COLORES ([] = LA DEL MODO). LA TIENDA LO USA PARA MOSTRAR UN CIELO ANTES DE COMPRARLO
func mostrar_cielo(colores: Array) -> void:
	if _lava:
		return   # EN LA LAVA EL CIELO SIEMPRE ARDE
	var base: Array = AURORAS.get(Niveles.pack, AURORA_MENU) if _camara else AURORA_MENU
	var a := base if colores.is_empty() else [colores[0], colores[1], base[2]]
	if _entorno:
		preparar_entorno(_entorno, a)
	if _agua:
		preparar_agua(_agua, a)

func _ready() -> void:
	actual = self
	var padre := get_parent()
	_camara = padre.get_node_or_null("Camara") as CamaraJuego
	var mundo := padre.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var luz := padre.get_node_or_null("Luz") as DirectionalLight3D
	var malla := padre.get_node_or_null("Agua") as MeshInstance3D
	var agua: ShaderMaterial = null
	if malla and malla.mesh is PlaneMesh:
		agua = (malla.mesh as PlaneMesh).material as ShaderMaterial
	var a := aurora(Niveles.pack if _camara else "")
	_agua = agua
	_lava = _camara != null and es_lava()
	_juego = padre
	if mundo and mundo.environment:
		_entorno = mundo.environment
		preparar_entorno(mundo.environment, a)
		if _lava:
			preparar_entorno_lava(mundo.environment)
	if agua:
		preparar_agua(agua, a)
		if _lava:
			preparar_lava(agua)
	if luz:
		# LA LUZ DE LA ESCENA SOLO ALUMBRA EL AGUA (CAPA 1): UN REFLEJO FRÍO DE LUNA
		luz.light_cull_mask = 1
		luz.shadow_enabled = false
		luz.light_color = Color(0.7, 0.82, 1.0)
		luz.light_energy = 0.35
		luz.light_specular = 0.0    # SIN REFLEJO DIRECTO EN EL AGUA: LAS MANCHAS BLANCAS SE VEÍAN RARAS
		luz.basis = Basis.looking_at(-Vector3(0.4, 0.35, -0.85).normalized(), Vector3.UP)
	_crear_luces_tablero(a)
	_crear_nieve()
	_seguir()
	refrescar_opciones()
	get_viewport().size_changed.connect(func() -> void: Opciones.aplicar(get_viewport()))

func _process(delta: float) -> void:
	_seguir()
	if _lava:
		_saltar_lava(delta)

# CADA TANTO LA LAVA SALTA EN ALGÚN LUGAR CERCA DE LA CÁMARA (NUNCA DEBAJO DE UNA CASILLA)
func _saltar_lava(delta: float) -> void:
	_proximo_chorro -= delta
	if _proximo_chorro > 0.0 or _camara == null:
		return
	_proximo_chorro = randf_range(0.35, 0.9)
	var casillas: Dictionary = _juego.get("casillas") if _juego else {}
	for intento in 6:
		var p := _camara.centro + Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-7.0, 7.0))
		var c := Vector2i(floori(p.x), floori(p.z))
		if casillas.has(c) or casillas.has(c + Vector2i(1, 0)) or casillas.has(c + Vector2i(0, 1)):
			continue
		Efectos.chorro_lava(self, Vector3(p.x, Caida.AGUA + 0.05, p.z), randf_range(0.7, 1.25))
		return

func _exit_tree() -> void:
	if actual == self:
		actual = null

# LA NIEVE Y LA CALIDAD SE PUEDEN CAMBIAR DESDE AJUSTES SIN SALIR DEL MENÚ
func refrescar_opciones() -> void:
	if _nieve:
		_nieve.emitting = Opciones.activa("nieve")
		_nieve.visible = _nieve.emitting
	if _luz_principal:
		_luz_principal.shadow_enabled = Opciones.sombras()
	if _entorno:
		_entorno.glow_enabled = Opciones.sombras()
	Opciones.aplicar(get_viewport())

# ---------- ENTORNO ----------

# TAMBIÉN LO USA EL MENÚ PARA SU FONDO 3D
static func preparar_entorno(e: Environment, a: Array) -> void:
	var cielo := e.sky.sky_material as ShaderMaterial if e.sky else null
	if cielo:
		cielo.set_shader_parameter("color_aurora", a[0])
		cielo.set_shader_parameter("color_aurora_alto", a[1])
		cielo.set_shader_parameter("fuerza_aurora", a[2])
		cielo.set_shader_parameter("color_arriba", Color(0.008, 0.016, 0.04))
		cielo.set_shader_parameter("color_horizonte", Color(0.02, 0.07, 0.11).lerp(a[0], 0.06))
		cielo.set_shader_parameter("cantidad_estrellas", 0.9975)   # LA LAVA LA CAMBIA Y EL RECURSO SE COMPARTE
		e.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		e.sky.radiance_size = Sky.RADIANCE_SIZE_64   # EL ACERO DEL BLOQUE REFLEJA EL CIELO
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.42, 0.6)
	e.ambient_light_energy = 0.55
	# LA NIEBLA FUNDE EL AGUA LEJANA CON EL HORIZONTE
	e.fog_enabled = true
	e.fog_light_color = Color(0.02, 0.07, 0.11).lerp(a[0], 0.06)
	e.fog_density = 0.012
	e.fog_sky_affect = 0.0
	# TONOS: CONTRASTE SUAVE Y UN BRILLO QUE SE ESCAPA DE LO QUE MÁS ALUMBRA (AURORA, GRABADO, META)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.15
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.08

# ---------- LAVA ----------

static func preparar_entorno_lava(e: Environment) -> void:
	var cielo := e.sky.sky_material as ShaderMaterial if e.sky else null
	if cielo:
		cielo.set_shader_parameter("color_arriba", Color(0.035, 0.006, 0.004))
		cielo.set_shader_parameter("color_horizonte", Color(0.32, 0.06, 0.02))
		cielo.set_shader_parameter("cantidad_estrellas", 0.9993)
	e.ambient_light_color = Color(0.75, 0.45, 0.38)
	e.ambient_light_energy = 0.6
	e.fog_light_color = Color(0.14, 0.025, 0.012)
	e.fog_density = 0.004
	e.glow_intensity = 0.9
	e.glow_hdr_threshold = 0.9

static func preparar_lava(agua: ShaderMaterial) -> void:
	agua.set_shader_parameter("color_profundo", Color(0.16, 0.012, 0.0))
	agua.set_shader_parameter("color_claro", Color(0.95, 0.24, 0.02))
	agua.set_shader_parameter("color_luz", Color(1.0, 0.62, 0.15))
	agua.set_shader_parameter("color_cielo", Color(0.35, 0.05, 0.0))
	agua.set_shader_parameter("mezcla_cielo", 0.25)
	agua.set_shader_parameter("fuerza_entramado", 1.5)
	agua.set_shader_parameter("fuerza_destellos", 1.1)
	agua.set_shader_parameter("velocidad", 0.14)
	agua.set_shader_parameter("altura_ola", 0.07)
	agua.set_shader_parameter("fuerza_aurora", 0.0)
	agua.set_shader_parameter("brillo_propio", 0.85)

static func preparar_agua(agua: ShaderMaterial, a: Array) -> void:
	agua.set_shader_parameter("color_profundo", Color(0.005, 0.02, 0.04))
	agua.set_shader_parameter("color_claro", Color(0.02, 0.08, 0.12))
	agua.set_shader_parameter("color_cielo", (a[0] as Color).lerp(Color(0.03, 0.08, 0.14), 0.75))
	agua.set_shader_parameter("color_luz", (a[0] as Color).lerp(Color(0.6, 0.8, 1.0), 0.5))
	agua.set_shader_parameter("fuerza_entramado", 0.05)
	agua.set_shader_parameter("fuerza_destellos", 0.35)
	agua.set_shader_parameter("mezcla_cielo", 0.9)
	agua.set_shader_parameter("color_aurora", a[0])
	agua.set_shader_parameter("color_aurora_alto", a[1])
	agua.set_shader_parameter("fuerza_aurora", 0.22 * float(a[2]))
	# EL MATERIAL SE COMPARTE ENTRE PARTIDAS: SE DESHACE LO QUE DEJÓ LA LAVA
	agua.set_shader_parameter("velocidad", 0.3)
	agua.set_shader_parameter("altura_ola", 0.03)
	agua.set_shader_parameter("brillo_propio", 0.0)

# ---------- LUZ DEL TABLERO ----------

# EL TABLERO (CAPA 2) TIENE SUS PROPIAS LUCES: UNA LUNA FRÍA CASI DESDE ARRIBA CON SOMBRA SUAVE,
# UN RELLENO AZUL PARA QUE LOS LADOS NO QUEDEN NEGROS Y UNA LUZ DE BORDE DESDE ATRÁS
# DEL COLOR DE LA AURORA, QUE DIBUJA EL CONTORNO DEL BLOQUE Y DE LAS PLACAS
func _crear_luces_tablero(a: Array) -> void:
	var principal := DirectionalLight3D.new()
	principal.light_color = Color(0.92, 0.96, 1.0)
	principal.light_energy = 1.05
	principal.light_cull_mask = Casilla.CAPA_TABLERO
	principal.shadow_enabled = Opciones.sombras()
	principal.shadow_opacity = 0.88
	principal.shadow_blur = 0.9   # SOMBRA MÁS DEFINIDA: SE VE DÓNDE ESTÁ PARADO EL BLOQUE
	principal.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	principal.directional_shadow_max_distance = 40.0
	add_child(principal)
	_luz_principal = principal
	principal.basis = Basis.looking_at(-Vector3(-0.55, 1.0, 0.3).normalized(), Vector3.UP)   # DESDE ARRIBA A LA DERECHA: LA SOMBRA CAE A LA IZQUIERDA, DONDE SE VE
	var relleno := DirectionalLight3D.new()
	relleno.light_color = Color(0.45, 0.6, 0.95)
	relleno.light_energy = 0.35
	relleno.light_cull_mask = Casilla.CAPA_TABLERO
	add_child(relleno)
	relleno.basis = Basis.looking_at(-Vector3(0.6, 0.4, 0.7).normalized(), Vector3.UP)
	_luz_borde = DirectionalLight3D.new()
	_luz_borde.light_color = Color(1.0, 0.45, 0.15) if _lava else (a[0] as Color).lerp(Color.WHITE, 0.35)
	_luz_borde.light_energy = 0.55
	_luz_borde.light_cull_mask = Casilla.CAPA_TABLERO
	add_child(_luz_borde)
	_luz_borde.basis = Basis.looking_at(-Vector3(0.1, 0.35, -1.0).normalized(), Vector3.UP)
	if _lava:
		# LA LAVA ALUMBRA EL HIELO DESDE ABAJO, NARANJA
		var abajo := DirectionalLight3D.new()
		abajo.light_color = Color(1.0, 0.42, 0.12)
		abajo.light_energy = 0.9
		abajo.light_cull_mask = Casilla.CAPA_TABLERO
		add_child(abajo)
		abajo.basis = Basis.looking_at(-Vector3(0.25, -1.0, 0.35).normalized(), Vector3.UP)

# ---------- NIEVE ----------

func _crear_nieve() -> void:
	# COPO REDONDO Y BLANDO: LA MISMA MOTA REDONDA DEL POLVO Y EL ROCÍO (efectos.gd)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.09, 0.09)
	cuadro.material = Efectos.material_mota(Color(1.0, 0.55, 0.18, 0.9) if _lava else Color(0.85, 0.92, 1.0, 0.55))

	_nieve = CPUParticles3D.new()
	_nieve.amount = cantidad
	_nieve.lifetime = 10.0
	_nieve.preprocess = 10.0           # EMPIEZA YA LLENO DE COPOS
	_nieve.local_coords = false
	_nieve.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_nieve.emission_box_extents = Vector3(radio, 0.2, radio)
	_nieve.direction = Vector3(0.1, -1.0, 0.05)
	_nieve.spread = 8.0
	_nieve.initial_velocity_min = 0.5
	_nieve.initial_velocity_max = 0.9
	_nieve.gravity = Vector3(0.12, -0.05, 0.05)   # UNA BRISA LEVE
	_nieve.scale_amount_min = 0.5
	_nieve.scale_amount_max = 1.3
	if _lava:
		# BRASAS: SALEN DE LA LAVA Y SUBEN DESPACIO, MECIÉNDOSE
		_nieve.direction = Vector3(0.05, 1.0, 0.0)
		_nieve.initial_velocity_min = 0.4
		_nieve.initial_velocity_max = 1.1
		_nieve.gravity = Vector3(0.15, 0.12, 0.05)
		_nieve.lifetime = 9.0
		_nieve.preprocess = 9.0
	_nieve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nieve.mesh = cuadro
	add_child(_nieve)

func _seguir() -> void:
	if _camara == null:
		# EN EL MENÚ (vitrina.gd) NO HAY CÁMARA DE JUEGO: LA ISLA ESTÁ EN EL CENTRO Y ES PEQUEÑA
		if _nieve:
			_nieve.position = Vector3(0, altura, 0)
		return
	if _camara == null or _nieve == null:
		return
	_nieve.global_position = _camara.centro + Vector3(0, Caida.AGUA + 0.3 if _lava else altura, 0)
