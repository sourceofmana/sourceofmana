extends RefCounted
class_name NpcScript

# Script variables
var npc : NpcAgent					= null
var own : BaseAgent					= null

var steps : Array[Dictionary]		= []
var step : int						= 0
var timerCount : int				= 0
var isWaitingForChoice : bool		= false
var isProcessing : bool				= false
var windowToggled : bool			= false

# NPC & own script liaison
func CallGlobal(scriptFunc : String):
	if HasGlobal(scriptFunc):
		npc.ownScript.call_deferred(scriptFunc)
	else:
		assert(false, "Could not retrieve this NPC global function: %s." % scriptFunc)

func HasGlobal(scriptFunc : String) -> bool:
	return npc and npc.ownScript and npc.ownScript.has_method(scriptFunc)

func GetGlobal(scriptFunc : String) -> Callable:
	if HasGlobal(scriptFunc):
		var callable = npc.ownScript.get(scriptFunc)
		if callable is Callable:
			return callable
	assert(false, "Could not retrieve this NPC global function: %s." % scriptFunc)
	return Callable()

func GetNamedGlobalNPC(npcName : String) -> NpcAgent:
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
	if inst:
		for neighbour in inst.npcs:
			if neighbour and neighbour.nick == npcName:
				return neighbour
	return null

func Trigger() -> bool:
	if npc:
		if npc.defaultState != ActorCommons.State.UNKNOWN or npc.SetState(ActorCommons.State.TRIGGER):
			CallGlobal("OnTrigger")
			return true
	CallGlobal("OnQuit")
	return false

func IsTriggering() -> bool:
	return ActorCommons.IsTriggering(npc)

# Visibility
func SetVisible(enable : bool):
	if npc:
		npc.isVisible = enable

func IsVisible() -> bool:
	return npc.isVisible if npc else false

# State
func SetState(newState : ActorCommons.State):
	if npc:
		npc.state = newState
		npc.requireFullUpdate = true

# Monster
func Spawn(mobID : int, count : int = 1, position : Vector2 = Vector2.ZERO, spawnRadius : Vector2 = Vector2(64, 64)) -> Array[MonsterAgent]:
	return NpcCommons.Spawn(npc, mobID, count, position, spawnRadius)

func MonsterCount():
	var count : int = 0
	if own:
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
		if inst:
			count = inst.mobs.size()
	return count

func AliveMonsterCount() -> int:
	var count : int = 0
	if own:
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
		if inst:
			for mob in inst.mobs:
				if ActorCommons.IsAlive(mob):
					count += 1
	return count

func IsMonsterAlive(monsterName : String) -> bool:
	if own:
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
		if inst:
			for mob in inst.mobs:
				if mob and mob.nick == monsterName and ActorCommons.IsAlive(mob):
					return true
	return false

func KillMonsters():
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
	if inst:
		for mob in inst.mobs:
			mob.stat.SetHealth(-mob.stat.current.maxHealth)

func RemoveAgent(agent : BaseAgent):
	WorldAgent.RemoveAgent(agent)

# AI
func AddAIBehaviour(behaviour : AICommons.Behaviour):
	match behaviour:
		AICommons.Behaviour.NONE:
			var map : WorldMap = WorldAgent.GetMapFromAgent(npc)
			if map and not npc.agent:
				npc.aiBehaviour = AICommons.Behaviour.NONE
				npc.agent = ActorCommons.NPAgentScene.instantiate()
				npc.agent.set_radius(npc.data._radius)
				npc.agent.set_neighbor_distance(npc.data._radius * 2.0)
				npc.agent.set_navigation_map(map.mapRID)
				npc.add_child(npc.agent)
				npc.RefreshWalkSpeed()
		_:
			npc.aiBehaviour |= behaviour
			AI.Refresh(npc)

func RemoveAIBehaviour(behaviour : AICommons.Behaviour):
	match behaviour:
		AICommons.Behaviour.NONE:
			if npc.agent:
				npc.agent.queue_free()
				npc.agent = null
			npc.aiBehaviour = npc.data._behaviour
		_:
			npc.aiBehaviour &= ~behaviour
			AI.Refresh(npc)

# Players
func AlivePlayerCount() -> int:
	var count : int = 0
	if own:
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(own)
		if inst:
			for player in inst.players:
				if ActorCommons.IsAlive(player):
					count += 1
	return count

