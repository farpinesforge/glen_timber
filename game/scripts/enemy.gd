extends CharacterBody2D

## A single goblin. Chases the player. Dies in one clean hit.
## No contact damage yet — that is a design question, not a default.

@export var speed: float = 46.0
@export var hp: int = 1

signal died


func _ready() -> void:
	add_to_group("enemies")
	if has_node("Body"):
		$Body.color = Palette.ENEMY


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		velocity = Vector2.ZERO
		return
	var to_player := player.global_position - global_position
	if to_player.length() > 4.0:
		velocity = to_player.normalized() * speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()


func take_damage(amount: int) -> void:
	hp -= amount
	if is_dead():
		died.emit()
		if is_inside_tree():
			queue_free()


func is_dead() -> bool:
	return hp <= 0
