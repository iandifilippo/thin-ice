class_name Efectos
extends RefCounted

# EFECTOS VISUALES QUE SE CREAN Y SE BORRAN SOLOS.
# LAS MALLAS SE HACEN UNA SOLA VEZ Y SE REUSAN: ASÍ NO SE TRABA CADA VEZ QUE SALEN.
# TODAS LAS PARTÍCULAS SON REDONDAS (GOTAS, COPOS, POLVO): NADA DE CUADRITOS

static var _gota: SphereMesh
static var _trozo: SphereMesh
static var _mota: QuadMesh
static var _aro: PlaneMesh
static var _mat_agua: StandardMaterial3D
static var _curva: Curve
static var _redonda: ImageTexture

# ---------- CHAPUZÓN ----------

# CUANDO ALGO CAE AL AGUA: UNA COLUMNA DE GOTAS, GOTITAS DE LADO, UNA NUBE DE ROCÍO Y DOS ONDAS
# pos ES EL PUNTO DONDE TOCA EL AGUA
static func salpicadura(padre: Node3D, pos: Vector3) -> void:
	_gotas(padre, pos, 36, 3.5, 5.5, 14.0, 1.0)   # COLUMNA: SUBEN CASI DERECHO
	_gotas(padre, pos, 22, 1.5, 2.8, 65.0, 0.7)   # GOTITAS QUE SALEN DE LADO
	_rocio(padre, pos)
	onda(padre, pos)
	onda(padre, pos, 0.55, 2.2)

# ---------- LAVA (MUNDO 5) ----------

static var _gota_lava: SphereMesh

static func _malla_gota_lava() -> SphereMesh:
	if _gota_lava == null:
		_gota_lava = SphereMesh.new()
		_gota_lava.radius = 0.09
		_gota_lava.height = 0.18
		_gota_lava.radial_segments = 8
		_gota_lava.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.45, 0.08)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.4, 0.05)
		mat.emission_energy_multiplier = 2.4
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_gota_lava.material = mat
	return _gota_lava

