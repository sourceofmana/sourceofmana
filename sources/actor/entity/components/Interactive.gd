extends Node2D
class_name EntityInteractive

#
@onready var visibleNode : Node2D			= $TopOffset
@onready var speechPanel : PanelContainer	= $TopOffset/TopBox/Panel
@onready var speechContainer : BoxContainer	= $TopOffset/TopBox/Panel/SpeechContainer
@onready var emoteFx : GPUParticles2D		= $TopOffset/Emote
@onready var healthBar : TextureProgressBar	= $UnderBox/HealthBar
@onready var nameLabel : Label				= $UnderBox/Name
@onready var skillPreview : Control			= $SkillPreview
@onready var clickShape : CollisionShape2D	= $ClickArea/ClickShape

@onready var entity : Entity				= get_parent()

var displayName : bool						= false
var selectionFx : GPUParticles2D			= null
var visualOffset : int						= -1
var hpFadeTween : Tween						= null
var currentCastFx : GPUParticles2D			= null
var buffFxs : Dictionary[CellCommons.Modifier, Node2D]	= {}

var speechYExtraOffset : float				= 0.0
var speechOffsetTween : Tween				= null
var speechPanelTween : Tween				= null

#
func _ready():
	set_process(false)
	speechPanel.self_modulate.a = 0.0

func _process(_delta : float):
	Entities.ScheduleSpeechRearrange()

# Custom mouse
func _on_click_area_mouse_entered():
	if not Launcher.Player:
		return

	match entity.type:
		ActorCommons.Type.PLAYER:
			if not ActorCommons.IsSameActor(Launcher.Player, entity):
				Entities.SetHovered(entity)
		ActorCommons.Type.NPC:
			Entities.SetHovered(entity)
		ActorCommons.Type.MONSTER:
			Entities.SetHovered(entity)

func _on_click_area_mouse_exited():
	if Entities.hovered == entity:
		Entities.ClearHovered()

# Displays
func DisplaySelection(hue : float, alpha : float = 1.0):
	if selectionFx == null:
		selectionFx = ActorCommons.SelectionFx.instantiate()
		add_child(selectionFx)

		if selectionFx and ActorCommons.interactionDisplayOffset > 0:
			var targetRadius : int = entity.data._radius if entity.data else ActorCommons.selectionRadius
			var sizeRatio : float = float(targetRadius) / float(ActorCommons.selectionRadius)
			if entity.data:
				selectionFx.position.y = -entity.data._groundOffset
			var emissionShapeScale : Vector3 = selectionFx.process_material.get("emission_shape_scale")
			if emissionShapeScale != Vector3.ZERO:
				var emissionShapeOffset : Vector3 = selectionFx.process_material.get("emission_shape_offset")
				var emissionGravity : Vector3 = selectionFx.process_material.get("gravity")
				selectionFx.process_material.set("emission_shape_scale", emissionShapeScale * sizeRatio)
				selectionFx.process_material.set("emission_shape_offset", emissionShapeOffset * sizeRatio)
				selectionFx.process_material.set("gravity", emissionGravity * sizeRatio)
			selectionFx.amount_ratio = sizeRatio

	if selectionFx:
		var colorRamp : GradientTexture1D = selectionFx.process_material.get("color_ramp")
		if colorRamp and colorRamp.gradient.colors.size() > 1:
			var colorGradient : Color = colorRamp.gradient.get_color(1)
			colorGradient.h = hue
			colorGradient.a = alpha
			colorRamp.gradient.set_color(1, colorGradient)
			selectionFx.process_material.set("color_ramp", colorRamp)

func DisplayTarget(type : ActorCommons.Target):
	match type:
		ActorCommons.Target.NONE:
			if selectionFx and selectionFx.emitting:
				DisplaySelection(0.0, 0.0)
				selectionFx.emitting = false
				Callback.SelfDestructTimer(selectionFx, selectionFx.lifetime, Util.RemoveNode, [selectionFx, self])
				selectionFx = null
			if nameLabel and nameLabel.material:
				nameLabel.material = null
			return
		ActorCommons.Target.ALLY:
			nameLabel.material = ActorCommons.AllyTarget
			DisplaySelection(ActorCommons.PlayerColor)
		ActorCommons.Target.ENEMY:
			nameLabel.material = ActorCommons.EnemyTarget
			DisplaySelection(ActorCommons.MonsterColor)

