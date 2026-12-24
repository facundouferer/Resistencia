class_name Projectile
extends Area2D
## Stone or coin bag thrown in an arc.

const GRAVITY := 900.0
const PICTURES := {
	"stone": preload("res://art/scenery/stone.png"),
	"coins": preload("res://art/scenery/coins.png"),
}

var velocity := Vector2.ZERO
var kind := "stone"

var _age := 0.0


## Aims so that it lands on `target` after `seconds`.
static func throw(from: Node2D, start: Vector2, target: Vector2, seconds: float, what: String) -> void:
	var projectile := Projectile.new()
	projectile.kind = what
	projectile.position = start
	projectile.velocity = (target - start) / seconds - Vector2(0, GRAVITY * seconds / 2.0)
	from.get_parent().add_child(projectile)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 11.0
	add_child(shape)
	body_entered.connect(_hit)


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y += GRAVITY * delta
	position += velocity * delta
	rotation += delta * 9.0 * signf(velocity.x)
	if _age > 4.0:
		queue_free()


func _hit(body: Node2D) -> void:
	if body is Block and (body as Block).one_way:
		return
	if body is Player:
		(body as Player).take_damage(1, global_position.x - velocity.x)
	Burst.spawn(self, position, 0.5)
	queue_free()


func _draw() -> void:
	var picture: Texture2D = PICTURES[kind]
	draw_texture_rect(picture, Rect2(-picture.get_size(), picture.get_size() * 2.0), false)
