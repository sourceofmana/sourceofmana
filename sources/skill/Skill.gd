extends RefCounted
class_name Skill

#
class AlterationInfo:
	var value : int						= 0
	var type : ActorCommons.Alteration	= ActorCommons.Alteration.MISS

enum TargetMode
{
	SINGLE = 0,
	ZONE,
	SELF,
}

# Skill Flow
static func Cast(agent : BaseAgent, target : BaseAgent, skill : SkillCell):
	if not ActorCommons.IsAlive(agent) or not SkillCommons.HasSkill(agent, skill) or SkillCommons.IsCoolingDown(agent, skill) or SkillCommons.IsCasting(agent, skill):
		return
	if skill.mode == TargetMode.SINGLE and (not target or not ActorCommons.IsAlive(target)):
		return
	if not ActorCommons.HasAttackStyle(agent, skill.attackStyle):
		return
	if agent is AIAgent and not AICommons.CanUseSkill(agent, skill, target):
		return
	var map : WorldMap = WorldAgent.GetMapFromAgent(agent)
	if map and map.HasFlags(WorldMap.Flags.NO_SPELL):
		return

	if SkillCommons.IsInstantAbility(skill):
		CastAbility(agent, skill)
		return

	if SkillCommons.TryConsume(agent, CellCommons.Modifier.Mana, skill):
		Stopped(agent)
		agent.SetSkillCastID(skill.id)
		var castDelay : float = SkillCommons.GetCastDelay(agent, skill)
		if SkillCommons.HasEarlyRelease(skill):
			Callback.StartTimer(agent.actionTimer, castDelay * skill.releaseRatio, Skill.Release.bind(agent, target, skill), true)
		else:
			Callback.StartTimer(agent.actionTimer, castDelay, Skill.Process.bind(agent, target, skill), true)
		if skill.mode == TargetMode.SINGLE:
			agent.LookAt(target)

static func Release(agent : BaseAgent, target : BaseAgent, skill : SkillCell):
	if not ActorCommons.IsAlive(agent) or not SkillCommons.IsCasting(agent, skill):
		return
	if not ActorCommons.IsAlive(target) or not ActorCommons.HasAttackStyle(agent, skill.attackStyle) or not SkillCommons.HasSkill(agent, skill):
		Stopped(agent)
		return

	var hasStamina : bool = SkillCommons.TryConsume(agent, CellCommons.Modifier.Stamina, skill)
	ThrowProjectile(agent, target.position, skill)
	if not SkillCommons.IsAttackable(agent, target, skill):
		Missed(agent, target)
		return

	Callback.SelfDestructTimer(agent, SkillCommons.GetProjectileDelay(agent, skill, target.position), Skill.Handle.bind(agent, target, skill, SkillCommons.GetRNG(hasStamina)))
	var recoveryDelay : float = SkillCommons.GetReleasedDelay(agent, skill)
	StartCooldown(agent, target, skill, recoveryDelay)
	Skill.Recover.call_deferred(agent, skill, recoveryDelay)

static func Recover(agent : BaseAgent, skill : SkillCell, recoveryDelay : float):
	if is_instance_valid(agent) and SkillCommons.IsCasting(agent, skill):
		Callback.StartTimer(agent.actionTimer, recoveryDelay, Skill.Recovered.bind(agent, skill), true)

static func Recovered(agent : BaseAgent, skill : SkillCell):
	if SkillCommons.IsCasting(agent, skill):
		agent.SetSkillCastID(DB.UnknownHash)

static func Process(agent : BaseAgent, target : BaseAgent, skill : SkillCell):
	if not ActorCommons.HasAttackStyle(agent, skill.attackStyle):
		Stopped(agent)
		return

	if ActorCommons.IsAlive(agent) and SkillCommons.IsCasting(agent) and SkillCommons.HasSkill(agent, skill):
		var hasStamina : bool = SkillCommons.TryConsume(agent, CellCommons.Modifier.Stamina, skill)

		match skill.mode:
			TargetMode.SINGLE:
				if not ActorCommons.IsAlive(target):
					Stopped(agent)
					return
				if SkillCommons.IsAttackable(agent, target, skill):
					var handle : Callable = Skill.Handle.bind(agent, target, skill, SkillCommons.GetRNG(hasStamina))
					if SkillCommons.IsDelayed(skill):
						Callback.SelfDestructTimer(agent, SkillCommons.GetProjectileDelay(agent, skill, target.position), handle)
						ThrowProjectile(agent, target.position, skill)
					else:
						handle.call()
					Casted(agent, target, skill)
					return
				if SkillCommons.IsInteractable(agent, target):
					ThrowProjectile(agent, agent.position + agent.currentOrientation * Vector2(skill.skillRange, skill.skillRange), skill)
			TargetMode.ZONE:
				var handle : Callable = Skill.HandleZone.bind(agent, agent.get_position(), skill, SkillCommons.GetRNG(hasStamina))
				if SkillCommons.IsDelayed(skill):
					Callback.SelfDestructTimer(agent, agent.stat.current.castAttackDelay, handle)
					ThrowProjectile(agent, agent.position, skill)
				else:
					handle.call()
				Casted(agent, agent, skill)
				return
			TargetMode.SELF:
				Handle(agent, agent, skill, SkillCommons.GetRNG(hasStamina))
				Casted(agent, agent, skill)
				return
		Missed(agent, target)

