class_name LunarMaterials
extends RefCounted

const TEXTURE_SIZE: int = 256
const REGOLITH_SEED: int = 418
const FOIL_SEED: int = 731
const REGOLITH_FREQUENCY: float = 0.08
const FOIL_FREQUENCY: float = 0.045

static func noise_texture(seed_value: int, frequency: float, normal_map: bool) -> NoiseTexture2D:
    var noise: FastNoiseLite = FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = frequency
    var texture: NoiseTexture2D = NoiseTexture2D.new()
    texture.width = TEXTURE_SIZE
    texture.height = TEXTURE_SIZE
    texture.seamless = true
    texture.as_normal_map = normal_map
    texture.bump_strength = 4.0 if normal_map else 8.0
    texture.noise = noise
    return texture

static func regolith() -> StandardMaterial3D:
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = Color(0.46, 0.45, 0.42)
    material.albedo_texture = noise_texture(REGOLITH_SEED, REGOLITH_FREQUENCY, false)
    material.roughness = 0.94
    material.metallic_specular = 0.3
    material.normal_enabled = true
    material.normal_scale = 1.5
    material.normal_texture = noise_texture(REGOLITH_SEED, REGOLITH_FREQUENCY, true)
    material.uv1_triplanar = true
    material.uv1_scale = Vector3(20.0, 20.0, 20.0)
    return material

static func foil() -> StandardMaterial3D:
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = Color(0.85, 0.65, 0.25)
    material.metallic = 0.9
    material.roughness = 0.25
    material.normal_enabled = true
    material.normal_scale = 1.0
    material.normal_texture = noise_texture(FOIL_SEED, FOIL_FREQUENCY, true)
    material.uv1_triplanar = true
    return material
