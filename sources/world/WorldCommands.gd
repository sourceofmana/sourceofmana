extends CommandCollection
class_name WorldCommands

# Command constructor and destructor
func RegisterCommands():
	CommandManager.Register("spawn", CommandSpawn, ActorCommons.Permission.GM, "spawn <mob_name> <count>" )
	CommandManager.Register("warp", CommandWarp, ActorCommons.Permission.MODERATOR, "warp <map> <posX> <posY>" )
	CommandManager.Register("jump", CommandJump, ActorCommons.Permission.MODERATOR, "jump" )
	CommandManager.Register("goto", CommandGoto, ActorCommons.Permission.MODERATOR, "goto <player>" )
	CommandManager.Register("recall", CommandRecall, ActorCommons.Permission.MODERATOR, "recall <player>" )
	CommandManager.Register("recallnpc", CommandRecallNpc, ActorCommons.Permission.ADMIN, "recallnpc <npc_name>" )
	CommandManager.Register("disablenpc", CommandDisableNpc, ActorCommons.Permission.ADMIN, "disablenpc <npc_name>" )
	CommandManager.Register("godmode", CommandGodmode, ActorCommons.Permission.MODERATOR, "godmode <on/off>" )
	CommandManager.Register("hide", CommandHide, ActorCommons.Permission.MODERATOR, "hide <on/off>" )
	CommandManager.Register("invisible", CommandInvisible, ActorCommons.Permission.GM, "invisible <on/off>" )
	CommandManager.Register("stat", CommandStat, ActorCommons.Permission.ADMIN, "stat <entry> <value>" )
	CommandManager.Register("setstat", CommandSetStat, ActorCommons.Permission.ADMIN, "setstat <player> <entry> <value>" )
	CommandManager.Register("level", CommandSpecificStat.bind("level"), ActorCommons.Permission.ADMIN, "level <value>" )
	CommandManager.Register("experience", CommandSpecificStat.bind("experience"), ActorCommons.Permission.ADMIN, "experience <value>" )
	CommandManager.Register("gp", CommandSpecificStat.bind("gp"), ActorCommons.Permission.GM, "gp <value>" )
	CommandManager.Register("health", CommandSpecificStat.bind("health"), ActorCommons.Permission.MODERATOR, "health <value>" )
	CommandManager.Register("mana", CommandSpecificStat.bind("mana"), ActorCommons.Permission.MODERATOR, "mana <value>" )
	CommandManager.Register("stamina", CommandSpecificStat.bind("stamina"), ActorCommons.Permission.MODERATOR, "stamina <value>" )
	CommandManager.Register("speed", CommandSpecificModifier.bind("WalkSpeed"), ActorCommons.Permission.GM, "speed <value>" )
	CommandManager.Register("localbroadcast", CommandLocalBroadcast, ActorCommons.Permission.MODERATOR, "localbroadcast <text>" )
	CommandManager.Register("broadcast", CommandBroadcast, ActorCommons.Permission.MODERATOR, "broadcast <text>" )
	CommandManager.Register("quest", CommandQuest, ActorCommons.Permission.ADMIN, "quest <name> <state>" )
	CommandManager.Register("bestiary", CommandBestiary, ActorCommons.Permission.ADMIN, "bestiary <name> <state>" )
	CommandManager.Register("item", CommandItem, ActorCommons.Permission.GM, "item <name> <count> <custom>" )
	CommandManager.Register("purgeitem", CommandPurgeItem, ActorCommons.Permission.ADMIN, "purgeitem <name or id>" )
	CommandManager.Register("skill", CommandSkill, ActorCommons.Permission.GM, "skill <name> <level>" )
	CommandManager.Register("killall", CommandKillAll, ActorCommons.Permission.ADMIN, "killall <filter>" )
	CommandManager.Register("kill", CommandKill, ActorCommons.Permission.MODERATOR, "kill <nick>" )
	CommandManager.Register("revive", CommandRevive, ActorCommons.Permission.MODERATOR, "revive <nick>" )
	CommandManager.Register("permission", CommandPermission, ActorCommons.Permission.ADMIN, "permission <player_name> <level>, with level: None=0, Moderator=1, GM=2, Admin=3" )
	CommandManager.Register("ipcheck", CommandIpCheck, ActorCommons.Permission.MODERATOR, "ipcheck <player_name>" )
	CommandManager.Register("kick", CommandKick, ActorCommons.Permission.MODERATOR, "kick <player_name>" )
	CommandManager.Register("ban", CommandBan, ActorCommons.Permission.GM, "ban <player_name> <time> <reason>" )
	CommandManager.Register("unban", CommandUnban, ActorCommons.Permission.GM, "unban <player_name>" )
	CommandManager.Register("banlist", CommandBanList, ActorCommons.Permission.MODERATOR, "banlist <filter>" )
	CommandManager.Register("ipban", CommandIpBan, ActorCommons.Permission.ADMIN, "ipban <ip> <reason>, use * as an octet wildcard (e.g. 192.168.*.*), never expires, remove it with ipunban" )
	CommandManager.Register("ipunban", CommandIpUnban, ActorCommons.Permission.ADMIN, "ipunban <ip>" )
	CommandManager.Register("ipbanlist", CommandIpBanList, ActorCommons.Permission.MODERATOR, "ipbanlist <filter>" )
	CommandManager.Register("whisper", CommandWhisper, ActorCommons.Permission.NONE, "whisper <player> <message>" )
	CommandManager.Register("w", CommandWhisper, ActorCommons.Permission.NONE, "w <player> <message>" )
	CommandManager.Register("query", CommandQuery, ActorCommons.Permission.NONE, "query <player>" )
	CommandManager.Register("q", CommandQuery, ActorCommons.Permission.NONE, "q <player>" )
	CommandManager.Register("trade", CommandTrade, ActorCommons.Permission.NONE, "trade <player>" )
	CommandManager.Register("follow", CommandFollow, ActorCommons.Permission.NONE, "follow <entity_name>" )
	CommandManager.Register("deploy", CommandDeploy, ActorCommons.Permission.ADMIN, "deploy, installs the latest CI build and restarts the server" )
	CommandManager.Register("timescale", CommandTimeScale, ActorCommons.Permission.ADMIN, "timescale <multiplier>" )

