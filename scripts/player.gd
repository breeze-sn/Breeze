extends CharacterBody3D

@export var walk_speed := 5.0
@export var run_speed := 7.2
@export var acceleration := 18.0
@export var gravity := 20.0
@export var jump_velocity := 6.0
@export var mouse_sensitivity := 0.0025

var pivot: Node3D
var camera: Camera3D
var pitch := -0.28

func _ready() -> void:
    add_to_group("player")
    _make_visual()
    _make_camera()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _make_visual() -> void:
    var visual := Node3D.new()
    visual.name = "CharacterVisual"
    add_child(visual)

    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.29
    capsule.height = 1.35
    body.mesh = capsule
    body.position.y = 0.76
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#eee9dc")
    material.roughness = 0.9
    body.material_override = material
    visual.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.42
    head.mesh = head_mesh
    head.position = Vector3(0, 1.48, 0)
    head.material_override = material
    visual.add_child(head)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.29
    shape.height = 1.55
    collision.shape = shape
    collision.position.y = 0.78
    add_child(collision)

func _make_camera() -> void:
    pivot = Node3D.new()
    pivot.position = Vector3(0, 1.45, 0)
    add_child(pivot)

    var spring := SpringArm3D.new()
    spring.spring_length = 6.0
    spring.margin = 0.25
    # The character faces -Z. Rotate the arm so its camera sits behind the character (+Z).
    spring.rotation.y = PI
    pivot.add_child(spring)

    camera = Camera3D.new()
    camera.position = Vector3.ZERO
    # Counter-rotate the camera so it still looks toward the world in front of the character.
    camera.rotation.y = PI
    camera.fov = 62.0
    camera.current = true
    spring.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        pivot.rotation.y -= event.relative.x * mouse_sensitivity
        pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -0.75, 0.25)
        pivot.rotation.x = pitch
    elif event.is_action_pressed("interact"):
        _interact()

func _physics_process(delta: float) -> void:
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var forward := -pivot.global_basis.z
    var right := pivot.global_basis.x
    var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
    var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
    var target := direction * speed

    velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        if Input.is_action_just_pressed("jump"):
            velocity.y = jump_velocity
        elif velocity.y < 0:
            velocity.y = -0.1

    if direction.length() > 0.1:
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 9.0 * delta)

    move_and_slide()

func _interact() -> void:
    var origin := camera.global_position
    var target := origin + (-camera.global_basis.z * 3.5)
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit and hit.collider and hit.collider.has_method("interact"):
        hit.collider.interact()
