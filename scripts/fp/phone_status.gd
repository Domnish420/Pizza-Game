class_name PhoneStatus
extends Control
## The status bar along the top of the in-game phone's screen (KitchenScreen, on a screen): the time (the game's
## clock), the signal and the battery, which runs down through the day (full at 07:00).

var _min := -1

func _init() -> void:
	custom_minimum_size = Vector2(0, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	var m := int(Day.now())
	if m != _min:
		_min = m
		queue_redraw()

## the battery, percent: about 1% every 12 minutes of the day from a full charge at 07:00
static func battery() -> int:
	return clampi(100 - int((Day.now() - 7 * 60) / 12.0), 9, 100)

func _draw() -> void:
	var f := get_theme_default_font()
	draw_string(f, Vector2(20, 21), Data.hhmm(Day.now()), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Kit.INK)
	var x := size.x - 20.0
	var b := battery()
	var br := Rect2(Vector2(x - 30, 7), Vector2(27, 14))
	draw_rect(br, Kit.INK, false, 2.0)
	draw_rect(Rect2(Vector2(br.end.x, 11), Vector2(3, 6)), Kit.INK)
	draw_rect(Rect2(br.position + Vector2(3, 3), Vector2((br.size.x - 6) * b / 100.0, br.size.y - 6)), Kit.BASIL if b > 25 else Kit.TOMATO)
	draw_string(f, Vector2(x - 84, 21), "%d%%" % b, HORIZONTAL_ALIGNMENT_RIGHT, 48, 15, Kit.INK)
	for i in 4:                                           # the signal
		var h := 5.0 + i * 3.0
		draw_rect(Rect2(Vector2(x - 128 + i * 7, 21 - h), Vector2(5, h)), Kit.INK)
	draw_string(f, Vector2(x - 98, 21), "5G", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.INK)