# LAVA QUE SALTA: UN CHORRITO DE GOTAS BRILLANTES QUE SUBE Y CAE DE VUELTA
static func chorro_lava(padre: Node3D, pos: Vector3, fuerza := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = int(10 * fuerza) + 4
	p.lifetime = 1.3
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 16.0
	p.initial_velocity_min = 3.0 * fuerza
	p.initial_velocity_max = 5.2 * fuerza
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.scale_amount_curve = _encoger()
	p.mesh = _malla_gota_lava()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

# EL BLOQUE CAE A LA LAVA: SALPICA LAVA EN VEZ DE AGUA
static func salpicadura_lava(padre: Node3D, pos: Vector3) -> void:
	chorro_lava(padre, pos, 1.4)
	chorro_lava(padre, pos + Vector3(0.2, 0, -0.1), 0.8)

static func _gotas(padre: Node3D, pos: Vector3, cantidad: int, vel_min: float, vel_max: float, abertura: float, tam: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = cantidad
	p.lifetime = 0.75
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP
	p.spread = abertura
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.7 * tam
	p.scale_amount_max = 1.3 * tam
	p.scale_amount_curve = _encoger()   # CADA GOTA SE ACHICA HASTA DESAPARECER
	p.mesh = _malla_gota()
	# LA POSICIÓN VA ANTES DE add_child: SI NO, LA PRIMERA RÁFAGA SALE EN (0, 0, 0)
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

# ROCÍO: UNA NUBE BLANDA Y BLANCA QUE SE ABRE Y SE DISUELVE
static func _rocio(padre: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 18
	p.lifetime = 1.1
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.0
	p.scale_amount_curve = _crecer_y_borrar()
	p.color = Color(0.85, 0.95, 1.0, 0.35)
	p.mesh = _malla_mota()
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

# ONDA PLANA SOBRE EL AGUA: UN ARO BLANCO QUE SE ABRE Y SE BORRA
static func onda(padre: Node3D, pos: Vector3, retraso := 0.0, hasta := 3.0) -> void:
	var aro := MeshInstance3D.new()
	aro.mesh = _malla_aro()
	var mat := _material_aro()
	aro.material_override = mat
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.position = pos + Vector3(0, 0.03, 0)
	aro.scale = Vector3(0.4, 1, 0.4)
	aro.visible = retraso <= 0.0
	padre.add_child(aro)
	var tw := aro.create_tween()
	if retraso > 0.0:
		tw.tween_interval(retraso)
		tw.tween_callback(aro.show)
	tw.set_parallel()
	tw.tween_property(aro, "scale", Vector3(hasta, 1, hasta), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(aro.queue_free)

# ---------- HIELO QUE SE ROMPE ----------

# PEDACITOS DE HIELO QUE SALTAN Y SE HUNDEN EN EL AGUA
static func pedazos(padre: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 18
	p.lifetime = 1.3
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.mesh = _malla_trozo()
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	_polvo_en(padre, pos, 14, 0.7)

# POLVO DE HIELO: UNA NUBECITA BLANCA QUE SALE CUANDO UNA PLACA SE AGRIETA
static func polvo(padre: Node3D, pos: Vector3) -> void:
	_polvo_en(padre, pos, 10, 0.45)

static func _polvo_en(padre: Node3D, pos: Vector3, cantidad: int, fuerza: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = cantidad
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.02, 0.35)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4 * fuerza
	p.initial_velocity_max = 1.4 * fuerza
	p.gravity = Vector3(0, -1.2, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.6
	p.scale_amount_curve = _crecer_y_borrar()
	p.color = Color(0.9, 0.97, 1.0, 0.5)
	p.mesh = _malla_mota()
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

# ESTELA DE LA TIENDA: UNAS MOTITAS QUE QUEDAN DONDE EL BLOQUE EMPEZÓ A RODAR Y SE APAGAN SOLAS.
# arcoiris: CADA MOTITA DE UN COLOR
static func estela(padre: Node3D, pos: Vector3, color: Color, arcoiris := false) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 12
	p.lifetime = 0.8
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.4, 0.3, 0.4)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	p.scale_amount_curve = _encoger()
	p.mesh = _malla_mota()
	if arcoiris:
		var tonos := Gradient.new()
		tonos.set_color(0, Color.from_hsv(0.0, 0.6, 1.0))
		tonos.set_color(1, Color.from_hsv(0.85, 0.6, 1.0))
		for k in 5:
			tonos.add_point((k + 1) / 6.0, Color.from_hsv((k + 1) / 6.0 * 0.85, 0.6, 1.0))
		p.color_initial_ramp = tonos
		p.color = Color(1, 1, 1, 0.8)
	else:
		p.color = Color(color, 0.75)
	p.position = pos
	padre.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

# ---------- MALLAS (SE HACEN UNA VEZ) ----------

static func _malla_gota() -> SphereMesh:
	if _gota == null:
		_gota = SphereMesh.new()
		_gota.radius = 0.07
		_gota.height = 0.14
		_gota.radial_segments = 8
		_gota.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.8, 0.93, 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_gota.material = mat
	return _gota

# TROZO DE HIELO: UNA ESFERA APLASTADA, COMO UN GUIJARRO DE HIELO
static func _malla_trozo() -> SphereMesh:
	if _trozo == null:
		_trozo = SphereMesh.new()
		_trozo.radius = 0.075
		_trozo.height = 0.08
		_trozo.radial_segments = 7
		_trozo.rings = 3
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.7, 0.88, 1.0)
		mat.metallic = 0.2
		mat.roughness = 0.1
		_trozo.material = mat
	return _trozo

# MOTA REDONDA Y BLANDA: UN CUADRITO QUE SIEMPRE MIRA A LA CÁMARA CON UNA TEXTURA REDONDA.
# LA USAN EL POLVO, EL ROCÍO Y LA NIEVE (ambiente.gd)
static func _malla_mota() -> QuadMesh:
	if _mota == null:
		_mota = QuadMesh.new()
		_mota.size = Vector2(0.1, 0.1)
		_mota.material = material_mota(Color(1, 1, 1, 1))
	return _mota

static func material_mota(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = textura_redonda()
	mat.albedo_color = color
	mat.disable_fog = true
	return mat

# UN CÍRCULO BLANCO QUE SE DESVANECE HACIA EL BORDE, PINTADO PIXEL POR PIXEL (ASÍ NUNCA SALE CUADRADO)
static func textura_redonda() -> ImageTexture:
	if _redonda == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n / 2.0, n / 2.0)) / (n / 2.0)
				var a := clampf(1.0 - smoothstep(0.35, 1.0, d), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_redonda = ImageTexture.create_from_image(img)
	return _redonda

# UN CUADRO PLANO ACOSTADO SOBRE EL AGUA; EL ARO LO DIBUJA LA TEXTURA
static func _malla_aro() -> PlaneMesh:
	if _aro == null:
		_aro = PlaneMesh.new()
		_aro.size = Vector2(1, 1)
	return _aro

# TEXTURA REDONDA: TRANSPARENTE EN EL CENTRO, UN ARO BLANCO SUAVE Y TRANSPARENTE AL BORDE.
# CADA ONDA LLEVA SU COPIA DEL MATERIAL PARA BORRARSE POR SU CUENTA
static func _material_aro() -> StandardMaterial3D:
	if _mat_agua == null:
		var degradado := Gradient.new()
		degradado.offsets = PackedFloat32Array([0.0, 0.62, 0.8, 0.9, 1.0])
		degradado.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
		var textura := GradientTexture2D.new()
		textura.gradient = degradado
		textura.fill = GradientTexture2D.FILL_RADIAL
		textura.fill_from = Vector2(0.5, 0.5)
		textura.fill_to = Vector2(1.0, 0.5)
		textura.width = 128
		textura.height = 128
		_mat_agua = StandardMaterial3D.new()
		_mat_agua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_agua.albedo_texture = textura
		_mat_agua.albedo_color = Color(0.9, 0.97, 1.0, 0.8)
	return _mat_agua.duplicate() as StandardMaterial3D

# DE TAMAÑO NORMAL A NADA, A LO LARGO DE LA VIDA DE LA GOTA
static func _encoger() -> Curve:
	if _curva == null:
		_curva = Curve.new()
		_curva.add_point(Vector2(0, 1))
		_curva.add_point(Vector2(1, 0))
	return _curva

static var _curva2: Curve
# CRECE RÁPIDO Y SE BORRA DESPACIO (ROCÍO Y POLVO)
static func _crecer_y_borrar() -> Curve:
	if _curva2 == null:
		_curva2 = Curve.new()
		_curva2.add_point(Vector2(0, 0.3))
		_curva2.add_point(Vector2(0.3, 1.0))
		_curva2.add_point(Vector2(1, 0))
	return _curva2

# AL CARGAR EL JUEGO SE HACEN TODOS LOS EFECTOS UNA VEZ, MUY ABAJO DEL AGUA DONDE NO SE VEN.
# GODOT PREPARA LOS SHADERS LA PRIMERA VEZ QUE DIBUJA ALGO: ASÍ ESO PASA AL CARGAR Y NO EN LA PRIMERA CAÍDA
static func precalentar(padre: Node3D) -> void:
	var escondido := Vector3(0, -20, 0)
	salpicadura(padre, escondido)
	pedazos(padre, escondido)
