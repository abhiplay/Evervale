extends SceneTree
## Makes the town map's road graph, data/road_graph.json, from the painted roads (assets/map/town_map_roads.png: white is
## road, black is everything else) and the places' entrances (data/locations.json "zone"). The roads are thinned to a
## one-pixel centre line; its junctions and ends become nodes, the stretches between them become edges (each a polyline of
## "via" points), and every place's entrance is cut into the network as a node of its own.
## Run from the project folder after repainting the roads or moving an entrance:
##     Godot --headless --path . -s res://scripts/gen_road_graph.gd
## Locks are not part of this file: data/road_locks.json names the edges to lock by a point near them, so a regenerated
## graph keeps them.

const ROADS := "res://assets/map/town_map_roads.png"
const LOCATIONS := "res://data/locations.json"
const OUT := "res://data/road_graph.json"
## Gaps in the white this small (the crosswalk stripes painted on the roads) are filled in: the closing kernel's radius.
const STRIPE_RADIUS := 4
## A stub this short, ending in nothing, is a thinning artefact and not a road.
const SPUR := 14.0
const SIMPLIFY := 1.5
## An entrance this close to a junction or end uses that node.
const REUSE := 7.0
const NEIGHBOURS := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

var w := 0
var h := 0
var grid := PackedByteArray()
## Nodes: {id, pos, places}. Edges: {a, b, pts} with pts the full polyline from node a to node b.
var nodes: Array = []
var edges: Array = []


func _initialize() -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(ROADS))
	w = image.get_width()
	h = image.get_height()
	grid.resize(w * h)
	for y in h:
		for x in w:
			grid[y * w + x] = 1 if image.get_pixel(x, y).r > 0.5 else 0
	print("roads: %dx%d" % [w, h])
	grid = _close(grid, STRIPE_RADIUS)
	_thin()
	_build_graph()
	_prune_spurs()
	_merge_degree_two()
	for edge in edges:
		edge.pts = _simplify(edge.pts, SIMPLIFY)
	_add_entrances()
	_write()
	quit()


## Morphological closing with a square kernel: fills the small black stripes inside the white roads.
func _close(src: PackedByteArray, r: int) -> PackedByteArray:
	return _erode(_dilate(src, r), r)


func _dilate(src: PackedByteArray, r: int) -> PackedByteArray:
	return _pass(_pass(src, r, true, true), r, false, true)


func _erode(src: PackedByteArray, r: int) -> PackedByteArray:
	return _pass(_pass(src, r, true, false), r, false, false)


## One separable pass of a box filter: a pixel becomes 1 if any (dilate) or all (erode) pixels within r along the row or
## column are 1, counted with running sums.
func _pass(src: PackedByteArray, r: int, horizontal: bool, any: bool) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	var length := w if horizontal else h
	var lines := h if horizontal else w
	var sums := PackedInt32Array()
	sums.resize(length + 1)
	for line in lines:
		for i in length:
			var idx := line * w + i if horizontal else i * w + line
			sums[i + 1] = sums[i] + src[idx]
		for i in length:
			var lo := maxi(i - r, 0)
			var hi := mini(i + r, length - 1)
			var count := sums[hi + 1] - sums[lo]
			var value := 1 if (count > 0 if any else count == hi - lo + 1 and hi - lo + 1 == 2 * r + 1) else 0
			var idx := line * w + i if horizontal else i * w + line
			out[idx] = value
	return out


## Zhang-Suen thinning: peels the roads down to a one-pixel centre line.
func _thin() -> void:
	var candidates: Array = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if grid[y * w + x] == 1:
				candidates.append(y * w + x)
	var changed := true
	var rounds := 0
	while changed:
		changed = false
		rounds += 1
		for step in 2:
			var remove: Array = []
			for idx in candidates:
				if grid[idx] == 0:
					continue
				var p := _ring(idx)
				var b := 0
				for v in p:
					b += v
				if b < 2 or b > 6:
					continue
				var a := 0
				for i in 8:
					if p[i] == 0 and p[(i + 1) % 8] == 1:
						a += 1
				if a != 1:
					continue
				# p: 0 N, 1 NE, 2 E, 3 SE, 4 S, 5 SW, 6 W, 7 NW
				if step == 0:
					if p[0] * p[2] * p[4] != 0 or p[2] * p[4] * p[6] != 0:
						continue
				else:
					if p[0] * p[2] * p[6] != 0 or p[0] * p[4] * p[6] != 0:
						continue
				remove.append(idx)
			for idx in remove:
				grid[idx] = 0
			if not remove.is_empty():
				changed = true
		candidates = candidates.filter(func(idx): return grid[idx] == 1)
	print("thinned in %d rounds, %d centre-line pixels" % [rounds, candidates.size()])


func _ring(idx: int) -> Array:
	var ring: Array = []
	for n in NEIGHBOURS:
		ring.append(grid[idx + n.y * w + n.x])
	return ring