static func HandleZone(agent : BaseAgent, zonePos : Vector2, skill : SkillCell, rng : float):
	var targets : Array[BaseAgent] = SkillCommons.GetZoneTargets(WorldAgent.GetInstanceFromAgent(agent), zonePos, skill)
	if targets.is_empty():
		return
	var halfRNG : float = rng / 2.0
	var scaledRNG : float = halfRNG + halfRNG / targets.size()
	for target in targets:
		Handle(agent, target, skill, scaledRNG)

static func Handle(agent : BaseAgent, target : BaseAgent, skill : SkillCell, rng : float):
	if skill.category == SkillCell.Category.ABILITY:
		CastAbility(target, skill)

	if skill.modifiers.Get(CellCommons.Modifier.Attack) != 0 or skill.modifiers.Get(CellCommons.Modifier.MAttack) != 0:
		Damaged(agent, target, skill, rng)
	if skill.modifiers.Get(CellCommons.Modifier.Health) != 0:
		Healed(agent, target, skill, rng)

# Handling
static func Casted(agent : BaseAgent, target : BaseAgent, skill : SkillCell):
	agent.SetSkillCastID(DB.UnknownHash)
	StartCooldown(agent, target, skill)

static func StartCooldown(agent : BaseAgent, target : BaseAgent, skill : SkillCell, recoveryDelay : float = 0.0):
	agent.cooldownTimers[skill.id] = true
	var timeLeft : float = SkillCommons.GetCooldown(agent, skill) + recoveryDelay
	Callback.SelfDestructTimer(agent, timeLeft, CooledDown, [agent, target, skill], skill.name + " CoolDown")
	Network.NotifyNeighbours(agent, "Casted", [agent.get_rid().get_id(), skill.id, timeLeft])

static func CooledDown(agent : BaseAgent, target : BaseAgent, skill : SkillCell):
	agent.cooldownTimers[skill.id] = false
	if skill.repeat and ActorCommons.IsAlive(target) and not SkillCommons.HasAnyActionInProgress(agent):
		Skill.Cast(agent, target, skill)

static func Damaged(agent : BaseAgent, target : BaseAgent, skill : SkillCell, rng : float):
	var info : AlterationInfo = SkillCommons.GetDamage(agent, target, skill, rng)
	if target is AIAgent:
		target.AddAttacker(agent, clampi(info.value, 0, target.stat.health))
		AI.Refresh(target)
	# Re-calculate the clamp as AI.Refresh may have triggered the health regen
	info.value = clampi(info.value, 0, target.stat.health)
	agent.EnterCombat()
	target.EnterCombat()
	target.stat.SetHealth(-info.value)
	if info.type != ActorCommons.Alteration.DODGE and agent.stat.strength > target.stat.strength:
		target.Stagger()
	target.agent_damaged.emit(target, info.value)
	Network.NotifyNeighbours(agent, "TargetAlteration", [agent.get_rid().get_id(), target.get_rid().get_id(), info.value, info.type, skill.id, true], true, true)

static func Healed(agent : BaseAgent, target : BaseAgent, skill : SkillCell, rng : float):
	var heal : int = SkillCommons.GetHeal(agent, target, skill, rng)
	target.stat.SetHealth(heal)
	target.agent_healed.emit(target, heal)
	Network.NotifyNeighbours(agent, "TargetAlteration", [agent.get_rid().get_id(), target.get_rid().get_id(), heal, ActorCommons.Alteration.HEAL, skill.id, true], true, true)

static func Stopped(agent : BaseAgent):
	if SkillCommons.HasAnyActionInProgress(agent):
		agent.SetSkillCastID(DB.UnknownHash)
		Callback.ClearTimer(agent.actionTimer)
		if agent is AIAgent:
			AI.Refresh(agent)

static func Missed(agent : BaseAgent, target : BaseAgent):
	if target == null:
		return
	Network.NotifyNeighbours(agent, "TargetAlteration", [agent.get_rid().get_id(), target.get_rid().get_id(), 0, ActorCommons.Alteration.MISS, DB.UnknownHash, true], true, true)
	Stopped(agent)

static func ThrowProjectile(agent : BaseAgent, targetPos : Vector2, skill : SkillCell):
	Network.NotifyNeighbours(agent, "ThrowProjectile", [agent.get_rid().get_id(), targetPos, skill.id])

static func CastAbility(target : BaseAgent, skill : SkillCell):
	if not skill.cellScript:
		return

	var ability : CellScript = skill.cellScript.new()
	if ability:
		ability.Execute(target, skill)
