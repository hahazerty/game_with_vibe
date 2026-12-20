extends Area2D

# Type de couleur de cette boule (index dans COLOR_LIST)
var color_type = 0

# Vitesse de mouvement de base
const MOVE_SPEED = 50.0

# Accélération des boules avec le temps de survie
const SPEED_RAMP = 0.5

var move_direction = Vector2.ZERO


func _ready():
    # Initialiser la direction de mouvement aléatoire
    move_direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
    if move_direction == Vector2.ZERO:
        move_direction = Vector2.RIGHT

    # Mettre à jour la couleur
    update_mesh_color()

    # Ajouter la boule au groupe "balls"
    add_to_group("balls")


func _process(delta):
    var speed = (MOVE_SPEED + GameManager.elapsed_time * SPEED_RAMP) * GameManager.get_ball_speed_multiplier()
    position += move_direction * speed * delta

    var viewport_size = get_viewport_rect().size
    if position.x <= 0 or position.x >= viewport_size.x:
        move_direction.x *= -1
        position.x = clamp(position.x, 0.0, viewport_size.x)
    if position.y <= 0 or position.y >= viewport_size.y:
        move_direction.y *= -1
        position.y = clamp(position.y, 0.0, viewport_size.y)


func set_color_type(new_color_type):
    color_type = new_color_type
    update_mesh_color()


func update_mesh_color():
    var visual = get_node_or_null("CircleVisual")
    if visual:
        var color_list = GameManager.get_color_list()
        if color_type >= 0 and color_type < color_list.size():
            visual.circle_color = color_list[color_type]


func get_color_type():
    return color_type
