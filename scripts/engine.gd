extends RefCounted
# Deterministic light simulation for Echoes: The Glass Atelier.
# Grid coordinates: x grows east, y grows south. Direction 0=N, 1=E, 2=S, 3=W.
# Colours are additive RGB bit masks: R=1, G=2, B=4, white=7.

const WHITE := 7
const DX := [0, 1, 0, -1]
const DY := [-1, 0, 1, 0]

static func piece_turn_states(piece: Dictionary) -> int:
	match str(piece.get("type", "")):
		"mirror": return 2
		"prism": return 3
		_: return 0

static func is_rotatable(piece: Dictionary) -> bool:
	return piece_turn_states(piece) > 0

static func cell_key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]

static func piece_map(level: Dictionary) -> Dictionary:
	var out := {}
	for p in level.get("pieces", []):
		out[cell_key(int(p["x"]), int(p["y"]))] = p
	return out

static func initial_rots(level: Dictionary) -> Dictionary:
	var out := {}
	for p in level.get("pieces", []):
		if is_rotatable(p):
			out[cell_key(int(p["x"]), int(p["y"]))] = int(p.get("start", 0))
	return out

static func solution_rots(level: Dictionary) -> Dictionary:
	var out := {}
	for p in level.get("pieces", []):
		if is_rotatable(p):
			out[cell_key(int(p["x"]), int(p["y"]))] = int(p.get("sol", 0))
	return out

static func solution_taps(level: Dictionary) -> int:
	var total := 0
	var init := initial_rots(level)
	for p in level.get("pieces", []):
		if not is_rotatable(p):
			continue
		var k := cell_key(int(p["x"]), int(p["y"]))
		var states := piece_turn_states(p)
		total += posmod(int(p.get("sol", 0)) - int(init[k]), states)
	return total

static func rot_for(level: Dictionary, rots: Dictionary, x: int, y: int) -> int:
	var k := cell_key(x, y)
	var map := piece_map(level)
	if not map.has(k):
		return 0
	return int(rots.get(k, int(map[k].get("start", 0))))

static func reflect(dir: int, slash: bool) -> int:
	# slash `/` : E->N, N->E, W->S, S->W
	# backslash `\` : E->S, S->E, W->N, N->W
	if slash:
		return [1, 0, 3, 2][dir]
	return [3, 2, 1, 0][dir]

static func simulate(level: Dictionary, rots: Dictionary) -> Dictionary:
	var cols := int(level.get("cols", 6))
	var rows := int(level.get("rows", 6))
	var pieces := piece_map(level)
	var lanterns: Array = []
	for p in level.get("pieces", []):
		if str(p.get("type", "")) == "lantern":
			lanterns.append(p)
	var lit: Array = []
	lit.resize(lanterns.size())
	lit.fill(false)
	var lantern_color: Array = []
	lantern_color.resize(lanterns.size())
	lantern_color.fill(0)
	var segments: Array = []

	var queue: Array = []
	for p in level.get("pieces", []):
		if str(p.get("type", "")) == "source":
			queue.append({"x": int(p["x"]), "y": int(p["y"]), "dir": int(p.get("dir", 1)), "color": int(p.get("color", WHITE)), "px": float(p["x"]), "py": float(p["y"]), "from_source": true})

	var seen := {}
	var guard := 0
	while not queue.is_empty() and guard < 600:
		guard += 1
		var b: Dictionary = queue.pop_front()
		var dir := int(b["dir"])
		var color := int(b["color"])
		var cx := int(b["x"])
		var cy := int(b["y"])
		var nx := cx + int(DX[dir])
		var ny := cy + int(DY[dir])

		# Leaving the frame: record a short tail beyond the glass.
		if nx < 0 or nx >= cols or ny < 0 or ny >= rows:
			var ex := float(nx)
			var ey := float(ny)
			if nx < -1: ex = -1.0
			if nx > cols: ex = float(cols)
			if ny < -1: ey = -1.0
			if ny > rows: ey = float(rows)
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(ex, ey), "color": color, "weight": 1.0})
			continue

		var k := cell_key(nx, ny)
		var p: Dictionary = pieces.get(k, {})
		var ptype := str(p.get("type", ""))
		if ptype == "":
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 1.0})
			var key_empty := "%d,%d,%d,%d" % [nx, ny, dir, color]
			if seen.has(key_empty):
				continue
			seen[key_empty] = true
			queue.append({"x": nx, "y": ny, "dir": dir, "color": color})
			continue

		if ptype == "wall" or ptype == "source":
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 0.45})
			continue

		if ptype == "lantern":
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 1.0})
			var target_color := int(p.get("color", WHITE))
			for i in range(lanterns.size()):
				if int(lanterns[i]["x"]) == nx and int(lanterns[i]["y"]) == ny:
					if color == target_color:
						lit[i] = true
						lantern_color[i] = color
					elif int(lantern_color[i]) == 0:
						lantern_color[i] = color
					break
			continue

		if ptype == "mirror":
			var r := int(rots.get(k, int(p.get("start", 0))))
			var nd := reflect(dir, (r % 2) == 0)
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 1.0})
			var key_m := "%d,%d,%d,%d" % [nx, ny, nd, color]
			if seen.has(key_m):
				continue
			seen[key_m] = true
			queue.append({"x": nx, "y": ny, "dir": nd, "color": color})
			continue

		if ptype == "filter":
			var new_color := int(p.get("color", WHITE))
			segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 0.75})
			var key_f := "%d,%d,%d,%d" % [nx, ny, dir, new_color]
			if seen.has(key_f):
				continue
			seen[key_f] = true
			queue.append({"x": nx, "y": ny, "dir": dir, "color": new_color})
			continue

		if ptype == "prism":
			if color == WHITE:
				segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": WHITE, "weight": 1.0})
				var r := int(rots.get(k, int(p.get("start", 0))))
				var mask_cycle := [1, 2, 4]
				var out_dirs := [posmod(dir + 3, 4), dir, posmod(dir + 1, 4)]
				for slot in range(3):
					var c2: int = mask_cycle[(slot + r) % 3]
					var d2: int = out_dirs[slot]
					var key_p := "%d,%d,%d,%d" % [nx, ny, d2, c2]
					if seen.has(key_p):
						continue
					seen[key_p] = true
					queue.append({"x": nx, "y": ny, "dir": d2, "color": c2})
				continue
			else:
				segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 1.0})
				var key_pc := "%d,%d,%d,%d" % [nx, ny, dir, color]
				if seen.has(key_pc):
					continue
				seen[key_pc] = true
				queue.append({"x": nx, "y": ny, "dir": dir, "color": color})
				continue

		# Unknown fixed tile behaves like empty glass.
		segments.append({"a": Vector2(float(cx), float(cy)), "b": Vector2(float(nx), float(ny)), "color": color, "weight": 1.0})
		var key_u := "%d,%d,%d,%d" % [nx, ny, dir, color]
		if seen.has(key_u):
			continue
		seen[key_u] = true
		queue.append({"x": nx, "y": ny, "dir": dir, "color": color})

	var all_lit := lanterns.size() > 0
	for v in lit:
		if not v:
			all_lit = false
			break
	return {"lit": lit, "lantern_color": lantern_color, "segments": segments, "solved": all_lit, "lanterns": lanterns}

