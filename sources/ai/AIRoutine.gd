extends RefCounted
class_name AIRoutine

#
const MinDefaultStay : float			= 60.0
const MaxDefaultStay : float			= 180.0
const PlaceArrivalMargin : int			= 32
const PlaceArrivalMarginSquared : int	= PlaceArrivalMargin * PlaceArrivalMargin
const TravelSpeedRatio : float			= 0.6

# Checks
static func HasPlaces(agent : AIAgent) -> bool:
	return agent.spawnInfo != null and not agent.spawnInfo.places.is_empty()

static func IsPassThrough(agent : AIAgent) -> bool:
	return agent.placeIndex >= 0 and agent.spawnInfo.place_stays[agent.placeIndex] == Vector2.ZERO

# Place
static func IsInPlace(agent : AIAgent, place : Rect2i) -> bool:
	if place.grow(PlaceArrivalMargin).has_point(Vector2i(agent.position)):
		return true
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	return inst != null and agent.position.distance_squared_to(NavigationServer2D.region_get_closest_point(inst.map.regionRID, place.get_center())) <= PlaceArrivalMarginSquared

static func GetCurrentPlace(agent : AIAgent) -> Rect2i:
	if agent.placeIndex < 0:
		AdvancePlace(agent)
	return agent.spawnInfo.places[agent.placeIndex]

static func AdvancePlace(agent : AIAgent):
	var placeCount : int = agent.spawnInfo.places.size()
	if agent.spawnInfo.place_sequential:
		agent.placeIndex = (agent.placeIndex + 1) % placeCount
	elif agent.placeIndex < 0 or placeCount == 1:
		agent.placeIndex = randi_range(0, placeCount - 1)
	else:
		var nextIndex : int = randi_range(0, placeCount - 2)
		agent.placeIndex = nextIndex + 1 if nextIndex >= agent.placeIndex else nextIndex

static func GetPlaceStay(agent : AIAgent) -> float:
	var stay : Vector2 = agent.spawnInfo.place_stays[agent.placeIndex]
	if stay.x < 0.0:
		return randf_range(MinDefaultStay, MaxDefaultStay)
	return randf_range(stay.x, stay.y)

# State
static func ToPlace(agent : AIAgent, inst : WorldInstance, wanderSpeed : float):
	var place : Rect2i = SkipReachedPassThroughs(agent)
	if IsInPlace(agent, place):
		ToStay(agent, inst, place, wanderSpeed)
	else:
		ToTravel(agent, inst, place)

static func ToStay(agent : AIAgent, inst : WorldInstance, place : Rect2i, wanderSpeed : float):
	if agent.placeTimer.is_stopped() and not IsPassThrough(agent):
		agent.placeTimer.start(GetPlaceStay(agent))

	var nearbyArea : Rect2i = place.intersection(Rect2i(Vector2i(agent.position) - AICommons.MaxOffsetVector, AICommons.MaxOffsetVector * 2))
	agent.SetNodeGoal(agent, WorldNavigation.GetRandomPositionRect(inst, nearbyArea if nearbyArea.has_area() else place, false))
	agent.currentWalkSpeed = Vector2(wanderSpeed, wanderSpeed)

static func ToTravel(agent : AIAgent, inst : WorldInstance, place : Rect2i):
	var travelSpeed : float = agent.stat.current.walkSpeed * TravelSpeedRatio
	agent.isTraveling = true
	agent.SetNodeGoal(agent, WorldNavigation.GetRandomPositionRect(inst, place, false))
	agent.currentWalkSpeed = Vector2(travelSpeed, travelSpeed)

	if IsPassThrough(agent):
		Callback.OneShotCallback(agent.agent.navigation_finished, AIRoutine.OnPassThroughReached, [agent])

static func SkipReachedPassThroughs(agent : AIAgent) -> Rect2i:
	var place : Rect2i = GetCurrentPlace(agent)
	for _i in agent.spawnInfo.places.size():
		if not IsPassThrough(agent) or not IsInPlace(agent, place):
			break

		AdvancePlace(agent)
		place = GetCurrentPlace(agent)

	return place

# Callback
static func OnPassThroughReached(agent : AIAgent):
	if agent.aiState == AICommons.State.WALK and agent.isTraveling and IsInPlace(agent, GetCurrentPlace(agent)):
		AdvancePlace(agent)
		AI.ToWalk(agent)
	else:
		AI.SetState(agent, AICommons.State.IDLE)
