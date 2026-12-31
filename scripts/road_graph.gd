class_name RoadGraph
extends RefCounted
## The town map's road network and the shortest walk along it (A*). The graph comes from data/road_graph.json (made by
## scripts/gen_road_graph.gd from the painted roads): nodes at junctions, road ends and place entrances, and edges between
## them, each a polyline that follows the road's curves, costing its length. data/road_locks.json locks edges (or nodes) by
## a point near them until their conditions hold (mission conditions, see MissionTracker: "flag:...", "mission_complete:...").
##
## A route starts and ends anywhere on a road, not only at nodes: a click is snapped to the nearest road point. Oliver
## walks the route's points one after another, so he never leaves the roads. Locked edges (and edges at a locked node) are
## left out of the search.

const DATA := "res://data/road_graph.json"
const LOCKS := "res://data/road_locks.json"
const LOCKED_MESSAGE := "This path is not accessible yet."
## A lock whose "near" point is further than this from any road does not find its road (reported in warnings).
const LOCK_REACH := 45.0
## A click this near a road is a click on that road (a road is about 22 px wide); further away it is a click on the terrain.
const ON_ROAD := 28.0

## Node ids in order; their positions, the places entered there, and the conditions that open them.
var node_ids: Array[String] = []
var node_pos: Dictionary = {}
var node_places: Dictionary = {}
var node_unlock: Dictionary = {}
## Edges: {id, a, b (node ids), pts (the polyline, a to b), cum (distance along at each point), length, unlock_when, locks}.
var edges: Array[Dictionary] = []
var warnings: Array[String] = []
## Set while asking whether a route would exist if every road were open (to tell a locked way from no way at all).
var _ignore_locks := false


## The town map's graph, with its locks.
static func load_default() -> RoadGraph:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var locks = JSON.parse_string(FileAccess.get_file_as_string(LOCKS))
	return RoadGraph.from_data(data, locks.get("locks", []) if locks != null else [])


## A graph from the dictionary form of the data file (nodes with id and pos, edges with a, b and via), and a list of locks.
static func from_data(data: Dictionary, locks: Array = []) -> RoadGraph:
	var graph := RoadGraph.new()
	for node in data.get("nodes", []):
		var id := str(node.id)
		graph.node_ids.append(id)
		graph.node_pos[id] = Vector2(node.pos[0], node.pos[1])
		graph.node_places[id] = node.get("places", [])
		graph.node_unlock[id] = node.get("unlock_when", [])
	for edge in data.get("edges", []):
		var pts := PackedVector2Array()
		pts.append(graph.node_pos[str(edge.a)])
		for v in edge.get("via", []):
			pts.append(Vector2(v[0], v[1]))
		pts.append(graph.node_pos[str(edge.b)])
		var cum := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
		graph.edges.append({"id": str(edge.id), "a": str(edge.a), "b": str(edge.b), "pts": pts, "cum": cum,
			"length": cum[cum.size() - 1], "unlock_when": edge.get("unlock_when", []).duplicate(), "locks": []})
	for lock in locks:
		graph._apply_lock(lock)
	# A hidden road that is still shut is left out, so no click and no message gives it away.
	graph.edges = graph.edges.filter(func(edge): return edge.get("hidden", false) != true or edge.unlock_when.all(func(c): return MissionTracker.condition_met(str(c))))
	return graph


func _apply_lock(lock: Dictionary) -> void:
	var near := Vector2(lock.near[0], lock.near[1])
	var conditions: Array = lock.get("unlock_when", [])
	if lock.get("kind", "edge") == "node":
		var best := ""
		var best_distance := INF
		for id in node_ids:
			var d: float = node_pos[id].distance_to(near)
			if d < best_distance:
				best_distance = d
				best = id
		if best == "" or best_distance > LOCK_REACH:
			warnings.append("lock %s: no node near %s" % [lock.get("id", "?"), near])
			return
		node_unlock[best] = node_unlock[best] + conditions
		return
	var found := locate(near)
	if found.is_empty() or found.distance > LOCK_REACH:
		warnings.append("lock %s: no road near %s" % [lock.get("id", "?"), near])
		return
	edges[found.edge].unlock_when.append_array(conditions)
	edges[found.edge].locks.append(lock.get("id", ""))
	if lock.get("hidden", false) == true:
		edges[found.edge]["hidden"] = true


func node_open(id: String) -> bool:
	if _ignore_locks:
		return true
	for condition in node_unlock.get(id, []):
		if not MissionTracker.condition_met(str(condition)):
			return false
	return true


## An edge is open when its own conditions hold and both its nodes are open.
func edge_open(index: int) -> bool:
	if _ignore_locks:
		return true
	var edge: Dictionary = edges[index]
	for condition in edge.unlock_when:
		if not MissionTracker.condition_met(str(condition)):
			return false
	return node_open(edge.a) and node_open(edge.b)


