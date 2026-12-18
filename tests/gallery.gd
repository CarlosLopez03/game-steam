extends SceneTree
## Galería de personajes: dibuja todos los looks en reposo y en cada pose, y guarda una captura.
## Uso (con ventana, no headless):
##   godot --path . -s res://tests/gallery.gd -- --shot=C:/ruta/galeria.png
##   --zone=1   los 9 del bosque de bambú, sobre su fondo

const SpriteScript = preload("res://scripts/ui/ninja_sprite.gd")
const ArenaBg = preload("res://scripts/ui/arena_bg.gd")

const LOOKS := [["hero", "2f3c5c"], ["kunoichi", "4a2a4f"], ["stone_monk", "6b5a3a"], ["ninja", "4b5a7a"], ["ronin", "8a6b4e"], ["monk", "a3473f"],
	["samurai", "6e7480"], ["oni", "8c2f39"], ["wolf", "3d3a52"]]
const FOREST_LOOKS := [["fox", "d98a4a"], ["tengu", "2e2a3a"], ["spider", "5a4a6a"], ["frog", "5f8a4a"],
	["lantern", "f2a03a"], ["bamboo", "7fb86a"], ["treant", "6b5a3a"], ["spider_queen", "7a3a6a"], ["priestess", "b9c3e6"]]
const POSES := ["idle", "attack", "cast", "hurt"]


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	var bg = ArenaBg.new()
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var sprites: Array = []
	var zoom := 0.68
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	var forest = OS.get_cmdline_user_args().has("--zone=1")
	bg.zone = 1 if forest else 0
	var looks: Array = (FOREST_LOOKS if forest else LOOKS).filter(func(l): return only.is_empty() or only.has(l[0]))
	var poses: Array = POSES if zoom < 1.0 else ["idle", "attack"]
	var cw = 1280.0 / looks.size()
	for row in poses.size():
		for i in looks.size():
			var s = SpriteScript.new()
			s.look = looks[i][0]
			s.base_color = Color(looks[i][1])
			s.size = Vector2(260, 255)
			s.position = Vector2(i * cw + (cw - 260.0 * zoom) * 0.5, row * 720.0 / poses.size() + 720.0 / poses.size() - 260.0 * zoom)
			s.scale = Vector2(zoom, zoom)
			root.add_child(s)
			sprites.append([s, poses[row]])
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
	await create_timer(0.6).timeout
	for e in sprites:
		if e[1] != "idle":
			e[0].pose = e[1]
			e[0].pose_w = 1.0
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	if shot != "":
		root.get_texture().get_image().save_png(shot)
		print("saved ", shot)
	quit()
