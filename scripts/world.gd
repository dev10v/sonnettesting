extends Node3D

const TERRAIN_SIZE: float = 240.0
const GRID: int = 160
const ROCK_COUNT: int = 250
const CRATER_COUNT: int = 16
const START_HEIGHT: float = 24.0
const SUN_DIRECTION: Vector3 = Vector3(-0.7, 0.22, -0.3)
const EQUIPMENT_LIMIT: int = 12
const FOOTPRINT_LIFETIME: float = 120.0
const FOOTPRINT_OFFSET: float = 0.10
const FOOTPRINT_LIFT: float = 0.015
const FOOTPRINT_RAY_HEIGHT: float = 0.5
const FOOTPRINT_RAY_DEPTH: float = 1.0
var noise: FastNoiseLite = FastNoiseLite.new()
var craters: Array[Vector3] = []
var lander: LunarLander
var astronaut: LunarAstronaut
var hud: LunarHUD
var audio: LunarAudio
var can_exit: bool = false
var deployed: int = 0
var left_foot: bool = false
var regolith: StandardMaterial3D

func _ready() -> void:
    _setup_input()
    _setup_environment()
    _setup_terrain()
    _setup_rocks()
    lander = load("res://scenes/lander.tscn").instantiate() as LunarLander
    lander.position = Vector3(0, START_HEIGHT, 0)
    add_child(lander)
    astronaut = load("res://scenes/astronaut.tscn").instantiate() as LunarAstronaut
    astronaut.process_mode = Node.PROCESS_MODE_DISABLED
    add_child(astronaut)
    astronaut.visible = false
    astronaut.set("sun_direction", SUN_DIRECTION.normalized())
    hud = load("res://scenes/hud.tscn").instantiate() as LunarHUD
    add_child(hud)
    hud.set("lander", lander)
    hud.set("astronaut", astronaut)
    hud.set("camera", lander.get("camera"))
    audio = LunarAudio.new()
    add_child(audio)
    lander.landed.connect(_on_landed)
    lander.telemetry.connect(hud.update_telemetry)
    astronaut.vitals_changed.connect(hud.update_vitals)
    astronaut.step_taken.connect(_on_step)
    astronaut.step_taken.connect(audio.play_step)
    astronaut.equipment_requested.connect(_deploy_equipment)

func _process(_delta: float) -> void:
    audio.set("throttle", lander.get("throttle"))
    if can_exit and Input.is_action_just_pressed("interact"):
        can_exit = false
        var exit_pos: Vector3 = lander.global_position + lander.global_basis * Vector3(4, 0, 0)
        exit_pos.y = _height(exit_pos.x, exit_pos.z) + 0.15
        astronaut.global_position = exit_pos
        astronaut.process_mode = Node.PROCESS_MODE_INHERIT
        astronaut.visible = true
        astronaut.camera.current = true
        hud.set("camera", astronaut.get("camera"))
        hud.visor.visible = true
        hud.set("status", "LUNAR EVA  •  WASD MOVE  •  SPACE JUMP  •  F LIGHT  •  G DEPLOY")
        audio.set("walking_mode", true)
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_landed(hard: bool) -> void:
    can_exit = true
    hud.set("status", ("HARD LANDING" if hard else "LANDING CONFIRMED") + "  •  PRESS E TO EXIT")