## The node a place is entered from, or "".
func node_for_place(place_id: String) -> String:
	for id in node_ids:
		if place_id in node_places[id]:
			return id
	return ""


## The nearest point on the roads (open ones only when open_only): {edge, point, along, distance}; empty without roads.
func locate(point: Vector2, open_only: bool = false) -> Dictionary:
	var best := {}
	var best_distance := INF
	for i in edges.size():
		if open_only and not edge_open(i):
			continue
		var pts: PackedVector2Array = edges[i].pts
		for s in range(pts.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(point, pts[s], pts[s + 1])
			var d := q.distance_to(point)
			if d < best_distance:
				best_distance = d
				best = {"edge": i, "point": q, "along": edges[i].cum[s] + pts[s].distance_to(q), "distance": d}
	return best


## The shortest walk along open roads from one point to another: {ok, reason, points, target, length}. The start is snapped to
## the nearest road (an open one when two tie, as at a junction); the target to the nearest road point Oliver can reach. A click
## on a road he cannot reach (a locked one) is refused as "locked"; a click on the terrain walks to the nearest road he can
## reach. reason is "locked" when only locks stand in the way, and "no_route" when no road joins them at all.
func route(from: Vector2, to: Vector2) -> Dictionary:
	var start := locate(from)
	if start.is_empty():
		return _failed("no_route")
	var start_open := locate(from, true)
	if not start_open.is_empty() and start_open.distance <= start.distance + 1.0:
		start = start_open
	var reachable := _reachable_edges(start)
	var goal := locate(to)
	if goal.is_empty():
		return _failed("no_route")
	if not reachable.has(goal.edge):
		var goal_reachable := _locate_among(to, reachable)
		if goal_reachable.is_empty() or (goal.distance <= ON_ROAD and goal_reachable.distance > ON_ROAD):
			return _refused(from, to)
		goal = goal_reachable
	var search := _search()
	var start_edge: Dictionary = edges[start.edge]
	var goal_edge: Dictionary = edges[goal.edge]
	var best_cost := INF
	var best_points := PackedVector2Array()
	# On the same road the direct way is one candidate; leaving by an end and coming back by another road may be shorter.
	if start.edge == goal.edge:
		best_cost = absf(start.along - goal.along)
		best_points = _slice(start.edge, start.along, goal.along)
	var start_ends := [[start_edge.a, 0.0], [start_edge.b, start_edge.length]]
	if not edge_open(start.edge):
		# He is standing on a road that has locked: he may only walk out by the nearer end.
		start_ends = [[start_edge.a, 0.0]] if start.along <= start_edge.length / 2.0 else [[start_edge.b, start_edge.length]]
	for start_end in start_ends:
		for goal_end in [[goal_edge.a, 0.0], [goal_edge.b, goal_edge.length]]:
			var from_node: String = start_end[0]
			var to_node: String = goal_end[0]
			if not search.indices.has(from_node) or not search.indices.has(to_node):
				continue
			if not node_open(from_node) or not node_open(to_node):
				continue
			var ids: PackedInt64Array = search.astar.get_id_path(search.indices[from_node], search.indices[to_node])
			if ids.is_empty():
				continue
			var cost: float = absf(start.along - start_end[1]) + absf(goal.along - goal_end[1])
			for i in range(ids.size() - 1):
				cost += search.astar.lengths[_pair(ids[i], ids[i + 1])]
			if cost < best_cost:
				best_cost = cost
				best_points = _assemble(start, start_end[1], ids, search, goal, goal_end[1])
	if best_cost == INF:
		return _refused(from, to)
	return _found(best_points, goal.point)


## Why there is no walk: "locked" when the same walk would exist with every road open, else "no_route".
func _refused(from: Vector2, to: Vector2) -> Dictionary:
	if _ignore_locks:
		return _failed("no_route")
	_ignore_locks = true
	var would_be := route(from, to)
	_ignore_locks = false
	return _failed("locked" if would_be.ok else "no_route")


## The edges Oliver can walk on from where he stands: the open roads joined to his own along open roads. A road that has
## locked under him is not one of them, and he can leave it only by the nearer end.
func _reachable_edges(start: Dictionary) -> Dictionary:
	var reachable := {}
	var frontier: Array[String] = []
	var edge: Dictionary = edges[start.edge]
	if edge_open(start.edge):
		reachable[start.edge] = true
		frontier.append(edge.a)
		frontier.append(edge.b)
	else:
		frontier.append(edge.a if start.along <= edge.length / 2.0 else edge.b)
	var reached := {}
	while not frontier.is_empty():
		var node: String = frontier.pop_back()
		if reached.has(node) or not node_open(node):
			continue
		reached[node] = true
		for i in edges.size():
			if edge_open(i) and (edges[i].a == node or edges[i].b == node):
				reachable[i] = true
				frontier.append(edges[i].b if edges[i].a == node else edges[i].a)
	return reachable


## The nearest point on the given edges (a set of edge indices): {edge, point, along, distance}; empty without any.
func _locate_among(point: Vector2, allowed: Dictionary) -> Dictionary:
	var best := {}
	var best_distance := INF
	for i in allowed:
		var pts: PackedVector2Array = edges[i].pts
		for s in range(pts.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(point, pts[s], pts[s + 1])
			var d := q.distance_to(point)
			if d < best_distance:
				best_distance = d
				best = {"edge": i, "point": q, "along": edges[i].cum[s] + pts[s].distance_to(q), "distance": d}
	return best

## The graph of open edges for A*.
func _search() -> Dictionary:
	var astar := Search.new()
	var indices := {}
	for i in node_ids.size():
		astar.add_point(i, node_pos[node_ids[i]])
		indices[node_ids[i]] = i
	var hop_edge := {}
	for i in edges.size():
		if not edge_open(i):
			continue
		var edge: Dictionary = edges[i]
		var u: int = indices[edge.a]
		var v: int = indices[edge.b]
		if u == v:
			continue
		var key := _pair(u, v)
		if astar.lengths.has(key) and astar.lengths[key] <= edge.length:
			continue  # a shorter road already joins them
		astar.lengths[key] = edge.length
		astar.lengths[_pair(v, u)] = edge.length
		hop_edge[key] = i
		hop_edge[_pair(v, u)] = i
		if not astar.are_points_connected(u, v):
			astar.connect_points(u, v, true)
	return {"astar": astar, "indices": indices, "hop_edge": hop_edge}


func _assemble(start: Dictionary, start_along: float, ids: PackedInt64Array, search: Dictionary, goal: Dictionary, goal_along: float) -> PackedVector2Array:
	var points := _slice(start.edge, start.along, start_along)
	for i in range(ids.size() - 1):
		var index: int = search.hop_edge[_pair(ids[i], ids[i + 1])]
		var edge: Dictionary = edges[index]
		var forward: bool = search.indices[edge.a] == ids[i]
		_append(points, _slice(index, 0.0 if forward else edge.length, edge.length if forward else 0.0))
	_append(points, _slice(goal.edge, goal_along, goal.along))
	return points


## The points along edge index from the distance d0 to d1 (either way round).
func _slice(index: int, d0: float, d1: float) -> PackedVector2Array:
	var edge: Dictionary = edges[index]
	var pts: PackedVector2Array = edge.pts
	var cum: PackedFloat32Array = edge.cum
	var out := PackedVector2Array([_point_at(index, d0)])
	if d0 <= d1:
		for i in pts.size():
			if cum[i] > d0 and cum[i] < d1:
				out.append(pts[i])
	else:
		for i in range(pts.size() - 1, -1, -1):
			if cum[i] < d0 and cum[i] > d1:
				out.append(pts[i])
	out.append(_point_at(index, d1))
	return out


func _point_at(index: int, d: float) -> Vector2:
	var edge: Dictionary = edges[index]
	var pts: PackedVector2Array = edge.pts
	var cum: PackedFloat32Array = edge.cum
	d = clampf(d, 0.0, edge.length)
	for i in range(pts.size() - 1):
		if d <= cum[i + 1]:
			var span: float = cum[i + 1] - cum[i]
			return pts[i] if span <= 0.0 else pts[i].lerp(pts[i + 1], (d - cum[i]) / span)
	return pts[pts.size() - 1]


## Adds more points to a route, leaving out one that repeats the last.
func _append(points: PackedVector2Array, more: PackedVector2Array) -> void:
	for p in more:
		if points.is_empty() or points[points.size() - 1].distance_to(p) > 0.01:
			points.append(p)


static func _pair(u: int, v: int) -> String:
	return "%d|%d" % [u, v]


func _failed(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "points": PackedVector2Array(), "target": Vector2.ZERO, "length": 0.0}


func _found(points: PackedVector2Array, target: Vector2) -> Dictionary:
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i].distance_to(points[i - 1])
	return {"ok": true, "reason": "", "points": points, "target": target, "length": length}


## A* where an edge costs its length along the road, not the straight line between its nodes.
class Search extends AStar2D:
	var lengths := {}

	func _compute_cost(from_id: int, to_id: int) -> float:
		return lengths.get("%d|%d" % [from_id, to_id], INF)

	func _estimate_cost(from_id: int, to_id: int) -> float:
		return get_point_position(from_id).distance_to(get_point_position(to_id))
