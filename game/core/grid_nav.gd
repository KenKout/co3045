class_name GridNav
extends RefCounted
## A* path-finding on the level tile grid (AStarGrid2D, octile heuristic, no corner cutting).

var astar := AStarGrid2D.new()
var size := Vector2i.ZERO


func build(map: Array) -> void:
	size = Vector2i(map[0].length(), map.size())
	astar.region = Rect2i(Vector2i.ZERO, size)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y in size.y:
		for x in size.x:
			astar.set_point_solid(Vector2i(x, y), not Levels.is_walkable(map[y][x]))


func is_walkable(cell: Vector2i) -> bool:
	return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)


## Nearest walkable cell (breadth-first ring search) so paths never start inside a wall.
func nearest_walkable(cell: Vector2i) -> Vector2i:
	if is_walkable(cell):
		return cell
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dy)
				if is_walkable(c):
					return c
	return cell


## World-space path (y = 0) from a to b; empty if unreachable.
func path_world(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := nearest_walkable(Levels.world_to_tile(from))
	var b := nearest_walkable(Levels.world_to_tile(to))
	var out := PackedVector3Array()
	for c in astar.get_id_path(a, b):
		out.append(Levels.tile_to_world(c.x, c.y))
	return out
