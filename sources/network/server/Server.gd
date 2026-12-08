extends NetInterface
class_name NetServer

# Auth
func CreateAccount(accountName : String, password : String, email : String, rememberMe : bool, platform : int, peerID : int):
	var err : NetworkCommons.AuthError = NetworkCommons.AuthError.ERR_OK
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		err = NetworkCommons.AuthError.ERR_NO_PEER_DATA
	else:
		err = NetworkCommons.CheckAuthInformation(accountName, password)
		if err == NetworkCommons.AuthError.ERR_OK:
			if Launcher.SQL.HasAccount(accountName):
				err = NetworkCommons.AuthError.ERR_NAME_AVAILABLE
			elif not Launcher.SQL.AddAccount(accountName, password, email):
				err = NetworkCommons.AuthError.ERR_NAME_AVAILABLE
			else:
				Network.accounts_list_update.emit()
				var accountData : Peers.AccountData = Launcher.SQL.ValidateAuthPassword(accountName, password)
				if accountData:
					err = Peers.FinalizeLogin(peer, accountName, accountData, platform, rememberMe)
	Network.AuthError(err, peerID)

func LoginWithPassword(accountName : String, password : String, rememberMe : bool, platform : int, peerID : int):
	var err : NetworkCommons.AuthError = NetworkCommons.AuthError.ERR_OK
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		err = NetworkCommons.AuthError.ERR_NO_PEER_DATA
	else:
		err = NetworkCommons.CheckAuthInformation(accountName, password)
		if err == NetworkCommons.AuthError.ERR_OK:
			var accountData : Peers.AccountData = Launcher.SQL.ValidateAuthPassword(accountName, password)
			if not accountData:
				err = NetworkCommons.AuthError.ERR_AUTH
			else:
				err = Peers.FinalizeLogin(peer, accountName, accountData, platform, rememberMe)
	Network.AuthError(err, peerID)

func LoginWithToken(accountName : String, token : String, platform : int, peerID : int):
	var err : NetworkCommons.AuthError = NetworkCommons.AuthError.ERR_OK
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		err = NetworkCommons.AuthError.ERR_NO_PEER_DATA
	else:
		var accountID : int = Launcher.SQL.GetAccountID(accountName)
		if accountID == NetworkCommons.PeerUnknownID:
			err = NetworkCommons.AuthError.ERR_TOKEN
		else:
			var ipAddress : String = Peers.GetPeerIP(peerID)
			var tokenHash : String = Hasher.HashPassword(token)
			var accountData : Peers.AccountData = Launcher.SQL.ValidateAuthToken(accountID, tokenHash, ipAddress)
			if not accountData:
				err = NetworkCommons.AuthError.ERR_TOKEN
			else:
				err = Peers.FinalizeLogin(peer, accountName, accountData, platform, false)
				Launcher.SQL.RefreshAuthToken(peer.accountID, ipAddress)
	Network.AuthError(err, peerID)

func RequestPasswordReset(accountName : String, peerID : int):
	if not Launcher.Email or not Launcher.Email.IsConfigured():
		Network.AuthError(NetworkCommons.AuthError.ERR_RESET_UNAVAILABLE, peerID)
		return

	var accountID : int = Launcher.SQL.GetAccountID(accountName)
	if accountID != NetworkCommons.PeerUnknownID:
		if not Launcher.Email.HasRecentReset(accountID):
			var email : String = Launcher.SQL.GetAccountEmail(accountID)
			if not email.is_empty():
				var code : String = Hasher.GenerateResetCode()
				var codeHash : String = Hasher.HashPassword(code)
				Launcher.Email.CreateReset(accountID, codeHash)
				Launcher.Email.SendPasswordResetEmail(email, code)

	Network.AuthError(NetworkCommons.AuthError.ERR_RESET_EMAIL_SENT, peerID)

