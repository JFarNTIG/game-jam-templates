extends CharacterBody3D

@export var mouse_sensitivity := 0.002
@export var speed := 6.0
@export var jump_velocity := 5.0
@export var gravity := 9.8
@export var pitch_limit := deg_to_rad(80)

var pitch := 0.0
var shooting := false
var shot_timer := 0.0

@onready var cam: Camera3D = $Camera3D

@export var impact_scene: PackedScene = null

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, -pitch_limit, pitch_limit)

		cam.rotation.x = pitch

func _shoot_gun():
	$Camera3D/Rifle1/GPUParticles3D.restart()
	
	var raycaster = $"Camera3D/RayCast3D"
	var collider = raycaster.get_collider()
	
	if collider:
		if collider is RigidBody3D:
			# apply impulse to hit object
			var mousepos = get_viewport().get_mouse_position()
			var force = $Camera3D.project_ray_normal(mousepos) * 25
			collider.apply_impulse(force)
		
		# create impact effect
		var impact_point = raycaster.get_collision_point()
		var new_impact = impact_scene.instantiate()
		collider.add_child(new_impact)
		new_impact.global_position = impact_point
	
	# apply recoil
	var recoil_vertical = 0.025
	pitch += recoil_vertical
	pitch = clamp(pitch, -pitch_limit, pitch_limit)
	cam.rotation.x = pitch
	
	var recoil_horiz = randf_range(-0.025, 0.015)
	rotate_y(recoil_horiz)

func _physics_process(delta):

	if not is_on_floor():
		velocity.y -= gravity * delta
		
	if Input.is_action_just_pressed("shoot"):
		shot_timer = 1.0
		
	if Input.is_action_pressed("shoot"):
		shooting = true
	else:
		shooting = false
		
	if shooting:
		shot_timer += delta
		
		if shot_timer >= 0.09:
			_shoot_gun()
			shot_timer = 0.0

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)

	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()
	
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var body = collision.get_collider()
		
		var col_collider = collision.get_collider()
		var col_position = collision.get_position()

		if body is RigidBody3D and body.mass < 50:
			var push_direction := -collision.get_normal()
			var push_position = col_position - col_collider.global_position
			push_direction.y = 0
			col_collider.apply_impulse(push_direction * 250 * delta, push_position)
