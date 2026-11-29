extends NpcScript

# Recipes
const POTION_SLIMES : int			= 6
const FERTILISER_LEGS : int			= 6
const ANTIDOTE_STINGERS : int		= 3

#
func OnStart():
	var questState : int = GetQuest(ProgressCommons.Quest.TUTORIAL)
	match questState:
		ProgressCommons.TUTORIAL.INACTIVE:
			OnFirstMeeting()
		ProgressCommons.TUTORIAL.INTRO_ITEMS_GIVEN:
			OnFeelingChoice()
		ProgressCommons.TUTORIAL.POTION_GIVEN:
			OnFeelingBetter()
		ProgressCommons.TUTORIAL.CLOTHES_GIVEN:
			OnExplainUI()
		ProgressCommons.TUTORIAL.UI_EXPLAINED: # Deprecated
			Mes("Is there something else on your mind?")
			SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.ELANORE_DONE)
			OnSendToKael()
			Action(OnMainChoice)
		_:
			Mes("Welcome back. What can I do for you?")
			OnMainChoice()

# First meeting
func OnFirstMeeting():
	var waterBottleID : int = DB.GetCellHash("Water Bottle")
	var cactusSourCandyID : int = DB.GetCellHash("Cactus Sour Candy")

	Mes("Hello, welcome to Tulimshar!")
	Mes("You made it to the gates just in time. The guards found you on the ground, barely within sight.")
	Mes("My name is Elanore. How are you feeling? You'll need to drink this water and please eat this as well, it will make you feel better.")
	SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.INTRO_ITEMS_GIVEN)
	AddItem(waterBottleID)
	AddItem(cactusSourCandyID)
	OnFeelingChoice()

func OnFeelingChoice():
	Choice("I am feeling better now, thank you.", OnFeelingBetter)
	Choice("I am still feeling a bit weak...", OnFeelingWeak)

func OnFeelingWeak():
	var pitayaID : int = DB.GetCellHash("Pitaya")

	Mes("Oh... Okay. Here, take one of these. Beyond that, you're going to need to take some time, darling.")
	SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.POTION_GIVEN)
	AddItem(pitayaID)
	OnFeelingBetter()

func OnFeelingBetter():
	Mes("What were you doing wandering in the desert? It's been dangerous lately, you shouldn't go out there alone.")
	Choice("I am a mercenary soldier trying to gain local fame.", OnGiveStarterClothes)
	Choice("I am looking to start trades with natives of the region.", OnGiveStarterClothes)
	Choice("I am a scholar seeking knowledge on Mana and magic.", OnGiveStarterClothes)
	Choice("I am a sailor looking to explore new opportunities on and off land.", OnGiveStarterClothes)

func OnGiveStarterClothes():
	var cottonShirtID : int = DB.GetCellHash("Cotton Shirt")
	var linenShortsID : int = DB.GetCellHash("Shorts")

	Mes("Well, it's good to have you here. The city needs capable people to help keep it safe.")
	Mes("Recently the desert has gotten more dangerous. A group of fanatics obsessed with Kaore has been hiding in the mountains to the east. They have been launching assaults on travellers and once during a major battle they came close to breaching the city wall.")
	Mes("Anyway, here are some basic clothes to replace the rags we found you in.")
	SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.CLOTHES_GIVEN)
	AddItem(cottonShirtID, 1, "Used")
	AddItem(linenShortsID, 1, "Used")
	OnExplainUI()

