extends Node3D

const WORLD_SIZE := 90.0
const GRID := 72
const WATER_LEVEL := 0.8

var terrain_noise := FastNoiseLite.new()
var grass_material: StandardMaterial3D
var flower_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
    _setup_environment()
    _setup_materials()
    _create_terrain()
    _create_lake()
    _scatter_nature()
    _create_landmarks()
    _create_player()
    _create_hud()

func _setup_environment() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#6e9db5")
    sky_mat.sky_horizon_color = Color("#d8e3df")
    sky_mat.ground_bottom_color = Color("#7b8875")
    sky_mat.ground_horizon_color = Color("#d8e3df")
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#d8e4dc")
    env.ambient_light_energy = 0.8
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color("#c7d9d6")
    env.fog_density = 0.006
    env_node.environment = env
    add_child(env_node)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_color = Color("#fff0d7")
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _setup_materials() -> void:
    grass_material = _mat("#91a982", 1.0)
    # Keep the procedural meadow visible even if browser/GPU face winding differs.
    grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    flower_materials = [
        _mat("#f1ead8", 0.9),
        _mat("#d9c8c2", 0.9),
        _mat("#c6d5d0", 0.9),
        _mat("#e4d7a9", 0.9)
    ]

func _mat(color: String, roughness: float = 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(color)
    m.roughness = roughness
    return m

func _height(x: float, z: float) -> float:
    var broad := terrain_noise.get_noise_2d(x * 0.035, z * 0.035) * 4.8
    var small := terrain_noise.get_noise_2d(x * 0.11 + 90.0, z * 0.11) * 0.65
    var lake_basin := Vector2(x - 12.0, z + 5.0).length()
    var basin: float = -maxf(0.0, 1.0 - lake_basin / 15.0) * 1.7
    return broad + small + basin

func _create_terrain() -> void:
    terrain_noise.seed = 19
    terrain_noise.frequency = 0.8
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z in range(GRID):
        for x in range(GRID):
            var x0 := -WORLD_SIZE * 0.5 + WORLD_SIZE * float(x) / GRID
            var x1 := -WORLD_SIZE * 0.5 + WORLD_SIZE * float(x + 1) / GRID
            var z0 := -WORLD_SIZE * 0.5 + WORLD_SIZE * float(z) / GRID
            var z1 := -WORLD_SIZE * 0.5 + WORLD_SIZE * float(z + 1) / GRID
            _add_terrain_triangle(st, Vector3(x0, _height(x0,z0), z0), Vector3(x1, _height(x1,z0), z0), Vector3(x0, _height(x0,z1), z1))
            _add_terrain_triangle(st, Vector3(x1, _height(x1,z0), z0), Vector3(x1, _height(x1,z1), z1), Vector3(x0, _height(x0,z1), z1))
    st.generate_normals()
    var mesh := st.commit()

    # Reliable visible ground plane beneath the sculpted terrain. This also prevents
    # a blank sky/horizon if a mobile WebGL driver drops the procedural surface.
    var ground := MeshInstance3D.new()
    ground.name = "GroundFallback"
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(WORLD_SIZE + 30.0, WORLD_SIZE + 30.0)
    ground.mesh = ground_mesh
    ground.position.y = -2.8
    var ground_mat := _mat("#91a982", 1.0)
    ground_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    ground.material_override = ground_mat
    add_child(ground)

    var ground_body := StaticBody3D.new()
    ground_body.name = "GroundFallbackCollision"
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(WORLD_SIZE + 30.0, 0.5, WORLD_SIZE + 30.0)
    ground_collision.shape = ground_shape
    ground_collision.position.y = -3.05
    ground_body.add_child(ground_collision)
    add_child(ground_body)

    var terrain := MeshInstance3D.new()
    terrain.name = "RollingMeadow"
    terrain.mesh = mesh
    terrain.material_override = grass_material
    add_child(terrain)

    var body := StaticBody3D.new()
    body.name = "TerrainCollision"
    var collision := CollisionShape3D.new()
    var shape := ConcavePolygonShape3D.new()
    shape.set_faces(mesh.get_faces())
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _add_terrain_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    # Godot's terrain surface faces upward when vertices are submitted in this winding order.
    # The previous order generated downward-facing normals, so the meadow could disappear
    # under back-face culling in the browser renderer.
    st.set_uv(Vector2(c.x, c.z)); st.add_vertex(c)
    st.set_uv(Vector2(b.x, b.z)); st.add_vertex(b)
    st.set_uv(Vector2(a.x, a.z)); st.add_vertex(a)

func _create_lake() -> void:
    var water := MeshInstance3D.new()
    water.name = "Stillwater"
    var plane := PlaneMesh.new()
    plane.size = Vector2(21, 16)
    water.mesh = plane
    water.position = Vector3(12, WATER_LEVEL, -5)
    var water_mat := StandardMaterial3D.new()
    water_mat.albedo_color = Color(0.48, 0.68, 0.72, 0.78)
    water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water_mat.roughness = 0.22
    water_mat.metallic = 0.08
    water.material_override = water_mat
    add_child(water)

func _scatter_nature() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 702
    for i in range(125):
        var x := rng.randf_range(-39, 39)
        var z := rng.randf_range(-39, 39)
        if Vector2(x - 12, z + 5).length() < 12.5:
            continue
        var h := _height(x, z)
        _create_tree(Vector3(x, h, z), rng.randf_range(0.75, 1.35), rng)

    for i in range(300):
        var x := rng.randf_range(-40, 40)
        var z := rng.randf_range(-40, 40)
        if Vector2(x - 12, z + 5).length() < 12.0:
            continue
        _create_flower(Vector3(x, _height(x,z), z), rng)

    for i in range(55):
        var x := rng.randf_range(-38, 38)
        var z := rng.randf_range(-38, 38)
        if Vector2(x - 12, z + 5).length() < 13.0:
            continue
        _create_rock(Vector3(x, _height(x,z), z), rng)

func _create_tree(pos: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
    var tree := Node3D.new()
    tree.position = pos
    tree.scale = Vector3.ONE * scale_factor
    add_child(tree)

    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.12
    trunk_mesh.bottom_radius = 0.2
    trunk_mesh.height = 1.8
    trunk.mesh = trunk_mesh
    trunk.position.y = 0.9
    trunk.material_override = _mat("#897d68")
    tree.add_child(trunk)

    for j in range(3):
        var crown := MeshInstance3D.new()
        var cone := SphereMesh.new()
        cone.radius = 0.95 - j * 0.13
        cone.height = 1.45
        crown.mesh = cone
        crown.position = Vector3(0, 1.8 + j * 0.62, 0)
        crown.scale = Vector3(1.0, 1.0, 1.0)
        crown.material_override = _mat(["#718c76", "#809b80", "#91a78a"][j])
        tree.add_child(crown)

func _create_flower(pos: Vector3, rng: RandomNumberGenerator) -> void:
    var stem := MeshInstance3D.new()
    var stem_mesh := CylinderMesh.new()
    stem_mesh.top_radius = 0.018
    stem_mesh.bottom_radius = 0.025
    stem_mesh.height = rng.randf_range(0.22, 0.42)
    stem.mesh = stem_mesh
    stem.position = pos + Vector3(0, stem_mesh.height * 0.5, 0)
    stem.material_override = _mat("#6e8a6e")
    add_child(stem)

    var bloom := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.085
    sphere.height = 0.12
    bloom.mesh = sphere
    bloom.position = pos + Vector3(0, stem_mesh.height + 0.02, 0)
    bloom.material_override = flower_materials[rng.randi_range(0, flower_materials.size() - 1)]
    add_child(bloom)

func _create_rock(pos: Vector3, rng: RandomNumberGenerator) -> void:
    var rock := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = rng.randf_range(0.2, 0.55)
    mesh.height = mesh.radius * 1.25
    rock.mesh = mesh
    rock.position = pos + Vector3(0, mesh.radius * 0.35, 0)
    rock.scale = Vector3(1.25, 0.7, 0.9)
    rock.rotation.y = rng.randf_range(0, TAU)
    rock.material_override = _mat("#aaa99b")
    add_child(rock)

func _create_landmarks() -> void:
    # A simple standing stone gives the player a distant point of interest.
    var stone := MeshInstance3D.new()
    var stone_mesh := BoxMesh.new()
    stone_mesh.size = Vector3(1.0, 3.2, 0.45)
    stone.mesh = stone_mesh
    stone.position = Vector3(-18, _height(-18, -18) + 1.6, -18)
    stone.rotation_degrees.y = -18
    stone.material_override = _mat("#d6d2c5")
    add_child(stone)

    var marker := Area3D.new()
    marker.name = "QuietMarker"
    marker.position = Vector3(-18, _height(-18, -18) + 1.6, -18)
    marker.add_to_group("discoverable")
    var shape_node := CollisionShape3D.new()
    var sphere_shape := SphereShape3D.new()
    sphere_shape.radius = 2.0
    shape_node.shape = sphere_shape
    marker.add_child(shape_node)
    marker.body_entered.connect(_on_marker_entered)
    add_child(marker)

func _on_marker_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        _show_discovery("A marker with no name. Maybe it is here to help you remember.")

func _create_player() -> void:
    var player := CharacterBody3D.new()
    player.name = "Player"
    player.set_script(load("res://scripts/player.gd"))
    player.position = Vector3(0, _height(0, 20) + 1.1, 20)
    add_child(player)

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "HUD"
    add_child(layer)

    var title := Label.new()
    title.text = "B R E E Z E"
    title.position = Vector2(28, 24)
    title.add_theme_font_size_override("font_size", 14)
    title.add_theme_color_override("font_color", Color("#344b4b"))
    layer.add_child(title)

    var controls := Label.new()
    controls.text = "WASD  MOVE     SPACE  JUMP     E  INTERACT     RIGHT MOUSE  LOOK"
    controls.position = Vector2(28, 52)
    controls.add_theme_font_size_override("font_size", 11)
    controls.add_theme_color_override("font_color", Color("#536b69"))
    layer.add_child(controls)

func _show_discovery(message: String) -> void:
    _show_message(message)

func _show_message(message: String) -> void:
    var old := get_node_or_null("DiscoveryMessage")
    if old:
        old.queue_free()
    var layer := CanvasLayer.new()
    layer.name = "DiscoveryMessage"
    add_child(layer)
    var label := Label.new()
    label.text = message
    label.anchor_left = 0.5
    label.anchor_right = 0.5
    label.anchor_top = 1.0
    label.anchor_bottom = 1.0
    label.offset_left = -300
    label.offset_right = 300
    label.offset_top = -100
    label.offset_bottom = -55
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 15)
    label.add_theme_color_override("font_color", Color("#344b4b"))
    layer.add_child(label)
    await get_tree().create_timer(4.0).timeout
    if is_instance_valid(layer):
        layer.queue_free()
