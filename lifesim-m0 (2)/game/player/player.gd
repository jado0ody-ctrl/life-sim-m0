class_name Player
extends CharacterBody3D
## First-person body. Movement comes from TouchControls (or the scripted walk used by measured runs).

const SPEED := 3.2
const GRAVITY := 18.0

var yaw := 0.0
var pitch := 0.0
var look_sens := 0.004
var move_input := Vector2.ZERO  # x = right, y = forward
var camera: Camera3D
var ray: RayCast3D
var autowalk := false
var auto_target := Vector3.ZERO


func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    var shape := CapsuleShape3D.new()
    shape.radius = 0.3
    shape.height = 1.7
    var cs := CollisionShape3D.new()
    cs.shape = shape
    cs.position = Vector3(0.0, 0.85, 0.0)
    add_child(cs)
    camera = Camera3D.new()
    camera.position = Vector3(0.0, 1.6, 0.0)
    camera.fov = 75.0
    camera.near = 0.05
    camera.far = 160.0
    add_child(camera)
    camera.current = true
    ray = RayCast3D.new()
    ray.target_position = Vector3(0.0, 0.0, -3.0)
    ray.collision_mask = 3
    camera.add_child(ray)


func teleport(pos: Vector3, new_yaw: float) -> void:
    global_position = pos
    velocity = Vector3.ZERO
    yaw = new_yaw
    pitch = 0.0
    rotation.y = yaw


func add_look(d: Vector2) -> void:
    yaw -= d.x * look_sens
    pitch = clampf(pitch - d.y * look_sens, -1.2, 1.2)


func target() -> Node:
    if ray.is_colliding():
        var c := ray.get_collider()
        if c != null and c.has_meta("kind"):
            return c as Node
    return null


func at_target(radius: float = 0.7) -> bool:
    var to := auto_target - global_position
    to.y = 0.0
    return to.length() < radius


func _process(_delta: float) -> void:
    rotation.y = yaw
    camera.rotation.x = pitch


func _physics_process(delta: float) -> void:
    var dir := Vector3.ZERO
    if autowalk:
        var to := auto_target - global_position
        to.y = 0.0
        if to.length() > 0.5:
            yaw = lerp_angle(yaw, atan2(-to.x, -to.z), minf(1.0, 5.0 * delta))
            var b := Basis(Vector3.UP, yaw)
            dir = -b.z
        pitch = lerpf(pitch, 0.0, 0.1)
    else:
        var b2 := Basis(Vector3.UP, yaw)
        dir = b2.x * move_input.x + (-b2.z) * move_input.y
    if dir.length() > 1.0:
        dir = dir.normalized()
    velocity.x = dir.x * SPEED
    velocity.z = dir.z * SPEED
    if is_on_floor():
        velocity.y = -0.5
    else:
        velocity.y -= GRAVITY * delta
    move_and_slide()
