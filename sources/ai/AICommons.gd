extends RefCounted
class_name AICommons

#
enum State
{
	IDLE = 0,
	WALK,
	ATTACK,
	HALT,
	COUNT
}

enum Behaviour
{
	NONE		= 0,
	PACIFIST	= 1 << 0,
	NEUTRAL		= 1 << 1,
	AGGRESSIVE	= 1 << 2,
	IMMOBILE	= 1 << 3,
	FOLLOWER	= 1 << 4,
	LEADER		= 1 << 5,
	SPAWNER		= 1 << 6,
	STEAL		= 1 << 7,
	FLEE		= 1 << 8,
}

static func GetBehaviourFlags(behaviours : PackedStringArray) -> Behaviour:
	var flags : Behaviour = Behaviour.NONE
	for behaviour in behaviours:
		flags |= Behaviour.get(behaviour.to_upper(), Behaviour.NONE)
	return flags

#
const STATE_TRANSITIONS : PackedByteArray = [
#	IDLE            WALK            ATTACK          HALT        < To/From v
# IDLE
	State.IDLE,     State.WALK,     State.ATTACK,   State.HALT, # IDLE
# WALK
	State.IDLE,     State.WALK,     State.ATTACK,   State.HALT, # WALK
# ATTACK
	State.ATTACK,   State.ATTACK,   State.ATTACK,   State.HALT, # ATTACK
# HALT
	State.HALT,     State.HALT,     State.HALT,     State.HALT, # HALT
]

const MinRefreshDelay : float		= 1.0
const MaxRefreshDelay : float		= 5.0
const MinWalkTimer : int			= 5
const MaxWalkTimer : int			= 20
const MinUnstuckTimer : int			= 2
const MaxUnstuckTimer : int			= 10

const FleeHpRatio : float			= 0.25
const FleeSelfHpRatio : float		= 0.2
const FleeTargetHpRatio : float		= 0.2

const MinOffsetDistance : int		= 30
const MaxOffsetDistance : int		= 200
const MaxOffsetVector : Vector2i	= Vector2i(MaxOffsetDistance, MaxOffsetDistance)
const FleeDistance : float			= 200
const ReachDistance : float			= 400
const ReachDistanceSquared : float	= ReachDistance * ReachDistance
const MaxAttackerCount : int		= 8
const WanderDistanceSquared : float	= MaxOffsetDistance * MaxOffsetDistance

const EnableAvoidance : bool		= false
const AvoidanceLayers : int			= 1

#
static func GeRandomtOffset() -> Vector2i:
	return Vector2i(
		randi_range(MinOffsetDistance, MaxOffsetDistance),
		randi_range(MinOffsetDistance, MaxOffsetDistance))

static func GetWalkTimer() -> float:
	return randf_range(MinWalkTimer, MaxWalkTimer)

static func GetUnstuckTimer() -> float:
	return randf_range(MinUnstuckTimer, MaxUnstuckTimer)

static func IsStuck(agent : AIAgent) -> bool:
	return agent.lastPositions.size() >= ActorCommons.LastMeanValueMax and agent.lastPositions[0].distance_squared_to(agent.lastPositions[-1]) < 1.0

static func IsActionInProgress(agent : AIAgent) -> bool:
	return agent.actionTimer and not agent.actionTimer.is_stopped()

static func IsAgentMoving(agent : AIAgent):
	return agent.hasCurrentGoal

static func IsReachable(agent : AIAgent, target : BaseAgent) -> bool:
	return SkillCommons.IsInteractable(agent, target) and WorldNavigation.GetDistanceSquaredSafe(agent, target.position) < ReachDistanceSquared

static func IsStationary(agent : AIAgent) -> bool:
	return (agent.data and agent.data._behaviour & AICommons.Behaviour.IMMOBILE) or \
		(agent.aiBehaviour & AICommons.Behaviour.IMMOBILE) or \
		(agent.spawnInfo and agent.spawnInfo.spawn_offset == Vector2i.ZERO and not agent.spawnInfo.is_global \
		and not AIRoutine.HasPlaces(agent) and not AISquad.IsMember(agent))