static func stars_for(taps: int, hints: int, par: int) -> int:
	if hints == 0 and taps <= par:
		return 3
	if hints == 0 or taps <= par + 2:
		return 2
	return 1

# --- Exhaustive solver helpers (used by validation tests and level tooling) ---

static func _rotatable_pieces(level: Dictionary) -> Array:
	var out: Array = []
	for p in level.get("pieces", []):
		if is_rotatable(p):
			out.append(p)
	return out

static func _combo_to_rots(combo: Array, rot_pieces: Array) -> Dictionary:
	var r := {}
	for i in range(rot_pieces.size()):
		var p: Dictionary = rot_pieces[i]
		r[cell_key(int(p["x"]), int(p["y"]))] = int(combo[i])
	return r

static func solution_count(level: Dictionary) -> int:
	var rot_pieces := _rotatable_pieces(level)
	if rot_pieces.is_empty():
		return 1 if bool(simulate(level, {}).get("solved", false)) else 0
	var n := rot_pieces.size()
	var combo: Array = []
	combo.resize(n)
	combo.fill(0)
	var count := 0
	while true:
		if bool(simulate(level, _combo_to_rots(combo, rot_pieces)).get("solved", false)):
			count += 1
		var i := n - 1
		while i >= 0:
			var states := piece_turn_states(rot_pieces[i])
			combo[i] = int(combo[i]) + 1
			if int(combo[i]) < states:
				break
			combo[i] = 0
			i -= 1
		if i < 0:
			break
	return count

static func min_taps(level: Dictionary) -> int:
	var rot_pieces := _rotatable_pieces(level)
	if rot_pieces.is_empty():
		return 0 if bool(simulate(level, {}).get("solved", false)) else -1
	var init := initial_rots(level)
	var n := rot_pieces.size()
	var best := -1
	# Iterative odometer over every orientation combination.
	var combo: Array = []
	combo.resize(n)
	for i in range(n):
		var p: Dictionary = rot_pieces[i]
		combo[i] = int(init.get(cell_key(int(p["x"]), int(p["y"])), 0))
	while true:
		if bool(simulate(level, _combo_to_rots(combo, rot_pieces)).get("solved", false)):
			var taps := 0
			for i in range(n):
				var p: Dictionary = rot_pieces[i]
				var k := cell_key(int(p["x"]), int(p["y"]))
				var states := piece_turn_states(p)
				taps += posmod(int(combo[i]) - int(init.get(k, 0)), states)
			if best < 0 or taps < best:
				best = taps
		var i := n - 1
		while i >= 0:
			var states2 := piece_turn_states(rot_pieces[i])
			var start_i := int(init.get(cell_key(int(rot_pieces[i]["x"]), int(rot_pieces[i]["y"])), 0))
			combo[i] = posmod(int(combo[i]) + 1, states2)
			if int(combo[i]) != start_i:
				break
			i -= 1
		if i < 0:
			break
	return best
