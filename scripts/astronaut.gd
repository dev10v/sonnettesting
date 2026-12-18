class_name LunarAstronaut
extends CharacterBody3D

signal vitals_changed(oxygen: float, battery: float, temperature: float)
signal step_taken(position: Vector3)
signal equipment_requested(position: Vector3)

const GRAVITY: float = 1.62
const SPEED: float = 3.0
const JUMP_VELOCITY: float = 2.0
const SMOOTHING: float = 8.0
const MOUSE_SENSITIVITY: float = 0.002
const OXYGEN_DRAIN: float = 0.025
const BATTERY_DRAIN: float = 0.08
const STEP_INTERVAL: float = 0.55
const SUN_TEMPERATURE: float = 120.0
const SHADE_TEMPERATURE: float = -127.0
var oxygen: float = 100.0
var battery: float = 100.0
var temperature: float = SUN_TEMPERATURE
var head: Node3D
var camera: Camera3D
var lamp: SpotLight3D
var step_timer: float = 0.0
var sun_direction: Vector3 = Vector3.UP

func _ready() -> void:
    floor_max_angle = deg_to_rad(50.0)
    var collision: CollisionShape3D = CollisionShape3D.new()
    var capsule: CapsuleShape3D = CapsuleShape3D.new()
    capsule.radius = 0.35
    capsule.height = 1.8
    collision.shape = capsule
    collision.position.y = 0.9
    add_child(collision)
    head = Node3D.new()
    head.position.y = 1.6
    add_child(head)
    camera = Camera3D.new()
    head.add_child(camera)
    lamp = SpotLight3D.new()
    lamp.light_energy = 2.0
    lamp.spot_range = 15.0
    lamp.spot_angle = 35.0
    lamp.visible = false
    head.add_child(lamp)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        head.rotation.x = clampf(head.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.5, 1.5)
    if event.is_action_pressed("flashlight") and battery > 0.0:
        lamp.visible = not lamp.visible
    if event.is_action_pressed("deploy"):
        equipment_requested.emit(global_position - global_basis.z * 2.0)
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    velocity.y -= GRAVITY * delta
    var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction: Vector3 = global_basis * Vector3(input.x, 0.0, input.y)
    var blend: float = 1.0 - exp(-SMOOTHING * delta)
    velocity.x = lerpf(velocity.x, direction.x * SPEED, blend)
    velocity.z = lerpf(velocity.z, direction.z * SPEED, blend)
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = JUMP_VELOCITY
    move_and_slide()
    if input.length() > 0.1 or not is_on_floor():
        oxygen = maxf(0.0, oxygen - OXYGEN_DRAIN * delta)
    if lamp.visible:
        battery = maxf(0.0, battery - BATTERY_DRAIN * delta)
        if battery <= 0.0:
            lamp.visible = false
    if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5:
        step_timer -= delta
        if step_timer <= 0.0:
            step_timer = STEP_INTERVAL
            step_taken.emit(global_position)
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.UP + sun_direction * 200.0)
    query.exclude = [get_rid()]
    var in_shadow: bool = not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
    temperature = SHADE_TEMPERATURE if in_shadow else SUN_TEMPERATURE
    vitals_changed.emit(oxygen, battery, temperature)
