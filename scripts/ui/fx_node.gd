extends Control
## Efectos simples: "burst" (impacto) y "orb" (proyectil).

var kind := "burst"
var color := Color.WHITE
var radius := 50.0
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	match kind:
		"burst":
			var r = radius * (0.3 + progress)
			var a = 1.0 - progress
			draw_circle(Vector2.ZERO, r * 0.7, Color(color.r, color.g, color.b, 0.35 * a))
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(color.r, color.g, color.b, a), 4.0 * a + 1.0)
			for i in 8:
				var ang = TAU * i / 8.0 + 0.3
				var d = Vector2(cos(ang), sin(ang))
				draw_line(d * r * 0.8, d * r * 1.25, Color(1, 1, 1, a), 2.0)
		"orb":
			draw_circle(Vector2.ZERO, radius * 1.9, Color(color.r, color.g, color.b, 0.22))
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2.ZERO, radius * 0.45, Color(1, 1, 1, 0.9))
