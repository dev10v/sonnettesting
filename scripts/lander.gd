class_name LunarLander
extends RigidBody3D

signal landed(hard: bool)
signal telemetry(altitude: float, vertical_speed: float, throttle: float)

const MAX_THRUST: float = 45000.0
const THROTTLE_RATE: float = 0.35
const CONTROL_TORQUE: float = 90000.0
const HARD_LANDING_SPEED: float = 2.0
const CONTACT_DAMPING: float = 0.7
const LEG_SPACING: float = 2.0
const CAMERA_DISTANCE: float = 11.0
@export var starting_throttle: float = 0.0
var throttle: float = 0.0
var has_landed: bool = false
var camera: Camera3D
var plume: GPUParticles3D

func _ready() -> void:
    throttle = starting_throttle
    body_entered.connect(_on_body_entered)
    _build_lander()

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
    if has_landed:
        return
    var delta: float = state.step
    throttle = clampf(throttle + (Input.get_action_strength("thrust_up") - Input.get_action_strength("thrust_down")) * THROTTLE_RATE * delta, 0.0, 1.0)
    # The exhaust points along local -Y, so reaction thrust points along +Y.
    state.apply_central_force(state.transform.basis.y * MAX_THRUST * throttle)
    var pitch: float = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    var roll: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    state.apply_torque(state.transform.basis * Vector3(pitch, 0.0, -roll) * CONTROL_TORQUE)

func _process(_delta: float) -> void:
    telemetry.emit(global_position.y, linear_velocity.y, throttle)
    if plume:
        plume.emitting = throttle > 0.05 and not has_landed

func _on_body_entered(body: Node) -> void:
    if has_landed or not body.is_in_group("terrain"):
        return
    var hard: bool = absf(linear_velocity.y) > HARD_LANDING_SPEED
    # Impulse is momentum, not velocity: mass is required for a 70% reduction.
    apply_central_impulse(-linear_velocity * mass * CONTACT_DAMPING)
    has_landed = true
    throttle = 0.0
    landed.emit(hard)

func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metal
    material.roughness = rough
    return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
    var mesh: BoxMesh = BoxMesh.new()
    mesh.size = size
    var instance: MeshInstance3D = MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)

func _build_lander() -> void:
    var gold: StandardMaterial3D = LunarMaterials.foil()
    var silver: StandardMaterial3D = _material(Color(0.85, 0.85, 0.9), 1.0, 0.15)
    var collision: CollisionShape3D = CollisionShape3D.new()
    var shape: BoxShape3D = BoxShape3D.new()
    shape.size = Vector3(4.6, 2.8, 4.6)
    collision.shape = shape
    collision.position.y = -0.5
    add_child(collision)
    _box(self, Vector3(3.2, 1.5, 3.2), Vector3.ZERO, gold)
    _box(self, Vector3(2.2, 1.6, 2.2), Vector3(0, 1.45, 0), silver)
    for x: int in [-1, 1]:
        for z: int in [-1, 1]:
            _box(self, Vector3(0.18, 1.8, 0.18), Vector3(x * LEG_SPACING, -0.7, z * LEG_SPACING), silver)
            _box(self, Vector3(0.9, 0.16, 0.9), Vector3(x * LEG_SPACING, -1.65, z * LEG_SPACING), gold)
    # Decorative braces, tanks, and ladder do not alter the existing collision body.
    for x: int in [-1, 1]:
        for z: int in [-1, 1]:
            var tank: MeshInstance3D = MeshInstance3D.new()
            var tank_mesh: SphereMesh = SphereMesh.new()
            tank_mesh.radius = 0.48
            tank_mesh.height = 0.96
            tank.mesh = tank_mesh
            tank.material_override = silver
            tank.position = Vector3(x * 1.2, 0.15, z * 1.2)
            add_child(tank)
            _brace(Vector3(x * 1.1, 0.0, z * 1.1), Vector3(x * LEG_SPACING, -1.5, z * LEG_SPACING), silver)
    for x: float in [-0.35, 0.35]:
        _box(self, Vector3(0.07, 2.3, 0.07), Vector3(x, -0.3, 1.75), silver)
    for rung: int in 7:
        _box(self, Vector3(0.7, 0.06, 0.07), Vector3(0.0, -1.3 + rung * 0.34, 1.75), silver)
    camera = Camera3D.new()
    camera.position = Vector3(0, 5, CAMERA_DISTANCE)
    add_child(camera)
    camera.look_at(global_position, Vector3.UP)
    camera.current = true
    plume = GPUParticles3D.new()
    plume.amount = 80
    plume.lifetime = 1.5
    plume.position.y = -1.5
    var particle_material: ParticleProcessMaterial = ParticleProcessMaterial.new()
    particle_material.direction = Vector3(0, -1, 0)
    particle_material.spread = 50.0
    particle_material.initial_velocity_min = 1.0
    particle_material.initial_velocity_max = 3.0
    particle_material.gravity = Vector3(0, -0.3, 0)
    plume.process_material = particle_material
    var quad: QuadMesh = QuadMesh.new()
    quad.size = Vector2(0.7, 0.7)
    var dust: ShaderMaterial = ShaderMaterial.new()
    dust.shader = load("res://shaders/dust_plume.gdshader")
    quad.material = dust
    plume.draw_pass_1 = quad
    add_child(plume)
    plume.emitting = false

func _brace(start: Vector3, end: Vector3, material: Material) -> void:
    var beam: MeshInstance3D = MeshInstance3D.new()
    var mesh: CylinderMesh = CylinderMesh.new()
    mesh.top_radius = 0.045
    mesh.bottom_radius = 0.045
    mesh.height = start.distance_to(end)
    beam.mesh = mesh
    beam.material_override = material
    beam.position = (start + end) * 0.5
    var direction: Vector3 = (end - start).normalized()
    beam.quaternion = Quaternion(Vector3.UP, direction)
    add_child(beam)
