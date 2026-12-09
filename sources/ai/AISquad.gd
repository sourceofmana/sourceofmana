extends RefCounted
class_name AISquad

#
const NeighborDistance : float			= 96.0
const RowSpacing : float				= 48.0
const SideSpacing : float				= 56.0

const SlotJitter : float				= 16.0
const JitterSpeed : float				= 8.0
const MinJitterDelay : float			= 6.0
const MaxJitterDelay : float			= 12.0
const HeadingSmoothing : float			= 3.0
const WanderOffsetVector : Vector2i		= Vector2i(50, 50)

const RefreshDelay : float				= 0.5
const CatchUpDistance : float			= 150.0
const CatchUpDistanceSquared : float	= CatchUpDistance * CatchUpDistance
const CatchUpGain : float				= 1.5
const MinFollowSpeed : float			= 24.0
const MinFollowSpeedRatio : float		= 0.5
const LookAheadDistance : float			= 32.0
const RetargetDistanceSquared : float	= 12.0 * 12.0

# Checks
static func IsMember(agent : AIAgent) -> bool:
	return agent.spawnInfo != null and not agent.spawnInfo.squad.is_empty()

static func IsFollower(agent : AIAgent) -> bool:
	return agent.leader != null and IsMember(agent)

static func IsLeaderTraveling(leader : AIAgent) -> bool:
	return leader.isTraveling and AICommons.IsAgentMoving(leader)

static func IsFollowingLeader(agent : AIAgent) -> bool:
	return agent.isFollowing and agent.leader != null and AICommons.IsAgentMoving(agent.leader as AIAgent)

static func IsHeldByDialogue(agent : AIAgent) -> bool:
	if agent.leader == null and IsMember(agent):
		for groupID in agent.followers:
			for follower in agent.followers[groupID]:
				if follower.aiState == AICommons.State.HALT and ActorCommons.IsAlive(follower):
					return true
	return false

# Membership
static func FindLeaderlessMember(agent : AIAgent) -> AIAgent:
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	if inst:
		var member : AIAgent = FindLeaderlessMemberIn(inst.npcs, agent)
		return member if member else FindLeaderlessMemberIn(inst.mobs, agent)
	return null

static func FindLeaderlessMemberIn(agents : Array[AIAgent], agent : AIAgent) -> AIAgent:
	for member in agents:
		if member != agent and member.leader == null and member.is_node_ready() and IsMember(member) and member.spawnInfo.squad == agent.spawnInfo.squad and ActorCommons.IsAlive(member):
			return member
	return null

static func Join(agent : AIAgent):
	var leader : AIAgent = FindLeaderlessMember(agent)
	if leader != null:
		if AIRoutine.HasPlaces(agent) and not AIRoutine.HasPlaces(leader):
			TransferLeadership(leader, agent)
		else:
			TransferLeadership(agent, leader)

static func Regroup(members : Array[AIAgent]):
	var leader : AIAgent = null
	for member in members:
		if ActorCommons.IsAlive(member) and (leader == null or (AIRoutine.HasPlaces(member) and not AIRoutine.HasPlaces(leader))):
			leader = member
	if leader == null:
		return

	for member in members:
		if member != leader:
			leader.AddFollower(member)

	var otherLeader : AIAgent = FindLeaderlessMember(leader)
	if otherLeader != null:
		Join(otherLeader)

static func TransferLeadership(previousLeader : AIAgent, newLeader : AIAgent):
	for groupID in previousLeader.followers:
		for follower in previousLeader.followers[groupID].duplicate():
			if IsMember(follower):
				previousLeader.RemoveFollower(follower)
				newLeader.AddFollower(follower)
	newLeader.AddFollower(previousLeader)

static func WakeFollowers(agent : AIAgent):
	for groupID in agent.followers:
		for follower in agent.followers[groupID]:
			AICommons.WakeAgent(follower)

# Behaviour
static func ApplyBehaviour(agent : AIAgent) -> bool:
	if not IsMember(agent) or not AICommons.CanWalk(agent):
		return false

	if agent.aiState == AICommons.State.ATTACK or agent.aiState == AICommons.State.HALT:
		return false

	if agent.leader:
		return ApplyFollowerBehaviour(agent)
	else:
		return ApplyLeaderBehaviour(agent)

static func ApplyLeaderBehaviour(agent : AIAgent) -> bool:
	var isHeld : bool = IsHeldByDialogue(agent)
	if isHeld and AICommons.IsAgentMoving(agent):
		AI.Reset(agent)
	return isHeld

static func ApplyFollowerBehaviour(agent : AIAgent) -> bool:
	var leader : AIAgent = agent.leader as AIAgent
	if IsLeaderTraveling(leader) or agent.position.distance_squared_to(leader.position) > CatchUpDistanceSquared:
		ToFollowLeader(agent)
		return true
	return false

# Walking
static func ToFollowLeader(agent : AIAgent):
	var leader : AIAgent = agent.leader as AIAgent
	agent.squadSlot = GetSlotIndex(agent, leader)

	if agent.isFollowing and AICommons.IsAgentMoving(agent) and agent.aiState == AICommons.State.WALK:
		return

	AI.SetState(agent, AICommons.State.WALK, true)
	agent.squadHeading = GetLeaderHeading(leader)
	agent.SetNodeGoal(leader, GetFormationPosition(agent, leader, agent.squadJitter))
	agent.isFollowing = agent.hasCurrentGoal
	SetAvoidance(agent, agent.isFollowing)
	Callback.OneShotCallback(agent.agent.navigation_finished, AI.SetState, [agent, AICommons.State.IDLE])

