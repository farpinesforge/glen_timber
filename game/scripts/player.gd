extends CharacterBody2D

## Leaf. Movement goes through InputSource so the same code works
## with a keyboard and with the on-screen stick. The five idle poses are
## one sheet; left/right is a horizontal flip so the feet stay planted.
## The place he is standing in handles the one use button. This body does
## not swing a weapon.

const Keeper = preload("res://scripts/keeper.gd")
const Depth = preload("res://scripts/depth.gd")

const POSE_DOWN := 0
const POSE_UP := 1
const POSE_SIDE := 2
const POSE_THREE_QUARTER_TOWARD := 3
const POSE_THREE_QUARTER_AWAY := 4

@export var speed: float = 120.0
@export var attack_duration: float = 0.18
@export var attack_reach: float = 18.0
@export var attack_damage: int = 1

var facing: Vector2 = Vector2.DOWN
## Set by SceneFade just before a scene change. The next player to enter
## the tree takes it, so walking up into a room still faces up. Zero means
## the scene's own default (down) — the game start, and any test that did
## not come through a door.
static var carried_facing: Vector2 = Vector2.ZERO
var attacking: bool = false

var _attack_time: float = 0.0
var _sword: Area2D
var _sword_visual: ColorRect
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("player")
	_sprite = get_node_or_null("Body") as Sprite2D
	_sword = $Sword
	_sword_visual = $Sword/Visual
	_sword.body_entered.connect(_on_sword_hit)
	_end_attack()
	if carried_facing != Vector2.ZERO:
		facing = carried_facing
		carried_facing = Vector2.ZERO
	_apply_pose()
	_apply_resume()
	# The scene script adds its trees during its own _ready, which runs
	# after this one. Sort once those exist.
	call_deferred("_share_depth")


func _share_depth() -> void:
	var here := get_parent()
	if here is Node2D:
		Depth.prepare(here)


func _apply_resume() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not Keeper.has_resume or get_tree().current_scene == null:
		return
	var here := String(get_tree().current_scene.scene_file_path)
	if here != Keeper.resume_scene:
		return
	position = Keeper.resume_position
	Keeper.has_resume = false
	Keeper.resume_applied = true


func _physics_process(_delta: float) -> void:
	var move := InputSource.get_move_vector()
	facing = facing_from_move(move, facing)
	_apply_pose()
	velocity = move * speed
	move_and_slide()


func facing_from_move(move: Vector2, current: Vector2) -> Vector2:
	if move == Vector2.ZERO:
		return current
	return move.normalized()


func facing_octant(direction: Vector2) -> int:
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	return posmod(int(round(direction.angle() / (PI * 0.25))), 8)


func pose_from_facing(direction: Vector2) -> int:
	match facing_octant(direction):
		0, 4:
			return POSE_SIDE
		1, 3:
			return POSE_THREE_QUARTER_TOWARD
		2:
			return POSE_DOWN
		5, 7:
			return POSE_THREE_QUARTER_AWAY
		6:
			return POSE_UP
		_:
			return POSE_DOWN


func flip_from_facing(direction: Vector2) -> bool:
	return facing_octant(direction) in [3, 4, 5]


func sword_offset(direction: Vector2, reach: float) -> Vector2:
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	return direction.normalized() * reach


func _apply_pose() -> void:
	if _sprite == null:
		return
	_sprite.frame = pose_from_facing(facing)
	_sprite.flip_h = flip_from_facing(facing)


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