func _skeleton_neighbours(idx: int) -> Array:
	var found: Array = []
	var x := idx % w
	var y := idx / w
	for n in NEIGHBOURS:
		var nx: int = x + n.x
		var ny: int = y + n.y
		if nx >= 0 and ny >= 0 and nx < w and ny < h and grid[ny * w + nx] == 1:
			found.append(ny * w + nx)
	return found


func _point(idx: int) -> Vector2:
	return Vector2(idx % w + 0.5, idx / w + 0.5)


## Nodes at junctions (three or more neighbours) and ends (one), edges along the pixels between them.
func _build_graph() -> void:
	var degree := {}
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var idx := y * w + x
			if grid[idx] == 1:
				degree[idx] = _skeleton_neighbours(idx).size()
	var node_pixel := {}
	for idx in degree:
		if degree[idx] != 2 and degree[idx] != 0:
			node_pixel[idx] = true
	# Touching node pixels are one node.
	var cluster := {}
	var clusters: Array = []
	for idx in node_pixel:
		if cluster.has(idx):
			continue
		var members: Array = []
		var queue: Array = [idx]
		cluster[idx] = clusters.size()
		while not queue.is_empty():
			var cur: int = queue.pop_back()
			members.append(cur)
			for n in _skeleton_neighbours(cur):
				if node_pixel.has(n) and not cluster.has(n):
					cluster[n] = clusters.size()
					queue.append(n)
		clusters.append(members)
	for members in clusters:
		var sum: Vector2 = Vector2.ZERO
		for idx in members:
			sum += _point(idx)
		var centre: Vector2 = sum / members.size()
		var best := Vector2.ZERO
		var best_distance := INF
		for idx in members:
			var d := _point(idx).distance_to(centre)
			if d < best_distance:
				best_distance = d
				best = _point(idx)
		nodes.append({"id": "", "pos": best, "places": []})
	var visited := {}
	for idx in node_pixel:
		for first in _skeleton_neighbours(idx):
			if node_pixel.has(first) or visited.has(first):
				continue
			var chain: Array = []
			var prev: int = idx
			var cur: int = first
			var end := -1
			while end == -1:
				visited[cur] = true
				chain.append(_point(cur))
				var next := -1
				for n in _skeleton_neighbours(cur):
					if n == prev:
						continue
					if node_pixel.has(n):
						next = n
						end = n
						break
					if not visited.has(n) and next == -1:
						next = n
				if end != -1:
					break
				if next == -1:
					break
				prev = cur
				cur = next
			if end == -1:
				continue
			var a: int = cluster[idx]
			var b: int = cluster[end]
			var pts: Array = [nodes[a].pos]
			pts.append_array(chain)
			pts.append(nodes[b].pos)
			if a == b and _length(pts) < 30.0:
				continue
			edges.append({"a": a, "b": b, "pts": pts})
	print("graph: %d nodes, %d edges before cleaning" % [nodes.size(), edges.size()])


func _length(pts: Array) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	return total


func _degree(node: int) -> int:
	var count := 0
	for edge in edges:
		if edge.a == node:
			count += 1
		if edge.b == node:
			count += 1
	return count


## Removes short stubs that end in nothing.
func _prune_spurs() -> void:
	for pass_number in 3:
		var kept: Array = []
		var dropped := 0
		for edge in edges:
			var spur: bool = edge.a != edge.b and (_degree(edge.a) == 1 or _degree(edge.b) == 1) and _length(edge.pts) < SPUR
			if spur:
				dropped += 1
			else:
				kept.append(edge)
		edges = kept
		if dropped == 0:
			break


## A node with exactly two roads through it is no junction: its two edges become one.
func _merge_degree_two() -> void:
	var changed := true
	while changed:
		changed = false
		for n in nodes.size():
			var touching: Array = []
			for i in edges.size():
				if edges[i].a == n or edges[i].b == n:
					touching.append(i)
			if touching.size() != 2 or edges[touching[0]].a == edges[touching[0]].b or edges[touching[1]].a == edges[touching[1]].b:
				continue
			var first: Dictionary = edges[touching[0]]
			var second: Dictionary = edges[touching[1]]
			# First runs into n, second out of it.
			if first.a == n:
				first = _reversed(first)
			if second.b == n:
				second = _reversed(second)
			if first.a == second.b:
				continue  # joining them would make a loop on one node: leave it
			var pts: Array = []
			pts.append_array(first.pts)
			pts.append_array(second.pts.slice(1))
			var merged := {"a": first.a, "b": second.b, "pts": pts}
			var rest: Array = []
			for i in edges.size():
				if i != touching[0] and i != touching[1]:
					rest.append(edges[i])
			rest.append(merged)
			edges = rest
			changed = true
			break


func _reversed(edge: Dictionary) -> Dictionary:
	var pts: Array = []
	for i in range(edge.pts.size() - 1, -1, -1):
		pts.append(edge.pts[i])
	return {"a": edge.b, "b": edge.a, "pts": pts}


## Douglas-Peucker.
func _simplify(pts: Array, epsilon: float) -> Array:
	if pts.size() < 3:
		return pts
	var far := 0.0
	var index := 0
	for i in range(1, pts.size() - 1):
		var d := _segment_distance(pts[i], pts[0], pts[-1])
		if d > far:
			far = d
			index = i
	if far <= epsilon:
		return [pts[0], pts[-1]]
	var left := _simplify(pts.slice(0, index + 1), epsilon)
	var right := _simplify(pts.slice(index), epsilon)
	left.append_array(right.slice(1))
	return left