func DisplayEmote(emoteID : int):
	assert(emoteFx != null, "No emote particle found, could not display emote")
	if emoteFx:
		if DB.EmotesDB and emoteID in DB.EmotesDB:
			var emote : BaseCell = DB.EmotesDB[emoteID]
			emoteFx.texture = emote.icon
			emoteFx.lifetime = ActorCommons.emoteDelay
			emoteFx.restart()
			if entity == Launcher.Player:
				emote.used.emit()

#
func DisplayMorph(callback : Callable, args : Array):
	var particle : GPUParticles2D = ActorCommons.MorphFx.instantiate()
	if particle:
		Callback.SelfDestructTimer(self, ActorCommons.morphDelay, callback, args)
		particle.finished.connect(Util.RemoveNode.bind(particle, self))
		particle.emitting = true
		add_child(particle)

#
func DisplayLevelUp():
	var particle : GPUParticles2D = ActorCommons.LevelUpFx.instantiate()
	if particle:
		particle.finished.connect(Util.RemoveNode.bind(particle, self))
		particle.emitting = true
		add_child(particle)

#
func DisplaySkillRange(skill : SkillCell):
	if skill:
		skillPreview.Display(skill.skillRange + entity.stat.current.attackRange)
	else:
		skillPreview.Hide()
	skillPreview.queue_redraw()

func StopCasting():
	if currentCastFx:
		currentCastFx.emitting = false
		Callback.SelfDestructTimer(currentCastFx, currentCastFx.lifetime, Util.RemoveNode, [currentCastFx, self])
		currentCastFx = null

func DisplayBuff(effect : CellCommons.Modifier, skillID : int, enabled : bool):
	var buffFx : Node2D = buffFxs.get(effect, null)
	if enabled:
		if not buffFx:
			var skill : SkillCell = DB.SkillsDB.get(skillID, null)
			var preset : PackedScene = skill.buffPreset if skill else null
			if preset:
				buffFx = preset.instantiate()
				buffFxs[effect] = buffFx
				buffFx.set("emitting", true)
				add_child(buffFx)
	elif buffFx:
		buffFxs.erase(effect)
		buffFx.set("emitting", false)
		var lifetime : float = buffFx.get("lifetime") if buffFx.get("lifetime") else 0.0
		if lifetime > 0.0:
			Callback.SelfDestructTimer(buffFx, lifetime, Util.RemoveNode, [buffFx, self])
		else:
			Util.RemoveNode(buffFx, self)

func DisplayCast(skillID : int):
	if DB.SkillsDB.has(skillID):
		var skill : SkillCell = DB.SkillsDB[skillID]
		if skill.castPreset:
			StopCasting()
			currentCastFx = skill.castPreset.instantiate()
			if currentCastFx:
				currentCastFx.emitting = true
				add_child(currentCastFx)
	else:
		StopCasting()

func DisplaySkill(emitter : Entity, skillID : int, cooldown : float):
	if DB.SkillsDB.has(skillID):
		var skill : SkillCell = DB.SkillsDB[skillID]
		if skill:
			if emitter == Launcher.Player and cooldown > 0.0:
				skill.used.emit(cooldown)
			if skill.skillPreset:
				var skillFx : GPUParticles2D = skill.skillPreset.instantiate()
				if skillFx:
					skillFx.finished.connect(Util.RemoveNode.bind(skillFx, emitter))
					skillFx.lifetime = skill.skillTime
					skillFx.emitting = true
					emitter.add_child(skillFx)