static func UnregisterCommands():
	CommandManager.Unregister("spawn")
	CommandManager.Unregister("warp")
	CommandManager.Unregister("jump")
	CommandManager.Unregister("goto")
	CommandManager.Unregister("recall")
	CommandManager.Unregister("recallnpc")
	CommandManager.Unregister("disablenpc")
	CommandManager.Unregister("godmode")
	CommandManager.Unregister("hide")
	CommandManager.Unregister("invisible")
	CommandManager.Unregister("stat")
	CommandManager.Unregister("setstat")
	CommandManager.Unregister("level")
	CommandManager.Unregister("experience")
	CommandManager.Unregister("gp")
	CommandManager.Unregister("health")
	CommandManager.Unregister("mana")
	CommandManager.Unregister("stamina")
	CommandManager.Unregister("speed")
	CommandManager.Unregister("localbroadcast")
	CommandManager.Unregister("broadcast")
	CommandManager.Unregister("quest")
	CommandManager.Unregister("bestiary")
	CommandManager.Unregister("item")
	CommandManager.Unregister("purgeitem")
	CommandManager.Unregister("skill")
	CommandManager.Unregister("killall")
	CommandManager.Unregister("kill")
	CommandManager.Unregister("revive")
	CommandManager.Unregister("permission")
	CommandManager.Unregister("ipcheck")
	CommandManager.Unregister("kick")
	CommandManager.Unregister("ban")
	CommandManager.Unregister("unban")
	CommandManager.Unregister("banlist")
	CommandManager.Unregister("ipban")
	CommandManager.Unregister("ipunban")
	CommandManager.Unregister("ipbanlist")
	CommandManager.Unregister("whisper")
	CommandManager.Unregister("w")
	CommandManager.Unregister("query")
	CommandManager.Unregister("q")
	CommandManager.Unregister("trade")
	CommandManager.Unregister("follow")
	CommandManager.Unregister("deploy")
	CommandManager.Unregister("timescale")