# Warp
func Warp(mapID : int, position : Vector2, direction : ActorCommons.Direction = ActorCommons.Direction.UNKNOWN):
	assert(IsPlayer(), "Warp() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.Warp.bind(own, mapID, position, direction))

func WarpInstance(mapID : int, position : Vector2, direction : ActorCommons.Direction = ActorCommons.Direction.UNKNOWN):
	assert(IsPlayer(), "WarpInstance() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.WarpInstance.bind(own, mapID, position, direction))

# Quest
func SetQuest(questID : int, state : int):
	assert(IsPlayer(), "SetQuest() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.SetQuest.bind(own, questID, state))

func GetQuest(questID : int) -> int:
	assert(IsPlayer(), "GetQuest() requires a player agent")
	if not IsPlayer(): return ProgressCommons.UnknownProgress
	return own.progress.GetQuest(questID)

func GetBestiary(monsterID : int) -> int:
	assert(IsPlayer(), "GetBestiary() requires a player agent")
	if not IsPlayer(): return 0
	return own.progress.GetBestiary(monsterID)

func IsQuestStarted(questID : int) -> bool:
	return GetQuest(questID) != ProgressCommons.UnknownProgress

func IsQuestCompleted(questID : int) -> bool:
	return GetQuest(questID) == ProgressCommons.CompletedProgress

func GetState(questID : int) -> Variant:
	return ProgressCommons.QuestStates.get(questID)

# Tutorial
func HighlightUI(target : UICommons.UITarget):
	Action(NpcCommons.HighlightUI.bind(own, target))

func OpenUI(target : UICommons.UITarget):
	Action(NpcCommons.OpenUI.bind(own, target))

# Display
func Notification(text : String):
	NpcCommons.PushNotification(own, text)

func DisplayActions(actions : PackedStringArray):
	NpcCommons.DisplayActions(own, actions)

func DisplayTracker(label : String, value : int, maxValue : int, unit : String = ""):
	NpcCommons.PushTracker(own, label, value, maxValue, unit)

func ClearTracker():
	NpcCommons.ClearTracker(own)

# Camera
func LookAtPosition(pos : Vector2):
	assert(IsPlayer(), "LookAtPosition() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.CameraLookAt.bind(own, pos))

func LookAtNpc(npcName : String):
	assert(IsPlayer(), "LookAtNpc() requires a player agent")
	if not IsPlayer(): return

	var npcAgent : NpcAgent = GetNamedGlobalNPC(npcName)
	if npcAgent:
		Action(NpcCommons.CameraLookAt.bind(own, npcAgent.get_position()))

func TriggerNpc(agent : PlayerAgent, npcName : String):
	var npcAgent : NpcAgent = GetNamedGlobalNPC(npcName)
	if npcAgent:
		agent.AddScript(npcAgent)
		if agent.ownScript:
			agent.ownScript.ApplyStep()

func ResetCamera():
	assert(IsPlayer(), "ResetCamera() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.CameraReset.bind(own))

# Dialogue
func Mes(mes : String):
	assert(IsPlayer(), "Mes() requires a player agent")
	if not IsPlayer(): return
	steps.append({"text": mes})

func Think(mes : String):
	assert(IsPlayer(), "Think() requires a player agent")
	if not IsPlayer(): return
	steps.append({"text": mes, "think": true})

func Narrate(mes : String):
	assert(IsPlayer(), "Narrate() requires a player agent")
	if not IsPlayer(): return
	steps.append({"text": mes, "think": true, "author": ""})

func Choice(mes : String, callable : Callable = Callback.Empty):
	assert(IsPlayer(), "Choice() requires a player agent")
	if not IsPlayer(): return
	if steps.is_empty():
		steps.append({"choices": []})

	var dialogueStep : Dictionary = steps[steps.size() - 1]
	if not dialogueStep.has("choices"):
		dialogueStep["choices"] = []

	dialogueStep["choices"].append({"text": mes, "action": callable})

func Action(callable : Callable):
	assert(IsPlayer(), "Action() requires a player agent")
	if not IsPlayer(): return
	steps.append({"action": callable})

func Emote(emoteID : int):
	NpcCommons.Emote(npc, emoteID)

func Express(mes : String):
	assert(IsPlayer(), "Express() requires a player agent")
	if not IsPlayer(): return
	NpcCommons.Express(npc, own, mes)

func Chat(mes : String):
	assert(IsPlayer(), "Chat() requires a player agent")
	if not IsPlayer(): return
	NpcCommons.Chat(npc, own, mes)

func Greeting():
	assert(IsPlayer(), "Greeting() requires a player agent")
	if not IsPlayer(): return
	NpcCommons.Chat(npc, own, NpcCommons.GetRandomGreeting(own.nick))

func Farewell():
	assert(IsPlayer(), "Farewell() requires a player agent")
	if not IsPlayer(): return
	NpcCommons.Chat(npc, own, NpcCommons.GetRandomFarewell(own.nick))

# Timer
func AddTimer(caller : BaseAgent, delay : float, callback : Callable, timerName = "") -> Timer:
	if caller and caller.ownScript:
		var newTimer : Timer = null if timerName.is_empty() else caller.get_node_or_null(timerName)
		if newTimer:
			newTimer.start(delay)
		else:
			newTimer = Callback.SelfDestructTimer(caller, delay, caller.ownScript.TimeOut, [callback], timerName)
			if newTimer:
				caller.ownScript.timerCount += 1
		return newTimer
	return null

func TimeOut(callback : Callable):
	timerCount -= 1
	Callback.TriggerCallback(callback)
	if own:
		if IsDone():
			Close()
		else:
			ApplyStep()

func ClearTimer(timer : Timer):
	if timer and not timer.is_stopped() and not timer.is_queued_for_deletion():
		timer.stop()
		timer.queue_free()
		timerCount -= 1
		if own and IsDone():
			Close()

# Inventory
func HasItem(itemID : int, count : int = 1) -> bool:
	assert(IsPlayer(), "HasItem() requires a player agent")
	if not IsPlayer(): return false
	var cell : ItemCell = DB.GetItem(itemID)
	return own.inventory.HasItem(cell, count) if cell else false

func HasItemsSpace(items : Array) -> bool:
	assert(IsPlayer(), "HasItemsSpace() requires a player agent")
	if not IsPlayer(): return false
	var totalCount : int = 0
	for item in items:
		var itemCount : int = 1
		var cell : ItemCell = null
		if item is Array:
			assert(item.size() == 2, "Wrong format to check user inventory space")
			if item.size() == 2:
				cell = DB.GetItem(item[0])
				itemCount = item[1]
		elif item is int:
			cell = DB.GetItem(item)
		else:
			assert(false, "Argument given is not an item, could not verify if the inventory has enough space for this")
			return false

		if cell:
			if cell.stackable and HasItem(cell.id):
				var inventoryItem : Item = own.inventory.GetItem(cell)
				if itemCount < 0 and inventoryItem.count == -itemCount:
					totalCount -= 1
			else:
				totalCount += 1 if cell.stackable else itemCount
	return HasSpace(totalCount)

func HasSpace(itemCount : int) -> bool:
	assert(IsPlayer(), "HasSpace() requires a player agent")
	if not IsPlayer(): return false
	return own.inventory.HasSpace(itemCount)

func AddItem(itemID : int, count : int = 1, customfield : String = ""):
	assert(IsPlayer(), "AddItem() requires a player agent")
	if not IsPlayer(): return false
	Action(NpcCommons.AddItem.bind(own, itemID, count, customfield))

func RemoveItem(itemID : int, count : int = 1, customfield : String = ""):
	assert(IsPlayer(), "RemoveItem() requires a player agent")
	if not IsPlayer(): return false
	Action(ApplyRemoveItem.bind(itemID, count, customfield))

func ApplyRemoveItem(itemID : int, count : int, customfield : String):
	if not NpcCommons.RemoveItem(own, itemID, count, customfield):
		steps.resize(step + 1)
		Narrate("You no longer have the required items.")

func ExchangeItems(removeItems : Array, addItems : Array, onResult : Callable):
	assert(IsPlayer(), "ExchangeItems() requires a player agent")
	if not IsPlayer(): return
	Action(ApplyExchangeItems.bind(removeItems, addItems, onResult))

func ApplyExchangeItems(removeItems : Array, addItems : Array, onResult : Callable):
	assert(step == steps.size() - 1 and not steps[step].has("choices"), "ExchangeItems() must be the last queued step")
	var result : ActorInventory.ExchangeResult = NpcCommons.ExchangeItems(own, removeItems, addItems)
	assert(result != ActorInventory.ExchangeResult.INVALID, "ExchangeItems() received invalid item entries")
	onResult.call(result)

# Skills
func HasSkill(skillID : int) -> bool:
	assert(IsPlayer(), "HasSkill() requires a player agent")
	if not IsPlayer(): return false
	var cell : SkillCell = DB.GetSkill(skillID)
	return own.progress.HasSkill(cell) if cell else false

func GetSkillLevel(skillID : int) -> int:
	assert(IsPlayer(), "GetSkillLevel() requires a player agent")
	if not IsPlayer(): return false
	var cell : SkillCell = DB.GetSkill(skillID)
	return own.progress.GetSkillLevel(cell) if cell else 0

func TeachSkill(skillID : int, level : int = 1):
	assert(IsPlayer(), "TeachSkill() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.TeachSkill.bind(own, skillID, level))

# Modifier
func AddModifier(effect : CellCommons.Modifier, value : Variant, agent : BaseAgent = null) -> StatModifier:
	return NpcCommons.AddModifier(agent if agent else own, effect, value)

func RemoveModifier(modifier : StatModifier, agent : BaseAgent = null):
	NpcCommons.RemoveModifier(agent if agent else own, modifier)

# Karma
func AddKarma(value : int):
	assert(IsPlayer(), "AddKarma() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.AddKarma.bind(own, value))

# Money & Experience
func AddExp(value : int):
	assert(IsPlayer(), "AddExp() requires a player agent")
	if not IsPlayer() or value <= 0: return
	Action(NpcCommons.AddExp.bind(own, value))

func AddGP(value : int):
	assert(IsPlayer(), "AddGP() requires a player agent")
	if not IsPlayer() or value <= 0: return
	Action(NpcCommons.AddGP.bind(own, value))

# Attributes
func ResetAttributes(cost : int = 0):
	assert(IsPlayer(), "ResetAttributes() requires a player agent")
	if not IsPlayer(): return
	Action(NpcCommons.ResetAttributes.bind(own, cost))

# Interaction logic
func ToggleWindow(toggle : bool):
	if windowToggled != toggle:
		windowToggled = toggle
		NpcCommons.ToggleContext(own, windowToggled)

func InteractChoice(choiceId : int):
	if not isWaitingForChoice:
		return

	var dialogueStep : Dictionary = steps[step]
	if choiceId < dialogueStep["choices"].size():
		var choice : Dictionary = dialogueStep["choices"][choiceId]
		NpcCommons.ContextText(own, own.nick, choice["text"])
		if choice.has("action"):
			isWaitingForChoice = false
			step = 0
			steps.clear()
			isProcessing = true
			choice["action"].call()
			isProcessing = false

		ApplyStep()

func ApplyStep():
	isProcessing = true
	var stepCount : int = steps.size()
	if isWaitingForChoice:
		pass # Skip the current step if we are waiting for a player choice
	elif step < stepCount:
		var dialogueStep : Dictionary = steps[step]
		while dialogueStep.has("action"):
			dialogueStep["action"].call()
			stepCount = steps.size()
			if dialogueStep.has("choices"):
				break
			step += 1
			if step >= stepCount:
				break
			dialogueStep = steps[step]

		if dialogueStep.has("text"):
			if not windowToggled:
				ToggleWindow(true)

			var author : String = dialogueStep.get("author", npc.nick)
			if dialogueStep.get("think", false):
				NpcCommons.ContextThink(own, author, dialogueStep["text"])
			else:
				NpcCommons.ContextText(own, author, dialogueStep["text"])

		if dialogueStep.has("choices"):
			var choices : PackedStringArray = []
			for choice in dialogueStep["choices"]:
				if choice.has("text"):
					choices.append(choice["text"])
			if not choices.is_empty():
				isWaitingForChoice = true
				NpcCommons.ContextChoices(own, choices)
		else:
			if step + 1 < stepCount:
				NpcCommons.ContextContinue(own)
			else:
				NpcCommons.ContextClose(own)
	else:
		ToggleWindow(false)

	isProcessing = false

	if IsDone():
		Close()

func Close():
	if IsPlayer():
		ToggleWindow(false)
		own.ClearScript()

func IsDone() -> bool:
	return own != npc and step >= steps.size() and not IsWaiting()

func IsWaiting() -> bool:
	return own == npc or isWaitingForChoice or timerCount > 0

func IsPlayer() -> bool:
	return own is PlayerAgent

# Default functions
func _init(_npc : NpcAgent, _own : BaseAgent):
	assert(_npc != null and _own != null, "Trying to init a NPC Script with a missing player or NPC")
	if _npc and _own:
		own = _own
		npc = _npc

func PostInit():
	if npc and own:
		OnStart()
		if npc != own:
			npc.interacted.emit(own)
			npc.AddInteraction()
			if own.data._direction == ActorCommons.Direction.UNKNOWN:
				own.LookAt(npc)
			if npc.data._direction == ActorCommons.Direction.UNKNOWN:
				npc.LookAt(own)

func OnStart(): pass
func OnContinue(): pass
func OnTrigger(): pass
func OnAreaEnter(_player : PlayerAgent): pass
func OnAreaExit(_player : PlayerAgent): pass
func OnQuit():
	if IsPlayer():
		FlushRemainingActions()
		if is_instance_valid(npc):
			npc.SubInteraction()

func FlushRemainingActions():
	if isProcessing:
		return
	isProcessing = true
	while step < steps.size():
		var dialogueStep : Dictionary = steps[step]
		if dialogueStep.has("action") and not dialogueStep.has("choices"):
			dialogueStep["action"].call()
		step += 1
	isProcessing = false
