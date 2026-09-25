extends CharacterBody2D

## Top-down adventurer. Movement and attacks both go through InputSource
## so the same code works with a keyboard and with the on-screen stick.

@export var speed: float = 120.0
@export var attack_duration: float = 0.18
@export var attack_reach: float = 18.0
@export var attack_damage: int = 1

var facing: Vector2 = Vector2.DOWN
var attacking: bool = false

var _attack_time: float = 0.0
var _sword: Area2D
var _sword_visual: ColorRect


func _ready() -> void:
	add_to_group("player")
	_sword = $Sword
	_sword_visual = $Sword/Visual
	_sword.body_entered.connect(_on_sword_hit)
	_end_attack()


func _physics_process(delta: float) -> void:
	var move := InputSource.get_move_vector()
	facing = facing_from_move(move, facing)
	velocity = move * speed
	move_and_slide()

	if InputSource.is_attack_just_pressed() and not attacking:
		_start_attack()
	if attacking:
		_attack_time -= delta
		if _attack_time <= 0.0:
			_end_attack()


func facing_from_move(move: Vector2, current: Vector2) -> Vector2:
	if move == Vector2.ZERO:
		return current
	return move.normalized()


func sword_offset(direction: Vector2, reach: float) -> Vector2:
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	return direction.normalized() * reach


func _start_attack() -> void:
	attacking = true
	_attack_time = attack_duration
	var offset := sword_offset(facing, attack_reach)
	_sword.position = offset
	_sword.rotation = offset.angle()
	_sword.monitoring = true
	_sword.visible = true


func _end_attack() -> void:
	attacking = false
	_attack_time = 0.0
	if _sword:
		_sword.monitoring = false
		_sword.visible = false


func _on_sword_hit(body: Node) -> void:
	if body.has_method("take_damage"):
		body.take_damage(attack_damage)