static func CanWalk(agent: AIAgent):
	return agent.agent != null

static func ShouldFleeWhenDrained(agent : AIAgent, target : BaseAgent) -> bool:
	if agent.stat.health < agent.stat.current.maxHealth * FleeSelfHpRatio:
		return true
	return target != null and target.stat.health > target.stat.current.maxHealth * FleeTargetHpRatio

static func CanUseSkill(agent : AIAgent, skill : SkillCell, target : BaseAgent) -> bool:
	if agent.stat.mana < -skill.modifiers.Get(CellCommons.Modifier.Mana):
		return false
	var staminaCost : int = -skill.modifiers.Get(CellCommons.Modifier.Stamina)
	if staminaCost <= 0 or (agent.stat.stamina >= staminaCost and not agent.IsExhausted()):
		return true
	return not ShouldFleeWhenDrained(agent, target)

static func GetRandomSkill(agent : AIAgent, target : BaseAgent) -> SkillCell:
	var affordableProbaSum : float = 0.0
	for skillID : int in agent.aiSkills:
		if CanUseSkill(agent, DB.GetSkill(skillID), target):
			affordableProbaSum += agent.aiSkills[skillID]

	if affordableProbaSum > 0.0:
		var randProba : float = randf_range(0.0, affordableProbaSum)
		for skillID : int in agent.aiSkills:
			var skill : SkillCell = DB.GetSkill(skillID)
			if CanUseSkill(agent, skill, target):
				randProba -= agent.aiSkills[skillID]
				if randProba <= 0.0:
					return skill
	return null

static func GetRefreshDelay(agent : AIAgent) -> float:
	if agent.aiState == State.ATTACK:
		return MinRefreshDelay
	if AISquad.IsFollower(agent) and AISquad.IsLeaderTraveling(agent.leader as AIAgent):
		return AISquad.RefreshDelay
	return agent.aiRefreshDelay

static func WakeAgent(agent : AIAgent):
	if agent.aiTimer and agent.aiTimer.is_node_ready():
		AI.Refresh(agent)

static func HasExpiredNodeGoal(agent : AIAgent):
	return agent.hasNodeGoal and (agent.nodeGoal == null or (agent.nodeGoal is BaseAgent and not (ActorCommons.IsAlive(agent.nodeGoal) and SkillCommons.IsSameInstance(agent, agent.nodeGoal))))

# Behaviour
static func ApplyPacifistBehaviour(agent : AIAgent) -> bool:
	if agent.aiState == State.ATTACK:
		AI.SetState(agent, State.IDLE, true)
		return true
	return false

static func ApplyNeutralBehaviour(agent : AIAgent) -> bool:
	if agent == null:
		return false

	var target : BaseAgent = agent.GetNearbyMostValuableAttacker()
	if target:
		if agent.aiState != State.ATTACK or agent.nodeGoal != target:
			AI.SetState(agent, State.ATTACK, true)
		return true
	elif agent.aiState == State.ATTACK:
		AI.Reset(agent)
	return false

static func ApplyAggressiveBehaviour(agent : AIAgent) -> bool:
	if agent == null:
		return false

	var nearest : PlayerAgent = null
	var nearestSquaredDist : float = ReachDistanceSquared
	var instance : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	for player in instance.players:
		if ActorCommons.IsHiddenFromMobs(player):
			continue
		if SkillCommons.IsInteractable(agent, player):
			var currentDist : float = WorldNavigation.GetDistanceSquaredSafe(agent, player.position)
			if currentDist < nearestSquaredDist:
				nearest = player
				nearestSquaredDist = currentDist
	if nearest:
		agent.AddAttacker(nearest)
		if agent.aiState != State.ATTACK or agent.nodeGoal != nearest:
			AI.SetState(agent, State.ATTACK, true)
		return true
	elif agent.aiState == State.ATTACK:
		AI.Reset(agent)
	return false

