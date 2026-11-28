extends NpcScript

# Quest
const QUEST_ID : int				= ProgressCommons.Quest.ANWAR_FIELD
const PESTICIDE_ID : int			= ProgressCommons.Quest.ANWAR_PESTICIDE

# Requirements
const QUEST_BUGLEGS : int			= 24
const QUEST_SLIMES : int			= 12
const QUEST_STINGERS : int			= 6
const QUEST_POTIONS : int			= 1

# Rewards
const QUEST_DRINKS : int			= 6
const QUEST_PITAYAS : int			= 6
const QUEST_EXP : int				= 500
const PESTICIDE_EXP : int			= 100

# Quest items
var bugLegID : int					= DB.GetCellHash("Bug Leg")
var maggotSlimeID : int				= DB.GetCellHash("Maggot Slime")
var stingerID : int					= DB.GetCellHash("Scorpion Stinger")
var fertiliserPotionID : int		= DB.GetCellHash("Fertiliser Potion")

# Reward items
var cactusDrinkID : int				= DB.GetCellHash("Cactus Drink")
var pitayaID : int					= DB.GetCellHash("Pitaya")

#
func OnStart():
	if GetQuest(ProgressCommons.Quest.TUTORIAL) < ProgressCommons.CompletedProgress:
		OnTutorialPending()
		return

	var questState : int = GetQuest(QUEST_ID)
	match questState:
		ProgressCommons.ANWAR_FIELD.INACTIVE:
			OnInactive()
		ProgressCommons.ANWAR_FIELD.STARTED:
			OnGathering()
		_:
			OnComplete()

func OnTutorialPending():
	Narrate("A farmer is looking over his field. He barely notices you.")
	Mes("You look new around here. Go and find your footing in the city first.")
	Mes("The insects out there will make short work of you, come back once you know your way around.")

# Helpers
func HasDelivery() -> bool:
	return HasItem(bugLegID, QUEST_BUGLEGS) and HasItem(maggotSlimeID, QUEST_SLIMES) and HasItem(stingerID, QUEST_STINGERS)

func CanDeliverToday() -> bool:
	return npc.ownScript == null or npc.ownScript.CanTurnInDaily(own.nick)

func ExplainMix():
	Mes("I need %d Bug Legs first, they are what feeds the cactus." % QUEST_BUGLEGS)
	Mes("Then %d Maggot Slimes, they stick everything together so the mix holds." % QUEST_SLIMES)
	Mes("And %d Scorpion Stingers, there is still some poison in them but the slime balances it out and makes the soil richer." % QUEST_STINGERS)

# Quest states
func OnInactive():
	Narrate("A farmer is looking over his field. He seems to be thinking about something.")
	Mes("Have you noticed that all we grow here is cactus?")
	Mes("It is a difficult crop. Tonori farmers spent a long time turning it into something this useful.")
	Mes("My worry is that the dry air brought by the sandstorm will ruin our next harvest.")
	Mes("The benefit of having giant insects is that we can use their parts for fertiliser!")
	ExplainMix()
	Mes("With that, I will have enough for my field and for the other farmers.")
	Choice("I'll gather them.", OnAccept)
	Choice("Not today.", OnDecline)

func OnGathering():
	if not HasDelivery():
		OnKeepLooking()
		return

	OnTurnIn()

func OnKeepLooking():
	Mes("Not enough yet, a full batch needs all of it.")
	ExplainMix()
	Mes("You can get these from scorpions or maggots. There are some in the city, but you'll find even more outside the city walls.")

func OnBagFull():
	Mes("You are carrying too much stuff already.")

func OnComplete():
	Mes("Welcome back. The cactus is growing strong for now!")
	CompleteChoice()

func OnCompleteContinue():
	Mes("Anything else?")
	CompleteChoice()

