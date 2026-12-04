@tool
extends Node2D

@export var radius: float = 30.0:
    set(value):
        radius = max(value, 0.0)
        queue_redraw()

@export var circle_color: Color = Color.WHITE:
    set(value):
        circle_color = value
        queue_redraw()


func _draw():
    draw_circle(Vector2.ZERO, radius, circle_color)
