class_name Led
extends Control
## Status LED. State is shown by colour AND by shape (accessibility):
## off = grey X (no link), ok = green link icon, blocked = red padlock, warn = amber triangle.

enum State { OFF, OK, BLOCKED, WARN }

@export var state: State = State.OFF:
	set(v):
		state = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(28, 28)


func set_state_name(led_name: String) -> void:
	match led_name:
		"ok": state = State.OK
		"blocked": state = State.BLOCKED
		"warn": state = State.WARN
		_: state = State.OFF


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) / 2.0 - 1.0
	var col: Color
	match state:
		State.OK: col = Color(0.25, 0.85, 0.35)
		State.BLOCKED: col = Color(0.9, 0.2, 0.2)
		State.WARN: col = Color(0.98, 0.7, 0.1)
		_: col = Color(0.45, 0.45, 0.5)
	draw_circle(c, r, col)
	draw_arc(c, r, 0.0, TAU, 24, Color(0.05, 0.05, 0.08), 2.0)
	var k := Color(0.05, 0.05, 0.08)
	match state:
		State.OK:  # two linked nodes
			draw_circle(c + Vector2(-r * 0.4, 0), r * 0.2, k)
			draw_circle(c + Vector2(r * 0.4, 0), r * 0.2, k)
			draw_line(c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.4, 0), k, 2.0)
		State.BLOCKED:  # padlock
			draw_rect(Rect2(c + Vector2(-r * 0.4, -r * 0.05), Vector2(r * 0.8, r * 0.55)), k)
			draw_arc(c + Vector2(0, -r * 0.05), r * 0.28, PI, TAU, 10, k, 2.0)
		State.WARN:  # exclamation
			draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.1), k, 2.5)
			draw_circle(c + Vector2(0, r * 0.4), 1.8, k)
		_:  # X
			draw_line(c + Vector2(-r * 0.4, -r * 0.4), c + Vector2(r * 0.4, r * 0.4), k, 2.0)
			draw_line(c + Vector2(-r * 0.4, r * 0.4), c + Vector2(r * 0.4, -r * 0.4), k, 2.0)
