extends SceneTree
## Dibuja los 5 espíritus a lo largo de su animación (en sombra y no) y comprueba que
## ningún polígono sale cruzado. Necesita ventana (sin --headless), para que se dibujen.
## Uso:  godot --path . -s res://tests/companion_draw_check.gd
const CompanionSprite = preload("res://scripts/ui/companion_sprite.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
var sprites: Array = []
var frames := 0


func _initialize() -> void:
	var i = 0
	for id in CompanionDB.ids():
		for dim in [false, true]:
			var s = CompanionSprite.new()
			s.kind = id
			s.dim = dim
			s.size = Vector2(70, 90)
			s.position = Vector2(20 + i * 80, 40)
			root.add_child(s)
			sprites.append(s)
			i += 1


func _process(_delta: float) -> bool:
	frames += 1
	for s in sprites:
		s.t += 0.037   # recorre muchas fases de la animación
	if frames < 400:
		return false
	var ok = CompanionSprite.bad_shapes == 0
	print("  %s   %d fotogramas, polígonos cruzados: %d" % ["ok" if ok else "FALLO", frames, CompanionSprite.bad_shapes])
	print("=== Dibujo de espíritus: %s ===" % ("TODO OK" if ok else "FALLOS"))
	return true