# Spawn 'x' times a specific monster near the calling player
func CommandSpawn(caller : PlayerAgent, entityName : String, count : int = 1) -> bool:
	if not caller or count <= 0:
		return false

	var entityID : int = entityName.hash()
	var entity : EntityData = DB.EntitiesDB.get(entityID, null)
	if not entity:
		return false

	var spawnedAgents : Array[MonsterAgent] = NpcCommons.Spawn(caller, entityID, count, caller.position, Vector2(200, 200))
	return not spawnedAgents.is_empty()

# Warp the current player to a specific map
func CommandWarp(caller : PlayerAgent, mapName : String, posX : int = 0, posY : int = 0) -> bool:
	if not caller:
		return false

	var mapID : int = mapName.hash()
	var map : WorldMap = Launcher.World.GetMap(mapID)
	if map:
		var mapPos : Vector2i = Vector2i(posX, posY)
		if mapPos == Vector2i.ZERO:
			var inst : WorldInstance = map.instances.get(0, null)
			if inst:
				mapPos = WorldNavigation.GetRandomPosition(inst)
		Launcher.World.Warp(caller, map, mapPos, ActorCommons.Direction.UNKNOWN)
		return true
	return false

# Jump to a random position within the current map
func CommandJump(caller : PlayerAgent) -> bool:
	if not caller:
		return false

	var map : WorldMap = WorldAgent.GetMapFromAgent(caller)
	if not map:
		return false

	return CommandWarp(caller, map.name)

# Warp the current player to a specific player or NPC
func CommandGoto(caller : PlayerAgent, nickname : String) -> bool:
	if not caller:
		return false

	var target : BaseAgent = Launcher.World.GetGlobalPlayer(nickname)
	if target:
		var targetInst : WorldInstance = WorldAgent.GetInstanceFromAgent(target)
		if targetInst:
			Launcher.World.Warp(caller, targetInst.map, target.position, ActorCommons.Direction.UNKNOWN, targetInst.id)
		return true

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if inst:
		for npc in inst.npcs:
			if npc and npc.nick == nickname:
				Launcher.World.Warp(caller, inst.map, npc.position, ActorCommons.Direction.UNKNOWN, inst.id)
				return true

	target = Launcher.World.GetGlobalNpc(nickname)
	if target:
		var targetInst : WorldInstance = WorldAgent.GetInstanceFromAgent(target)
		if targetInst:
			Launcher.World.Warp(caller, targetInst.map, target.position, ActorCommons.Direction.UNKNOWN, targetInst.id)
		return true

	Network.CommandFeedback("Player or NPC '%s' not found" % nickname, caller.peerID)
	return false

# Recall a player to the caller's position
func CommandRecall(caller : PlayerAgent, nickname : String) -> bool:
	if not caller:
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if not target:
		Network.CommandFeedback("Player '%s' is disconnected" % nickname, caller.peerID)
		return false

	var callerInst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if callerInst:
		Launcher.World.Warp(target, callerInst.map, caller.position, ActorCommons.Direction.UNKNOWN, callerInst.id)
	return true

# Recall an NPC to the caller's position
func CommandRecallNpc(caller : PlayerAgent, npcName : String) -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if not inst:
		return false

	for npc in inst.npcs:
		if npc and npc.nick == npcName:
			RecallAgent(npc, caller.position)
			return true

	Network.CommandFeedback("NPC '%s' not found in current instance" % npcName, caller.peerID)
	return false

