extends RefCounted
# Shared palette and colour helpers for Echoes: The Glass Atelier.

const NIGHT := Color("#070B1A")
const NIGHT_2 := Color("#0D1530")
const INDIGO := Color("#15234B")
const GLASS_DARK := Color("#0C142A")
const GLASS := Color("#16264B")
const GLASS_LIGHT := Color("#284275")
const BRASS_DARK := Color("#6E5634")
const BRASS := Color("#C7A56A")
const BRASS_LIGHT := Color("#F0D79D")
const CREAM := Color("#F7EFE0")
const MUTED := Color("#A8B2D0")
const DIM := Color("#69769A")
const GOLD := Color("#FFD37A")
const AMBER := Color("#F2B45E")
const CRIMSON := Color("#FF5573")
const EMERALD := Color("#41E0A6")
const SAPPHIRE := Color("#6495FF")
const WHITE_LIGHT := Color("#FFF6E2")
const VIOLET := Color("#B891FF")
const DANGER := Color("#FF6B6B")

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIR_NAMES := ["N", "E", "S", "W"]

static func mask_color(mask: int) -> Color:
	match mask:
		1: return CRIMSON
		2: return EMERALD
		4: return SAPPHIRE
		7: return WHITE_LIGHT
		_: return CRIMSON.lerp(EMERALD, 0.5)

static func mask_name(mask: int) -> String:
	match mask:
		1: return "RUBY"
		2: return "EMERALD"
		4: return "SAPPHIRE"
		7: return "WHITE"
		_: return "LIGHT"

static func with_alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

static func ease_out(t: float) -> float:
	var v := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - v, 3.0)

static func ease_back(t: float) -> float:
	var v := clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(v - 1.0, 3.0) + c1 * pow(v - 1.0, 2.0)