func ConfirmPasswordReset(accountName : String, code : String, newPassword : String, peerID : int):
	var err : NetworkCommons.AuthError = NetworkCommons.AuthError.ERR_RESET_INVALID_CODE

	var passwordErr : NetworkCommons.AuthError = NetworkCommons.CheckPasswordInformation(newPassword)
	if passwordErr == NetworkCommons.AuthError.ERR_OK and NetworkCommons.CheckResetCode(code):
		var accountID : int = Launcher.SQL.GetAccountID(accountName)
		if accountID != NetworkCommons.PeerUnknownID:
			var codeHash : String = Hasher.HashPassword(code)
			if Launcher.Email.ValidateReset(accountID, codeHash):
				Launcher.SQL.UpdateAccountPassword(accountID, newPassword)
				Launcher.Email.RemoveReset(accountID)
				Launcher.SQL.RemoveAllAuthTokens(accountID)
				err = NetworkCommons.AuthError.ERR_RESET_PASSWORD_UPDATED

	Network.AuthError(err, peerID)

func ChangePassword(currentPassword : String, newPassword : String, peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer or peer.accountID == NetworkCommons.PeerUnknownID:
		Network.AuthError(NetworkCommons.AuthError.ERR_NO_PEER_DATA, peerID)
		return

	var passwordErr : NetworkCommons.AuthError = NetworkCommons.CheckPasswordInformation(newPassword)
	if passwordErr != NetworkCommons.AuthError.ERR_OK:
		Network.AuthError(NetworkCommons.AuthError.ERR_PASSWORD_CHANGE_WRONG, peerID)
		return

	if not Launcher.SQL.CheckAccountPassword(peer.accountID, currentPassword):
		Network.AuthError(NetworkCommons.AuthError.ERR_PASSWORD_CHANGE_WRONG, peerID)
		return

	Launcher.SQL.UpdateAccountPassword(peer.accountID, newPassword)
	Launcher.SQL.RemoveAllAuthTokens(peer.accountID)
	Network.AuthError(NetworkCommons.AuthError.ERR_PASSWORD_CHANGE_OK, peerID)

func DisconnectAccount(peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer:
		if peer.accountID != NetworkCommons.PeerUnknownID:
			Launcher.SQL.UpdateAccount(peer.accountID)
			peer.SetAccount(Peers.DisconnectedAccount)
		if peer.characterID != NetworkCommons.PeerUnknownID:
			DisconnectCharacter(peerID)

# Character
func CreateCharacter(charName : String, traits : Dictionary, attributes : Dictionary, peerID : int):
	var err : NetworkCommons.CharacterError = NetworkCommons.CharacterError.ERR_OK
	var accountID : int = Peers.GetAccount(peerID)
	if accountID == NetworkCommons.PeerUnknownID:
		err = NetworkCommons.CharacterError.ERR_NO_ACCOUNT_ID
	else:
		traits.merge(ActorCommons.DefaultTraits)
		if Launcher.SQL.HasCharacter(charName):
			err = NetworkCommons.CharacterError.ERR_NAME_AVAILABLE
		elif Launcher.SQL.GetCharacters(accountID).size() >= ActorCommons.MaxCharacterCount:
			err = NetworkCommons.CharacterError.ERR_SLOT_AVAILABLE
		elif not ActorCommons.CheckTraits(traits) or not ActorCommons.CheckAttributes(attributes):
			err = NetworkCommons.CharacterError.ERR_MISSING_PARAMS
		elif not Launcher.SQL.AddCharacter(accountID, charName, ActorCommons.DefaultStats, traits, attributes):
			err = NetworkCommons.CharacterError.ERR_NAME_AVAILABLE
		else:
			var characterID : int = Launcher.SQL.GetCharacterID(accountID, charName)
			if characterID == NetworkCommons.PeerUnknownID:
				err = NetworkCommons.CharacterError.ERR_NO_CHARACTER_ID
			else:
				Network.characters_list_update.emit()
				for itemData in ActorCommons.DefaultInventory:
					Launcher.SQL.AddItem(characterID, itemData.get("item_id", DB.UnknownHash), itemData.get("customfield", ""), itemData.get("count", 1))
				for skillData in ActorCommons.DefaultSkills:
					Launcher.SQL.SetSkill(characterID, skillData.get("skill_id", DB.UnknownHash), skillData.get("level", 1))

				Network.CharacterInfo(Launcher.SQL.GetCharacterInfo(characterID), Launcher.SQL.GetEquipment(characterID), peerID)

	Network.CharacterError(err, peerID)
	return err

func DeleteCharacter(charName : String, peerID : int):
	var err : NetworkCommons.CharacterError = NetworkCommons.CharacterError.ERR_OK
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer.accountID == NetworkCommons.PeerUnknownID:
		err = NetworkCommons.CharacterError.ERR_NO_ACCOUNT_ID
	elif peer.characterID != NetworkCommons.PeerUnknownID:
		err = NetworkCommons.CharacterError.ERR_ALREADY_LOGGED_IN
	else:
		var charID : int = Launcher.SQL.GetCharacterID(peer.accountID, charName)
		if charID == NetworkCommons.PeerUnknownID:
			err = NetworkCommons.CharacterError.ERR_NAME_VALID
		elif not Launcher.SQL.RemoveCharacter(charID):
			err = NetworkCommons.CharacterError.ERR_NAME_AVAILABLE
		else:
			Network.characters_list_update.emit()

	Network.CharacterError(err, peerID)
	return err

func ConnectCharacter(nickname : String, peerID : int):
	var err : NetworkCommons.CharacterError = NetworkCommons.CharacterError.ERR_OK
	var peer : Peers.Peer = Peers.GetPeer(peerID)

	if not peer:
		err = NetworkCommons.CharacterError.ERR_NO_PEER_DATA
	elif peer.accountID == NetworkCommons.PeerUnknownID:
		err = NetworkCommons.CharacterError.ERR_NO_ACCOUNT_ID
	else:
		if Peers.GetCharacter(peerID) != NetworkCommons.PeerUnknownID:
			err = NetworkCommons.CharacterError.ERR_ALREADY_LOGGED_IN
		else:
			peer.SetCharacter(Launcher.SQL.GetCharacterID(peer.accountID, nickname))
			if peer.characterID == NetworkCommons.PeerUnknownID:
				err = NetworkCommons.CharacterError.ERR_NO_CHARACTER_ID
			else:
				var charInfo : Dictionary = Launcher.SQL.GetCharacterInfo(peer.characterID)
				var spawnLocation : SpawnObject = PlayerAgent.GetSpawnFromData(charInfo)
				var agent : PlayerAgent = WorldAgent.CreateAgent(spawnLocation, 0, nickname)
				if agent:
					agent.peerID = peerID
					peer.SetAgent(agent.get_rid().get_id())
					agent.SetCharacterInfo(charInfo, peer.characterID)
					agent.stat.buffs.Restore(peer.characterID)
					Launcher.SQL.CharacterLogin(peer.characterID)

					Util.PrintLog("Server", "Player connected: %s (%d) via %s from %s" % [nickname, peerID, Peers.GetTransportName(Peers.GetTransport(peerID)), peer.ipAddress])
					Network.online_player_connected.emit(nickname)

	Network.CharacterError(err, peerID)

func DisconnectCharacter(peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player:
			var playerName : String = player.nick
			var ip : String = Peers.GetPeerIP(peerID)
			Util.PrintLog("Server", "Player disconnected: %s (%d) via %s from %s" % [playerName, peerID, Peers.GetTransportName(peer.transport), ip if not ip.is_empty() else "unavailable"])

			var map : WorldMap = WorldAgent.GetMapFromAgent(player)
			player.rejoinDestination = Destination.new(map.id if map else DB.UnknownHash, player.position)
			player.ClearScript()
			Launcher.SQL.RefreshCharacter(player)
			player.stat.buffs.Store(peer.characterID)
			WorldAgent.RemoveAgent(player)
			peer.SetAgent(NetworkCommons.PeerUnknownID)
			Network.online_player_disconnected.emit(playerName)
		peer.SetCharacter(NetworkCommons.PeerUnknownID)

func RequestOnlineList(peerID : int):
	Network.RefreshOnlineList(OnlineList.GetPlayerNames(), peerID)

func CharacterListing(peerID : int):
	var err : NetworkCommons.CharacterError = NetworkCommons.CharacterError.ERR_OK
	var accountID : int = Peers.GetAccount(peerID)
	if accountID == NetworkCommons.PeerUnknownID:
		err = NetworkCommons.CharacterError.ERR_NO_ACCOUNT_ID
	else:
		var characterIDs : PackedInt64Array = Launcher.SQL.GetCharacters(accountID)
		if characterIDs.is_empty():
			err = NetworkCommons.CharacterError.ERR_EMPTY_ACCOUNT
		else:
			for characterID in characterIDs:
				var charInfo : Dictionary = Launcher.SQL.GetCharacterInfo(characterID)
				var charEquipment : Dictionary = Launcher.SQL.GetEquipment(characterID)
				Network.CharacterInfo(charInfo, charEquipment, peerID)
	Network.CharacterError(err, peerID)

# Navigation
func SetClickPos(pos : Vector2, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and not player.ownScript and not player.tradeSession:
		player.SetRelativeMode(false, Vector2.ZERO)
		player.WalkToward(pos)

func SetMovePos(direction : Vector2, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and not player.ownScript and not player.tradeSession:
		player.SetRelativeMode(true, direction.normalized())

func SetOrientation(direction : Vector2, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and not player.ownScript and not player.tradeSession:
		player.SetRelativeMode(false, Vector2.ZERO)
		player.SetOrientation(direction)

func ClearNavigation(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		player.SetRelativeMode(false, Vector2.ZERO)

func SetViewportSize(halfWidth : float, halfHeight : float, peerID : int):
	var agent : PlayerAgent = Peers.GetAgent(peerID)
	if agent:
		agent.visibilityHalfSize = Vector2(
			minf(halfWidth + NetworkCommons.VisibilityBorder, NetworkCommons.MaxVisibilityHalfWidth),
			minf(halfHeight + NetworkCommons.VisibilityBorder, NetworkCommons.MaxVisibilityHalfHeight)
		)

# Triggers
func TriggerSit(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		player.SetState(ActorCommons.State.SIT)

func TriggerRespawn(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player is PlayerAgent:
		player.Respawn()

func TriggerEmote(emoteID : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player is PlayerAgent:
		Network.NotifyNeighbours(player, "Emote", [player.get_rid().get_id(), emoteID])

func TriggerChat(channelName : String, text : String, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		if channelName == str(GUICommons.ChatChannel.LOCAL):
			Network.NotifyNeighbours(player, "ChatPlayer", [str(GUICommons.ChatChannel.LOCAL), player.nick, text, player.get_rid().get_id()])
		elif channelName == str(GUICommons.ChatChannel.GLOBAL):
			Network.NotifyGlobal("ChatPlayer", [str(GUICommons.ChatChannel.GLOBAL), player.nick, text, player.get_rid().get_id()])
			if Launcher.Discord:
				Launcher.Discord.SendToDiscord(player.nick, text)
		else:
			var target : PlayerAgent = Launcher.World.GetGlobalPlayer(channelName)
			if not target:
				Network.ChatSystem(channelName, "Player '%s' is no longer online" % channelName, peerID)
			else:
				Network.ChatPlayer(player.nick, player.nick, text, player.get_rid().get_id(), target.peerID)
				Network.ChatPlayer(target.nick, player.nick, text, player.get_rid().get_id(), player.peerID)

func TriggerChoice(choiceID : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and player.ownScript:
		player.ownScript.InteractChoice(choiceID)

func TriggerNextContext(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and player.ownScript and player.ownScript.npc:
		player.ownScript.npc.Interact(player)

func TriggerCloseContext(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		NpcCommons.TryCloseContext(player)

func TriggerInteract(targetRID : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		var target : BaseAgent = WorldAgent.GetAgent(targetRID)
		if target:
			target.Interact(player)

func TriggerExplore(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player is PlayerAgent:
		player.Explore()

func TriggerSkill(targetRID : int, skillID : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and DB.SkillsDB.has(skillID):
		var target : BaseAgent = WorldAgent.GetAgent(targetRID)
		var skill : SkillCell = DB.SkillsDB[skillID]
		if SkillCommons.IsMelee(skill):
			skill = SkillCommons.GetBasicAttack(player)
		Skill.Cast(player, target, skill)

func TriggerSelect(targetRID : int, peerID : int):
	var target : BaseAgent = WorldAgent.GetAgent(targetRID)
	if target:
		Network.UpdatePublicStats(targetRID, target.stat.level, target.stat.health, target.stat.current.maxHealth, target.stat.hairstyle, target.stat.haircolor, target.stat.gender, target.stat.race, target.stat.skintone, target.stat.currentShape, peerID)
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		player.target_selected.emit(player, target)

# Stats
func SetAttributes(strength : int, vitality : int, agility : int, endurance : int, concentration : int, peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if peer and peer.characterID != NetworkCommons.PeerUnknownID and player and player.stat:
		player.stat.SetAttributes(strength, vitality, agility, endurance, concentration)
		Launcher.SQL.UpdateAttribute(peer.characterID, player.stat)

# Inventory
func UseItem(itemID : int, peerID : int):
	var cell : ItemCell = DB.GetItem(itemID)
	if cell and cell.usable:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player and ActorCommons.IsAlive(player) and player.inventory:
			player.inventory.UseItem(cell)

func DropItem(itemID : int, customfield : StringName, itemCount : int, itemIndex : int, peerID : int):
	var cell : ItemCell = DB.GetItem(itemID, customfield)
	if cell:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player and ActorCommons.IsAlive(player) and player.inventory:
			player.inventory.DropItem(cell, itemCount, itemIndex)

func EquipItem(itemID : int, customfield : StringName, itemIndex : int, peerID : int):
	var cell : ItemCell = DB.GetItem(itemID, customfield)
	if cell and cell.slot != ActorCommons.Slot.NONE:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player and ActorCommons.IsAlive(player) and player.inventory and player.inventory.HasItem(cell, 1):
			if SkillCommons.CanEquip(player, cell):
				player.inventory.EquipItem(cell, itemIndex)
			else:
				NpcCommons.PushNotification(player, "You need %s level %d to equip %s." % [cell.attackSkill.name, maxi(1, cell.requiredSkillLevel), cell.name])

func UnequipItem(itemID : int, customfield : StringName, peerID : int):
	var cell : ItemCell = DB.GetItem(itemID, customfield)
	if cell and cell.slot != ActorCommons.Slot.NONE:
		var player : PlayerAgent = Peers.GetAgent(peerID)
		if player and ActorCommons.IsAlive(player) and player.inventory:
			player.inventory.UnequipItem(cell)

func PickupDrop(dropID : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		WorldDrop.PickupDrop(dropID, player)

# Trade
func TradeRespond(accept : bool, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		WorldTrade.Respond(player, accept)

func TradeSetOffer(entries : Array, gp : int, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		WorldTrade.SetOffer(player, entries, gp)

func TradeLock(revision : int, state : bool, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		WorldTrade.SetLock(player, revision, state)

func TradeCancel(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		WorldTrade.Cancel(player, "%s cancelled the trade." % player.nick)
		if player.ownScript is MerchantScript:
			player.ownScript.CloseShop()

# Merchant
func MerchantTrade(sellEntries : Array, buyEntries : Array, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player and player.ownScript is MerchantScript:
		player.ownScript.Trade(sellEntries, buyEntries)

func RetrieveCharacterInformation(peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		player.RequestStatsUpdate()
		player.stat.buffs.NotifyAll()
		if player.progress:
			Network.RefreshProgress(player.progress.skills, player.progress.quests, player.progress.bestiary, peerID)
		if player.inventory:
			Network.RefreshInventory(player.inventory.ExportInventory(), peerID)

# Commands
func TriggerCommand(command : String, peerID : int):
	var player : PlayerAgent = Peers.GetAgent(peerID)
	if player:
		CommandManager.Handle(player, command)

# Peer handling
func ConnectPeer(peerID : int):
	var transportType : Peers.TransportType = Peers.TransportType.ENET
	if isOffline:
		transportType = Peers.TransportType.OFFLINE
	elif useWebSocket:
		transportType = Peers.TransportType.WEBSOCKET

	Peers.AddPeer(peerID, transportType)

	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer and not isOffline:
		peer.primaryConnected = true
		peer.ipAddress = Peers.ResolvePeerIP(peerID)
	bulks[peerID] = {}

	Util.PrintInfo("Server", "Peer connected: %d with %s from %s" % [peerID, Peers.GetTransportName(transportType), Peers.GetPeerIP(peerID)])

	if currentPeer and currentPeer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		var clientPeer : PacketPeer = currentPeer.get_peer(peerID)
		if clientPeer and clientPeer is ENetPacketPeer:
			clientPeer.set_timeout(NetworkCommons.Timeout, NetworkCommons.TimeoutMin, NetworkCommons.TimeoutMax)

func DisconnectPeer(peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		return
	peer.primaryConnected = false
	bulks.erase(peerID)
	if peer.rtcConnected:
		Util.PrintInfo("Server", "Primary transport dropped, peer stays on WebRTC: %d" % peerID)
		return
	FullyDisconnect(peerID)

func FullyDisconnect(peerID : int):
	Util.PrintInfo("Server", "Peer disconnected: %d from %s" % [peerID, Peers.GetPeerIP(peerID)])
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer and peer.accountID != NetworkCommons.PeerUnknownID:
		DisconnectAccount(peerID)
	Peers.RemovePeer(peerID)

# WebRTC upgrade
func RequestRtcUpgrade(peerID : int):
	if Network.WebRTCServer:
		Network.WebRTCServer.StartRtcUpgrade(peerID)

func RtcAnswer(sdp : String, peerID : int):
	if Network.WebRTCServer:
		Network.WebRTCServer.HandleRtcAnswer(peerID, sdp)

func RtcCandidateToServer(media : String, index : int, candidateName : String, peerID : int):
	if Network.WebRTCServer:
		Network.WebRTCServer.AddRtcIceCandidate(peerID, media, index, candidateName)

func RtcReady(peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if peer:
		peer.rtcConnected = true
	Peers.SetTransport(peerID, Peers.TransportType.WEBRTC)
	Util.PrintInfo("Server", "Peer upgraded to WebRTC: %d" % peerID)

func StartRtcUpgrade(peerID : int):
	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		return

	Network.RtcConfig(NetworkCommons.IceServers, peerID)
	var connection : WebRTCPeerConnection = CreateRtcConnection(peerID)
	connection.create_offer()

func HandleRtcAnswer(peerID : int, sdp : String):
	var connection : WebRTCPeerConnection = rtcConnections.get(peerID, null)
	if connection:
		connection.set_remote_description("answer", sdp)

func _OnRtcPeerConnected(peerID : int):
	bulks[peerID] = {}
	Util.PrintInfo("Server", "WebRTC peer connected, awaiting ready: %d" % peerID)

func _OnRtcPeerDisconnected(peerID : int):
	bulks.erase(peerID)
	RemoveRtcConnection(peerID)

	var peer : Peers.Peer = Peers.GetPeer(peerID)
	if not peer:
		return

	peer.rtcConnected = false
	if peer.primaryConnected:
		Peers.SetTransport(peerID, Peers.TransportType.WEBSOCKET)
		Util.PrintInfo("Server", "Peer WebRTC dropped, reverted to WebSocket: %d" % peerID)
	else:
		FullyDisconnect(peerID)

#
func _enter_tree():
	if isOffline:
		interfaceID = NetworkCommons.PeerAuthorityID
		ConnectPeer(interfaceID)
		return

	if useWebRTC:
		RtcMultiplayerPeer().create_server(NetworkCommons.RtcChannelsConfig)
		if not multiplayerAPI.peer_connected.is_connected(_OnRtcPeerConnected):
			multiplayerAPI.peer_connected.connect(_OnRtcPeerConnected)
		if not multiplayerAPI.peer_disconnected.is_connected(_OnRtcPeerDisconnected):
			multiplayerAPI.peer_disconnected.connect(_OnRtcPeerDisconnected)
		multiplayerAPI.multiplayer_peer = currentPeer
		interfaceID = multiplayerAPI.get_unique_id()
		Util.PrintLog("Server", "WebRTC transport initialized")
		return

	if not multiplayerAPI.peer_connected.is_connected(ConnectPeer):
		multiplayerAPI.peer_connected.connect(ConnectPeer)
	if not multiplayerAPI.peer_disconnected.is_connected(DisconnectPeer):
		multiplayerAPI.peer_disconnected.connect(DisconnectPeer)

	var serverPort : int = NetworkCommons.WebSocketPort if useWebSocket else NetworkCommons.ENetPort
	if LauncherCommons.IsTesting:
		serverPort = NetworkCommons.WebSocketPortTesting if useWebSocket else NetworkCommons.ENetPortTesting

	var tlsOptions : TLSOptions = null
	if ResourceLoader.exists(NetworkCommons.ServerCertPath) and ResourceLoader.exists(NetworkCommons.ServerKeyPath):
		var serverKey : CryptoKey = CryptoKey.new()
		var serverCert : X509Certificate = X509Certificate.new()
		serverKey.load(NetworkCommons.ServerKeyPath)
		serverCert.load(NetworkCommons.ServerCertPath)
		tlsOptions = TLSOptions.server(serverKey, serverCert)

	multiplayerAPI.auth_callback = _ValidateAuth
	multiplayerAPI.auth_timeout = NetworkCommons.LoginAttemptTimeout

	var ret : Error = FAILED
	if useWebSocket:
		ret = currentPeer.create_server(serverPort, "*", tlsOptions)
	else:
		ret = currentPeer.create_server(serverPort, NetworkCommons.MaxPlayerCount)
		if ret == OK and tlsOptions:
			ret = currentPeer.host.dtls_server_setup(tlsOptions)

	assert(ret == OK, "Server could not be created, please check if your port %d is valid" % serverPort)
	if ret == OK:
		multiplayerAPI.multiplayer_peer = currentPeer
		interfaceID = multiplayerAPI.get_unique_id()

		Util.PrintLog("Server", "Initialized with: %s, %s, %s, %s" % [
			"WebSocket" if useWebSocket else "ENet",
			"Offline" if isOffline else "Online",
			"Local" if isLocal else "Public",
			"Testing" if LauncherCommons.IsTesting else "Release"
		])

func _ValidateAuth(peerID: int, data: PackedByteArray):
	if data.size() >= 8 and data.decode_s64(0) == NetworkCommons.ProtocolVersion:
		multiplayerAPI.send_auth(peerID, PackedByteArray([1]))
		multiplayerAPI.complete_auth(peerID)
	else:
		currentPeer.disconnect_peer(peerID)

func Destroy():
	if multiplayerAPI.peer_connected.is_connected(ConnectPeer):
		multiplayerAPI.peer_connected.disconnect(ConnectPeer)
	if multiplayerAPI.peer_disconnected.is_connected(DisconnectPeer):
		multiplayerAPI.peer_disconnected.disconnect(DisconnectPeer)

	for peerID in Peers.peers.keys():
		DisconnectPeer(peerID)
	super.Destroy()