# Disable an NPC in the current instance
func CommandDisableNpc(caller : PlayerAgent, npcName : String) -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if not inst:
		return false

	for npc in inst.npcs:
		if npc and npc.nick == npcName:
			npc.spawnInfo = null
			WorldAgent.RemoveAgent(npc)
			return true

	Network.CommandFeedback("NPC '%s' not found in current instance" % npcName, caller.peerID)
	return false

# Modifiers
func CommandGodmode(caller : PlayerAgent, toggleStr : String) -> bool:
	if not caller:
		return false

	if toggleStr == "on":
		return CommandSpecificModifier(caller, "10000", "DodgeRate")
	elif toggleStr == "off":
		return CommandSpecificModifier(caller, "-10000", "DodgeRate")
	return false

func CommandHide(caller : PlayerAgent, toggleStr : String) -> bool:
	if not caller:
		return false

	if toggleStr == "on":
		return CommandSpecificModifier(caller, "1", "Hide")
	elif toggleStr == "off":
		return CommandSpecificModifier(caller, "0", "Hide")
	return false

func CommandInvisible(caller : PlayerAgent, toggleStr : String) -> bool:
	if not caller:
		return false

	if toggleStr == "on":
		var result : bool = CommandSpecificModifier(caller, "1", "Invisible")
		if result:
			RemoveFromNearbyPlayers(caller)
		return result
	elif toggleStr == "off":
		var result : bool = CommandSpecificModifier(caller, "0", "Invisible")
		if result:
			ShowToNearbyPlayers(caller)
		return result
	return false

func RecallAgent(agent : AIAgent, pos : Vector2):
	agent.position = pos
	agent.ResetNav()
	agent.set_physics_process(true)
	agent.requireFullUpdate = true
	if agent.agent:
		agent.agent.target_position = pos

func RemoveFromNearbyPlayers(agent : PlayerAgent):
	var agentRID : int = agent.get_rid().get_id()
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	if inst:
		for player in inst.players:
			if player != agent and player is PlayerAgent and player.visibleAgents.has(agentRID):
				player.visibleAgents.erase(agentRID)
				Network.Bulk("RemoveEntity", [agentRID], player.peerID)

func ShowToNearbyPlayers(agent : PlayerAgent):
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	if inst:
		for player in inst.players:
			if player != agent and player is PlayerAgent:
				player.CheckVisibility(agent)

func CommandSpecificModifier(caller : PlayerAgent, valueStr : String, entry : String) -> bool:
	if not caller or not caller.stat or not caller.stat.modifiers:
		return false

	var effect : CellCommons.Modifier = CellCommons.Modifier.get(entry, CellCommons.Modifier.None)
	if effect == CellCommons.Modifier.None:
		return false

	for modifier in caller.stat.modifiers._modifiers:
		if modifier._effect == effect and modifier._command:
			caller.stat.modifiers.Remove(modifier)

	var value : float = valueStr.to_float()
	Network.CommandModifier(effect, value, caller.peerID)
	if value > 0.0:
		var modifier : StatModifier = StatModifier.new()
		modifier._effect = effect
		modifier._value = value
		modifier._persistent = true
		modifier._command = true
		caller.stat.modifiers.Add(modifier)

	caller.stat.RefreshAttributes()
	return true

# Stats
const EntityHashedStats : PackedStringArray	= ["spirit", "shape", "currentShape"]

func ApplyStat(stats : ActorStats, entry : String, valueStr : String) -> bool:
	if entry in EntityHashedStats:
		var entityID : int = valueStr.hash()
		if not DB.EntitiesDB.has(entityID):
			return false
		stats[entry] = entityID
	else:
		match typeof(stats[entry]):
			TYPE_INT:	stats[entry] += valueStr.to_int()
			TYPE_FLOAT:	stats[entry] += valueStr.to_float()
			_:			return false

	stats.RefreshAttributes()
	return true

