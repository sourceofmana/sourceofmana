extends RefCounted
class_name PlayerFollow

#
const RestartDistance : float			= 24.0
const RestartDistanceSquared : float	= RestartDistance * RestartDistance

# Checks
static func CanFollow(player : PlayerAgent, leader : BaseAgent) -> bool:
	return leader != null and \
		leader != player and \
		leader.leader != player and \
		ActorCommons.IsAlive(leader) and \
		SkillCommons.IsSameInstance(player, leader) and \
		player.visibleAgents.has(leader.get_rid().get_id())

# Actions
static func Start(player : PlayerAgent, leader : BaseAgent) -> bool:
	if not ActorCommons.IsAlive(player) or not CanFollow(player, leader):
		return false

	player.SetRelativeMode(false, Vector2.ZERO)
	player.leader = leader
	player.squadHeading = AISquad.GetLeaderHeading(leader)
	leader.tree_exiting.connect(Stop.bind(player))
	return true

static func Stop(player : PlayerAgent):
	var leader : BaseAgent = player.leader
	if leader == null:
		return

	player.leader = null
	Callback.RemoveCallback(leader.tree_exiting, Stop.bind(player))
	player.ResetNav()
	player.RefreshWalkSpeed()

static func Update(player : PlayerAgent, delta : float):
	var leader : BaseAgent = player.leader
	if not ActorCommons.IsAlive(player) or not CanFollow(player, leader):
		Stop(player)
		return
	if SkillCommons.IsStaticCasting(player):
		return

	AISquad.UpdateHeading(player, leader, delta)
	player.squadSlot = AISquad.GetSlotIndex(player, leader)
	var target : Vector2 = AISquad.GetFollowTarget(player, leader)
	if player.hasCurrentGoal:
		AISquad.Retarget(player, target)
	elif player.position.distance_squared_to(target) > RestartDistanceSquared:
		player.WalkToward(target)
	AISquad.UpdateFollowSpeed(player, leader, target)
