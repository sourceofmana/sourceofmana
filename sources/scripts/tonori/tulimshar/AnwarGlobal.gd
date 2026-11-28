extends NpcScript

# Constants
const DAILY_COOLDOWN_SECS : float			= 24.0 * 60 * 60

# Cooldowns saved across every player delivery
var dailyCooldowns : Dictionary[String, float]	= {}

# Player-script accessors
func CanTurnInDaily(playerNick : String) -> bool:
	var expiry : float = dailyCooldowns.get(playerNick, 0.0)
	return Time.get_unix_time_from_system() > expiry

func StartCooldown(playerNick : String):
	dailyCooldowns[playerNick] = Time.get_unix_time_from_system() + DAILY_COOLDOWN_SECS