func CommandStat(caller : PlayerAgent, entry : String, valueStr : String) -> bool:
	return CommandSpecificStat(caller, valueStr, entry)

func CommandSpecificStat(caller : PlayerAgent, valueStr : String, entry : String) -> bool:
	if not caller or not caller.stat or entry not in caller.stat:
		return false

	return ApplyStat(caller.stat, entry, valueStr)

func CommandSetStat(caller : PlayerAgent, nickname : String, entry : String, valueStr : String) -> bool:
	if not caller:
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if not target:
		Network.CommandFeedback("Player '%s' is disconnected" % nickname, caller.peerID)
		return false

	if not target.stat or entry not in target.stat:
		Network.CommandFeedback("Stat '%s' not found" % entry, caller.peerID)
		return false

	if not ApplyStat(target.stat, entry, valueStr):
		Network.CommandFeedback("Invalid value '%s' for stat '%s'" % [valueStr, entry], caller.peerID)
		return false
	return true

# Broadcast
func CommandLocalBroadcast(caller : PlayerAgent, text : String) -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if inst:
		Network.NotifyInstance(inst, "PushNotification", [text])
		return true
	return false

func CommandBroadcast(_caller : PlayerAgent, text : String) -> bool:
	Network.NotifyGlobal("PushNotification", [text])
	return true

func CommandDeploy(caller : PlayerAgent) -> bool:
	if not caller or not LauncherCommons.IsTesting:
		return false

	return Launcher.World.deploy.Request(caller)