func OnExplainUI():
	Mes("Before I let you go, allow me to walk you through a few things that will help keep you alive out there.")
	HighlightUI(UICommons.UITarget.STATINDICATOR)
	Narrate("These are your vital resources. Keep an eye on them at all times.")
	HighlightUI(UICommons.UITarget.HEALTHBAR)
	Narrate("Your health bar shows how much damage you can take before dying.")
	HighlightUI(UICommons.UITarget.MANABAR)
	Narrate("Your mana powers your skills. Without it, many abilities become unavailable.")
	HighlightUI(UICommons.UITarget.STAMINABAR)
	Narrate("Stamina governs how long you can sprint and perform physical actions before tiring.")
	HighlightUI(UICommons.UITarget.MENUINDICATOR)
	Narrate("The menu gives you access to your inventory, skills, quests, settings and more. Use it to manage everything you carry and know.")
	HighlightUI(UICommons.UITarget.ACTION_BAR)
	Narrate("The action bar lets you slot skills and items for quick access. Drag what you need most onto it as, in combat, every second counts.")
	HighlightUI(UICommons.UITarget.INVENTORY)
	Narrate("On the inventory window you can handle your items, equipment, potions and any collectibles you found.")
	HighlightUI(UICommons.UITarget.NONE)
	SetQuest(ProgressCommons.Quest.TUTORIAL, ProgressCommons.TUTORIAL.ELANORE_DONE)
	Mes("But I should not keep you here all day. You are new to the city and will want to find your footing.")
	OnSendToKael()
	DisplayActions(["gp_interact", "gp_target"])
	Narrate("Use Interact near an NPC to talk to them. You can also use Target to select one first.")
	Action(Farewell)

# Main choice loop
func GetBatchCount(baseItemID : int, baseCount : int) -> int:
	var waterBottleID : int = DB.GetCellHash("Water Bottle")
	var pitayaID : int = DB.GetCellHash("Pitaya")

	var batchCount : int = 0
	while HasItem(baseItemID, (batchCount + 1) * baseCount) and HasItem(waterBottleID, batchCount + 1) and HasItem(pitayaID, batchCount + 1):
		batchCount += 1
	return batchCount

func GetPotionBatchCount() -> int:
	return GetBatchCount(DB.GetCellHash("Maggot Slime"), POTION_SLIMES)

func GetAntidoteBatchCount() -> int:
	return GetBatchCount(DB.GetCellHash("Scorpion Stinger"), ANTIDOTE_STINGERS)

func OnMainChoice():
	if GetQuest(ProgressCommons.Quest.TUTORIAL) < ProgressCommons.CompletedProgress:
		Choice("Where should I go now?", OnDirections)

	var potionQuestState : int = GetQuest(ProgressCommons.Quest.ELANORE_POTION)
	var hasPotionIngredients : bool = GetPotionBatchCount() > 0
	match potionQuestState:
		ProgressCommons.ELANORE_POTION.INACTIVE:
			Choice("Can I help you with anything?", OnHelpWithPotions)
		ProgressCommons.ELANORE_POTION.STARTED:
			if hasPotionIngredients:
				Choice("I have your ingredients.", OnPotionQuestTurnIn)
			else:
				Choice("About those ingredients...", OnPotionQuestReminder)
		ProgressCommons.ELANORE_POTION.BREWED:
			if hasPotionIngredients:
				Choice("I brought you more ingredients.", OnPotionQuestTurnIn)
			else:
				Choice("About those ingredients...", OnPotionQuestReminder)

	var pesticideQuestState : int = GetQuest(ProgressCommons.Quest.ANWAR_PESTICIDE)
	if pesticideQuestState == ProgressCommons.ANWAR_PESTICIDE.SENT_TO_ELANORE:
		Choice("Anwar sent me about his cactus.", OnExplainFertiliserPotion)
	elif pesticideQuestState == ProgressCommons.ANWAR_PESTICIDE.ELANORE_EXPLAINED:
		Choice("Could you make a Fertiliser Potion?", OnMakeFertiliserPotion)
	elif pesticideQuestState == ProgressCommons.ANWAR_PESTICIDE.REWARDS_WITHDREW:
		if GetAntidoteBatchCount() > 0:
			Choice("I have ingredients for an Antidote.", OnAntidoteTurnIn)
		else:
			Choice("Do you have anything for poison?", OnAntidoteExplain)

	Choice("I'd like to ask you something.", OnAskChoice)

	if GetQuest(ProgressCommons.Quest.TUTORIAL) == ProgressCommons.CompletedProgress:
		Choice("Thank you again but I have to leave", Farewell)

# Questions
func OnAskChoice():
	Mes("What would you like to know?")
	Choice("What is Kaore?", OnExplainKaore)
	Choice("Who are you?", OnExplainSelf)
	Choice("Never mind.", OnMainChoice)

