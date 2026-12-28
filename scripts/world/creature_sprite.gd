class_name CreatureSprite
# Shared by wild Scraptures and Bolter on the map.

const FEET_Y: float = 13.0


# Puts every creature's feet on the same line of its tile, whatever its size. Returns the drawn size.
static func stand_on_tile(sprite: AnimatedSprite2D, shadow: Sprite2D) -> Vector2i:
	var image := sprite.sprite_frames.get_frame_texture("idle_left", 0).get_image()
	if image.is_compressed():
		image.decompress()
	var drawn := image.get_used_rect()
	sprite.position.y = FEET_Y
	sprite.offset.y = image.get_height() / 2.0 - drawn.end.y
	shadow.position.y = FEET_Y - 1.0
	shadow.scale = Vector2(0.9, 0.3) * drawn.size.x / 26.0
	return drawn.size


static func get_direction_name(direction: Vector2) -> String:
	if absf(direction.x) >= absf(direction.y):
		return "right" if direction.x > 0.0 else "left"
	return "down" if direction.y > 0.0 else "up"