func CommandTimeScale(caller : PlayerAgent, multiplier : float = 0.0) -> bool:
	if not caller or multiplier < 0.0:
		return false

	if multiplier > 0.0:
		var physicsTicks : int = int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"))
		var maxPhysicsSteps : int = int(ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame"))
		Engine.set_time_scale(multiplier)
		Engine.set_max_fps(int(ProjectSettings.get_setting("application/run/max_fps")))
		Engine.set_physics_ticks_per_second(maxi(1, roundi(physicsTicks * multiplier)))
		Engine.set_max_physics_steps_per_frame(maxi(maxPhysicsSteps, ceili(maxPhysicsSteps * multiplier)))
		Network.NotifyGlobal("SetTimeScale", [multiplier])
	Network.CommandFeedback("Time scale: %.2fx" % Engine.get_time_scale(), caller.peerID)
	return true

# Progress
func CommandQuest(caller : PlayerAgent, questName : String, state : int) -> bool:
	if not caller or not caller.progress or not DB.HasCellHash(questName):
		return false

	var questID : int = DB.GetCellHash(questName)
	NpcCommons.SetQuest(caller, questID, state)
	return true

func CommandBestiary(caller : PlayerAgent, monsterName : String, count : int) -> bool:
	if not caller or not caller.progress:
		return false

	var monsterID : int = monsterName.hash()
	if monsterID in DB.EntitiesDB:
		NpcCommons.AddBestiary(caller, monsterID, count)
		return true
	return false

# Inventory
func CommandItem(caller : PlayerAgent, itemName : String, count : int = 1, customField : String = "") -> bool:
	if not caller or not caller.progress or not DB.HasCellHash(itemName):
		return false

	var itemID : int = itemName.hash()
	if count > 0:
		return NpcCommons.AddItem(caller, itemID, count, customField)
	elif count < 0:
		return NpcCommons.RemoveItem(caller, itemID, -count, customField)
	return false

func CommandPurgeItem(caller : PlayerAgent, itemRef : String) -> bool:
	if not caller:
		return false

	var itemID : int = itemRef.to_int() if itemRef.is_valid_int() else itemRef.hash()
	var charCount : int = Launcher.SQL.PurgeItem(itemID)
	if charCount < 0:
		Network.CommandFeedback("Purging item %d failed" % itemID, caller.peerID)
		return false

	for peerID in Peers.peers:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player and player.inventory:
			player.inventory.PurgeItem(itemID)

	Network.CommandFeedback("Item %d purged from %d characters" % [itemID, charCount], caller.peerID)
	return true

# Skills
func CommandSkill(caller : PlayerAgent, skillName : String, level : int = 1) -> bool:
	if not caller or not caller.progress:
		return false

	var skillID : int = skillName.hash()
	var cell : SkillCell = DB.SkillsDB.get(skillID, null)
	if not cell:
		return false

	caller.progress.RemoveSkill(cell)
	if level > 0:
		caller.progress.AddSkill(cell, level)
	return true

# Death
func CommandKillAll(caller : PlayerAgent, filter : String = "") -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if inst:
		for mob in inst.mobs:
			if mob and (filter.is_empty() or mob.nick == filter):
				mob.Kill()
	return true

func CommandKill(caller : PlayerAgent, nick : String) -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if inst:
		for player in inst.players:
			if player and player.nick == nick:
				player.Kill()
				return true
	return false

func CommandRevive(caller : PlayerAgent, nick : String) -> bool:
	if not caller:
		return false

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(caller)
	if inst:
		for player in inst.players:
			if player and player.nick == nick:
				player.Revive()
				return true
	return false

# Admin
func CommandPermission(caller : PlayerAgent, nickname : String, level : int) -> bool:
	if not caller:
		return false

	if level < ActorCommons.Permission.NONE or level > ActorCommons.Permission.ADMIN:
		Network.CommandFeedback("Invalid permission level, must be between %d and %d" % [ActorCommons.Permission.NONE, ActorCommons.Permission.ADMIN], caller.peerID)
		return false

	var accountID : int = GetAccountID(nickname)
	if accountID == NetworkCommons.PeerUnknownID:
		Network.CommandFeedback("Character '%s' not found" % nickname, caller.peerID)
		return false

	return Launcher.SQL.SetPermission(accountID, level)

func CommandIpCheck(caller : PlayerAgent, nickname : String) -> bool:
	if not caller:
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if not target:
		Network.CommandFeedback("Player '%s' is disconnected" % nickname, caller.peerID)
		return false

	var peer : Peers.Peer = Peers.GetPeer(target.peerID)
	if not peer:
		Network.CommandFeedback("Player '%s' is disconnected" % nickname, caller.peerID)
		return false

	var ip : String = Peers.GetPeerIP(target.peerID)
	if ip.is_empty():
		ip = "unavailable"
	Network.CommandFeedback("IP for '%s': %s" % [nickname, ip], caller.peerID)
	return true

# Moderation
func CommandKick(caller : PlayerAgent, nickname : String) -> bool:
	if not caller:
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if not target or target.peerID == NetworkCommons.PeerUnknownID:
		Network.CommandFeedback("Player '%s' is not online" % nickname, caller.peerID)
		return false

	if target.peerID == caller.peerID:
		Network.CommandFeedback("Cannot kick yourself", caller.peerID)
		return false

	var server : NetServer = Peers.GetAssociatedNetServer(target.peerID)
	if not server or not server.multiplayerAPI:
		Network.CommandFeedback("Missing peer information for '%s'" % nickname, caller.peerID)
		return false

	server.multiplayerAPI.disconnect_peer(target.peerID)
	server.DisconnectPeer(target.peerID)
	Network.CommandFeedback("'%s' kicked" % nickname, caller.peerID)
	return true

func CommandBan(caller : PlayerAgent, nickname : String, durationStr : String = "1d", reason : String = "") -> bool:
	if not caller:
		return false

	var accountID : int = GetAccountID(nickname)
	if accountID == NetworkCommons.PeerUnknownID:
		Network.CommandFeedback("Character '%s' not found" % nickname, caller.peerID)
		return false

	var duration : int = Util.ParseDuration(durationStr)
	if duration <= 0:
		Network.CommandFeedback("Couldn't parse the duration", caller.peerID)
		return false

	var unbanTimestamp : int = SQLCommons.Timestamp() + duration
	if not Launcher.SQL.BanAccount(accountID, unbanTimestamp, reason):
		Network.CommandFeedback("Ban registration failed", caller.peerID)
		return false

	Peers.bannedAccounts[accountID] = unbanTimestamp

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if target:
		CommandKick(caller, nickname)

	Network.CommandFeedback("'%s' banned for %s" % [nickname, durationStr], caller.peerID)
	return true

func CommandUnban(caller : PlayerAgent, nickname : String) -> bool:
	if not caller:
		return false

	var accountID : int = Launcher.SQL.GetAccountID(nickname)
	if accountID == NetworkCommons.PeerUnknownID:
		Network.CommandFeedback("Player '%s' not found" % nickname, caller.peerID)
		return false

	if not Peers.bannedAccounts.has(accountID):
		Network.CommandFeedback("Player '%s' is not banned" % nickname, caller.peerID)
		return false

	Launcher.SQL.UnbanAccount(accountID)
	Peers.bannedAccounts.erase(accountID)
	return true

func CommandBanList(caller : PlayerAgent, filter : String = "") -> bool:
	if not caller:
		return false

	var results : Array[Dictionary] = Launcher.SQL.GetBanList(filter)
	if results.is_empty():
		Network.CommandFeedback("No active bans found", caller.peerID)
		return true

	var now : int = SQLCommons.Timestamp()
	for row in results:
		var username : String = row.get("username", "unknown")
		var remaining : int = row.get("unban_timestamp", 0) - now
		var banReason : String = row.get("reason", "")
		if banReason.is_empty():
			Network.CommandFeedback("%s: %s remaining" % [username, Util.FormatDuration(remaining)], caller.peerID)
		else:
			Network.CommandFeedback("%s: %s remaining (%s)" % [username, Util.FormatDuration(remaining), banReason], caller.peerID)
	return true

func CommandIpBan(caller : PlayerAgent, ipRange : String, reason : String = "") -> bool:
	if not caller:
		return false

	if not NetworkCommons.IsValidIPRange(ipRange):
		Network.CommandFeedback("Invalid IP, expected 4 octets with * as wildcard (e.g. 192.168.*.*)", caller.peerID)
		return false

	if not Launcher.SQL.BanIPRange(ipRange, reason):
		Network.CommandFeedback("IP ban registration failed", caller.peerID)
		return false

	Peers.bannedIPRanges[ipRange] = reason

	# Disconnect any online peer whose IP falls within the banned range
	var bannedPeers : Array[int] = []
	for peerID in Peers.peers:
		if peerID != caller.peerID and NetworkCommons.IsIPInRange(Peers.GetPeerIP(peerID), ipRange):
			bannedPeers.append(peerID)

	for peerID in bannedPeers:
		var server : NetServer = Peers.GetAssociatedNetServer(peerID)
		if server and server.multiplayerAPI:
			server.multiplayerAPI.disconnect_peer(peerID)
			server.DisconnectPeer(peerID)

	Network.CommandFeedback("IP range '%s' banned" % ipRange, caller.peerID)
	return true

func CommandIpUnban(caller : PlayerAgent, ipRange : String) -> bool:
	if not caller:
		return false

	if not Peers.bannedIPRanges.has(ipRange):
		Network.CommandFeedback("IP range '%s' is not banned" % ipRange, caller.peerID)
		return false

	Launcher.SQL.UnbanIPRange(ipRange)
	Peers.bannedIPRanges.erase(ipRange)
	Network.CommandFeedback("IP range '%s' unbanned" % ipRange, caller.peerID)
	return true

func CommandIpBanList(caller : PlayerAgent, filter : String = "") -> bool:
	if not caller:
		return false

	var results : Array[Dictionary] = Launcher.SQL.GetIPBanList(filter)
	if results.is_empty():
		Network.CommandFeedback("No IP bans found", caller.peerID)
		return true

	for row in results:
		var ipRange : String = row.get("ip_range", "unknown")
		var banReason : String = row.get("reason", "")
		if banReason.is_empty():
			Network.CommandFeedback("%s" % ipRange, caller.peerID)
		else:
			Network.CommandFeedback("%s (%s)" % [ipRange, banReason], caller.peerID)
	return true

# Private messages
func CommandWhisper(caller : PlayerAgent, channelName : String, text : String) -> bool:
	if not caller or channelName.is_empty() or text.is_empty():
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(channelName)
	if not target:
		Network.ChatSystem(channelName, "Player '%s' is no longer online" % channelName, caller.peerID)
		return true

	if target == caller:
		Network.ChatSystem(channelName, "You cannot whisper to yourself", caller.peerID)
		return true

	Network.ChatPlayer(caller.nick, caller.nick, text, caller.get_rid().get_id(), target.peerID)
	Network.ChatPlayer(target.nick, caller.nick, text, caller.get_rid().get_id(), caller.peerID)
	return true

func CommandQuery(caller : PlayerAgent, targetName : String) -> bool:
	if not caller or targetName.is_empty():
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(targetName)
	if not target:
		Network.CommandFeedback("Player '%s' is not online" % targetName, caller.peerID)
		return true

	if target == caller:
		Network.CommandFeedback("You cannot query yourself", caller.peerID)
		return true

	Network.ChatQuery(target.nick, caller.peerID)
	return true

func CommandTrade(caller : PlayerAgent, targetName : String) -> bool:
	if not caller or targetName.is_empty():
		return false

	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(targetName)
	if not target:
		Network.CommandFeedback("Player '%s' is not online" % targetName, caller.peerID)
		return true

	if target == caller:
		Network.CommandFeedback("You cannot trade with yourself", caller.peerID)
		return true

	WorldTrade.Request(caller, target)
	return true

func CommandFollow(caller : PlayerAgent, targetName : String = "") -> bool:
	if not caller:
		return false

	if caller.ownScript or caller.tradeSession:
		Network.CommandFeedback("You can't follow anyone right now", caller.peerID)
		return true

	if targetName.is_empty():
		if caller.leader:
			Network.CommandFeedback("You stop following %s" % caller.leader.nick, caller.peerID)
			PlayerFollow.Stop(caller)
		else:
			Network.CommandFeedback("You are not following anyone", caller.peerID)
		return true

	var target : BaseAgent = GetNearestVisibleAgent(caller, targetName)
	if not target:
		Network.CommandFeedback("'%s' is not nearby" % targetName, caller.peerID)
	elif PlayerFollow.Start(caller, target):
		Network.CommandFeedback("You follow %s" % target.nick, caller.peerID)
	else:
		Network.CommandFeedback("You can't follow %s" % target.nick, caller.peerID)
	return true

# Helpers
static func GetNearestVisibleAgent(caller : PlayerAgent, nickname : String) -> BaseAgent:
	var nearest : BaseAgent = null
	var nearestDistanceSquared : float = INF
	for agentRID : int in caller.visibleAgents:
		var agent : BaseAgent = WorldAgent.GetAgent(agentRID)
		if agent and agent.nick == nickname:
			var distanceSquared : float = caller.position.distance_squared_to(agent.position)
			if distanceSquared < nearestDistanceSquared:
				nearest = agent
				nearestDistanceSquared = distanceSquared
	return nearest

static func GetAccountID(nickname : String) -> int:
	var target : PlayerAgent = Launcher.World.GetGlobalPlayer(nickname)
	if target:
		return Peers.GetAccount(target.peerID)
	return Launcher.SQL.GetAccountID(nickname)
