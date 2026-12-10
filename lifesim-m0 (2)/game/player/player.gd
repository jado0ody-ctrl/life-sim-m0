class_name Player
extends CharacterBody3D
## First-person body. Movement comes from TouchControls (or the scripted walk used by measured runs).
## The camera stays at eye height inside the body: the player always sees through the character's eyes.

const SPEED := 3.2
const GRAVITY := 18.0
const ACCEL := 22.0  # m/s^2 when starting to move
const DECEL := 28.0  # m/s^2 when stopping
const LOOK_SMOOTH := 28.0  # higher = snappier camera
const DEADZONE := 0.12
const JUMP_SPEED := 5.6  # about 0.87 m with GRAVITY 18: clears kerbs and benches, not walls
const COYOTE_TIME := 0.10  # a jump is still allowed this long after walking off an edge
const JUMP_BUFFER := 0.12  # a tap just before landing still counts

var yaw := 0.0
var pitch := 0.0
var look_sens := 0.004
var move_input := Vector2.ZERO  # x = right, y = forward
var camera: Camera3D
var ray: RayCast3D
var autowalk := false
var auto_target := Vector3.ZERO
var _pending_look := Vector2.ZERO
var _coyote := 0.0
var _jump_buffer := 0.0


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
    _pending_look = Vector2.ZERO
    rotation.y = yaw


func add_look(d: Vector2) -> void:
    _pending_look += d


## Called by the JUMP button. The jump only happens if the player is (or just was) standing on the ground.
func request_jump() -> void:
    _jump_buffer = JUMP_BUFFER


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


func _process(delta: float) -> void:
    # camera smoothing: apply a frame-rate independent share of the pending drag each frame
    var take := _pending_look * (1.0 - exp(-LOOK_SMOOTH * delta))
    _pending_look -= take
    yaw -= take.x * look_sens
    pitch = clampf(pitch - take.y * look_sens, -1.2, 1.2)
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
        var mv := move_input
        var ml := mv.length()
        if ml < DEADZONE:
            mv = Vector2.ZERO
        else:
            mv = mv.normalized() * pow(minf((ml - DEADZONE) / (1.0 - DEADZONE), 1.0), 1.3)
        var b2 := Basis(Vector3.UP, yaw)
        dir = b2.x * mv.x + (-b2.z) * mv.y
    if dir.length() > 1.0:
        dir = dir.normalized()
    var target_v := Vector3(dir.x, 0.0, dir.z) * SPEED
    var rate := DECEL
    if target_v.length() > 0.01:
        rate = ACCEL
    var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(target_v, rate * delta)
    velocity.x = hv.x
    velocity.z = hv.z
    if is_on_floor():
        _coyote = COYOTE_TIME
    else:
        _coyote = maxf(0.0, _coyote - delta)
    _jump_buffer = maxf(0.0, _jump_buffer - delta)
    var jumped := false
    if _jump_buffer > 0.0 and _coyote > 0.0 and not autowalk:
        velocity.y = JUMP_SPEED
        _jump_buffer = 0.0
        _coyote = 0.0  # used up: no second jump while airborne
        jumped = true
    if not jumped:
        if is_on_floor():
            velocity.y = -0.5
        else:
            velocity.y -= GRAVITY * delta
    move_and_slide()