# Help with potions
func OnHelpWithPotions():
	Mes("Yes! I make lots of Healing Potions for our guards and the people of this city. They're quick remedies for most ailments and really help keep our people safer.")
	Mes("Healing Potions require knowledge to make and also some key ingredients. Maybe you could get back on your feet by helping me gather some of these ingredients?")
	Choice("I'll gather them for you.", OnPotionQuestAccept)
	Choice("Maybe later.", OnPotionQuestDecline)

func OnPotionQuestAccept():
	Mes("I need %d Maggot Slimes, 1 Water and 1 Pitaya for each potion. Bring those to me and I will make you a Cactus Potion in return." % POTION_SLIMES)
	SetQuest(ProgressCommons.Quest.ELANORE_POTION, ProgressCommons.ELANORE_POTION.STARTED)
	Action(OnMainChoice)

func OnPotionQuestDecline():
	Mes("The offer stands whenever you're ready.")
	Action(OnMainChoice)

func OnPotionQuestReminder():
	Mes("I still need %d Maggot Slimes, 1 Water and 1 Pitaya for each potion. Come back when you have them." % POTION_SLIMES)
	OnMainChoice()

func OnPotionQuestTurnIn():
	var batchCount : int = GetPotionBatchCount()
	if batchCount > 1:
		Mes("You brought enough for %d potions! How many should I brew?" % batchCount)
		Choice("Just one.", OnPotionBrew.bind(1))
		Choice("All %d of them." % batchCount, OnPotionBrew.bind(batchCount))
	else:
		OnPotionBrew(1)

func OnPotionBrew(brewCount : int):
	var removeItems : Array = [[DB.GetCellHash("Maggot Slime"), POTION_SLIMES * brewCount], [DB.GetCellHash("Water Bottle"), brewCount], [DB.GetCellHash("Pitaya"), brewCount]]
	ExchangeItems(removeItems, [[DB.GetCellHash("Cactus Potion"), brewCount]], OnPotionBrewed)

func OnPotionBrewed(result : ActorInventory.ExchangeResult):
	match result:
		ActorInventory.ExchangeResult.OK:
			var isFirstBrew : bool = GetQuest(ProgressCommons.Quest.ELANORE_POTION) == ProgressCommons.ELANORE_POTION.STARTED
			SetQuest(ProgressCommons.Quest.ELANORE_POTION, ProgressCommons.ELANORE_POTION.BREWED)
			if isFirstBrew:
				Mes("Thank you for your help. I'll get to work on making new healing potions right away!")
				Mes("Helping the people out here is much better than being stuck in some tower or palace. More of the leaders of this city should think about that.")
			else:
				Mes("Thank you, here you go!")
			Action(OnPotionBrewedChoice)
		ActorInventory.ExchangeResult.MISSING_ITEMS:
			Mes("Hmm, you don't seem to have the ingredients anymore.")
			Action(OnMainChoice)
		ActorInventory.ExchangeResult.NO_SPACE:
			Mes("Your bags are full, make some room first.")
			Action(OnMainChoice)

func OnPotionBrewedChoice():
	Choice("I have something else to ask.", OnMainChoice)
	Choice("Goodbye.", Farewell)

# Anwar's fertiliser potion
func OnExplainFertiliserPotion():
	Mes("Ah, yes. I've been thinking about the farmers' recent problems. I think I have something that can help.")
	Mes("The insect legs he gathers can serve as a base. I will infuse them with Mana to make a Fertiliser Potion that should ward off the Kaore.")
	Mes("Bring me %d Bug Legs, 1 Water and 1 Pitaya any time and I will have one ready for his field." % FERTILISER_LEGS)
	SetQuest(ProgressCommons.Quest.ANWAR_PESTICIDE, ProgressCommons.ANWAR_PESTICIDE.ELANORE_EXPLAINED)
	Action(OnMainChoice)

func OnMakeFertiliserPotion():
	var removeItems : Array = [[DB.GetCellHash("Bug Leg"), FERTILISER_LEGS], DB.GetCellHash("Water Bottle"), DB.GetCellHash("Pitaya")]
	ExchangeItems(removeItems, [DB.GetCellHash("Fertiliser Potion")], OnFertiliserPotionMade)