static func ToWanderAroundSlot(agent : AIAgent, inst : WorldInstance, wanderSpeed : float):
	var leader : AIAgent = agent.leader as AIAgent
	agent.squadSlot = GetSlotIndex(agent, leader)
	if agent.squadHeading.is_zero_approx():
		agent.squadHeading = GetLeaderHeading(leader)

	var slotArea : Rect2i = Rect2i(Vector2i(GetFormationPosition(agent, leader, agent.squadJitter)) - WanderOffsetVector, WanderOffsetVector * 2)
	agent.SetNodeGoal(leader, WorldNavigation.GetRandomPositionRect(inst, slotArea, false))
	agent.currentWalkSpeed = Vector2(wanderSpeed, wanderSpeed)

# Formation
static func SetAvoidance(agent : AIAgent, enabled : bool):
	if IsMember(agent) and agent.agent:
		if enabled:
			agent.agent.set_neighbor_distance(NeighborDistance)
			agent.agent.set_avoidance_priority(1.0 if agent.leader == null else 0.5)
			agent.agent.set_avoidance_layers(AICommons.AvoidanceLayers)
		if agent.agent.avoidance_enabled != enabled:
			agent.agent.set_avoidance_enabled(enabled)

static func GetSlotIndex(agent : BaseAgent, leader : BaseAgent) -> int:
	var index : int = 0
	var aiLeader : AIAgent = leader as AIAgent
	if aiLeader:
		for groupID in aiLeader.followers:
			for follower in aiLeader.followers[groupID]:
				if follower == agent:
					return index

				if IsMember(follower):
					index += 1

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(leader)
	if inst:
		for player in inst.players:
			if player == agent:
				return index

			if player and player.leader == leader:
				index += 1

	return index

static func GetLeaderHeading(leader : BaseAgent) -> Vector2:
	var heading : Vector2 = leader.velocity
	if leader.agent and heading.is_zero_approx() and leader.hasCurrentGoal:
		heading = leader.agent.target_position - leader.position

	if heading.is_zero_approx():
		heading = leader.currentOrientation

	return heading.normalized() if not heading.is_zero_approx() else Vector2.DOWN

static func UpdateJitter(agent : AIAgent, delta : float):
	var currentTick : int = Time.get_ticks_msec()
	if currentTick >= agent.squadJitterExpiry:
		agent.squadJitterTarget = Vector2(randf_range(-SlotJitter, SlotJitter), randf_range(-SlotJitter, SlotJitter))
		agent.squadJitterExpiry = currentTick + int(randf_range(MinJitterDelay, MaxJitterDelay) * 1000)
	agent.squadJitter = agent.squadJitter.move_toward(agent.squadJitterTarget, JitterSpeed * delta)

static func GetFormationPosition(agent : BaseAgent, leader : BaseAgent, jitter : Vector2 = Vector2.ZERO) -> Vector2:
	var side : float = SideSpacing * (0.5 if agent.squadSlot % 2 == 0 else -0.5)
	var back : float = RowSpacing * (int(agent.squadSlot / 2.0) + 1)
	var offset : Vector2 = Vector2(side, back) + jitter
	return leader.position - agent.squadHeading * offset.y + agent.squadHeading.orthogonal() * offset.x

static func UpdateFollow(agent : AIAgent, delta : float):
	var leader : AIAgent = agent.leader as AIAgent
	if leader == null or agent.nodeGoal != leader or agent.aiState != AICommons.State.WALK or not agent.hasCurrentGoal:
		agent.isFollowing = false
		return

	UpdateHeading(agent, leader, delta)
	UpdateJitter(agent, delta)

	var target : Vector2 = GetFollowTarget(agent, leader, agent.squadJitter)
	Retarget(agent, target)
	UpdateFollowSpeed(agent, leader, target)

static func UpdateHeading(agent : BaseAgent, leader : BaseAgent, delta : float):
	var leaderSpeed : float = leader.velocity.length()
	if leaderSpeed > 0.0:
		agent.squadHeading = agent.squadHeading.slerp(leader.velocity / leaderSpeed, minf(delta * HeadingSmoothing, 1.0))

static func GetLookAhead(leader : BaseAgent) -> Vector2:
	return leader.velocity.normalized() * LookAheadDistance

static func GetFollowTarget(agent : BaseAgent, leader : BaseAgent, jitter : Vector2 = Vector2.ZERO) -> Vector2:
	return GetFormationPosition(agent, leader, jitter) + GetLookAhead(leader)

static func Retarget(agent : BaseAgent, target : Vector2):
	if target.distance_squared_to(agent.agent.target_position) > RetargetDistanceSquared:
		agent.agent.set_target_position(target)

static func UpdateFollowSpeed(agent : BaseAgent, leader : BaseAgent, target : Vector2):
	var slotGap : float = agent.position.distance_to(target) - GetLookAhead(leader).length()
	var leaderSpeed : float = leader.velocity.length()
	var minSpeed : float = minf(MinFollowSpeed, leaderSpeed * MinFollowSpeedRatio) if leaderSpeed > 0.0 else MinFollowSpeed
	var speed : float = clampf(leaderSpeed + slotGap * CatchUpGain, minSpeed, agent.stat.current.walkSpeed)
	agent.currentWalkSpeed = Vector2(speed, speed)
