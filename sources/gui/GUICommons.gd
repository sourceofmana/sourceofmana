extends RefCounted
class_name GUICommons

# Chat pre-defined channel IDs
enum ChatChannel
{
	UNKNOWN = -1,
	LOCAL = 0,
	GLOBAL,
	DEFAULT_CHANNEL_COUNT,
}

# Chat client commands
const ChatActionMarker : String				= "*"

static func FormatChatAction(action : String) -> String:
	return ChatActionMarker + action + ChatActionMarker

static func ParseChatAction(text : String) -> String:
	if text.length() <= 2 or not text.begins_with(ChatActionMarker) or not text.ends_with(ChatActionMarker):
		return ""
	var action : String = text.substr(1, text.length() - 2).strip_edges()
	if action.begins_with(ChatActionMarker) or action.ends_with(ChatActionMarker):
		return ""
	return action