func DisplayProjectile(targetPos : Vector2, skill : SkillCell):
	if Launcher.Map.currentFringe and skill and skill.projectilePreset:
		var projectilePreset : PackedScene = skill.projectilePreset
		var offhand : ItemCell = ActorCommons.GetEquippedCell(entity, ActorCommons.Slot.SHIELD)
		if offhand and offhand.projectilePreset and offhand.attackStyle == skill.attackStyle:
			projectilePreset = offhand.projectilePreset
		var projectileNode : Node2D = projectilePreset.instantiate()
		if not projectileNode:
			return
		if projectileNode is Projectile:
			projectileNode.origin = entity.interactive.visibleNode.global_position
			projectileNode.origin.y += ActorCommons.interactionDisplayOffset
			projectileNode.destination = targetPos
			projectileNode.destination.y -= ActorCommons.interactionDisplayOffset
			projectileNode.delay = SkillCommons.GetProjectileDelay(entity, skill, targetPos)
			Launcher.Map.currentFringe.add_child(projectileNode)
		else:
			projectileNode.global_position = targetPos
			projectileNode.finished.connect(Util.RemoveNode.bind(projectileNode, Launcher.Map.currentFringe))
			projectileNode.emitting = true
			Launcher.Map.currentFringe.add_child(projectileNode)

func DisplayAlteration(target : Entity, emitter : Entity, value : int, alteration : ActorCommons.Alteration, skillID : int):
	if Launcher.Map.currentFringe:
		var newLabel : Label = ActorCommons.AlterationLabel.instantiate()
		newLabel.SetPosition(visibleNode.get_global_position(), target.get_global_position())
		newLabel.SetValue(emitter, target, value, alteration)
		Launcher.Map.currentFringe.add_child(newLabel)

		if entity.type != ActorCommons.Type.PLAYER:
			if alteration == ActorCommons.Alteration.HEAL:
				target.stat.health += value
				target.stat.RefreshVitalStats()
			elif alteration == ActorCommons.Alteration.HIT or alteration == ActorCommons.Alteration.CRIT:
				target.stat.health -= value
				target.stat.RefreshVitalStats()

		if emitter != target and Launcher.Player == emitter:
			var skill : SkillCell = DB.SkillsDB.get(skillID, null)
			if skill and skill.mode == Skill.TargetMode.SINGLE:
				DisplayHP()

# Speech
func DisplaySpeech(speech : String):
	assert(speechContainer != null, "No speech container found, could not display speech bubble")
	if speechContainer:
		var speechLabel : SpeechBubble = ActorCommons.SpeechLabel.instantiate()
		speechLabel.set_text("[center]%s[/center]" % [speech])
		speechLabel.text_erased.connect(OnSpeechLabelErased)
		speechContainer.add_child(speechLabel)
		TweenSpeechPanel(1.0)
		if not self in Entities.speechEntities:
			Entities.speechEntities.append(self)
			set_process(true)
		Callback.SelfDestructTimer(speechLabel, speechLabel.lifetime, OnSpeechLabelRemoved, [speechLabel])

func OnSpeechLabelErased():
	for speechLabel in speechContainer.get_children():
		if not speechLabel.isErased:
			return
	TweenSpeechPanel(0.0)

func TweenSpeechPanel(alpha : float):
	if speechPanelTween:
		speechPanelTween.kill()
	speechPanelTween = create_tween()
	speechPanelTween.tween_property(speechPanel, "self_modulate:a", alpha, ActorCommons.speechPanelFadeDuration)

func GetSpeechHeight() -> float:
	return speechPanel.size.y if speechContainer.size.y > 0 else 32.0

func OnSpeechLabelRemoved(speechLabel : RichTextLabel):
	Util.RemoveNode(speechLabel, speechContainer)
	if speechContainer.get_child_count() == 0:
		Entities.speechEntities.erase(self)
		set_process(false)
		TweenSpeechOffset(0.0)

# Speech offset
func SetSpeechOffset(value : float):
	speechYExtraOffset = value
	RefreshVisibleNodeOffset()

func RefreshVisibleNodeOffset():
	if entity.visual:
		var offset : int = entity.visual.GetPlayerOffset()

		visibleNode.position.y = -(offset + ActorCommons.interactionDisplayOffset + speechYExtraOffset)
		visualOffset = clampi(offset, ActorCommons.minVisualOffset, ActorCommons.MaxEntityRadiusSize)
		if clickShape:
			clickShape.shape.height = offset * 1.1
			clickShape.position.y = -offset / 2.0

