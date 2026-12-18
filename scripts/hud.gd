class_name LunarHUD
extends CanvasLayer

const MARGIN: float = 50.0
var panel: PanelContainer
var label: Label
var marker: Label
var visor: ColorRect
var astronaut: CharacterBody3D
var lander: RigidBody3D
var camera: Camera3D
var status: String = "DESCENT  •  SPACE / SHIFT THROTTLE  •  WASD TILT"
var vital_text: String = "O₂ 100%   |   BATTERY 100%   |   +120°C   |   1.62 m/s²"

func _ready() -> void:
    visor = ColorRect.new()
    visor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader_material: ShaderMaterial = ShaderMaterial.new()
    shader_material.shader = load("res://shaders/visor.gdshader")
    visor.material = shader_material
    visor.visible = false
    add_child(visor)
    panel = PanelContainer.new()
    panel.position = Vector2(MARGIN, MARGIN)
    var style: StyleBoxFlat = StyleBoxFlat.new()
    style.bg_color = Color(0.05, 0.05, 0.07, 0.78)
    style.border_color = Color(1, 1, 1, 0.12)
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    label = Label.new()
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
    panel.add_child(label)
    marker = Label.new()
    marker.visible = false
    add_child(marker)

func _process(_delta: float) -> void:
    label.text = status + "\n" + vital_text
    if not is_instance_valid(camera) or not is_instance_valid(lander) or not visor.visible:
        marker.visible = false
        return
    var target: Vector3 = lander.global_position
    var behind: bool = camera.is_position_behind(target)
    var screen: Vector2 = camera.unproject_position(target)
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    if behind:
        screen = viewport_size - screen
    screen.x = clampf(screen.x, MARGIN, viewport_size.x - MARGIN - 100.0)
    screen.y = clampf(screen.y, MARGIN + 90.0, viewport_size.y - MARGIN)
    marker.position = screen
    marker.text = ("◀ " if behind else "◆ ") + "LANDER  %d m" % int(camera.global_position.distance_to(target))
    marker.visible = true
    var mat: ShaderMaterial = visor.material as ShaderMaterial
    if astronaut:
        var sun: Vector3 = astronaut.get("sun_direction")
        mat.set_shader_parameter("sun_glare", maxf(0.0, -camera.global_basis.z.dot(sun)))

func update_telemetry(altitude: float, vertical_speed: float, throttle: float) -> void:
    if not visor.visible:
        vital_text = "ALT %.1f m   |   V/S %.1f m/s   |   THRUST %d%%" % [altitude, vertical_speed, int(throttle * 100.0)]

func update_vitals(oxygen: float, battery: float, temperature: float) -> void:
    var heading: float = fposmod(rad_to_deg(atan2(-camera.global_basis.z.x, -camera.global_basis.z.z)), 360.0)
    vital_text = "O₂ %d%%   |   BATTERY %d%%   |   %+.0f°C   |   1.62 m/s²   |   %03d°" % [int(oxygen), int(battery), temperature, int(heading)]
