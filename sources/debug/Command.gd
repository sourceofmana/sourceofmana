extends RefCounted
class_name Command

# Variables
var _description : String 						= ""
var _permission : ActorCommons.Permission		= ActorCommons.Permission.NONE
var _callable : Callable
var _argTypes : Array[int]						= []
var _minArgCount : int							= 0

# Default override
func _init(callable : Callable, permission : ActorCommons.Permission, description : String):
	_callable = callable
	_permission = permission
	_description = description
	ComputeArguments()

func ComputeArguments():
	var methodName : String = _callable.get_method()
	var boundCount : int = _callable.get_bound_arguments_count()
	for method in _callable.get_object().get_method_list():
		if method.name == methodName:
			for argIdx in range(1, method.args.size() - boundCount):
				_argTypes.append(method.args[argIdx].type)
			_minArgCount = _argTypes.size() - maxi(0, method.default_args.size() - boundCount)
			break

# Handling
func Call(caller : PlayerAgent, tokens : Array) -> bool:
	var values : Array = []
	if not _callable.is_valid() or not FitTokens(tokens, 0, values):
		return false
	return _callable.callv([caller] + values)

# Tokenization
func FitTokens(tokens : Array, tokenIdx : int, values : Array) -> bool:
	var argIdx : int = values.size()
	if tokenIdx == tokens.size():
		return argIdx >= _minArgCount
	if argIdx == _argTypes.size():
		return false

	var remaining : int = tokens.size() - tokenIdx
	var minSpan : int = 1
	var maxSpan : int = 1
	if not IsNumeric(_argTypes[argIdx]):
		maxSpan = remaining
		if argIdx == _argTypes.size() - 1:
			minSpan = remaining

	for span in range(minSpan, maxSpan + 1):
		if PushValue(" ".join(tokens.slice(tokenIdx, tokenIdx + span)), _argTypes[argIdx], values):
			if FitTokens(tokens, tokenIdx + span, values):
				return true
			values.pop_back()
	return false

static func IsNumeric(argType : int) -> bool:
	return argType == TYPE_INT or argType == TYPE_FLOAT

static func PushValue(text : String, argType : int, values : Array) -> bool:
	match argType:
		TYPE_INT:
			const maxDigits : int = 18
			if not text.is_valid_int() or text.lstrip("+-").length() > maxDigits:
				return false
			values.push_back(text.to_int())
		TYPE_FLOAT:
			if not text.is_valid_float():
				return false
			values.push_back(text.to_float())
		_:
			values.push_back(text)
	return true
