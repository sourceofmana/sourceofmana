extends Node

#
signal peer_update
signal accounts_list_update
signal characters_list_update
signal online_accounts_update
signal online_characters_update
signal online_player_connected(playerName : String)
signal online_player_disconnected(playerName : String)

#
var Client							= null
var WebRTCClient : NetClient		= null
var ENetServer : NetServer			= null
var WebSocketServer : NetServer		= null
var WebRTCServer : NetServer		= null
var webRTCActive : bool				= false
var clientConnected : bool			= false

enum EChannel
{
	CONNECT = 0,
	ACTION,
	MAP,
	MAP_UNRELIABLE,
	NAVIGATION,
	NAVIGATION_UNRELIABLE,
	ENTITY,
	ENTITY_UNRELIABLE,
	BULK,
	COUNT
}

# Auth
@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func CreateAccount(accountName : String, password : String, email : String, rememberMe : bool, platform : int = NetworkCommons.Platform.UNKNOWN, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("CreateAccount", [accountName, password, email, rememberMe, platform], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func LoginWithPassword(accountName : String, password : String, rememberMe : bool, platform : int = NetworkCommons.Platform.UNKNOWN, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("LoginWithPassword", [accountName, password, rememberMe, platform], peerID, NetworkCommons.DelayLogin)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func AuthError(err : NetworkCommons.AuthError, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("AuthError", [err], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func LoginWithToken(accountName : String, token : String, platform : int = NetworkCommons.Platform.UNKNOWN, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("LoginWithToken", [accountName, token, platform], peerID, NetworkCommons.DelayLogin)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func AuthTokenResult(accountName : String, token : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("AuthTokenResult", [accountName, token], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RequestPasswordReset(accountName : String, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("RequestPasswordReset", [accountName], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func ConfirmPasswordReset(accountName : String, code : String, newPassword : String, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("ConfirmPasswordReset", [accountName, code, newPassword], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func ChangePassword(currentPassword : String, newPassword : String, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("ChangePassword", [currentPassword, newPassword], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func DisconnectAccount(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("DisconnectAccount", [], peerID)

# Character
@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func CharacterInfo(info : Dictionary, equipment : Dictionary, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CharacterInfo", [info, equipment], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func CreateCharacter(charName : String, traits : Dictionary, attributes : Dictionary, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("CreateCharacter", [charName, traits, attributes], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func DeleteCharacter(charName : String, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("DeleteCharacter", [charName], peerID, NetworkCommons.DelayLogin)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func ConnectCharacter(nickname : String, peerID : int = NetworkCommons.PeerAuthorityID) -> bool:
	return CallServer("ConnectCharacter", [nickname], peerID, NetworkCommons.DelayLogin)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func CharacterError(err : NetworkCommons.CharacterError, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CharacterError", [err], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func DisconnectCharacter(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("DisconnectCharacter", [], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func CharacterListing(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("CharacterListing", [], peerID)

# Online list
@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RequestOnlineList(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RequestOnlineList", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func RefreshOnlineList(players : PackedStringArray, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RefreshOnlineList", [players], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func AddOnlinePlayer(playerName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("AddOnlinePlayer", [playerName], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func RemoveOnlinePlayer(playerName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RemoveOnlinePlayer", [playerName], peerID)

# WebRTC signaling
@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RequestRtcUpgrade(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RequestRtcUpgrade", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func RtcConfig(iceServers : Array, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RtcConfig", [iceServers], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func RtcOffer(sdp : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RtcOffer", [sdp], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RtcAnswer(sdp : String, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RtcAnswer", [sdp], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.CONNECT)
func RtcCandidateToClient(media : String, index : int, candidateName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RtcCandidateToClient", [media, index, candidateName], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RtcCandidateToServer(media : String, index : int, candidateName : String, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RtcCandidateToServer", [media, index, candidateName], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.CONNECT)
func RtcReady(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RtcReady", [], peerID)

# Respawn
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerRespawn(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerRespawn", [], peerID)

# Warp
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func WarpPlayer(mapID : int, playerPos : Vector2, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("WarpPlayer", [mapID, playerPos], peerID)

# Entities
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func PreloadEntity(agentRID : int, actorType : ActorCommons.Type, currentShape : int, nick : String, defaultState : ActorCommons.State, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("PreloadEntity", [agentRID, actorType, currentShape, nick, defaultState], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func PreloadPlayer(agentRID : int, spirit : int, currentShape : int, nick : String, level : int, health : int, hairstyle : int, haircolor : int, gender : ActorCommons.Gender, race : int, skintone : int, equipment : Dictionary, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("PreloadPlayer", [agentRID, spirit, currentShape, nick, level, health, hairstyle, haircolor, gender, race, skintone, equipment], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func RemoveEntity(agentRID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RemoveEntity", [agentRID], peerID)

# Tracker
@rpc("authority", "call_remote", "reliable", EChannel.MAP)
func DisplayProgressionTracker(label : String, value : int, maxValue : int, unit : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("DisplayProgressionTracker", [label, value, maxValue, unit], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.MAP)
func ClearProgressionTracker(peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ClearProgressionTracker", [], peerID)

# Controls
@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func DisplayActions(actions : PackedStringArray, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("DisplayActions", [actions], peerID)

# Notification
@rpc("any_peer", "call_remote", "unreliable_ordered", EChannel.MAP_UNRELIABLE)
func PushNotification(notif : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("PushNotification", [notif], peerID)

# Navigation
@rpc("any_peer", "call_remote", "unreliable_ordered", EChannel.NAVIGATION_UNRELIABLE)
func SetClickPos(pos : Vector2, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("SetClickPos", [pos], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.NAVIGATION)
func SetMovePos(pos : Vector2, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("SetMovePos", [pos], peerID, NetworkCommons.DelayInstant)

@rpc("any_peer", "call_remote", "reliable", EChannel.NAVIGATION)
func SetOrientation(direction : Vector2, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("SetOrientation", [direction], peerID, NetworkCommons.DelayInstant)

@rpc("authority", "call_remote", "unreliable_ordered", EChannel.ENTITY_UNRELIABLE)
func UpdateEntity(agentRID : int, velocity : Vector2, position : Vector2, frameID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateEntity", [agentRID, velocity, position, frameID], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func FullUpdateEntity(agentRID : int, velocity : Vector2, position : Vector2, orientation : Vector2, agentState : ActorCommons.State, skillCastID : int, isRunning : bool, frameID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("FullUpdateEntity", [agentRID, velocity, position, orientation, agentState, skillCastID, isRunning, frameID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.NAVIGATION)
func ClearNavigation(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("ClearNavigation", [], peerID, NetworkCommons.DelayInstant)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func SetViewportSize(halfWidth : float, halfHeight : float, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("SetViewportSize", [halfWidth, halfHeight], peerID, NetworkCommons.DelayInstant)

# Emote
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerEmote(emoteID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerEmote", [emoteID], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION) 
func Emote(senderagentRID : int, emoteID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("Emote", [senderagentRID, emoteID], peerID)

# Sit
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerSit(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerSit", [], peerID)

# Chat
@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func Express(agentRID : int, text : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("Express", [agentRID, text], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerChat(channelName : String, text : String, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerChat", [channelName, text], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ChatQuery(channelName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ChatQuery", [channelName], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ChatPlayer(channelName : String, callerName : String, text : String, agentRID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ChatPlayer", [channelName, callerName, text, agentRID], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ChatSystem(channelName : String, text : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ChatSystem", [channelName, text], peerID)

# Context
@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ToggleContext(enable : bool, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ToggleContext", [enable], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ContextText(author : String, text : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ContextText", [author, text], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ContextThink(author : String, text : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ContextThink", [author, text], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ContextContinue(peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ContextContinue", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ContextClose(peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ContextClose", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ContextChoice(texts : PackedStringArray, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ContextChoice", [texts], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerChoice(choiceID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerChoice", [choiceID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerCloseContext(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerCloseContext", [], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerNextContext(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerNextContext", [], peerID)

# Tutorial
@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func HighlightUI(target : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("HighlightUI", [target], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func OpenUI(target : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("OpenUI", [target], peerID)

# Camera
@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func CameraLookAt(pos : Vector2, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CameraLookAt", [pos], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func CameraReset(peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CameraReset", [], peerID)

# Interact
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerInteract(targetRID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerInteract", [targetRID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerExplore(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerExplore", [], peerID)

# Combat
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TriggerSkill(targetRID : int, skillID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerSkill", [targetRID, skillID], peerID, NetworkCommons.DelayShort)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func TargetAlteration(agentRID : int, targetRID : int, value : int, alteration : ActorCommons.Alteration, skillID : int, hasFeedback : bool, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("TargetAlteration", [agentRID, targetRID, value, alteration, skillID, hasFeedback], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func Casted(agentRID : int, skillID: int, cooldown : float, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("Casted", [agentRID, skillID, cooldown], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func ThrowProjectile(agentRID : int, targetPos : Vector2, skillID: int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ThrowProjectile", [agentRID, targetPos, skillID], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func EntityBuff(agentRID : int, effect : CellCommons.Modifier, skillID : int, enabled : bool, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("EntityBuff", [agentRID, effect, skillID, enabled], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func Morphed(agentRID : int, morphID : int, notifyMorphing : bool, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("Morphed", [agentRID, morphID, notifyMorphing], peerID)

# Stats
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdatePublicStats(agentRID : int, level : int, health : int, maxHealth : int, hairstyle : int, haircolor : int, gender : ActorCommons.Gender, race : int, skintone : int, currentShape : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdatePublicStats", [agentRID, level, health, maxHealth, hairstyle, haircolor, gender, race, skintone, currentShape], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdatePrivateStats(experience : int, gp : int, mana : int, stamina : int, karma : int, weight : float, shape : int, spirit : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdatePrivateStats", [experience, gp, mana, stamina, karma, weight, shape, spirit], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdateAttributes(strength : int, vitality : int, agility : int, endurance : int, concentration : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateAttributes", [strength, vitality, agility, endurance, concentration], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func TriggerSelect(agentRID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerSelect", [agentRID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func SetAttributes(strength : int, vitality : int, agility : int, endurance : int, concentration : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("SetAttributes", [strength, vitality, agility, endurance, concentration], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func LevelUp(agentRID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("LevelUp", [agentRID], peerID)

# Inventory
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func ItemAdded(itemID : int, customfield : StringName, count : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ItemAdded", [itemID, customfield, count], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func ItemRemoved(itemID : int, customfield : StringName, count : int, itemIndex : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ItemRemoved", [itemID, customfield, count, itemIndex], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func ItemEquiped(agentRID : int, itemID : int, customfield : StringName, state : bool, itemIndex : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("ItemEquiped", [agentRID, itemID, customfield, state, itemIndex], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func UseItem(itemID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("UseItem", [itemID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func DropItem(itemID : int, customfield : StringName, itemCount : int, itemIndex : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("DropItem", [itemID, customfield, itemCount, itemIndex], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func EquipItem(itemID : int, customfield : StringName, itemIndex : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("EquipItem", [itemID, customfield, itemIndex], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func UnequipItem(itemID : int, customfield : StringName, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("UnequipItem", [itemID, customfield], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func RetrieveInventory(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RetrieveInventory", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func RefreshInventory(cells : Array[Dictionary], peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RefreshInventory", [cells], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func RefreshEquipment(agentRID : int, equipment : Dictionary, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RefreshEquipment", [agentRID, equipment], peerID)

# Drop
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func DropAdded(dropID : int, itemID : int, customfield : StringName, pos : Vector2, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("DropAdded", [dropID, itemID, customfield, pos], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func DropRemoved(dropID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("DropRemoved", [dropID], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func PickupDrop(dropID : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("PickupDrop", [dropID], peerID)

# Trade
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TradeRespond(accept : bool, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TradeRespond", [accept], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TradeSetOffer(entries : Array, gp : int, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TradeSetOffer", [entries, gp], peerID, NetworkCommons.DelayShort)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TradeLock(revision : int, state : bool, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TradeLock", [revision, state], peerID, NetworkCommons.DelayShort)

@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func TradeCancel(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TradeCancel", [], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func TradeRequested(requesterName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("TradeRequested", [requesterName], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func TradeOpened(otherName : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("TradeOpened", [otherName], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func TradeUpdate(ownOffer : Array, ownGP : int, otherOffer : Array, otherGP : int, ownLocked : bool, otherLocked : bool, revision : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("TradeUpdate", [ownOffer, ownGP, otherOffer, otherGP, ownLocked, otherLocked, revision], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func TradeClosed(reason : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("TradeClosed", [reason], peerID)

# Merchant
@rpc("any_peer", "call_remote", "reliable", EChannel.ACTION)
func MerchantTrade(sellEntries : Array, buyEntries : Array, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("MerchantTrade", [sellEntries, buyEntries], peerID, NetworkCommons.DelayShort)

@rpc("authority", "call_remote", "reliable", EChannel.ACTION)
func MerchantOpened(merchantName : String, stockPrices : Dictionary, sellPrices : Dictionary, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("MerchantOpened", [merchantName, stockPrices, sellPrices], peerID)

# Progress
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdateSkill(skillID : int, level : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateSkill", [skillID, level], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdateBuff(effect : CellCommons.Modifier, value : Variant, duration : float, skillID : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateBuff", [effect, value, duration, skillID], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdateBestiary(mobID : int, count : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateBestiary", [mobID, count], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func UpdateQuest(questID : int, state : int, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("UpdateQuest", [questID, state], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func RefreshProgress(skills : Dictionary, quests : Dictionary, bestiary : Dictionary, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("RefreshProgress", [skills, quests, bestiary], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func RetrieveCharacterInformation(peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("RetrieveCharacterInformation", [], peerID)

# Commands
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func CommandFeedback(feedback : String, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CommandFeedback", [feedback], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func CommandModifier(effect : CellCommons.Modifier, value : float, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("CommandModifier", [effect, value], peerID)

@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func SetTimeScale(scale : float, peerID : int = NetworkCommons.PeerOfflineID):
	CallClient("SetTimeScale", [scale], peerID)

@rpc("any_peer", "call_remote", "reliable", EChannel.ENTITY)
func TriggerCommand(command : String, peerID : int = NetworkCommons.PeerAuthorityID):
	CallServer("TriggerCommand", [command], peerID)

# Bulk RPC calls
@rpc("authority", "call_remote", "reliable", EChannel.ENTITY)
func BulkCall(methodName : StringName, bulkedArgs : Array, peerID : int = NetworkCommons.PeerOfflineID):
	if WebRTCServer and not WebRTCServer.isOffline and Peers.IsUsingWebRTC(peerID):
		WebRTCServer.multiplayerAPI.rpc(peerID, self, "BulkCall", [methodName, bulkedArgs])
	elif WebSocketServer and not WebSocketServer.isOffline and Peers.IsUsingWebSocket(peerID):
		WebSocketServer.multiplayerAPI.rpc(peerID, self, "BulkCall", [methodName, bulkedArgs])
	elif ENetServer and not ENetServer.isOffline and Peers.IsUsingENet(peerID):
		ENetServer.multiplayerAPI.rpc(peerID, self, "BulkCall", [methodName, bulkedArgs])
	elif Client:
		for args in bulkedArgs:
			Client.callv.call_deferred(methodName, args + [peerID])

func Bulk(methodName : StringName, args : Array, peerID : int):
	if WebRTCServer and not WebRTCServer.isOffline and Peers.IsUsingWebRTC(peerID):
		WebRTCServer.Bulk(methodName, args, peerID)
	elif WebSocketServer and not WebSocketServer.isOffline and Peers.IsUsingWebSocket(peerID):
		WebSocketServer.Bulk(methodName, args, peerID)
	elif ENetServer and (ENetServer.isOffline or Peers.IsUsingENet(peerID)):
		ENetServer.Bulk(methodName, args, peerID)

# Notify peers
func NotifyNeighbours(agent : BaseAgent, callbackName : StringName, args : Array, inclusive : bool = true, bulk : bool = false):
	if not agent:
		assert(false, "Agent is misintantiated, could not notify instance players with " + callbackName)
		return

	var currentagentRID : int = agent.get_rid().get_id()
	if inclusive and agent is PlayerAgent:
		Network.callv(callbackName, args + [agent.peerID])

	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(agent)
	if inst:
		for player in inst.players:
			if player != null and player != agent and player.peerID != NetworkCommons.PeerUnknownID:
				if ActorCommons.IsInvisibleToPlayers(agent):
					if player.visibleAgents.has(currentagentRID):
						player.visibleAgents.erase(currentagentRID)
						Network.Bulk("RemoveEntity", [currentagentRID], player.peerID)
					continue
				if NetworkCommons.IsAlwaysVisible(agent) or NetworkCommons.IsVisible(player.position, agent.position, player.visibilityHalfSize):
					if not player.visibleAgents.has(currentagentRID):
						player.visibleAgents[currentagentRID] = true
						Network.Bulk("FullUpdateEntity", [currentagentRID, agent.velocity, agent.position, agent.currentOrientation, agent.state, agent.currentSkillID, agent.stat.isRunning, NetworkCommons.FrameID()], player.peerID)
						agent.stat.buffs.NotifyAgent(player.peerID)
					if bulk:
						Network.Bulk(callbackName, args, player.peerID)
					else:
						Network.callv(callbackName, args + [player.peerID])
				elif player.visibleAgents.has(currentagentRID):
					player.visibleAgents.erase(currentagentRID)
					Network.Bulk("RemoveEntity", [currentagentRID], player.peerID)

func NotifyInstance(inst : WorldInstance, callbackName : StringName, args : Array, exclude : BaseAgent = null):
	if not inst:
		assert(false, "World instance is missing, could not notify instance players with " + callbackName)
		return

	for player in inst.players:
		if player != null and player != exclude:
			if player.peerID != NetworkCommons.PeerUnknownID:
				Network.callv(callbackName, args + [player.peerID])

func NotifyArea(area : WorldMap, callbackName : StringName, args : Array):
	for inst in area.instances.values():
		NotifyInstance(inst, callbackName, args)

func NotifyGlobal(callbackName : StringName, args : Array):
	for areaIdx in Launcher.World.areas:
		var area = Launcher.World.areas[areaIdx]
		NotifyArea(area, callbackName, args)

# Peer calls
func IsServerReachable() -> bool:
	if Client == null or Client.isOffline:
		return true
	if webRTCActive and WebRTCClient:
		return WebRTCClient.IsPeerConnected()
	return Client.IsPeerConnected()

func CallServer(methodName : StringName, args : Array, peerID : int, actionDelta : int = NetworkCommons.DelayDefault) -> bool:
	if not Peers.Footprint(peerID, methodName, actionDelta):
		return false
	if Client and not Client.isOffline:
		if webRTCActive and WebRTCClient:
			WebRTCClient.multiplayerAPI.rpc(NetworkCommons.PeerAuthorityID, self, methodName, args + [WebRTCClient.interfaceID])
		else:
			Client.multiplayerAPI.rpc(peerID, self, methodName, args + [Client.interfaceID])
	elif Peers.IsUsingWebRTC(peerID):
		WebRTCServer.callv.call_deferred(methodName, args + [peerID])
	elif Peers.IsUsingWebSocket(peerID):
		WebSocketServer.callv.call_deferred(methodName, args + [peerID])
	else:
		ENetServer.callv.call_deferred(methodName, args + [peerID])
	return true

func CallClient(methodName : StringName, args : Array, peerID : int):
	if WebRTCServer and not WebRTCServer.isOffline and Peers.IsUsingWebRTC(peerID):
		WebRTCServer.multiplayerAPI.rpc(peerID, self, methodName, args + [peerID])
	elif WebSocketServer and not WebSocketServer.isOffline and Peers.IsUsingWebSocket(peerID):
		WebSocketServer.multiplayerAPI.rpc(peerID, self, methodName, args + [peerID])
	elif ENetServer and not ENetServer.isOffline and Peers.IsUsingENet(peerID):
		ENetServer.multiplayerAPI.rpc(peerID, self, methodName, args + [peerID])
	elif Client:
		Client.callv.call_deferred(methodName, args + [peerID])

# Service handling
func Mode(isClient : bool, isServer : bool):
	var isOffline : bool = isClient and isServer
	if isClient:
		Client = NetClient.new(LauncherCommons.isWeb, false, isOffline, isOffline or NetworkCommons.IsLocal)
		if LauncherCommons.isWeb and NetworkCommons.UseWebRTC and not isOffline:
			WebRTCClient = NetClient.new(false, true, isOffline, isOffline or NetworkCommons.IsLocal)

	if isServer:
		if NetworkCommons.UseENet:
			ENetServer = NetServer.new(false, false, isOffline, NetworkCommons.IsLocal)
		if NetworkCommons.UseWebSocket and not isOffline:
			WebSocketServer = NetServer.new(true, false, isOffline, NetworkCommons.IsLocal)
		if NetworkCommons.UseWebRTC and not isOffline:
			WebRTCServer = NetServer.new(false, true, isOffline, NetworkCommons.IsLocal)

func _ready():
	NetworkCommons.ProtocolVersion = NetworkCommons.ComputeProtocolVersion(self)

func _init():
	assert(NetworkCommons.RtcChannelsConfig.size() == EChannel.COUNT - 1, "Mismatch RTC channel config count! Expected %d" % [EChannel.COUNT - 1])
	online_player_connected.connect(OnlineList.OnPlayerConnected)
	online_player_disconnected.connect(OnlineList.OnPlayerDisconnected)

func Destroy():
	webRTCActive = false
	clientConnected = false
	if Client:
		Client.Destroy()
		Client = null
	if WebRTCClient:
		WebRTCClient.Destroy()
		WebRTCClient = null
	if ENetServer:
		ENetServer.Destroy()
		ENetServer = null
	if WebSocketServer:
		WebSocketServer.Destroy()
		WebSocketServer = null
	if WebRTCServer:
		WebRTCServer.Destroy()
		WebRTCServer = null