static func ApplyStealBehaviour(agent : AIAgent) -> bool:
	if not IsActionInProgress(agent):
		var instance : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
		if instance:
			var nearest : Drop = null
			var nearestDist : float = INF
			for dropIdx in instance.drops:
				var drop : Drop = instance.drops[dropIdx]
				if drop:
					var dist : float = WorldNavigation.GetDistanceSquaredSafe(agent, drop.position)
					if dist < nearestDist and dist < ReachDistanceSquared:
						nearest = drop
						nearestDist = dist
			if nearest:
				if nearestDist < ActorCommons.PickupSquaredDistance:
					WorldDrop.PickupDrop(nearest.get_instance_id(), agent)
				else:
					AI.SetState(agent, State.WALK, true)
					agent.currentWalkSpeed = Vector2(agent.stat.current.walkSpeed, agent.stat.current.walkSpeed)
					agent.SetNodeGoal(nearest, nearest.position)
				return true

	return false

static func ApplyFollowerBehaviour(agent : AIAgent) -> bool:
	if not IsActionInProgress(agent) and not AISquad.IsMember(agent):
		if not agent.leader:
			RegisterToNearbyLeader(agent)
		if agent.leader and agent.leader.aiState == State.ATTACK and agent.aiState == State.IDLE:
			AI.SetState(agent, State.WALK, true)
			agent.SetNodeGoal(agent.leader, agent.leader.position)
			return true
	return false

static func RegisterToNearbyLeader(agent : AIAgent) -> void:
	var instance : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	if instance == null:
		return

	var nearest : AIAgent = null
	var nearestDist : float = ReachDistanceSquared
	for mob : AIAgent in instance.mobs:
		if mob == agent or not (mob.aiBehaviour & Behaviour.LEADER) or not ActorCommons.IsAlive(mob):
			continue
		var dist : float = WorldNavigation.GetDistanceSquaredSafe(agent, mob.position)
		if dist < nearestDist:
			nearest = mob
			nearestDist = dist

	if nearest:
		nearest.AddFollower(agent)

static func ApplyImmobileBehaviour(_agent : AIAgent) -> bool:
	return false # Nothing to handle here

static func ApplyFleeBehaviour(agent : AIAgent) -> bool:
	if agent == null or agent.agent == null:
		return false

	if agent.stat.health < FleeHpRatio * agent.stat.current.maxHealth:
		var target : BaseAgent = agent.GetMostValuableAttacker()
		if target:
			AI.ToFlee(agent, target)
			return true
	return false

static func ApplySpawnerBehaviour(agent : AIAgent) -> bool:
	var nbSpawned : int = 0
	for spawnData : EntityData in agent.data._spawns:
		var toSpawn : int = agent.data._spawns[spawnData]
		var spawnID : int = spawnData._id
		if spawnID in agent.followers:
			toSpawn -= agent.followers[spawnID].size()
		else:
			agent.followers[spawnID] = []
		if toSpawn > 0:
			var instance : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
			if instance:
				for mob in instance.mobs:
					if mob.leader == null and mob.aiBehaviour & Behaviour.FOLLOWER and mob.data._id == spawnID and mob.spawnInfo.is_persistant == false:
						agent.AddFollower(mob)
						toSpawn -= 1
					if toSpawn == 0:
						break

		if toSpawn > 0:
			var spawnedAgents : Array[MonsterAgent] = NpcCommons.Spawn(agent, spawnID, toSpawn, agent.position, GeRandomtOffset())
			for spawnedAgent in spawnedAgents:
				agent.AddFollower(spawnedAgent)
			nbSpawned += spawnedAgents.size()

	return nbSpawned > 0

static func ReleaseFollowers(agent : AIAgent):
	var squadMembers : Array[AIAgent] = []
	for groupID in agent.followers:
		for follower : AIAgent in agent.followers[groupID]:
			follower.leader = null
			if follower.nodeGoal == agent:
				follower.ResetNav()
			if AISquad.IsMember(follower):
				squadMembers.append(follower)
	agent.followers.clear()

	# Squad members pick a new leader among themselves
	if not squadMembers.is_empty():
		AISquad.Regroup(squadMembers)
