extends AIAgent
class_name NpcAgent

#
var playerScriptPreset : GDScript			= null
var ownScript : NpcScript					= null
var triggerObject : TriggerObject			= null
var interactionCount : int					= 0
var isVisible : bool						= false

#
signal interacted

#
static func GetActorType() -> ActorCommons.Type: return ActorCommons.Type.NPC

#
func Interact(player : Actor):
	if player is not PlayerAgent:
		return

	if not player.ownScript:
		if SkillCommons.IsTargetable(player, self):
			player.AddScript(self)
	else:
		if player.ownScript.IsWaiting():
			player.ownScript.OnContinue()
		elif player.ownScript.npc == self:
			player.ownScript.step += 1

	if player.ownScript and player.ownScript.npc == self:
		player.ownScript.ApplyStep()

func AddInteraction():
	if interactionCount == 0:
		AI.Stop(self)
		if AISquad.IsFollower(self):
			AICommons.WakeAgent(leader as AIAgent)
	interactionCount = interactionCount + 1

func SubInteraction():
	if interactionCount > 0:
		interactionCount = interactionCount - 1
	if interactionCount == 0:
		AI.Reset(self)

func AddTrigger():
	assert(!triggerObject, "Support only one trigger object per NPC (%s)" % nick)
	if triggerObject:
		return

	triggerObject = TriggerObject.new()
	triggerObject.linkedNpc = self

	if not spawnInfo.trigger_polygon.is_empty():
		# Use polygon shape
		var collisionPolygon : CollisionPolygon2D = CollisionPolygon2D.new()
		collisionPolygon.polygon = spawnInfo.trigger_polygon
		triggerObject.add_child(collisionPolygon)
	elif spawnInfo.trigger_radius > 0.0:
		# Use explicit trigger radius
		var collisionShape : CollisionShape2D = CollisionShape2D.new()
		var circle : CircleShape2D = CircleShape2D.new()
		circle.radius = spawnInfo.trigger_radius
		collisionShape.shape = circle
		collisionShape.scale.x = 1.3
		triggerObject.add_child(collisionShape)
	elif spawnInfo.spawn_offset != Vector2i.ZERO:
		# Use spawn rectangle area
		var collisionShape : CollisionShape2D = CollisionShape2D.new()
		var rect : RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(spawnInfo.spawn_offset * 2)
		collisionShape.shape = rect
		triggerObject.add_child(collisionShape)
	elif data and data._radius > 0:
		# Fall back to entity radius
		var collisionShape : CollisionShape2D = CollisionShape2D.new()
		var circle : CircleShape2D = CircleShape2D.new()
		circle.radius = float(data._radius)
		collisionShape.shape = circle
		triggerObject.add_child(collisionShape)
	else:
		triggerObject.free()
		return

	add_child.call_deferred(triggerObject)

func RemoveTrigger():
	if triggerObject:
		triggerObject.linkedNpc = null
		triggerObject.queue_free()

#
func _ready():
	if spawnInfo and spawnInfo.player_script:
		playerScriptPreset = spawnInfo.player_script
	if spawnInfo and spawnInfo.own_script:
		ownScript = spawnInfo.own_script.new(self, self)
		ownScript.PostInit()

	if data:
		isVisible = data._spritePreset != null or (spawnInfo != null and spawnInfo.is_targetable)

	if spawnInfo and not spawnInfo.is_targetable and (spawnInfo.trigger_radius > 0.0 or not spawnInfo.trigger_polygon.is_empty()):
		AddTrigger()

	super._ready()