func CompleteChoice():
	if CanDeliverToday() and HasDelivery():
		Choice("I brought another delivery.", OnDailyTurnIn)
	else:
		Choice("Do you need any more help with your cactus?", OnDailyReminder if CanDeliverToday() else OnCooldown)

	match GetQuest(PESTICIDE_ID):
		ProgressCommons.ANWAR_PESTICIDE.INACTIVE:
			Choice("How are your fields dealing with the Peyote?", OnPesticideOffer)
		ProgressCommons.ANWAR_PESTICIDE.SENT_TO_ELANORE:
			Choice("About Elanore...", OnPesticideReminder)
		ProgressCommons.ANWAR_PESTICIDE.POTION_BREWED:
			Choice("Elanore made this for your field.", OnPesticideTurnIn)

	Choice("Good harvest.", OnFarewell)

# Deliveries
func OnTurnIn():
	var removeItems : Array = [[bugLegID, QUEST_BUGLEGS], [maggotSlimeID, QUEST_SLIMES], [stingerID, QUEST_STINGERS]]
	var addItems : Array = [[cactusDrinkID, QUEST_DRINKS], [pitayaID, QUEST_PITAYAS]]
	ExchangeItems(removeItems, addItems, OnDeliveryExchanged)

func OnDeliveryExchanged(result : ActorInventory.ExchangeResult):
	match result:
		ActorInventory.ExchangeResult.OK:
			SetQuest(QUEST_ID, ProgressCommons.ANWAR_FIELD.REWARDS_WITHDREW)
			AddExp(QUEST_EXP)
			if npc.ownScript:
				Action(npc.ownScript.StartCooldown.bind(own.nick))
			Mes("That is everything. Enough fertiliser for my rows and a few of my neighbours' as well.")
			Mes("Take some of the harvest for your trouble.")
			Mes("I can always use more to sell to the other farmers. Come back tomorrow with another load.")
		ActorInventory.ExchangeResult.MISSING_ITEMS:
			OnKeepLooking()
		ActorInventory.ExchangeResult.NO_SPACE:
			OnBagFull()
	Action(OnCompleteContinue)

func OnDailyTurnIn():
	if not HasDelivery():
		OnDailyReminder()
		return

	OnTurnIn()

func OnDailyReminder():
	Mes("Same as always, one load a day is all I can work through.")
	ExplainMix()
	Action(OnCompleteContinue)

func OnCooldown():
	Mes("Not today. What you brought last is still in the mixing barrel. Come back tomorrow.")
	Action(OnCompleteContinue)

# Pesticide
func OnPesticideOffer():
	Mes("That is one problem that is beyond my abilities. The Kaore makes them grow into Peyote rather than regular cactus.")
	Mes("Elanore might have a solution. She knows a lot about these things. Ask her whether she has something that could help my field.")
	SetQuest(PESTICIDE_ID, ProgressCommons.ANWAR_PESTICIDE.SENT_TO_ELANORE)
	Action(OnCompleteContinue)

func OnPesticideReminder():
	if GetQuest(PESTICIDE_ID) == ProgressCommons.ANWAR_PESTICIDE.SENT_TO_ELANORE:
		LookAtNpc("Elanore")
		Mes("Elanore stands near the south gate of the city, receiving whoever comes in from the desert. Ask her about my field.")
		ResetCamera()
	else:
		Mes("If she has a solution for my problem, come bring it to me.")
	Action(OnCompleteContinue)

func OnPesticideTurnIn():
	ExchangeItems([[fertiliserPotionID, QUEST_POTIONS]], [], OnPesticideExchanged)

func OnPesticideExchanged(result : ActorInventory.ExchangeResult):
	match result:
		ActorInventory.ExchangeResult.OK:
			SetQuest(PESTICIDE_ID, ProgressCommons.ANWAR_PESTICIDE.REWARDS_WITHDREW)
			AddExp(PESTICIDE_EXP)
			Mes("Ah, the Mana infused into this potion will ward off Kaore. I knew Elanore would have the solution. Let me work it into the fertiliser.")
			Mes("The soil already looks better.")
		ActorInventory.ExchangeResult.MISSING_ITEMS:
			OnPesticideReminder()
			return
	Action(OnCompleteContinue)

# Transitions to next states
func OnAccept():
	SetQuest(QUEST_ID, ProgressCommons.ANWAR_FIELD.STARTED)
	Mes("Good. The scorpions and the maggots will have plenty of legs and other parts on them.")

func OnDecline():
	Mes("The field will still be here.")

func OnFarewell():
	Chat("Try not to step on any young plants!")