func _setup_input() -> void:
    var keys: Dictionary = {"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D, "thrust_up": KEY_SPACE, "thrust_down": KEY_SHIFT, "jump": KEY_SPACE, "interact": KEY_E, "flashlight": KEY_F, "deploy": KEY_G}
    for action: String in keys:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        var event: InputEventKey = InputEventKey.new()
        event.physical_keycode = keys[action]
        InputMap.action_add_event(action, event)

func _setup_environment() -> void:
    var world_environment: WorldEnvironment = WorldEnvironment.new()
    var env: Environment = Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky: Sky = Sky.new()
    var sky_material: ShaderMaterial = ShaderMaterial.new()
    sky_material.shader = load("res://shaders/lunar_sky.gdshader")
    sky.sky_material = sky_material
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color.BLACK
    env.ambient_light_energy = 0.01
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.0
    env.glow_enabled = true
    env.glow_intensity = 0.3
    env.glow_hdr_threshold = 1.0
    env.ssr_enabled = true
    env.ssr_max_steps = 48
    env.sdfgi_enabled = true
    env.sdfgi_cascades = 4
    env.ssil_enabled = true
    env.volumetric_fog_enabled = false
    world_environment.environment = env
    add_child(world_environment)
    var sun: DirectionalLight3D = DirectionalLight3D.new()
    sun.light_energy = 4.0
    sun.light_color = Color(1.0, 0.98, 0.95)
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance = 200.0
    sun.directional_shadow_split_1 = 0.05
    sun.directional_shadow_split_2 = 0.15
    sun.directional_shadow_split_3 = 0.4
    sun.shadow_bias = 0.1
    sun.shadow_normal_bias = 0.8
    add_child(sun)
    sun.look_at(-SUN_DIRECTION.normalized(), Vector3.UP)

func _height(x: float, z: float) -> float:
    var height: float = noise.get_noise_2d(x, z) * 1.4
    for crater: Vector3 in craters:
        var distance: float = Vector2(x - crater.x, z - crater.y).length() / crater.z
        if distance < 1.0:
            height -= (1.0 - distance * distance) * crater.z * 0.14
        elif distance < 1.3:
            height += sin((distance - 1.0) / 0.3 * PI) * crater.z * 0.035
    # Keep the initial landing area gently sloped.
    return height * smoothstep(4.0, 14.0, Vector2(x, z).length())

func _setup_terrain() -> void:
    noise.seed = 42
    noise.frequency = 0.05
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 314159
    for i: int in CRATER_COUNT:
        var radius: float = rng.randf_range(8.0, 25.0) if i < 4 else rng.randf_range(2.0, 6.0)
        var angle: float = rng.randf_range(0.0, TAU)
        var distance: float = rng.randf_range(28.0, 100.0)
        craters.append(Vector3(cos(angle) * distance, sin(angle) * distance, radius))
    var surface: SurfaceTool = SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z: int in GRID:
        for x: int in GRID:
            var x0: float = (float(x) / GRID - 0.5) * TERRAIN_SIZE
            var x1: float = (float(x + 1) / GRID - 0.5) * TERRAIN_SIZE
            var z0: float = (float(z) / GRID - 0.5) * TERRAIN_SIZE
            var z1: float = (float(z + 1) / GRID - 0.5) * TERRAIN_SIZE
            var a: Vector3 = Vector3(x0, _height(x0, z0), z0)
            var b: Vector3 = Vector3(x1, _height(x1, z0), z0)
            var c: Vector3 = Vector3(x0, _height(x0, z1), z1)
            var d: Vector3 = Vector3(x1, _height(x1, z1), z1)
            for vertex: Vector3 in [a, b, c, b, d, c]:
                surface.set_uv(Vector2(vertex.x, vertex.z) / TERRAIN_SIZE)
                surface.add_vertex(vertex)
    surface.generate_normals()
    var terrain_mesh: ArrayMesh = surface.commit()
    regolith = LunarMaterials.regolith()
    var terrain: MeshInstance3D = MeshInstance3D.new()
    terrain.mesh = terrain_mesh
    terrain.material_override = regolith
    add_child(terrain)
    terrain.create_trimesh_collision()
    terrain.get_child(0).add_to_group("terrain")

func _setup_rocks() -> void:
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 2718
    var rock_mesh: SphereMesh = SphereMesh.new()
    rock_mesh.radius = 0.5
    rock_mesh.height = 0.7
    rock_mesh.radial_segments = 7
    rock_mesh.rings = 4
    rock_mesh.material = regolith
    var multi: MultiMesh = MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = rock_mesh
    multi.instance_count = ROCK_COUNT
    for i: int in ROCK_COUNT:
        var x: float = rng.randf_range(-110, 110)
        var z: float = rng.randf_range(-110, 110)
        if Vector2(x, z).length() < 8.0:
            x += 10.0
        var scale_factor: float = rng.randf_range(0.2, 1.5)
        var basis: Basis = Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(scale_factor, scale_factor, scale_factor))
        multi.set_instance_transform(i, Transform3D(basis, Vector3(x, _height(x, z), z)))
    var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
    instance.multimesh = multi
    add_child(instance)

func _on_step(pos: Vector3) -> void:
    left_foot = not left_foot
    var foot_pos: Vector3 = pos + astronaut.global_basis.x * (FOOTPRINT_OFFSET if left_foot else -FOOTPRINT_OFFSET)
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        foot_pos + Vector3.UP * FOOTPRINT_RAY_HEIGHT,
        foot_pos - Vector3.UP * FOOTPRINT_RAY_DEPTH
    )
    query.exclude = [astronaut.get_rid()]
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or not (hit["collider"] as Node).is_in_group("terrain"):
        return
    var normal: Vector3 = hit["normal"]
    var forward: Vector3 = astronaut.global_basis.z.slide(normal).normalized()
    if forward.length_squared() < 0.0001:
        return
    var right: Vector3 = normal.cross(forward).normalized()
    forward = right.cross(normal).normalized()
    var mark: MeshInstance3D = MeshInstance3D.new()
    var mesh: BoxMesh = BoxMesh.new()
    mesh.size = Vector3(0.16, 0.01, 0.3)
    mark.mesh = mesh
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = Color(0.13, 0.12, 0.11)
    mark.material_override = material
    add_child(mark)
    mark.global_transform = Transform3D(Basis(right, normal, forward), hit["position"] + normal * FOOTPRINT_LIFT)
    get_tree().create_timer(FOOTPRINT_LIFETIME).timeout.connect(mark.queue_free)

func _deploy_equipment(pos: Vector3) -> void:
    if deployed >= EQUIPMENT_LIMIT:
        return
    deployed += 1
    pos.y = _height(pos.x, pos.z)
    var equipment: Node3D = load("res://scenes/equipment/beacon.tscn").instantiate()
    add_child(equipment)
    equipment.global_position = pos
