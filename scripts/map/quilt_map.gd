class_name QuiltMap
extends RefCounted
## Generation and queries for an act's branching map.
## Stored as plain data in RunState.map_data["map"] so it saves as JSON:
##   {"act": int, "rows": [ [node_or_null, ...COLS], ...ROWS ]}
##   node = {"type": NodeType, "next": [column indices in the following row]}
## Row 0 is the start; row BOSS_ROW holds the single boss node.

enum NodeType { COMBAT, ELITE, REST, TREASURE, SHOP, EVENT, BOSS }

const ROWS: int = 12
const COLS: int = 5
const PATHS: int = 6
const TREASURE_ROW: int = 5
const REST_ROW: int = 10
const BOSS_ROW: int = 11
const BOSS_COL: int = 2
const FIRST_ELITE_ROW: int = 4
const FIRST_REST_ROW: int = 4
const FIRST_SHOP_ROW: int = 2

## Weighted pool for the free rows.
const WEIGHTS: Dictionary = {
	NodeType.COMBAT: 45,
	NodeType.EVENT: 22,
	NodeType.ELITE: 14,
	NodeType.REST: 11,
	NodeType.SHOP: 8,
}


static func generate(seed_value: int, act: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows: Array = []
	for r: int in ROWS:
		var row: Array = []
		for c: int in COLS:
			row.append(null)
		rows.append(row)

	var edges: Dictionary = {}  # row -> Array[Vector2i(from_col, to_col)]
	for p: int in PATHS:
		var col: int = rng.randi_range(0, COLS - 1)
		for r: int in range(0, BOSS_ROW - 1):
			_ensure_node(rows, r, col)
			var options: Array[int] = []
			for nc: int in [col - 1, col, col + 1]:
				if nc >= 0 and nc < COLS:
					options.append(nc)
			_shuffle(options, rng)
			var chosen: int = col
			for nc: int in options:
				if not _crosses(edges.get(r, []), col, nc):
					chosen = nc
					break
			_add_edge(rows, edges, r, col, chosen)
			col = chosen
		_ensure_node(rows, BOSS_ROW - 1, col)
		_add_edge(rows, edges, BOSS_ROW - 1, col, BOSS_COL)
	_ensure_node(rows, BOSS_ROW, BOSS_COL)
	_assign_types(rows, rng)
	return {"act": act, "rows": rows}


# ---------------------------------------------------------------- queries

static func node_at(map: Dictionary, pos: Vector2i) -> Dictionary:
	var rows: Array = map.get("rows", [])
	if pos.x < 0 or pos.x >= rows.size():
		return {}
	var row: Array = rows[pos.x]
	if pos.y < 0 or pos.y >= row.size() or typeof(row[pos.y]) != TYPE_DICTIONARY:
		return {}
	return row[pos.y]


static func node_type(map: Dictionary, pos: Vector2i) -> int:
	var node: Dictionary = node_at(map, pos)
	return int(node.get("type", -1))


static func next_of(map: Dictionary, pos: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var node: Dictionary = node_at(map, pos)
	for c: Variant in node.get("next", []):
		out.append(Vector2i(pos.x + 1, int(c)))
	return out


## Where the player may go next. current.x < 0 means the act hasn't started.
static func reachable(map: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if current.x < 0:
		for c: int in COLS:
			if not node_at(map, Vector2i(0, c)).is_empty():
				out.append(Vector2i(0, c))
		return out
	return next_of(map, current)


static func all_nodes(map: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: int in ROWS:
		for c: int in COLS:
			if not node_at(map, Vector2i(r, c)).is_empty():
				out.append(Vector2i(r, c))
	return out


static func type_name(t: int) -> String:
	if t == NodeType.COMBAT:
		return "Fight"
	if t == NodeType.ELITE:
		return "Snag"
	if t == NodeType.REST:
		return "Hearth"
	if t == NodeType.TREASURE:
		return "Trunk"
	if t == NodeType.SHOP:
		return "Peddler"
	if t == NodeType.EVENT:
		return "Curio"
	if t == NodeType.BOSS:
		return "Unraveler"
	return "?"


static func type_hint(t: int) -> String:
	if t == NodeType.COMBAT:
		return "A fight"
	if t == NodeType.ELITE:
		return "A tough fight. Guaranteed relic."
	if t == NodeType.REST:
		return "Rest or upgrade a card"
	if t == NodeType.TREASURE:
		return "A relic and some Buttons"
	if t == NodeType.SHOP:
		return "Buy cards and relics, remove a card"
	if t == NodeType.EVENT:
		return "Something strange"
	if t == NodeType.BOSS:
		return "The act's boss"
	return ""


static func type_color(t: int) -> Color:
	if t == NodeType.ELITE:
		return Palette.THREAD_RED
	if t == NodeType.REST:
		return Palette.CINDER
	if t == NodeType.TREASURE:
		return Palette.GOLD
	if t == NodeType.SHOP:
		return Palette.FROST
	if t == NodeType.EVENT:
		return Palette.BOG
	if t == NodeType.BOSS:
		return Palette.THREAD_RED.darkened(0.2)
	return Palette.PARCHMENT_DIM


# ---------------------------------------------------------------- internals

static func _ensure_node(rows: Array, r: int, c: int) -> void:
	if typeof(rows[r][c]) != TYPE_DICTIONARY:
		rows[r][c] = {"type": -1, "next": []}


static func _add_edge(rows: Array, edges: Dictionary, r: int, from_col: int, to_col: int) -> void:
	var node: Dictionary = rows[r][from_col]
	var next: Array = node["next"]
	if not next.has(to_col):
		next.append(to_col)
		next.sort()
	if not edges.has(r):
		edges[r] = []
	var list: Array = edges[r]
	list.append(Vector2i(from_col, to_col))


static func _crosses(existing: Array, from_col: int, to_col: int) -> bool:
	for e: Variant in existing:
		var edge: Vector2i = e
		if (from_col < edge.x and to_col > edge.y) or (from_col > edge.x and to_col < edge.y):
			return true
	return false


static func _parents(rows: Array, r: int, c: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if r == 0:
		return out
	for pc: int in COLS:
		var p: Variant = rows[r - 1][pc]
		if typeof(p) == TYPE_DICTIONARY and (p["next"] as Array).has(c):
			out.append(p)
	return out


static func _assign_types(rows: Array, rng: RandomNumberGenerator) -> void:
	for r: int in ROWS:
		for c: int in COLS:
			if typeof(rows[r][c]) != TYPE_DICTIONARY:
				continue
			var node: Dictionary = rows[r][c]
			if r == 0:
				node["type"] = NodeType.COMBAT
			elif r == TREASURE_ROW:
				node["type"] = NodeType.TREASURE
			elif r == REST_ROW:
				node["type"] = NodeType.REST
			elif r == BOSS_ROW:
				node["type"] = NodeType.BOSS
			else:
				node["type"] = _roll_type(r, _parents(rows, r, c), rng)


static func _roll_type(r: int, parents: Array[Dictionary], rng: RandomNumberGenerator) -> int:
	for attempt: int in 12:
		var roll: int = rng.randi_range(1, 100)
		var picked: int = NodeType.COMBAT
		var acc: int = 0
		for t: Variant in WEIGHTS.keys():
			acc += int(WEIGHTS[t])
			if roll <= acc:
				picked = int(t)
				break
		if picked == NodeType.ELITE and r < FIRST_ELITE_ROW:
			continue
		if picked == NodeType.REST and (r < FIRST_REST_ROW or r == REST_ROW - 1):
			continue
		if picked == NodeType.SHOP and r < FIRST_SHOP_ROW:
			continue
		var clash: bool = false
		if picked == NodeType.ELITE or picked == NodeType.REST or picked == NodeType.SHOP:
			for p: Dictionary in parents:
				if int(p["type"]) == picked:
					clash = true
		if not clash:
			return picked
	return NodeType.COMBAT


static func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = values[i]
		values[i] = values[j]
		values[j] = tmp
