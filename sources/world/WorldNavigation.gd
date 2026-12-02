extends Node
class_name WorldNavigation

# Instance init
static func LoadData(map : WorldMap):
	var navPoly : NavigationPolygon = Instantiate.LoadMapNavigation(map.id)
	if navPoly:
		map.navPoly = navPoly

static func CreateInstance(inst : WorldInstance):
	if inst.map.navPoly:
		if not inst.map.mapRID.is_valid():
			inst.map.mapRID = inst.get_world_2d().get_navigation_map()
			NavigationServer2D.map_set_active(inst.map.mapRID, true)
			NavigationServer2D.map_set_cell_size(inst.map.mapRID, inst.map.navPoly.cell_size)

			inst.map.regionRID = NavigationServer2D.region_create()
			NavigationServer2D.region_set_map(inst.map.regionRID, inst.map.mapRID)
			NavigationServer2D.region_set_navigation_polygon(inst.map.regionRID, inst.map.navPoly)
			NavigationServer2D.region_set_navigation_layers(inst.map.regionRID, 1)

# Getter
static func GetPathLengthSquared(agent : BaseAgent, pos : Vector2) -> float:
	if agent:
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
		if inst:
			var path : PackedVector2Array = NavigationServer2D.map_get_path(inst.map.mapRID, agent.position, pos, true)
			return Util.UnrollPathLength(path)
	return INF

static func GetDistanceSquaredSafe(agent : BaseAgent, pos : Vector2) -> float:
	var pathLengthSquared : float = GetPathLengthSquared(agent, pos)
	if pathLengthSquared != INF:
		var distLengthSquared : float = ActorCommons.GetDistanceSquared(agent, pos)
		if (distLengthSquared - pathLengthSquared) > ActorCommons.MismatchPathSquaredThreshold:
			pathLengthSquared = INF
	return pathLengthSquared

# Utils
static func GetRandomPosition(inst : WorldInstance) -> Vector2i:
	assert(inst != null && inst.map.navPoly != null && inst.map.navPoly.get_polygon_count() > 0, "No triangulation available")
	if inst != null && inst.map.navPoly != null && inst.map.navPoly.get_polygon_count() > 0:
		return NavigationServer2D.region_get_random_point(inst.map.regionRID, 1, false)
	assert(false, "Mob could not be spawned, no available point on the navigation mesh were found")
	return Vector2i.ZERO

static func GetRandomPositionAABB(inst : WorldInstance, pos : Vector2i, offset : Vector2i, fallbackRandom : bool = true) -> Vector2i:
	assert(inst != null, "Could not create a random position for a non-initialized instance")
	if inst != null:
		for i in NetworkCommons.NavigationSpawnTry:
			var randPoint : Vector2i = Vector2i(randi_range(-offset.x, offset.x), randi_range(-offset.y, offset.y))
			randPoint += pos

			if NavigationServer2D.region_owns_point(inst.map.regionRID, randPoint):
				return NavigationServer2D.region_get_closest_point(inst.map.regionRID, randPoint)

		if fallbackRandom:
			return GetRandomPosition(inst)
		else:
			return NavigationServer2D.region_get_closest_point(inst.map.regionRID, pos)
	return Vector2i.ZERO

static func GetRandomPositionRect(inst : WorldInstance, area : Rect2i, fallbackRandom : bool = true) -> Vector2i:
	assert(inst != null, "Could not create a random position for a non-initialized instance")
	if inst != null:
		for i in NetworkCommons.NavigationSpawnTry:
			var randPoint : Vector2i = Vector2i(randi_range(area.position.x, area.end.x), randi_range(area.position.y, area.end.y))
			if NavigationServer2D.region_owns_point(inst.map.regionRID, randPoint):
				return NavigationServer2D.region_get_closest_point(inst.map.regionRID, randPoint)

		if fallbackRandom:
			return GetRandomPosition(inst)
		else:
			return NavigationServer2D.region_get_closest_point(inst.map.regionRID, area.get_center())
	return Vector2i.ZERO

static func GetRandomPositionRing(inst : WorldInstance, pos : Vector2i, minRadius : float, maxRadius : float, fallbackRandom : bool = true) -> Vector2i:
	assert(inst != null, "Could not create a random position for a non-initialized instance")
	if inst != null:
		for i in NetworkCommons.NavigationSpawnTry:
			var angle : float = randf_range(0.0, TAU)
			var radius : float = randf_range(minRadius, maxRadius)
			var randPoint : Vector2i = Vector2i(int(cos(angle) * radius), int(sin(angle) * radius))
			randPoint += pos

			if NavigationServer2D.region_owns_point(inst.map.regionRID, randPoint):
				return NavigationServer2D.region_get_closest_point(inst.map.regionRID, randPoint)

		if fallbackRandom:
			return GetRandomPosition(inst)
		else:
			return NavigationServer2D.region_get_closest_point(inst.map.regionRID, pos)
	return Vector2i.ZERO

static func GetPolygonCenter(polygon : PackedVector2Array) -> Vector2:
	var center : Vector2 = Vector2.ZERO
	for point in polygon:
		center += point
	return center / polygon.size()

static func GetSpawnPosition(inst : WorldInstance, spawn : SpawnObject) -> Vector2i:
	var position : Vector2i = Vector2i.ZERO
	if spawn.is_global:
		position = WorldNavigation.GetRandomPosition(inst)
	else:
		if spawn.is_targetable and not spawn.trigger_polygon.is_empty():
			position = spawn.spawn_position + Vector2i(GetPolygonCenter(spawn.trigger_polygon))
		elif spawn.spawn_offset == Vector2i.ZERO:
			position = spawn.spawn_position
		else:
			position = WorldNavigation.GetRandomPositionAABB(inst, spawn.spawn_position, spawn.spawn_offset)
		if position == Vector2i.ZERO:
			position = WorldNavigation.GetRandomPosition(inst)

	assert(position != Vector2i.ZERO, "Could not spawn the agent %s, no walkable position found" % spawn.id)
	return position