func TweenSpeechOffset(target : float):
	if is_equal_approx(speechYExtraOffset, target):
		return

	if speechOffsetTween:
		speechOffsetTween.kill()
	speechOffsetTween = create_tween()
	speechOffsetTween.tween_method(SetSpeechOffset, speechYExtraOffset, target, ActorCommons.speechGroupTweenDuration)
	speechOffsetTween.tween_callback(func(): speechOffsetTween = null)

#
func DisplayHP():
	if hpFadeTween:
		hpFadeTween.kill()
		hpFadeTween = null
	if not ActorCommons.IsAlive(entity) or entity.stat.health == 0 or (entity.stat.current.maxHealth == 0 and healthBar.max_value == 0):
		HideHP()
		return

	if Launcher.Player:
		if Entities.target != entity:
			Callback.SelfDestructTimer(healthBar, ActorCommons.DisplayHPDelay, HideHP, [], "HideHP")
		if entity.stat.level >= Launcher.Player.stat.level and ActorCommons.LevelDifferenceColor:
			nameLabel.modulate = lerp(Color.WHITE, Color.RED, (entity.stat.level - Launcher.Player.stat.level) / ActorCommons.LevelDifferenceColor)

	healthBar.visible = true
	healthBar.modulate.a = 1
	nameLabel.visible = true
	nameLabel.modulate.a = 1

	if entity.stat.current.maxHealth != 0:
		healthBar.max_value = entity.stat.current.maxHealth
	if healthBar.max_value > 0:
		healthBar.value = entity.stat.health
		var ratio : float = healthBar.value / healthBar.max_value
		if ratio <= 0.33:
			healthBar.tint_progress = Color.RED.lerp(Color.YELLOW, ratio * 3.0)
		elif ratio <= 0.66:
			healthBar.tint_progress = Color.YELLOW.lerp(Color.GREEN, (ratio-0.33) * 3.0)
		else:
			healthBar.tint_progress = Color.GREEN

func RefreshHP():
	if healthBar.visible:
		DisplayHP()

func HideHP():
	if not healthBar.visible:
		return
	if hpFadeTween:
		hpFadeTween.kill()
	var duration : float = healthBar.modulate.a / 2.0
	hpFadeTween = create_tween()
	hpFadeTween.tween_property(healthBar, "modulate:a", 0.0, duration)
	if not displayName:
		hpFadeTween.parallel().tween_property(nameLabel, "modulate:a", 0.0, duration)
	hpFadeTween.tween_callback(func():
		healthBar.visible = false
		nameLabel.visible = displayName
		hpFadeTween = null
	)

func DisplaySailContext():
	Launcher.GUI.choiceContext.Clear()
	Launcher.GUI.choiceContext.Push(ContextData.new("ui_context_validate", "Explore", Network.TriggerExplore.bind()))
	Launcher.GUI.choiceContext.Push(ContextData.new("ui_context_cancel", "Cancel", Callback.Empty.bind()))
	Launcher.GUI.choiceContext.FadeIn(true)

#
func Init(data : EntityData):
	displayName = (entity.type == ActorCommons.Type.PLAYER or data._displayName) and entity != Launcher.Player

	if nameLabel:
		nameLabel.set_text(entity.nick)
		nameLabel.set_visible(displayName)
		match entity.type:
			ActorCommons.Type.NPC:
				nameLabel.set("theme_override_colors/font_color", ActorCommons.NPCTextColor)
			ActorCommons.Type.MONSTER:
				nameLabel.set("theme_override_colors/font_color", ActorCommons.MonsterTextColor)

	if entity.visual:
		if not entity.visual.spriteOffsetUpdate.is_connected(RefreshVisibleNodeOffset):
			entity.visual.spriteOffsetUpdate.connect(RefreshVisibleNodeOffset)
		RefreshVisibleNodeOffset()

	if clickShape:
		clickShape.shape.radius = max(data._radius * 1.1, ActorCommons.targetRadius)

func _exit_tree():
	if self in Entities.speechEntities:
		Entities.speechEntities.erase(self)
		Entities.ScheduleSpeechRearrange()
