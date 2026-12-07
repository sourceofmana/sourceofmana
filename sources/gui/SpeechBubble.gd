extends RichTextLabel
class_name SpeechBubble

# Constants
const MinDelay : float					= 4.0
const MaxDelay : float					= 12.0
const DelayPerCharacter : float			= 0.08
const ClausePause : float				= 0.1
const SentencePause : float				= 0.25
const TypingMaxDuration : float			= 0.75
const ErasingMaxDuration : float		= 0.4
const MaxWidth : int					= 256
const ExtraWidth : int					= 20

# Variables
var lifetime : float						= 0.0
var isErased : bool							= false

# Signal
signal text_erased

#
static func GetPunctuationPause(character : String) -> float:
	if character in ".!?":
		return SentencePause
	if character in ",;:":
		return ClausePause
	return 0.0

func TweenTyping(tween : Tween, speechText : String, characterCount : int) -> float:
	var segmentEnds : PackedInt32Array = []
	var segmentPauses : PackedFloat32Array = []
	var typingDuration : float = characterCount * UICommons.DialogueTextSpeed
	for charIdx in range(speechText.length() - 1):
		if speechText[charIdx + 1] == " ":
			var pause : float = GetPunctuationPause(speechText[charIdx])
			if pause > 0.0:
				segmentEnds.append(charIdx + 1)
				segmentPauses.append(pause)
				typingDuration += pause

	segmentEnds.append(characterCount)
	segmentPauses.append(0.0)

	var speedRatio : float = minf(1.0, TypingMaxDuration / typingDuration) if typingDuration > 0.0 else 1.0
	var typedCount : int = 0
	for segmentIdx in segmentEnds.size():
		tween.tween_property(self, "visible_characters", segmentEnds[segmentIdx], (segmentEnds[segmentIdx] - typedCount) * UICommons.DialogueTextSpeed * speedRatio)
		if segmentPauses[segmentIdx] > 0.0:
			tween.tween_interval(segmentPauses[segmentIdx] * speedRatio)
		typedCount = segmentEnds[segmentIdx]
	return typingDuration * speedRatio

func OnErased():
	isErased = true
	text_erased.emit()

#
func _ready():
	var speechContent : String = get_parsed_text()
	var speechLength : float = get_theme_font("normal_font").get_string_size(speechContent).x
	if speechLength > MaxWidth:
		speechLength = MaxWidth
	custom_minimum_size.x = speechLength as int + ExtraWidth

	var characterCount : int = get_total_character_count()
	lifetime = clampf(characterCount * DelayPerCharacter, MinDelay, MaxDelay)
	var erasingDuration : float = minf(characterCount * UICommons.DialogueTextSpeed, ErasingMaxDuration)
	visible_characters = 0

	var tween : Tween = create_tween()
	var typingDuration : float = TweenTyping(tween, speechContent, characterCount)
	tween.tween_interval(lifetime - typingDuration - erasingDuration - ActorCommons.speechPanelFadeDuration)
	tween.tween_callback(set_visible_characters_behavior.bind(TextServer.VC_GLYPHS_RTL))
	tween.tween_property(self, "visible_ratio", 0.0, erasingDuration)
	tween.tween_callback(OnErased)
