extends Node
## Renders the title screen to an image, for the README.
## Run: SHOT_OUT=out.png [SHOT_PAGE=load|new] godot --path . res://tools/title_shot.tscn

func _ready() -> void:
	var title: Control = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	var page := OS.get_environment("SHOT_PAGE")
	if page != "":
		title.slots_page(page)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