func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Cuts each place's entrance into the network: the nearest point on a road becomes a node (or the node already there).
func _add_entrances() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(LOCATIONS))
	for location in data.locations:
		if not location.has("zone"):
			continue
		var z: Array = location.zone
		var centre := Vector2(z[0] + z[2] / 2.0, z[1] + z[3] / 2.0)
		var best := {"d": INF}
		for i in edges.size():
			var pts: Array = edges[i].pts
			for s in range(pts.size() - 1):
				var q := Geometry2D.get_closest_point_to_segment(centre, pts[s], pts[s + 1])
				var d := q.distance_to(centre)
				if d < best.d:
					best = {"d": d, "edge": i, "seg": s, "q": q}
		if not best.has("edge"):
			print("  NO ROAD for %s" % location.id)
			continue
		if best.d > 30.0:
			print("  WARNING: %s's entrance is %.0f px from the nearest road" % [location.id, best.d])
		var reuse := -1
		for n in nodes.size():
			if _degree(n) > 0 and nodes[n].pos.distance_to(best.q) <= REUSE:
				reuse = n
		if reuse != -1:
			nodes[reuse].places.append(location.id)
			continue
		var edge: Dictionary = edges[best.edge]
		var node_index := nodes.size()
		nodes.append({"id": location.id, "pos": best.q, "places": [location.id]})
		var first_pts: Array = []
		first_pts.append_array(edge.pts.slice(0, best.seg + 1))
		first_pts.append(best.q)
		var second_pts: Array = [best.q]
		second_pts.append_array(edge.pts.slice(best.seg + 1))
		edges[best.edge] = {"a": edge.a, "b": node_index, "pts": first_pts}
		edges.append({"a": node_index, "b": edge.b, "pts": second_pts})


func _write() -> void:
	# Used nodes only, numbered in a stable order.
	var used := {}
	for edge in edges:
		used[edge.a] = true
		used[edge.b] = true
	var ids := {}
	var junction := 0
	var ends := 0
	for n in nodes.size():
		if not used.has(n):
			continue
		if nodes[n].id != "":
			ids[n] = nodes[n].id
		elif not nodes[n].places.is_empty():
			ids[n] = nodes[n].places[0]
		elif _degree(n) == 1:
			ends += 1
			ids[n] = "end%d" % ends
		else:
			junction += 1
			ids[n] = "j%d" % junction
	var lines: Array = []
	lines.append("{")
	lines.append("  \"_note\": \"The town map's road graph, made by scripts/gen_road_graph.gd from assets/map/town_map_roads.png and the entrances in data/locations.json; do not edit by hand. Nodes are junctions, road ends and place entrances (places). Edges run between two nodes along via, the points between them, so a road keeps its curves; the cost of an edge is its length. Locks are in data/road_locks.json.\",")
	lines.append("  \"nodes\": [")
	var node_lines: Array = []
	for n in nodes.size():
		if used.has(n):
			node_lines.append("    {\"id\": \"%s\", \"pos\": [%s, %s], \"places\": %s}" % [ids[n], _num(nodes[n].pos.x), _num(nodes[n].pos.y), JSON.stringify(nodes[n].places)])
	lines.append(",\n".join(node_lines))
	lines.append("  ],")
	lines.append("  \"edges\": [")
	var edge_lines: Array = []
	var count := 0
	for edge in edges:
		count += 1
		var via: Array = []
		for i in range(1, edge.pts.size() - 1):
			via.append("[%s, %s]" % [_num(edge.pts[i].x), _num(edge.pts[i].y)])
		edge_lines.append("    {\"id\": \"e%d\", \"a\": \"%s\", \"b\": \"%s\", \"via\": [%s]}" % [count, ids[edge.a], ids[edge.b], ", ".join(via)])
	lines.append(",\n".join(edge_lines))
	lines.append("  ]")
	lines.append("}")
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("wrote %s: %d nodes, %d edges" % [OUT, node_lines.size(), edge_lines.size()])
	_report(ids)


func _num(value: float) -> String:
	return String.num(snappedf(value, 0.1), 1)


## Every place must be reachable from Home along the roads.
func _report(ids: Dictionary) -> void:
	var home := -1
	for n in nodes.size():
		if "home" in nodes[n].places:
			home = n
	var reached := {home: true}
	var queue: Array = [home]
	while not queue.is_empty():
		var cur: int = queue.pop_back()
		for edge in edges:
			var other := -1
			if edge.a == cur:
				other = edge.b
			elif edge.b == cur:
				other = edge.a
			if other != -1 and not reached.has(other):
				reached[other] = true
				queue.append(other)
	for n in nodes.size():
		for place in nodes[n].places:
			print("  %-16s %s (node %s)" % [place, "reachable from home" if reached.has(n) else "NOT REACHABLE", ids.get(n, "?")])
