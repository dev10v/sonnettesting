class_name LunarHUD
extends CanvasLayer

const MARGIN: float = 50.0
const MARKER_WIDTH: float = 140.0
const MARKER_HEIGHT: float = 24.0
const PANEL_CLEARANCE: float = 145.0
var panel: PanelContainer
var label: Label
var oxygen_bar: ProgressBar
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
    var content: VBoxContainer = VBoxContainer.new()
    panel.add_child(content)
    label = Label.new()
    label.add_theme_font_size_override("font_size", 16)
    label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
    content.add_child(label)
    oxygen_bar = ProgressBar.new()
    oxygen_bar.max_value = 100.0
    oxygen_bar.value = 100.0
    oxygen_bar.custom_minimum_size = Vector2(180.0, 8.0)
    oxygen_bar.show_percentage = false
    oxygen_bar.visible = false
    content.add_child(oxygen_bar)
    marker = Label.new()
    marker.visible = false
    add_child(marker)

func _process(_delta: float) -> void:
    label.text = status + "\n" + vital_text
    if not is_instance_valid(camera) or not is_instance_valid(lander) or not visor.visible:
        marker.visible = false
        return
    var target: Vector3 = lander.global_position
    var local_target: Vector3 = camera.to_local(target)
    var behind: bool = local_target.z >= 0.0
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var center: Vector2 = viewport_size * 0.5
    var screen: Vector2 = camera.unproject_position(target) if not behind else center
    var min_pos: Vector2 = Vector2(MARGIN, MARGIN + PANEL_CLEARANCE)
    var max_pos: Vector2 = Vector2(maxf(min_pos.x, viewport_size.x - MARGIN - MARKER_WIDTH), maxf(min_pos.y, viewport_size.y - MARGIN - MARKER_HEIGHT))
    var offscreen: bool = behind or screen.x < min_pos.x or screen.x > max_pos.x or screen.y < min_pos.y or screen.y > max_pos.y
    var symbol: String = "◆"
    if offscreen:
        # Camera-local XY gives the direction even when projection flips behind us.
        var direction: Vector2 = Vector2(local_target.x, -local_target.y)
        if direction.length_squared() < 0.0001:
            direction = Vector2.RIGHT
        direction = direction.normalized()
        var horizontal: float = (max_pos.x - center.x if direction.x > 0.0 else min_pos.x - center.x) / direction.x if absf(direction.x) > 0.0001 else INF
        var vertical: float = (max_pos.y - center.y if direction.y > 0.0 else min_pos.y - center.y) / direction.y if absf(direction.y) > 0.0001 else INF
        screen = center + direction * maxf(0.0, minf(horizontal, vertical))
        symbol = "→" if absf(direction.x) >= absf(direction.y) and direction.x > 0.0 else "←" if absf(direction.x) >= absf(direction.y) else "↓" if direction.y > 0.0 else "↑"
    marker.position = Vector2(clampf(screen.x, min_pos.x, max_pos.x), clampf(screen.y, min_pos.y, max_pos.y))
    marker.text = symbol + " LANDER  %d m" % int(camera.global_position.distance_to(target))
    marker.visible = true
    var mat: ShaderMaterial = visor.material as ShaderMaterial
    if astronaut:
        var sun: Vector3 = astronaut.get("sun_direction")
        mat.set_shader_parameter("sun_glare", maxf(0.0, -camera.global_basis.z.dot(sun)))

func update_telemetry(altitude: float, vertical_speed: float, throttle: float) -> void:
    if not visor.visible:
        vital_text = "ALT %.1f m   |   V/S %.1f m/s   |   THRUST %d%%" % [altitude, vertical_speed, int(throttle * 100.0)]

func update_vitals(oxygen: float, battery: float, temperature: float) -> void:
    oxygen_bar.visible = true
    oxygen_bar.value = oxygen
    var heading: float = fposmod(rad_to_deg(atan2(-camera.global_basis.z.x, -camera.global_basis.z.z)), 360.0)
    vital_text = "O₂ %d%%   |   BATTERY %d%%   |   %+.0f°C   |   1.62 m/s²   |   %03d°" % [int(oxygen), int(battery), temperature, int(heading)]