func OnFertiliserPotionMade(result : ActorInventory.ExchangeResult):
	match result:
		ActorInventory.ExchangeResult.OK:
			SetQuest(ProgressCommons.Quest.ANWAR_PESTICIDE, ProgressCommons.ANWAR_PESTICIDE.POTION_BREWED)
			Mes("There you go!")
		ActorInventory.ExchangeResult.MISSING_ITEMS:
			Mes("%d Bug Legs, 1 Water and 1 Pitaya, and I will have a Fertiliser Potion ready for you." % FERTILISER_LEGS)
		ActorInventory.ExchangeResult.NO_SPACE:
			Mes("Your bags are full, make some room first.")
	Action(OnMainChoice)

# Antidote
func OnAntidoteExplain():
	Mes("The scorpions have been poisoning a lot of travellers lately but we can use their stingers to create an Antidote.")
	Mes("I will need %d Scorpion Stingers, 1 Water and 1 Pitaya for each Antidote." % ANTIDOTE_STINGERS)
	OnMainChoice()

func OnAntidoteTurnIn():
	var batchCount : int = GetAntidoteBatchCount()
	if batchCount > 1:
		Mes("You brought enough for %d Antidotes! How many should I brew?" % batchCount)
		Choice("Just one.", OnAntidoteBrew.bind(1))
		Choice("All %d of them." % batchCount, OnAntidoteBrew.bind(batchCount))
	else:
		OnAntidoteBrew(1)

func OnAntidoteBrew(brewCount : int):
	var removeItems : Array = [[DB.GetCellHash("Scorpion Stinger"), ANTIDOTE_STINGERS * brewCount], [DB.GetCellHash("Water Bottle"), brewCount], [DB.GetCellHash("Pitaya"), brewCount]]
	ExchangeItems(removeItems, [[DB.GetCellHash("Antidote"), brewCount]], OnAntidoteBrewed)

func OnAntidoteBrewed(result : ActorInventory.ExchangeResult):
	match result:
		ActorInventory.ExchangeResult.OK:
			Mes("Here you go. Drink it as soon as you feel the poison.")
			Action(OnPotionBrewedChoice)
		ActorInventory.ExchangeResult.MISSING_ITEMS:
			Mes("Hmm, you don't seem to have the ingredients anymore.")
			Action(OnMainChoice)
		ActorInventory.ExchangeResult.NO_SPACE:
			Mes("Your bags are full, make some room first.")
			Action(OnMainChoice)

# What is Kaore
func OnExplainKaore():
	Mes("Mana is the life energy that connects us all. Kaore is a decayed form of Mana that corrupts life rather than invigorating it. There is much more to it, but that's the general idea.")
	LookAtNpc("Nina")
	Mes("If you want to know more, you'd better ask my apprentice, Nina. She is currently overseeing the city's Soul Menhir. You can learn a lot more from her.")
	ResetCamera()
	OnMainChoice()

# Who are you
func OnExplainSelf():
	Mes("My name is Elanore. I am the Makutu of this city and the land that surrounds it. Those outside of our order call us Druids. I represent the Makutu Hui, an order devoted to the most ancient tradition in our world.")
	Mes("But don't you worry about that right now. We can chat more later. Right now I am just out here giving a hand with potions and receiving the injured from outside the walls.")
	OnMainChoice()

func Farewell():
	if randi() % 2:
		Chat("Take care of yourself out there.")
	else:
		Chat("Stay safe.")

# Directions
func OnDirections():
	var questState : int = GetQuest(ProgressCommons.Quest.TUTORIAL)
	if questState < ProgressCommons.TUTORIAL.KAEL_DONE:
		OnSendToKael()
	elif questState < ProgressCommons.CompletedProgress:
		OnSendToEkinu()
	Action(Farewell)

func OnSendToKael():
	Mes("Watchman Kael is currently in charge of the local patrol from within our wall, you should speak to him if you're looking for work.")
	LookAtNpc("Kael")
	Mes("He is standing northeast from here near some palm trees.")
	Mes("Just follow this wall to the corner and walk up.")
	ResetCamera()

func OnSendToEkinu():
	Mes("Watchman Ekinu is stationed at the gates south from here.")
	LookAtNpc("Ekinu")
	Mes("Tell him what you did for Kael he will know what to do with you next.")
	ResetCamera()
