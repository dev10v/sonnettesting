extends Node3D

const BLINK_RATE: float = 2.0
var time: float = 0.0
var light: OmniLight3D

func _ready() -> void:
    var pole: MeshInstance3D = MeshInstance3D.new()
    var mesh: CylinderMesh = CylinderMesh.new()
    mesh.top_radius = 0.04
    mesh.bottom_radius = 0.04
    mesh.height = 1.5
    pole.mesh = mesh
    pole.position.y = 0.75
    add_child(pole)
    light = OmniLight3D.new()
    light.position.y = 1.5
    light.light_color = Color(1, 0.2, 0.2)
    light.light_energy = 0.2
    light.omni_range = 4.0
    add_child(light)

func _process(delta: float) -> void:
    time += delta
    light.visible = sin(time * BLINK_RATE * PI) > 0.0
